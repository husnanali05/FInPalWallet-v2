# FinPal Wallet v2 (`FInPalWallet-v2`)

An AI-powered Gen-Z personal finance tracker and financial companion built with **Flutter Web + Vercel Serverless Functions + a 4-Tier Resilient AI Router + Supabase Free Tier** — engineered for zero downtime and **Rp 0 / month** operating cost.

- **Live App:** https://finpal-wallet-v2.vercel.app
- **Source Repository:** https://github.com/husnanali05/FInPalWallet-v2
- **Architecture Deep Dive:** [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

---

## Why FinPal Wallet v2?

FinPal Wallet v1 ran on paid Google Cloud (GKE, 2x NVIDIA L4 GPUs for Llama 3.2 Vision, and Datadog observability). **v2 re-architects the entire system into a lean, serverless, guest-first architecture** that delivers fast AI chat, client-compressed receipt OCR, split-bill calculators, recurring bill automation, financial health scoring, and optional encrypted cloud sync at **Rp 0 / month**.

---

## System Architecture

```mermaid
flowchart TB
    User["User Browser / PWA (Flutter Web SPA)"] -->|"HTTPS / Static SPA + REST JSON"| Edge["Vercel Edge & Routing (vercel.json)"]

    Edge -->|"GET /*"| SPA["Flutter Web Release Bundle (build/web)"]
    Edge -->|"/api/* (Cache-Control: no-store)"| API["Vercel Serverless Functions (api/*.ts)"]

    API -->|"Per-IP Rate Limiter + Strict Boundary Guards"| Router["4-Tier Resilient AI Router (aiRouter.ts)"]
    API -->|"GET /api/config"| SupaCfg["Public Supabase Client Config"]

    Router -->|"Tier 0 (Optional)"| BYOK["User BYOK Key (Gemini / Groq / OpenRouter)"]
    Router -->|"Tier 1 Primary"| Gemini["Google Gemini Free Tier (gemini-2.5-flash)"]
    Router -->|"Tier 2 Fast Backup"| Groq["Groq Free Tier (qwen/qwen3.8-27b)"]
    Router -->|"Tier 3 Free Backup"| OpenRouter["OpenRouter Free Models (openrouter/free)"]
    Router -->|"Tier 4 Offline Guarantee"| Regex["Deterministic Offline Regex Parser"]

    User -->|"Guest-First Local Vault"| Local["SharedPreferences + Salted SHA-256 PIN"]
    User <-->|"Optional Cloud Sync (Auth + RLS)"| Supabase["Supabase Free Tier (PostgreSQL + RLS)"]
```

### 4-Tier Resilient AI Router

Every request to `/api/ai/chat`, `/api/ai/receipt`, or `/api/ai/critique` executes a cascading failover chain with strict timeouts and JSON extraction — guaranteeing the app never breaks even when external LLM quotas return `429` or time out:

| Tier | Provider / Engine | Default Model | Timeout (Text / Vision) | Role |
| :--- | :--- | :--- | :--- | :--- |
| **Tier 0** | User BYOK *(Optional)* | User-configured or tier default | `4.5s / 6.5s` | Prioritizes user's own API key from Settings |
| **Tier 1** | Google Gemini Free | `gemini-2.5-flash` | `4.5s / 6.5s` | Primary text chat, multi-tx extraction, critique, & receipt OCR |
| **Tier 2** | Groq Free | `qwen/qwen3.8-27b` | `3.5s / 5.0s` | Ultra-fast multimodal backup (text + vision) |
| **Tier 3** | OpenRouter `:free` | `openrouter/free` | `3.5s / 5.0s` | Secondary free-tier model fallback |
| **Tier 4** | Local Regex Parser | `deterministic-regex-parser-v1` | Instant (`0ms` network) | Zero-quota offline extraction & friendly fallback |

---

## Key Features

1. **Guest-First Mode, Cloud Sync & `.json` Backup:** Start tracking immediately without mandatory login; optionally sign in to sync across devices via Supabase Auth & PostgreSQL Row Level Security (`VaultSnapshot` conflict-safe merge), or export/import portable `.json` backups (with v1 Base64 compatibility).
2. **Smart AI v2 (Multi-Tx & Compressed Receipt OCR):** Extract multiple transactions from a single Indonesian/English message (e.g. *"beli kopi 25k sama parkir 5rb"*), auto-compress receipt photos client-side (~150 KB / 1024 px max edge) before upload, and inspect transparent provider badges (`🔑 BYOK`, `⚡ Gemini`, `🚀 Groq`, `🌐 OpenRouter`, `🧠 Smart Offline`).
3. **Split Bill Calculator & Wallet Debt Settlement:** Equal or proportional by-item split supporting `Rp`/`%` discounts, service charge, tax/PB1, Hamilton rounding (zero rounding drift), WhatsApp/clipboard summary export, and one-tap **Hutang/Piutang → Mark Settled to Wallet**.
4. **Recurring Transactions & Bill Reminders:** Daily, weekly, monthly, and yearly schedules with safe `anchorDay` clamping (handles 29–31st & leap years), deterministic transaction IDs to prevent duplicate charges, and Home due-soon banners.
5. **Financial Health Score (0–100) & FinPal Wrapped:** 4-pillar financial scoring (*Savings Ratio*, *Budget Discipline*, *Debt Safety*, *Consistency & Buffer*), monthly persona cards, summary copy, and downloadable **PNG** FinPal Wrapped cards.
6. **Retention Gamification:** Daily tracking streak counter, *Zero-Spend Day Check-In*, 1/3/7-day *No-Spend Challenges* (with essential-needs exemptions), and 5 unlockable badges.
7. **Privacy & Security Controls:** Local **App PIN Lock** (4–6 digits with random salt, 1,000-round SHA-256 hashing, and 30s lockout after 5 failed attempts) plus app-wide **Full Privacy Masking** (`Rp ••••••` / `••••`).

---

## Tech Stack & Cost Architecture (Rp 0 / Month)

| Layer | Technology | Hosting / Cost |
| :--- | :--- | :--- |
| **Frontend & PWA** | Flutter Web (Dart, Material 3, WCAG AA `NectarTheme`, `tabularFigures`, ID/EN, Dark/Light) | Vercel Static Edge (`Rp 0`) |
| **Backend API** | TypeScript + Node.js `22.x` Serverless Functions (`api/*.ts`) + Express parity runner (`server.ts`) | Vercel Serverless Hobby (`Rp 0`) |
| **AI Inference** | 4-Tier Router (`Gemini` + `Groq` + `OpenRouter` + Offline Regex) + Per-IP Rate Limiter | Free Tiers (`Rp 0`) |
| **Database & Auth** | `SharedPreferences` (Local) + Supabase Auth & PostgreSQL RLS (`supabase/schema.sql`) | Supabase Free Tier (`Rp 0`) |
| **Code Quality & CI** | Oxlint (`anti-slop` vendored rules), TypeScript `strict`, `flutter analyze`, GitHub Actions (`88` tests) | GitHub Free (`Rp 0`) |

---

## API Reference

| Method & Path | Purpose | Key Guards |
| :--- | :--- | :--- |
| `GET /api/health` | Service status & configured AI provider flags (zero secret leakage) | `Cache-Control: no-store` |
| `GET /api/config` | Public Supabase client config (`cloudSyncEnabled`, URL, publishable key) | Never exposes service/AI keys |
| `POST /api/ai/chat` | Natural-language single/multi-transaction extraction + conversational reply | CORS check, 2000-char cap, 20 req/min/IP |
| `POST /api/ai/receipt` | Receipt photo OCR via Vision tiers + graceful manual-edit fallback | `image/jpeg\|png\|webp` base64 URI, 4 MB cap, rate limit |
| `POST /api/ai/critique` | 3 personalized financial tips from summary metrics | Strict numeric boundary validation, rate limit |

---

## Repository Structure

```text
├── .github/workflows/ci.yml   # GitHub Actions: Oxlint, tsc, backend tests, Flutter analyze/test/build
├── .oxlintrc.json             # Oxlint config enabling vendored anti-slop rules
├── api/
│   ├── _lib/                  # 4-tier aiRouter, providers, parsers, prompts, rateLimiter, typeGuards, types
│   ├── ai/                    # /api/ai/chat, /api/ai/receipt, /api/ai/critique serverless handlers
│   ├── config.ts              # /api/config endpoint
│   └── health.ts              # /api/health endpoint
├── docs/
│   ├── ARCHITECTURE.md        # Detailed v2 system, data, security & AI router architecture
│   ├── SUPABASE_SETUP.md      # Supabase Free Tier & RLS setup guide
│   ├── VERCEL_DEPLOYMENT.md   # Vercel production deployment guide
│   └── engineering/           # TASK_BOARD, CHANGELOG, DEVELOPMENT_PLAN, TEST_PLAN_AND_RESULTS, ERROR_LOG
├── lib/
│   ├── models/                # Transaction, Account, Savings, RecurringRule, GamificationState, ChatMessage
│   ├── screens/               # Modular feature screens (SplitBill, HutangPiutang, RecurringBills, Wrapped, PinLock, CloudSync, etc.)
│   ├── services/              # AiService & SupabaseSyncService
│   ├── utils/                 # Theme (NectarTheme), PinSecurity, VaultSnapshot, Calculators, ImageCompressor
│   ├── widgets/               # Reusable accessible widgets & CustomPainters
│   └── main.dart              # App entry point & 4-tab chassis
├── scripts/vercel-build.sh    # Vercel Flutter Web build bootstrapper
├── supabase/schema.sql        # PostgreSQL schema & Row Level Security (RLS) policies
├── test/                      # Flutter unit & widget tests (68 tests)
├── tests/backend/             # Backend TypeScript unit & API integration tests (20 tests)
├── tools/oxlint/anti-slop/    # Vendored dmmulroy/anti-slop Oxlint plugin & UPSTREAM.md
├── web/                       # PWA manifest, icons & optimized index.html boot shell
├── Dockerfile                 # Optional multi-stage container build (Flutter Web + Node.js)
├── server.ts                  # Local/portable Express runner wrapping /api/* + build/web
└── vercel.json                # Routing, Serverless config & HTTP security headers
```

---

## Local Development & Verification

```bash
# 1. Backend lint (anti-slop), typecheck, unit/API tests (20), & bundle build
npm ci
npm run lint
npm run typecheck
npm test
npm run build

# 2. Flutter static analysis, unit/widget tests (68), & Web release build
flutter pub get
flutter analyze
flutter test
flutter build web --release --no-tree-shake-icons

# 3. Run full-stack locally (SPA + Serverless API parity) at http://localhost:3000
cp .env.example .env   # optional: add GEMINI_API_KEY, GROQ_API_KEY, OPENROUTER_API_KEY, SUPABASE_*
PORT=3000 node dist/server.cjs
```

---

## Further Documentation

- [System Architecture Deep Dive](docs/ARCHITECTURE.md)
- [Supabase Free Tier Setup Guide](docs/SUPABASE_SETUP.md)
- [Vercel Production Deployment Guide](docs/VERCEL_DEPLOYMENT.md)
- [Engineering Task Board](docs/engineering/TASK_BOARD.md)
- [Changelog](docs/engineering/CHANGELOG.md)
- [QA & Test Results](docs/engineering/TEST_PLAN_AND_RESULTS.md)
