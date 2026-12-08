# Task Board — FInPalWallet-v2

**Konvensi Status:** `TODO` | `IN PROGRESS` | `TESTING` | `BLOCKED` | `DONE`  
**Aturan:** Setiap task baru wajib mencatat hasil test di `TEST_PLAN_AND_RESULTS.md`, perubahan di `CHANGELOG.md`, dan setiap error di `ERROR_LOG.md`.

| Task ID | Fase | Judul Task | Prioritas | Status | Target Verifikasi / DoD |
| :--- | :--- | :--- | :---: | :---: | :--- |
| `T-001` | Fase 0 | Duplikasi aman `FinPalWallet` → `FInPalWallet-v2` (tanpa `.git`/`.env`) & update `.gitignore` | P0 | `DONE` | `git remote -v` kosong, `.env` tidak ada, repo asli untouched |
| `T-002` | Fase 0 | Instalasi toolchain lokal (`Node.js v22`, `Flutter SDK`) & baseline check | P0 | `DONE` | Node `v22.23.5`, Flutter `3.50.1`, `npm run build`, `flutter analyze`, `flutter test` tercatat di `TEST_PLAN_AND_RESULTS.md` |
| `T-003` | Fase 0 | Inisialisasi 5 dokumen engineering governance (`docs/engineering/`) & initial commit | P0 | `DONE` | 5 dokumen lengkap ter-commit di branch `main` lokal |
| `T-004` | Fase 1 | Hapus Datadog (`dd-trace`, RUM, `datadog_flutter_plugin`), arsipkan/hapus `k8s/`, & hapus fitur **Slay Mode** | P0 | `DONE` | Zero referensi Datadog & Slay Mode di runtime code |
| `T-005` | Fase 1 | Refactor backend ke Vercel Serverless (`api/health`, `api/ai/chat`, `api/ai/receipt`, `api/ai/critique`) + `vercel.json` | P0 | `DONE` | Endpoint jalan lokal & compatible Vercel Serverless, dynamic `PORT`, CORS aman |
| `T-006` | Fase 1 | Bangun 4-Tier AI Router (Gemini → Groq → OpenRouter `:free` → Regex Parser) + Rate Limiter & Prompt Server-Side | P0 | `DONE` | Unit + integration test fallback `429`/`500` & rate-limiter `PASS` (16/16) |
| `T-007` | Fase 1 | Setup GitHub Actions CI (`ci.yml`) untuk auto-test Backend + Flutter Web build | P1 | `DONE` | Workflow valid untuk `npm run typecheck`, `npm test`, `npm run build`, `flutter analyze`, `flutter test`, `flutter build web` |
| `T-008` | Fase 2 | Perbaiki bug P1 audit (`ERR-004` s/d `ERR-010`): Daily limit guard, Rupiah parser, `currentSavings` sync, receipt size, hapus dummy hutang, critique metrics, edit chat text | P1 | `DONE` | Regression unit/widget test tiap bug lulus 100% (`18/18` Flutter tests PASS) |
| `T-009` | Fase 2 | Perbaiki bug P2/P3 (`ERR-011`, `ERR-012`, `ERR-013`, `ERR-015`): konsistensi API URL, lengkapi PWA `manifest.json`, perketat `widget_test.dart`, perbaiki UI RenderFlex overflow | P2 | `DONE` | `flutter analyze` 0 issues, strict `flutter test` 18/18 PASS, CI `flutter analyze` ketat aktif |
| `T-010` | Fase 2 | Modularisasi bertahap `lib/main.dart` (hilangkan double-newline & dead duplicates, pisah ke `models/`, `services/`, `utils/`, `screens/`, `widgets/`) | P2 | `DONE` | `lib/main.dart` turun dari 37.571 → 9.908 baris, `flutter analyze` 0 issues, build web sukses |
| `T-011` | Fase 3 | **[P1]** Guest Mode + Cloud Sync (Supabase Free Tier: Auth, PostgreSQL, RLS) & Backup/Restore File `.json` | P1 | `DONE` | Test migrasi Guest→Auth, conflict handling, export/import `.json` lulus (`17/17` backend, `28/28` Flutter) |
| `T-012` | Fase 3 | **[P2]** Smart AI v2 (Multi-transaksi dalam 1 chat + Auto-compress struk sisi client ~150KB + UI sumber provider AI) | P2 | `DONE` | Backend `19/19` & Flutter `32/32` PASS; `flutter analyze` 0 issues; Web build sukses |
| `T-013` | Fase 3 | **[P3]** Split Bill Nongkrong terintegrasi Hutang/Piutang + Tombol "Tandai Lunas" ke Wallet | P3 | `DONE` | Backend `19/19` & Flutter `41/41` PASS (`split_bill_and_settlement_test.dart`); `flutter analyze` 0 issues; Web build sukses |
| `T-014` | Fase 3 | **[P4]** Transaksi Berulang & Pengingat Tagihan (Recurring & Bills) | P4 | `DONE` | Backend `19/19` & Flutter `50/50` PASS (`recurring_bills_test.dart`); `flutter analyze` 0 issues; Web build sukses |
| `T-015` | Fase 3 | **[P5]** Financial Health Score (0–100) & Monthly FinPal Wrapped (Shareable Card) | P5 | `DONE` | Backend `19/19` & Flutter `56/56` PASS (`financial_health_wrapped_test.dart`); `flutter analyze` 0 issues; Web build sukses |
| `T-016` | Fase 3 | **[P6]** Gamifikasi Retensi (Daily Tracking Streak & No-Spend Challenge) | P6 | `DONE` | Backend `19/19` & Flutter `62/62` PASS (`gamification_test.dart`); `flutter analyze` 0 issues; Web build sukses |
| `T-017` | Fase 3 | **[P7]** Privacy & Security Upgrade (App PIN Lock 4–6 digit + Full Privacy Masking) | P7 | `DONE` | Backend `19/19` & Flutter `68/68` PASS (`privacy_security_test.dart`); `flutter analyze` 0 issues; Web build sukses |
| `T-018` | Fase 4 | Full Regression QA (Backend + Flutter Unit/Widget + Live Local Full-Stack + PWA) | P0 | `DONE` | Backend `19/19`, Flutter `68/68`, `flutter analyze` 0 issues, Web build `43M`, & live local smoke test `200 OK` |
| `T-019` | Fase 4 | Security, Performance & Secret Audit sebelum Go-Live | P0 | `DONE` | 0 secret leaked, `.env` untracked, `npm audit --omit=dev` `0 vulnerabilities`, `vercel.json` security headers, RLS verified (`supabase/schema.sql`) |
| `T-020` | Fase 4 | Push ke repo baru `FInPalWallet-v2`, Deploy Production ke Vercel & Live Smoke Test | P0 | `DONE` | Live di `https://finpal-wallet-v2.vercel.app` (`dpl_8ZiDK2F48SGemMuTtmHHbm2caeuE` READY); `/`, `/manifest.json`, `/api/health`, `/api/config` (`cloudSyncEnabled: true`), `/api/ai/chat`, `/api/ai/critique` semua `200 OK` |
