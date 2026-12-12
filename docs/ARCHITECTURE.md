# FinPal Wallet v2 — System Architecture

## 1. Architectural Goals & v1 → v2 Evolution

FinPal Wallet v2 replaces the heavy paid infrastructure of v1 with a resilient, **Rp 0 / month** serverless architecture while preserving full functionality and expanding privacy, offline reliability, and automated testing.

| Dimension | v1 (Legacy) | v2 (Current) |
| :--- | :--- | :--- |
| **Compute & Hosting** | Google Kubernetes Engine (GKE) pods + LoadBalancer | Vercel Edge Static SPA (`build/web`) + Serverless Functions (`api/*.ts`) |
| **AI Inference** | Single-point-of-failure vLLM Llama 3.2 11B on 2× NVIDIA L4 GPUs | **4-Tier Resilient AI Router**: BYOK → Gemini → Groq → OpenRouter → Offline Regex |
| **Observability** | Paid Datadog RUM, APM, LLM & GPU monitoring | Lightweight `/api/health` readiness checks + Vercel Function logs + CI quality gates |
| **Data Storage** | Browser-only local state (`SharedPreferences`) | Guest-First `SharedPreferences` + Optional Supabase Auth & PostgreSQL RLS + `.json` Backup |
| **AI Persona** | Slay Mode & Friendly Mode | Supportive, constructive Gen-Z financial companion (Slay Mode removed) |
| **Code Quality** | Monolithic `main.dart`, minimal tests | Modular screens/utils, strict TS boundary guards + `anti-slop` Oxlint, **88 automated tests** |

---

## 2. High-Level Component Architecture

```mermaid
flowchart TB
    subgraph Client["Client Tier (Browser / PWA — Flutter Web)"]
        UI["Screens & Tab Chassis (lib/main.dart, lib/screens/*)"]
        Compress["Receipt Auto-Compressor (~150KB / 1024px)"]
        Vault["Local Vault + Salted SHA-256 PIN Lock"]
        SyncClient["SupabaseSyncService (VaultSnapshot Merge)"]
        UI --> Compress
        UI --> Vault
        UI --> SyncClient
    end

    subgraph Edge["Vercel Platform (vercel.json)"]
        Static["Static Asset Server (build/web/*)"]
        Headers["Security Headers + Cache-Control: no-store on /api/*"]
        ApiRuntime["Node.js 22 Serverless Runtime (api/*.ts)"]
    end

    subgraph AI["4-Tier Resilient AI Router (api/_lib/)"]
        Chain["Cascading Failover Chain (aiRouter.ts)"]
        T0["Tier 0: User BYOK Key"]
        T1["Tier 1: Google Gemini (gemini-2.5-flash)"]
        T2["Tier 2: Groq (qwen/qwen3.8-27b)"]
        T3["Tier 3: OpenRouter (openrouter/free)"]
        T4["Tier 4: Deterministic Offline Regex Parser"]
        Chain --> T0 --> T1 --> T2 --> T3 --> T4
    end

    subgraph Data["Optional Cloud Persistence (Rp 0/mo)"]
        SupaAuth["Supabase Auth (JWT)"]
        SupaDB["Supabase PostgreSQL + RLS (supabase/schema.sql)"]
    end

    Client -->|"GET /*"| Static
    Client -->|"POST /api/ai/* & GET /api/config"| Headers --> ApiRuntime
    ApiRuntime --> Chain
    SyncClient <-->|"HTTPS + User JWT (RLS Enforced)"| SupaAuth
    SupaAuth <--> SupaDB
```

---

## 3. Request Lifecycle — AI Chat & Receipt Failover

```mermaid
sequenceDiagram
    actor User
    participant App as Flutter Web App
    participant Guard as HTTP Guard & Rate Limiter
    participant Router as 4-Tier AI Router
    participant Ext as External LLM APIs (T0-T3)
    participant Local as Local Regex Parser (T4)

    User->>App: Send chat message or receipt photo
    opt Receipt image attached
        App->>App: Compress & resize photo (~150KB JPEG/PNG)
    end
    App->>Guard: POST /api/ai/chat or /api/ai/receipt
    Guard->>Guard: Check CORS, payload size, & IP rate limit (20/min)
    alt Validation or rate limit fails
        Guard-->>App: HTTP 400 / 405 / 429 JSON error
    else Request valid
        Guard->>Router: Normalized domain request
        loop Tier 0 (BYOK) -> Tier 1 (Gemini) -> Tier 2 (Groq) -> Tier 3 (OpenRouter)
            Router->>Ext: Call provider with strict timeout (3.5s - 6.5s)
            alt 2xx + valid JSON schema
                Ext-->>Router: Normalized transaction(s) + friendly reply
            else 429 / 5xx / timeout / malformed JSON
                Router->>Router: Record ProviderAttempt & continue to next tier
            end
        end
        opt All external tiers exhausted or unconfigured
            Router->>Local: Parse multi-clause Rupiah/shorthand locally
            Local-->>Router: Deterministic result (tier: 4, provider: local-fallback)
        end
        Router-->>App: JSON + meta { provider, tier, model, fallbackUsed }
        App-->>User: Render confirmation card(s) + provider badge
    end
```

---

## 4. Frontend Architecture (Flutter Web)

- **Design System (`lib/utils/theme.dart`, `lib/widgets/common_widgets.dart`):**
  - `NectarTheme` supports animated Dark/Light transitions, WCAG AA-compliant `textMuted`/`textSub` contrast tokens, hairline `border` tokens, `focusRing`, and `FontFeature.tabularFigures()` for financial figure alignment.
  - Web boot polish in `web/index.html` adds `color-scheme`, dual `theme-color` meta tags, Google Fonts `preconnect`, `overscroll-behavior: none` for fine pointers, and a `prefers-reduced-motion`-aware splash overlay dismissed on `flutter-first-frame`.
- **Modular Domain & Utility Layer:**
  - `lib/models/`: Immutable/serializable models (`Transaction`, `FinAccount`, `SavingsGoal`, `RecurringRule`, `GamificationState`, `ChatMessage`).
  - `lib/utils/`: Deterministic engines decoupled from Flutter widget trees so they can be unit-tested thoroughly (`split_bill_calculator.dart`, `debt_settlement_engine.dart`, `recurring_scheduler.dart`, `financial_health_calculator.dart`, `gamification_engine.dart`, `pin_security.dart`, `vault_snapshot.dart`, `amount_parser.dart`, `image_compressor*.dart`, `storage_guard.dart`).
  - `lib/screens/`: Dedicated feature screens (`SplitBillScreen`, `HutangPiutangScreen`, `RecurringBillsScreen`, `FinpalWrappedScreen`, `GamificationScreen`, `PinLockScreen`, `CloudSyncScreen`, `KelolaAkunScreen`, `ManajemenKategoriScreen`, `TambahTransaksiScreen`, `TargetTabunganScreen`, `CategoryDetailScreen`).

---

## 5. Backend Architecture (`api/` & `server.ts`)

- **Deployment Parity:** Vercel runs each file under `api/` (`health.ts`, `config.ts`, `ai/chat.ts`, `ai/receipt.ts`, `ai/critique.ts`) as an independent Node.js `22.x` Serverless Function (native ESM requiring explicit `.js` extensions on relative imports — enforced by a regression test in `tests/backend/apiHandlers.test.ts`). For local full-stack runs or optional container deployments (`Dockerfile`), `server.ts` wraps the exact same handler functions behind Express and serves `build/web/`.
- **Strict Type Boundaries & Anti-Slop Enforcement:**
  - `api/_lib/types.ts` defines closed JSON domain contracts (`JsonValue`, `JsonObject`, `BoundaryValue`, `ApiJsonPayload`, `GeminiContent`, `OpenAiMessage`).
  - `api/_lib/typeGuards.ts` and `api/_lib/httpHelpers.ts` parse incoming HTTP requests at the boundary with typed predicates (`isJsonObject`, `isStringValue`, `isFiniteNumber`, `parseJsonObjectText`).
  - Vendored Oxlint rules in `tools/oxlint/anti-slop/` (`.oxlintrc.json`) enforce `0 errors, 0 warnings` across all 18 backend TS files (`no-unknown-parameters`, `no-unsafe-dictionary-type`, `no-runtime-typeof` outside type guards, `require-safety-comment-for-type-assertion`, `require-readable-spacing`, etc.).
- **Rate Limiting (`api/_lib/rateLimiter.ts`):** Sliding-window in-memory limiter (`RATE_LIMIT_MAX=20` requests per `RATE_LIMIT_WINDOW_MS=60000` per client IP) returning `429` with `Retry-After` and `X-RateLimit-Remaining` headers.

---

## 6. Data, Cloud Sync & Security Architecture

- **Guest-First Local Persistence:** All financial data runs locally in `SharedPreferences` via `VaultSnapshot` v2 serialization guarded by `storage_guard.dart`.
- **Optional Supabase Cloud Sync (`supabase/schema.sql`):**
  - `/api/config` exposes only `SUPABASE_URL` and the public `SUPABASE_ANON_KEY` (never `SUPABASE_SERVICE_ROLE_KEY` or AI provider keys).
  - Authenticated users sync their `VaultSnapshot` to `public.finpal_vaults` protected by PostgreSQL Row Level Security (`auth.uid() = user_id`), using non-destructive timestamp/ID merging (`VaultSnapshot.merge`) on pull/push.
- **Client Privacy & App Lock (`lib/utils/pin_security.dart`):**
  - 4–6 digit PIN hashed with a per-user random salt and 1,000 rounds of pure-Dart FIPS 180-4 SHA-256 (`PinSecurity`), with 30-second lockout after 5 consecutive failed attempts.
  - Global privacy toggle masks all sensitive numbers across tabs (`Rp ••••••` / `••••`).
- **HTTP Security Headers (`vercel.json`):** Enforces `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`, strict `Permissions-Policy`, and `Cache-Control: no-store, max-age=0` on `/api/*`.

---

## 7. CI/CD & Quality Gates

- **GitHub Actions (`.github/workflows/ci.yml`):**
  - `backend-ci`: `npm ci` → `npm run lint` (Oxlint anti-slop) → `npm run typecheck` → `npm test` (`20/20`) → `npm run build` (`esbuild` bundle).
  - `flutter-ci`: `flutter pub get` → `flutter analyze` → `flutter test` (`68/68`) → `flutter build web --release --no-tree-shake-icons`.
- **Vercel Production Pipeline (`scripts/vercel-build.sh`):** Automatically clones/caches Flutter `stable` when absent, compiles `build/web`, packages `api/*.ts` serverless endpoints, and publishes to `https://finpal-wallet-v2.vercel.app`.
