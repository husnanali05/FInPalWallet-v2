# Changelog — FInPalWallet-v2

Semua perubahan signifikan pada project ini dicatat mengikuti format [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/) dan [Semantic Versioning](https://semver.org/).

---

## [2.0.0-dev] - Unreleased (Fase 0 & Fase 1)

### Added (Fase 1: Vercel Serverless & 4-Tier Resilient AI Router)
- Vercel Serverless API endpoints di `api/`:
  - `GET /api/health` (`api/health.ts`) — status layanan dan ketersediaan provider AI tanpa membocorkan secret.
  - `POST /api/ai/chat` (`api/ai/chat.ts`) — chat & ekstraksi transaksi dengan prompt server-side.
  - `POST /api/ai/receipt` (`api/ai/receipt.ts`) — OCR struk berbasis image Data URI (batas 4MB).
  - `POST /api/ai/critique` (`api/ai/critique.ts`) — 3 financial insights ramah Gen-Z.
- **Built-in 4-Tier Resilient AI Router** (`api/_lib/aiRouter.ts`, `api/_lib/providers.ts`, `api/_lib/parsers.ts`):
  - Tier 1: Google Gemini Free Tier (`gemini-2.5-flash`)
  - Tier 2: Groq Free Tier (`llama-3.3-70b-versatile` / `llama-4-scout`)
  - Tier 3: OpenRouter `:free` (opsional)
  - Tier 4: Deterministic Smart Regex Parser lokal (anti-downtime saat kuota AI habis).
  - Dukungan BYOK (Bring Your Own Key) opsional di payload router.
- Sliding-window per-IP rate limiter (`api/_lib/rateLimiter.ts`), CORS & HTTP security headers (`api/_lib/httpHelpers.ts`), serta `tsconfig.json`, `vercel.json`, dan `scripts/vercel-build.sh`.
- Suite test backend (`tests/backend/*.test.ts` — 16 test cases) & workflow GitHub Actions CI (`.github/workflows/ci.yml`).

### Changed (Fase 1)
- Refactor `server.ts` agar memakai `process.env.PORT` dinamis dan mendelegasikan route `/api/*` langsung ke handler `api/`.
- Update `lib/main.dart` (`_queryAiBackend`, `_queryAiCritiqueBackend`) dan `lib/utils/constants.dart` agar hanya mengirim input terstruktur ke `/api/ai/*` tanpa system prompt/model dari client.
- Update `.env.example` dan `Dockerfile` untuk stack Rp 0 (Node 22 + Flutter Web).

### Removed (Fase 1)
- Menghapus seluruh integrasi Datadog (`dd-trace` di `package.json`, `datadog_flutter_plugin` di `pubspec.yaml`, script RUM/Logs di `web/index.html`, dan `docs/Datadog_Guide.md`).
- Menghapus folder `k8s/` (manifest GKE Autopilot & NVIDIA L4 GPU Llama 3.2).
- Menghapus fitur **Slay Mode** seluruhnya (`slayMode` state, preferensi, prompt sarkastik, dan tombol toggle di `lib/main.dart`).

### Added (Fase 0: Governance & Baseline)
- Duplikasi bersih repository dari `FinPalWallet` ke workspace baru `FInPalWallet-v2` tanpa `.git` remote lama dan tanpa file `.env` (`T-001`).
- Inisialisasi struktur dokumentasi engineering tim IT di `docs/engineering/`:
  - `DEVELOPMENT_PLAN.md` (arsitektur Vercel + Supabase Free Tier + 4-Tier AI Router + priority matrix 7 fitur).
  - `TASK_BOARD.md` (pelacakan task `T-001` s/d `T-020`).
  - `CHANGELOG.md` (riwayat rilis dan perubahan fitur/perbaikan).
  - `TEST_PLAN_AND_RESULTS.md` (rencana testing dan rekap hasil eksekusi aktual).
  - `ERROR_LOG.md` (register bug/insiden lengkap dengan Root Cause Analysis).
- Pembaruan `.gitignore` untuk mengecualikan `.vercel/` sambil tetap mempertahankan `!.env.example`.
- Verifikasi baseline awal (`T-002`): Backend `npm run build` (`dist/server.cjs`), `flutter analyze` (0 error, 3 info), dan `flutter test` (`1/1 passed`).

### Security
- Memastikan file `.env` dari repo demo tidak ikut terbawa ke repo baru `FInPalWallet-v2`.
- Mengisolasi git history baru (`git init -b main` tanpa remote ke repo `FinPalWallet` asli).
