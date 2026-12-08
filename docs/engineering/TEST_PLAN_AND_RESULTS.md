# Test Plan & Verification Results — FInPalWallet-v2

Dokumen ini menjadi sumber kebenaran (*Single Source of Truth*) untuk rencana pengujian dan bukti hasil eksekusi aktual pada setiap fase development.

---

## 1. Strategi Pengujian (Test Pyramid)

1. **Static Analysis & Type Checking:**
   - Backend TypeScript: `npx tsc --noEmit` & `npm run build`
   - Frontend Flutter/Dart: `flutter analyze` (Target: 0 errors, 0 critical warnings)
2. **Unit Tests:**
   - Backend (`vitest` / `node --test`): AI router fallback (`429`/`500`/timeout), Rupiah & multi-tx parser, rate limiter, payload schema validator.
   - Frontend (`flutter_test`): `parseRupiahAmount`, `DailyLimit` guard, `currentSavings` sync, `Streak` calculator, `FinancialHealthScore`, `SplitBill` rounding, `Recurring` date rollover.
3. **Widget Tests:**
   - Smoke test & navigasi 4 tab utama (tanpa menyembunyikan layout overflow).
   - Pending AI transaction card (confirm, edit tanpa merusak chat input, dismiss).
   - App PIN lock screen & privacy masking.
4. **API Integration & Sync Tests:**
   - `/api/health`, `/api/ai/chat`, `/api/ai/receipt`, `/api/ai/critique`.
   - Supabase Auth + PostgreSQL RLS isolation test & Guest → Auth sync migration.
5. **E2E Browser & PWA Tests (Desktop & Mobile Viewport):**
   - Full flow di Chrome/Safari sebelum & sesudah deploy ke Vercel.

---

## 2. Test Matrix & Hasil Eksekusi

### Fase 0 — Duplikasi Repo, Toolchain & Baseline

| TC ID | Deskripsi Test | Langkah / Command | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- | :---: |
| `TC-001` | Isolasi repo duplikat `FInPalWallet-v2` | `git remote -v`, cek `.env` tidak ada, `git -C FinPalWallet status` bersih | Remote kosong, `.env` absen, repo asli tidak tersentuh | Remote kosong, `.env` absen, `FinPalWallet` status bersih | `PASS` |
| `TC-002` | Instalasi Node.js v22 LTS lokal | `node -v && npm -v` | Node v22.x & npm terpasang | `v22.23.5`, npm `10.9.9` | `PASS` |
| `TC-003` | Baseline build Backend (`server.ts`) | `npm ci && npm run build` | `dist/server.cjs` terbangun tanpa error | `dist/server.cjs` (4.7kb) sukses terbangun (128 packages; tercatat 6 npm audit vulnerabilities) | `PASS` |
| `TC-004` | Instalasi Flutter SDK stabil (`arm64`) | `flutter --version && dart --version` | Flutter stable & Dart terpasang | Flutter `3.50.1` (`stable`), Dart `3.14.0` (`macos_arm64`) terpasang | `PASS` |
| `TC-005` | Baseline `flutter analyze` | `flutter pub get && flutter analyze` | Catat jumlah error/warning/info baseline | 0 error, 0 warning, **3 info** (`avoid_print` di `lib/main.dart:1533,1535`, `dangling_library_doc_comments` di `lib/models/models.dart:1`) — dicatat di `ERR-013` | `PASS (With Info)` |
| `TC-006` | Baseline `flutter test` | `flutter test` | Catat hasil baseline smoke test | `1/1 passed` (`FinPal Wallet smoke test and screen loading`, catatan: test masih mengabaikan overflow per `ERR-012`) | `PASS (Baseline)` |

---

### Fase 1 — Migrasi Serverless Vercel & 4-Tier AI Router

| TC ID | Deskripsi Test | Langkah / Command | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- | :---: |
| `TC-101` | Penghapusan total Datadog & Slay Mode (`T-004`) | `grep -rn "datadog\|DD_RUM\|DD_LOGS\|slayMode\|slay_mode\|Slay ON\|Llama-3.2\|/api/llama" lib/ web/ api/ server.ts package.json pubspec.yaml` | 0 matches | `ZERO LEGACY MATCHES` (0 matches); `flutter analyze --no-pub` 0 error | `PASS` |
| `TC-102` | Typecheck, Build Server & Live Smoke Test (`T-005`) | `npm run typecheck && npm run build`, lalu `PORT=3099 node dist/server.cjs` + `curl` ke `/api/health`, `/api/ai/chat`, `/api/ai/critique` | `tsc` 0 error, `dist/server.cjs` terbangun, 3 endpoint HTTP `200` | `tsc` 0 error, `dist/server.cjs` (41.4kb), `/api/health` 200 OK, `/api/ai/chat` 200 OK (`amount: 25000, category: Food`), `/api/ai/critique` 200 OK (3 tips) | `PASS` |
| `TC-103` | 4-Tier AI Router Fallback (`T-006`) | `npm test` (`tests/backend/aiRouter.test.ts` & `parsers.test.ts`) | Tier 1→2 (`429`), Tier 1+2→3 (`500`/`429`), All fail→Tier 4 Regex, BYOK priority, & Rupiah parser lulus | `16/16` backend tests `PASS` (0 fail, ~179ms) | `PASS` |
| `TC-104` | Rate Limiter, Validasi Input & CORS (`T-006`) | `npm test` (`tests/backend/rateLimiter.test.ts` & `apiHandlers.test.ts`) | `OPTIONS` 204, invalid message/image `400`, burst `429`, health tanpa leak secret | Semua test validasi, CORS, no-secret-leak, & `429` burst `PASS` | `PASS` |
| `TC-105` | Flutter Widget & Analyzer Post-Fase 1 (`T-004`) | `flutter pub get && flutter analyze --no-pub && flutter test --no-pub` | 0 error, widget test lulus | 0 error, 0 warning (3 info `ERR-013` pending Fase 2), `flutter test` `1/1 passed` | `PASS` |

---

### Fase 2 — Bug Fixing Kritis, Modularisasi & Regression Tests

| TC ID | Deskripsi Test | Langkah / Command | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- | :---: |
| `TC-201` | Regression Unit Tests (`ERR-004` s/d `ERR-011`) | `flutter test --no-pub` (`amount_parser_test`, `finance_calculators_test`, `storage_guard_test`, `api_config_test`, `ai_service_test`) | Semua regression test bug P1/P2 lulus 100% | `16/16` unit tests `PASS` (Rupiah parser, daily limit guard, `currentSavings` sync, storage guard, `CritiqueMetrics`, `ApiConfig`, `AiService` mock client) | `PASS` |
| `TC-202` | Strict `flutter analyze` & Strict Widget Tests (`ERR-012`, `ERR-013`, `ERR-015`) | `flutter analyze --no-pub && flutter test --no-pub` (tanpa ignore overflow) | 0 error, 0 warning, 0 info, & widget test lulus ketat | `No issues found!` (1.8s); `widget_test.dart` (`2/2` — total `18/18` Flutter tests `PASS`, 0 overflow) | `PASS` |
| `TC-203` | Production Flutter Web Build & Backend Regression (`T-010`) | `flutter build web --release --no-tree-shake-icons` + `npm run typecheck && npm test && npm run build` | Web bundle & backend lulus tanpa regresi | `✓ Built build/web` (16.3s, Wasm dry run succeeded); `tsc` 0 error, `16/16` backend tests `PASS`, `dist/server.cjs` (41.4kb) | `PASS` |

---

### Fase 3 & Fase 4 — Rencana & Hasil Test Case

| TC ID | Fase | Deskripsi Test | Hasil Aktual | Status |
| :--- | :--- | :--- | :--- | :---: |
| `TC-301` | Fase 3 (P1) | Guest Mode → Supabase Login sync tanpa duplikasi, `/api/config` no-secret-leak, & Backup/Restore `.json` / Base64 v1 | Backend `17/17` PASS (`GET /api/config` test); Flutter `28/28` PASS (`vault_snapshot_test`, `supabase_sync_service_test`, `cloud_sync_widget_test`, `widget_test`); `flutter analyze` 0 issues; `flutter build web` sukses (16.1s, Wasm dry run OK) | `PASS` |
| `TC-302` | Fase 3 (P2) | Smart AI v2: Ekstraksi multi-tx 1 chat (Gemini & Tier 4 Offline), auto-compress struk, & badge provider 4-Tier | Backend `19/19` PASS (`parsers.test.ts` multi-tx, `aiRouter.test.ts` Gemini multi-tx); Flutter `32/32` PASS (`smart_ai_v2_test.dart`); `flutter analyze` 0 issues; `flutter build web` sukses (15.8s, Wasm dry run OK) | `PASS` |
| `TC-303` | Fase 3 (P3) | Split Bill rounding + "Tandai Lunas" sinkron ke saldo Wallet | Backend `19/19` PASS; Flutter `41/41` PASS (`split_bill_and_settlement_test.dart`: Hamilton rounding bebas selisih, konsistensi saldo Wallet saat talangi + pelunasan + batal lunas, & widget test mobile 375x812/390x844); `flutter analyze` 0 issues; `flutter build web` sukses (16.5s, Wasm dry run OK) | `PASS` |
| `TC-304` | Fase 3 (P4) | Recurring transactions edge-case tgl 29–31 & anti-duplicate | Backend `19/19` PASS; Flutter `50/50` PASS (`recurring_bills_test.dart`: rollover tgl 31 → Feb 28/29 → Mar 31 → Apr 30 → May 31, leap year tahunan Feb 29, anti-duplikasi catch-up & manual pay, `VaultSnapshot` merge, & widget test mobile `375x812`); `flutter analyze` 0 issues; `flutter build web` sukses (16.3s, Wasm dry run OK) | `PASS` |
| `TC-305` | Fase 3 (P5) | Financial Health Score (0–100) & Monthly Wrapped card | Backend `19/19` PASS; Flutter `56/56` PASS (`financial_health_wrapped_test.dart`: empty 0-tx user aman, skor 4 pilar Grade A & D, expense-only bebas division-by-zero, isolasi bulan Wrapped, & widget test mobile `375x812`); `flutter analyze` 0 issues; `flutter build web` sukses (16.2s, Wasm dry run OK) | `PASS` |
| `TC-306` | Fase 3 (P6) | Daily Tracking Streak & No-Spend Challenge | Backend `19/19` PASS; Flutter `62/62` PASS (`gamification_test.dart`: streak lintas hari + at-risk, Zero-Spend Check-In, No-Spend 1/3 hari + pengecualian Transport + gagal saat melebihi cap, `VaultSnapshot` union merge, & widget test mobile `375x812`); `flutter analyze` 0 issues; `flutter build web` sukses (16.2s, Wasm dry run OK) | `PASS` |
| `TC-307` | Fase 3 (P7) | App PIN Lock & Full Privacy Masking | Backend `19/19` PASS; Flutter `68/68` PASS (`privacy_security_test.dart`: SHA-256 FIPS 180-4 vectors, salted hash, 5x gagal → lockout 30s, Full Privacy Masking IDR/USD, `PinLockOverlay` keypad & `PrivacySecurityScreen` `375x812`); `flutter analyze` 0 issues; `flutter build web` sukses (17.0s, Wasm dry run OK) | `PASS` |
| `TC-401` | Fase 4 | Full Regression QA, Live Local Full-Stack Production Smoke Test, & Security/Secret Audit | `npm run typecheck` (0 err), `npm test` (`19/19` PASS, 139ms), `npm run build` (`45.4kb`), `npm audit --omit=dev` (`0 vulnerabilities`), `flutter analyze --no-pub` (0 issues), `flutter test --no-pub` (`68/68` PASS), `flutter build web` (`✓ Built build/web`, `43M`, Wasm dry run OK); live local smoke test `PORT=3098 node dist/server.cjs` → `/`, `/manifest.json`, `/api/health`, `/api/config`, `/api/ai/chat` (multi-tx), `/api/ai/critique` `200 OK` (dan `400` pada payload invalid); `git grep` secret & legacy Datadog/Slay = 0 matches | `PASS` |
| `TC-402` | Fase 4 | Live Production Vercel URL Smoke Test (`/api/health`, PWA, CORS headers, E2E) | Live `https://finpal-wallet-v2.vercel.app` (`dpl_8ZiDK2F48SGemMuTtmHHbm2caeuE` READY): `GET /` `200`, `GET /manifest.json` `200`, `GET /api/health` `200 OK`, `GET /api/config` `200` (`cloudSyncEnabled: true`, `supabaseUrl` & `sb_publishable_...` aktif tanpa kebocoran secret), `POST /api/ai/chat` `200` (2 transaksi diekstrak), `POST /api/ai/critique` `200` (3 tips), security headers (`X-Content-Type-Options`, `X-Frame-Options`, `Permissions-Policy`, `Cache-Control: no-store`) aktif; backend test suite `20/20` PASS | `PASS` |
