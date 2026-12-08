# Changelog — FInPalWallet-v2

Semua perubahan signifikan pada project ini dicatat mengikuti format [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/) dan [Semantic Versioning](https://semver.org/).

---

## [2.0.0] - 2026-12-08 (Go-Live Production di Vercel — Rp 0/bulan)

### Released & Verified (`T-020`)
- **Production Deployment Live:** `https://finpal-wallet-v2.vercel.app` terhubung ke GitHub `husnanali05/FInPalWallet-v2` (project `finpal-wallet-v2` di Vercel) + Supabase Free Tier (`upirxnvvmknohkmblama.supabase.co`).
- **Vercel Node.js 22 ESM Fix (`ERR-018`):** Menambahkan ekstensi `.js` eksplisit pada seluruh import relatif di `api/**/*.ts` + regression test otomatis sehingga seluruh endpoint serverless berjalan mulus pada runtime Node.js 22 ESM Vercel.
- **Live Post-Deploy Smoke Test (`TC-402`):** `GET /`, `GET /manifest.json`, `GET /api/health`, `GET /api/config` (`cloudSyncEnabled: true`), `POST /api/ai/chat` (ekstraksi multi-transaksi), dan `POST /api/ai/critique` terverifikasi `HTTP 200` dengan security headers aktif.

## [2.0.0-rc1] - 2026-12-08 (Fase 0–3 Complete & Fase 4 QA/Security Hardened)

### Changed & Hardened (Fase 4: Full Regression QA, Security Audit & Go-Live Readiness)
- **Dependency Patching (`ERR-013` Resolved):** Memperbarui dependensi melalui `npm audit fix` sehingga `npm audit --omit=dev` mencatat **0 vulnerabilities**.
- **Vercel Security Headers & Build Hardening (`vercel.json`, `scripts/vercel-build.sh`):** Menambahkan header keamanan HTTP (`X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy: camera=(self), microphone=(self), geolocation=()`), `Cache-Control: no-store` pada `/api/*`, serta hardening `safe.directory` + `--no-analytics` pada build Flutter Vercel.
- **Dokumentasi Go-Live (`README.md`, `docs/VERCEL_DEPLOYMENT.md`):** Menghapus seluruh sisa dokumentasi legacy Datadog/GCP/vLLM dari `README.md`, merangkum arsitektur Rp 0/bulan + fitur P1–P7, dan menyusun panduan deployment Vercel Hobby step-by-step.
- **Live Local Full-Stack QA (`dist/server.cjs` + `build/web`):** Memverifikasi serving SPA `/`, `/manifest.json`, `/api/health`, `/api/config`, `/api/ai/chat` (multi-tx), dan `/api/ai/critique` dengan hasil 100% sesuai.

## [2.0.0-dev] - Unreleased (Fase 0, Fase 1, Fase 2 & Fase 3 P1–P7 Complete)

### Added (Fase 3 P7: Privacy & Security Upgrade — App PIN Lock & Full Privacy Masking)
- Utilitas kriptografi lokal `PinSecurity` & `PinLockConfig` (`lib/utils/pin_security.dart`): implementasi SHA-256 pure-Dart portabel (VM/JS/Wasm safe, lolos vektor FIPS 180-4), random salt 16-byte + *1.000-round key stretching*, constant-time comparison, serta *lockout* 30 detik setelah 5 kali percobaan gagal (disimpan lokal perangkat dan tidak pernah dikirim ke cloud).
- **Full Privacy Masking** lintas seluruh halaman (`lib/utils/formatters.dart`): flag global `globalPrivacyMask` pada `formatRupiah` & `formatFullRupiah` (`Rp ••••••` / `\$ ••••••` / `••••`) dengan opsi opt-out eksplisit `respectPrivacy: false` jika diperlukan.
- Layar `PinLockOverlay` dan `PrivacySecurityScreen` (`lib/screens/pin_lock_screen.dart`): keypad numerik responsif (`375x812` bebas overflow), dialog setup PIN 4/6 digit dengan konfirmasi ulang, verifikasi PIN saat ubah/nonaktifkan, kunci paksa 1-tap, lupa PIN confirmation, serta pratinjau langsung mode privasi.
- Integrasi root ke `lib/main.dart`: penahanan layar lewat `PinLockOverlay` di atas `Stack` aplikasi saat terkunci, persistensi `finpal_pin_lock_config` & `finpal_privacy_mode`, sinkronisasi tombol mata di **Beranda** ke **Mode Privasi Penuh**, menu **Privasi & Keamanan** di **Settings → Preferensi Aplikasi**, dan pembersihan saat **Atur Ulang Data**.
- Test suite baru: `test/privacy_security_test.dart` (6 unit + widget test mencakup vektor SHA-256, salted hash tanpa plaintext, brute-force lockout 5x, privacy masking IDR/USD, keypad `PinLockOverlay`, & flow setup PIN `375x812`).

### Added (Fase 3 P6: Gamifikasi Retensi — Daily Streak & No-Spend Challenge)
- Model `GamificationState` dan `NoSpendChallenge` (`lib/models/gamification_state.dart`, diekspor lewat `lib/models/models.dart`) untuk menyimpan tanggal *Zero-Spend Check-In*, rekor streak terpanjang, jumlah tantangan selesai, dan konfigurasi tantangan aktif.
- Mesin gamifikasi deterministik `GamificationEngine` (`lib/utils/gamification_engine.dart`) menghitung streak harian lintas hari (aktif hari ini vs terancam putus hari ini vs reset), mengevaluasi **No-Spend Challenge** dengan pengecualian kategori esensial (`Transport`/`Health`), check-in hari tanpa jajan, dan transisi status *completed*/*failed* anti-dobel.
- Integrasi `gamification` ke `VaultSnapshot` dan `VaultMergeEngine` (`lib/utils/vault_snapshot.dart`) untuk union tanggal check-in dan `max` rekor streak/tantangan pada Guest ↔ Cloud Sync & `.json` backup/restore.
- Layar baru `GamificationScreen` (`lib/screens/gamification_screen.dart`) berisi kartu Streak 7 hari, tombol **Check-In Hari Tanpa Jajan**, starter tantangan **1 / 3 / 7 Hari No-Spend**, progres per hari (`H1..Hn`), reset tantangan, dan 5 lencana pencapaian (*First Step*, *3-Day Spark*, *7-Day Habit*, *30-Day Legend*, *No-Spend Champ*).
- Integrasi ke `lib/main.dart` (sinkronisasi streak/tantangan otomatis saat catat/edit/hapus transaksi maupun konfirmasi AI, kartu ringkas streak di **Beranda**, menu **Streak & Tantangan Hemat** di **Settings → Fitur Tambahan**, dan pembersihan saat Reset Data).
- Test suite baru: `test/gamification_test.dart` (6 unit + widget test untuk streak lintas hari, zero-spend check-in, challenge completion/failure/exemptions, VaultSnapshot merge, & mobile `375x812`).

### Added (Fase 3 P5: Financial Health Score 0–100 & Monthly FinPal Wrapped)
- Kalkulator skor & ringkasan bulanan `FinancialHealthCalculator` (`lib/utils/financial_health_calculator.dart`) menghitung **Financial Health Score (0–100)** berbasis 4 pilar (*Rasio Tabungan 35 poin*, *Disiplin Anggaran 25 poin*, *Keamanan Hutang 20 poin*, *Konsistensi & Cadangan 20 poin*) lengkap dengan proteksi *empty-user guard* (0 transaksi = `Grade -` / *Belum Ada Data*, nol `NaN`/division-by-zero) dan generator persona **Monthly FinPal Wrapped**.
- Layar baru `FinPalWrappedScreen` (`lib/screens/finpal_wrapped_screen.dart`) berisi pemilih bulan, gauge skor 0–100 beserta rincian 4 pilar, kartu gradien shareable **FinPal Wrapped** (`RepaintBoundary`), tombol **Unduh Kartu PNG** (`downloadBinaryFile` di `lib/utils/web_file_helper*.dart`), dan tombol **Salin Ringkasan**.
- Integrasi `FinancialHealthCalculator` ke kartu *Kesehatan Finansial* pada tab **Laporan** (menggantikan status keliru merah pada user kosong, menampilkan `XX/100` + pintasan **Wrapped ✨**) serta menu **Skor Finansial & Wrapped** di **Settings → Fitur Tambahan** (`lib/main.dart`).
- Test suite baru: `test/financial_health_wrapped_test.dart` (6 unit + widget test untuk empty user, skor A/D, user expense-only, isolasi bulan Wrapped, dan layout mobile `375x812`).

### Added (Fase 3 P4: Transaksi Berulang & Pengingat Tagihan)
- Model `RecurringRule` (`lib/models/recurring_rule.dart`, diekspor lewat `lib/models/models.dart`) mendukung jadwal harian, mingguan, bulanan, dan tahunan dengan `anchorDay` (`1..31`) agar tanggal 29/30/31 tidak bergeser permanen setelah Februari atau bulan 30 hari.
- Mesin penjadwal & pengingat deterministik `RecurringScheduler` (`lib/utils/recurring_scheduler.dart`) dengan generator ID transaksi deterministik (`tx-rec-<ruleId>-<dueDate>`), anti-duplikasi eksekusi saat startup/sync berulang, catch-up siklus terlewat, pencatatan 1-tap `payOrRecordNow`, pengingat jatuh tempo/terlambat (`H-X` / overdue), serta estimasi pengeluaran bulanan.
- Integrasi penuh `recurringRules` pada `VaultSnapshot` dan `VaultMergeEngine` (`lib/utils/vault_snapshot.dart`) agar jadwal termaju (`nextDueDate` lebih jauh) tetap menang saat merge Guest ↔ Cloud Sync atau `.json` backup/restore.
- Layar baru `RecurringBillsScreen` (`lib/screens/recurring_bills_screen.dart`) dengan ringkasan estimasi bulanan & tagihan jatuh tempo, preset 1-tap (Kos, WiFi, Gaji), dialog jadwal dengan `date picker`, mode *Auto-Catat* atau *Pengingat Saja*, tombol **Bayar / Catat**, serta jeda/edit/hapus aturan.
- Integrasi otomatis ke `lib/main.dart` (proses jatuh tempo otomatis saat buka app & setelah restore/cloud sync, banner pengingat tagihan di **Beranda**, menu **Transaksi Berulang & Tagihan** di **Settings**, dan pembersihan saat Reset Data).
- Test suite baru: `test/recurring_bills_test.dart` (9 unit + widget test mencakup edge-case tanggal 29–31, tahun kabisat, anti-duplikasi, merge cloud, dan alur widget mobile `375x812`).

### Added (Fase 3 P3: Split Bill Nongkrong & Pelunasan ke Wallet)
- Kalkulator **Split Bill Nongkrong** (`lib/utils/split_bill_calculator.dart`, `lib/screens/split_bill_screen.dart`) mendukung mode **Bagi Rata** maupun **Per Item**, diskon (`Rp`/`%`), service charge (`%`), pajak/PB1 (`%`), pembulatan *Hamilton Largest Remainder* bebas selisih terhadap grand total, opsi pembayar (Kamu / teman), salin rincian ke clipboard, dan integrasi otomatis ke daftar **Hutang/Piutang** serta pencatatan pengeluaran **Wallet** (*Talangi Semua*, *Porsi Saya Saja*, atau *Hanya Piutang*).
- Mesin pelunasan **DebtSettlementEngine** (`lib/utils/debt_settlement_engine.dart`) dan pembaruan `lib/screens/hutang_piutang_screen.dart` dengan tombol cepat **Tandai Lunas** + dialog pilihan akun **Wallet** (menambah `income` saat piutang lunas / mencatat `expense` saat hutang dibayar tanpa double-counting base balance, plus pembalikan transaksi otomatis saat **Batal Lunas**).
- Integrasi menu **Split Bill Nongkrong** di **Settings → Fitur Tambahan** dan AppBar/Empty-State **Hutang Piutang** (`lib/main.dart`).
- Test suite baru: `test/split_bill_and_settlement_test.dart` (9 unit + widget test untuk kalkulasi split, konsistensi saldo wallet, dan alur pelunasan UI).

### Added (Fase 3 P2: Smart AI v2)
- Ekstraksi **multi-transaksi dalam 1 pesan chat** di sisi server (`api/_lib/types.ts`, `api/_lib/prompts.ts`, `api/_lib/parsers.ts`) termasuk upgrade **Tier 4 Local Deterministic Parser** untuk pemisahan klausa Bahasa Indonesia/Inggris (`sama`, `dan`, `terus`, `lalu`, `plus`, `, `, `;`) tanpa memecah pemisah desimal angka.
- Auto-kompresi foto struk sisi client ke target ~150KB / maks 1024px sebelum upload (`lib/utils/image_compressor*.dart`) dengan badge ukuran file di pratinjau lampiran chat.
- Badge indikator sumber provider AI 4-Tier (`lib/utils/ai_provider_badge.dart`) di gelembung balasan AI (`⚡ Gemini • Tier 1`, `🚀 Groq • Tier 2`, `🌐 OpenRouter • Tier 3`, `🧠 Smart Offline • Tier 4`, `🔑 BYOK`).
- Dukungan penuh multi-kartu transaksi pada `ChatMessage` (`lib/models/chat_message.dart`), `AiService` (`lib/services/ai_service.dart`), dan UI Chat di `lib/main.dart` dilengkapi tombol 1-klik **Simpan Semua / Confirm All** serta sinkronisasi edit per ID transaksi.
- Suite test baru: `test/smart_ai_v2_test.dart` serta test multi-tx di `tests/backend/parsers.test.ts` & `tests/backend/aiRouter.test.ts`.

### Added (Fase 3 P1: Guest Mode, Supabase Cloud Sync & Versioned `.json` Backup)
- Skema database PostgreSQL + Row Level Security (`supabase/schema.sql`) untuk tabel `public.finpal_vaults` (terisolasi per `auth.uid() = user_id`) dan panduan setup gratis 2 menit (`docs/SUPABASE_SETUP.md`).
- Endpoint backend `GET /api/config` (`api/config.ts`, dimount di `server.ts`) untuk menyuplai `supabaseUrl` & `supabaseAnonKey` secara aman tanpa membocorkan `SUPABASE_SERVICE_ROLE_KEY` atau API key AI.
- Model snapshot berversi (`VaultSnapshot` v2 + backward compatibility kode Base64 v1) dan `VaultMergeEngine` (`lib/utils/vault_snapshot.dart`) untuk merge Guest → Cloud bebas duplikasi (transactions, budgets per category+period, accounts, savings goals + history logs, hutang/piutang, categories).
- Layanan `SupabaseSyncService` (`lib/services/supabase_sync_service.dart`) dengan Auth (Sign Up, Sign In, Refresh Token, Sign Out), Pull/Push Cloud Vault, debounced auto-sync, serta dukungan konfigurasi manual.
- Layar baru `CloudSyncScreen` (`lib/screens/cloud_sync_screen.dart`), kartu status **Akun & Cloud Sync** di Settings, dialog pilihan konflik login (*Gabungkan*, *Pakai Cloud*, *Timpa Cloud*), serta upgrade Backup/Restore menjadi Download/Pilih File `.json` di Web (`lib/utils/web_file_helper*.dart`).
- Test suite baru: `test/vault_snapshot_test.dart`, `test/supabase_sync_service_test.dart`, `test/cloud_sync_widget_test.dart`, serta test `/api/config` di `tests/backend/apiHandlers.test.ts`.

### Fixed (Fase 2: Bug Fixes & Layout Hardening)
- **`ERR-004`:** Menambahkan guard `dailyLimit > 0` dan `dailySpendingGoal > 0` di `SpendingAlertEvaluator` (`lib/utils/finance_calculators.dart`) agar user baru tidak terkena false-alarm batas harian.
- **`ERR-005`:** Menambahkan `parseRupiahAmount` (`lib/utils/amount_parser.dart`) untuk parsing akurat format Rupiah Indonesia (`"75.000"`, `"1.500.000"`, `"Rp 25.000,00"`, `"75k"`, `"1.5jt"`, `"30rb"`).
- **`ERR-006`:** Menyinkronkan `currentSavings` secara simetris pada tambah, edit, perubahan tipe, dan hapus transaksi via `SavingsSyncCalculator`.
- **`ERR-007`:** Menambahkan `StorageGuard` (`lib/utils/storage_guard.dart`) untuk memangkas `receiptUrl` base64 berukuran besar (>180k karakter / batas aman ~3.5MB) agar tidak memicu `QuotaExceededError` 5MB di `localStorage`.
- **`ERR-008`:** Menghapus data dummy hardcoded Hutang/Piutang (`Budi`, `Ani`, `Candra`) sehingga akun baru dimulai bersih (`[]`).
- **`ERR-009`:** Menyamakan window metrik `CritiqueMetricsCalculator` ke bulan berjalan, menghitung `daysSinceLastSaving` nyata dari riwayat `SavingsGoal`, dan menambah signature cache guard agar tidak boros kuota AI.
- **`ERR-010`:** Menghapus mutasi `_chatController.text = "Ubah menjadi: "` saat membuka dialog Edit pending transaction.
- **`ERR-011`:** Menyatukan resolusi base URL Web vs Mobile lewat `ApiConfig.resolveBaseUrl` (`lib/utils/api_config.dart`) dan melengkapi metadata PWA di `web/manifest.json` (`FinPal Wallet`, theme `#7C3AED`).
- **`ERR-012` & `ERR-013`:** Menghapus filter pengabaian overflow di `test/widget_test.dart`, memperbaiki `avoid_print` → `debugPrint`, serta menambah directive `library;` di `lib/models/models.dart`.
- **`ERR-015`:** Memperbaiki 3 real `RenderFlex` overflow pada `_buildTopBar`, `_buildNavItem` (`BottomAppBar`), dan header Riwayat Transaksi di `_buildHomeRoom` menggunakan `Expanded`/`Flexible` + `TextOverflow.ellipsis`.

### Changed (Fase 2: Modularisasi & Tests)
- Memecah monolith `lib/main.dart` (37.571 baris → <10.000 baris) dengan mengekstrak `lib/services/ai_service.dart`, `lib/utils/`, `lib/widgets/` (`common_widgets.dart`, `finance_painters.dart`, `input_pickers.dart`), dan 6 screen mandiri di `lib/screens/`, serta menghapus dead duplicate models/theme/formatters.
- Menambahkan suite regression test Flutter (`test/amount_parser_test.dart`, `test/finance_calculators_test.dart`, `test/storage_guard_test.dart`, `test/api_config_test.dart`, `test/ai_service_test.dart`, dan strict `test/widget_test.dart` — total 18 tests).
- Mengaktifkan kembali `flutter analyze` mode ketat (tanpa `--no-fatal-infos`) di `.github/workflows/ci.yml`.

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
