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

### Fase 1 s/d Fase 4 — Rencana Test Case Mendatang

| TC ID | Fase | Deskripsi Test | Status |
| :--- | :--- | :--- | :---: |
| `TC-101` | Fase 1 | Verifikasi penghapusan total Datadog & Slay Mode (`grep` + UI check) | `TODO` |
| `TC-102` | Fase 1 | Health check `/api/health` & CORS policy check | `TODO` |
| `TC-103` | Fase 1 | 4-Tier AI Router fallback (Gemini → Groq → OpenRouter `:free` → Regex Parser) | `TODO` |
| `TC-104` | Fase 1 | Rate limiter per-IP & validasi input server-side (anti open-proxy) | `TODO` |
| `TC-201` | Fase 2 | Regression tests `ERR-004` s/d `ERR-012` (Daily limit, Rupiah parser, Savings sync, dll.) | `TODO` |
| `TC-202` | Fase 2 | `flutter analyze` (0 errors) & strict `flutter test` (tanpa ignore overflow) | `TODO` |
| `TC-301` | Fase 3 (P1) | Guest Mode → Supabase Login sync tanpa duplikasi + Backup/Restore `.json` | `TODO` |
| `TC-302` | Fase 3 (P2) | Smart AI v2: Multi-tx extraction & kompresi struk `< 150KB` | `TODO` |
| `TC-303` | Fase 3 (P3) | Split Bill rounding + "Tandai Lunas" sinkron ke saldo Wallet | `TODO` |
| `TC-304` | Fase 3 (P4) | Recurring transactions edge-case tgl 29–31 & anti-duplicate | `TODO` |
| `TC-305` | Fase 3 (P5) | Financial Health Score (0–100) & Monthly Wrapped card | `TODO` |
| `TC-306` | Fase 3 (P6) | Daily Tracking Streak & No-Spend Challenge | `TODO` |
| `TC-307` | Fase 3 (P7) | App PIN Lock & Full Privacy Masking | `TODO` |
| `TC-401` | Fase 4 | Full E2E Browser (Desktop + Mobile) & Vercel Live Deployment Verification | `TODO` |
