# Error & Incident Log — FInPalWallet-v2

Dokumen ini mencatat **setiap error, bug, kegagalan build/test, maupun temuan audit** selama siklus hidup development. Setiap entri wajib menjelaskan **gejala**, **Root Cause Analysis (alasan kenapa error terjadi)**, **perbaikan**, dan **regression test** yang mencegahnya terulang.

**Konvensi Severity:**
- `P0 (Critical)`: Menghalangi go-live gratis, celah keamanan, crash aplikasi, atau kehilangan data.
- `P1 (High)`: Fitur utama salah hitung, UI rusak, atau kegagalan fungsional signifikan.
- `P2 (Medium)`: Technical debt, inkonsistensi non-fatal, atau kualitas test/PWA kurang layak produksi.
- `P3 (Low)`: Kosmetik atau minor warning.

---

## Ringkasan Audit Awal (Baseline `FinPalWallet` → `FInPalWallet-v2`)

| ID | Tanggal | Fase / Area | Severity | Ringkasan | Status |
| :--- | :--- | :--- | :---: | :--- | :---: |
| `ERR-001` | 2026-12-04 | Infrastruktur & AI | `P0` | Ketergantungan GKE NVIDIA L4 GPU Llama 3.2 + Datadog berbayar | `Fixed / Verified` |
| `ERR-002` | 2026-12-04 | Backend (`server.ts`) | `P0` | Hardcoded `PORT = 3000`, tanpa `/api/health`, tanpa rate-limit, CORS `*` | `Fixed / Verified` |
| `ERR-003` | 2026-12-04 | Keamanan & AI Proxy | `P0` | `.env` ter-track di repo asal & system prompt dikirim dari frontend | `Fixed / Verified` |
| `ERR-004` | 2026-12-04 | Budget Alert | `P1` | False alarm Daily Limit saat `dailyLimit == 0.0` | `Fixed / Verified` |
| `ERR-005` | 2026-12-04 | AI Amount Parser | `P1` | Regex parsing Rupiah salah membaca pemisah ribuan titik (`.`) sebagai desimal | `Fixed / Verified` |
| `ERR-006` | 2026-12-04 | State Tabungan | `P1` | `currentSavings` tidak sinkron saat update/hapus transaksi | `Fixed / Verified` |
| `ERR-007` | 2026-12-04 | Storage (`SharedPreferences`) | `P1` | Base64 penuh `receiptUrl` disimpan di `finpal_txs` (risiko `QuotaExceededError` 5MB) | `Fixed / Verified` |
| `ERR-008` | 2026-12-04 | Hutang/Piutang | `P1` | Data dummy hardcoded (`Budi`, `Ani`, `Candra`) muncul untuk semua user baru | `Fixed / Verified` |
| `ERR-009` | 2026-12-04 | AI Critique Metrics | `P1` | Inkonsistensi periode data & `daysSinceLastSaving` hardcoded `99` | `Fixed / Verified` |
| `ERR-010` | 2026-12-04 | Chat UI | `P1` | Klik Edit pending transaction menimpa `_chatController.text` | `Fixed / Verified` |
| `ERR-011` | 2026-12-04 | Config & PWA | `P2` | `baseServerUrl` diabaikan API & `web/manifest.json` masih template default | `Fixed / Verified` |
| `ERR-012` | 2026-12-04 | Maintainability & Tests | `P2` | Monolith `lib/main.dart` (37.788 baris, dead duplicates) & smoke test abaikan overflow | `Fixed / Verified` |
| `ERR-013` | 2026-12-05 | Baseline Toolchain Check | `P3` | `flutter analyze` temukan 3 info lint; `npm audit` sisa 2 moderate (`qs` via `express` 4.x) | `Open (NPM Moderate Only)` |
| `ERR-014` | 2026-12-05 | CI Pipeline (`ci.yml`) | `P3` | `flutter analyze` exit code 1 pada `info` issues (sebelum Fase 2 membersihkan `ERR-013`) | `Fixed / Verified` |
| `ERR-015` | 2026-12-06 | UI Layout (`lib/main.dart`) | `P1` | 3 `RenderFlex` overflow (11px TopBar, 1.3px BottomAppBar, 21px Home Header) tersembunyi sebelumnya | `Fixed / Verified` |
| `ERR-016` | 2026-12-06 | Fase 3 P1 (`web_file_helper` & `CloudSyncScreen`) | `P2` | `allowInterop` undefined di `dart:js` & `SwitchListTile` dalam `DecoratedBox` tanpa `Material` | `Fixed / Verified` |

---

## Detail Entri & Root Cause Analysis

### `ERR-001` — Ketergantungan Infrastruktur Berbayar (GKE GPU & Datadog)
- **Tanggal:** 2026-12-04 | **Fase:** Fase 1 (`T-004`–`T-006`) | **Severity:** `P0` | **Status:** `Fixed / Verified`
- **Gejala:** Aplikasi tidak bisa berjalan tanpa cluster GKE Autopilot, node GPU NVIDIA L4 (`llama-3-2-11b-vision-service`), serta mengirim telemetry ke akun Datadog event kantor.
- **Root Cause Analysis:** Aplikasi dibangun khusus untuk demo event kantor di GCP + Datadog (`server.ts:8-17, 75-119`, `web/index.html:31-67`, `pubspec.yaml:17`, `k8s/`). `clientToken` & `applicationId` Datadog RUM ter-hardcode langsung di HTML shell.
- **Solusi Terimplementasi:** Dihapus seluruh SDK/config Datadog (`dd-trace`, `datadog_flutter_plugin`, script `web/index.html`, `docs/Datadog_Guide.md`) dan folder `k8s/`; dibangun Vercel Serverless Functions dengan **4-Tier Free AI Router** (`api/_lib/aiRouter.ts`, `api/_lib/providers.ts`, `api/_lib/parsers.ts`).
- **Regression Test:** `grep` zero referensi Datadog & Llama (`TC-101` PASS) + `tests/backend/aiRouter.test.ts` (6/6 PASS) + live smoke test tanpa `LLAMA_URL` (`TC-102` PASS).

### `ERR-002` — Hardcoded Port, Tidak Ada Healthcheck, Rate Limit, & CORS Terbuka
- **Tanggal:** 2026-12-04 | **Fase:** Fase 1 (`T-005`–`T-006`) | **Severity:** `P0` | **Status:** `Fixed / Verified`
- **Gejala:** Server crash/gagal health check di platform serverless/PaaS yang mewajibkan `process.env.PORT`; endpoint AI terbuka untuk spam dari origin mana pun.
- **Root Cause Analysis:** `server.ts:30` mengunci `const PORT = 3000;`, `server.ts:38` memakai `Access-Control-Allow-Origin: *`, tidak ada middleware rate limiting, dan tidak ada endpoint `/api/health`.
- **Solusi Terimplementasi:** Dibuat Vercel Serverless handlers (`api/health.ts`, `api/ai/chat.ts`, `api/ai/receipt.ts`, `api/ai/critique.ts`), `server.ts` membaca `Number(process.env.PORT) || 3000`, ditambahkan `applyCorsAndSecurityHeaders` + `createRateLimiter` (`api/_lib/httpHelpers.ts`, `api/_lib/rateLimiter.ts`).
- **Regression Test:** `tests/backend/apiHandlers.test.ts` & `tests/backend/rateLimiter.test.ts` (`TC-102`, `TC-104` PASS).

### `ERR-003` — File `.env` Ter-track di Repo Asal & Prompt AI Dikirim dari Client
- **Tanggal:** 2026-12-04 | **Fase:** Fase 1 (`T-001`, `T-006`) | **Severity:** `P0` | **Status:** `Fixed / Verified`
- **Gejala:** (1) Repo sumber melacak file `.env`; (2) Frontend mengirim seluruh `systemPrompt` dan nama `model` ke `/api/llama/chat` (`lib/main.dart:3247-3495`), sehingga endpoint backend bisa dipakai pihak luar sebagai open proxy LLM gratis.
- **Root Cause Analysis:** `.env` kemungkinan di-commit sebelum `.gitignore` diaktifkan; logika prompt ditempatkan di client Flutter sebagai sisa prototipe.
- **Solusi Terimplementasi:** `.env` tidak diikutkan ke `FInPalWallet-v2`; seluruh system prompt dipindah ke `api/_lib/prompts.ts` dan model selection ke `api/_lib/aiRouter.ts`. Frontend (`lib/main.dart` `_queryAiBackend` & `_queryAiCritiqueBackend`) hanya mengirim input user terstruktur & parameter aman.
- **Regression Test:** `git ls-files .env` kosong; `tests/backend/apiHandlers.test.ts` menguji penolakan payload ilegal (`400`) & proteksi secret di `/api/health`.

### `ERR-004` — False Alarm "Daily Limit Exceeded" saat `dailyLimit == 0.0`
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-008`) | **Severity:** `P1` | **Status:** `Fixed / Verified`
- **Gejala:** User baru yang belum mengatur `dailyLimit` (`0.0`) langsung menerima banner peringatan `"🚨 Daily limit exceeded! Spent X of 0 limit."` pada pengeluaran pertama.
- **Root Cause Analysis:** Di `lib/main.dart`, kondisi `if (todayExpenses > dailyLimit)` dan `else if (todayExpenses > dailySpendingGoal)` tidak memeriksa apakah limit/goal bernilai `> 0`.
- **Solusi Terimplementasi:** Diekstrak ke `SpendingAlertEvaluator.evaluate(...)` (`lib/utils/finance_calculators.dart`) dengan guard `dailyLimit > 0` dan `dailySpendingGoal > 0`.
- **Regression Test:** `test/finance_calculators_test.dart` (`SpendingAlertEvaluator` — 3/3 PASS).

### `ERR-005` — Salah Parse Nominal Rupiah dari Output AI (`75.000` menjadi `75`)
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-008`) | **Severity:** `P1` | **Status:** `Fixed / Verified`
- **Gejala:** Jika AI atau teks struk mengembalikan string format Rupiah Indonesia seperti `"75.000"` atau `"1.500.000"`, nominal terbaca `75.0` atau `0.0`.
- **Root Cause Analysis:** Kode lama menjalankan `replaceAll(RegExp(r'[^0-9.]'), '')` sehingga tanda titik pemisah ribuan Indonesia diperlakukan sebagai koma desimal oleh `double.tryParse`.
- **Solusi Terimplementasi:** Dibuat `parseRupiahAmount(dynamic raw)` (`lib/utils/amount_parser.dart`) dan diintegrasikan ke `AiService` (`lib/services/ai_service.dart`) serta dialog edit transaksi.
- **Regression Test:** `test/amount_parser_test.dart` & `test/ai_service_test.dart` (PASS).

### `ERR-006` — `currentSavings` Tidak Sinkron saat Edit atau Hapus Transaksi
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-008`) | **Severity:** `P1` | **Status:** `Fixed / Verified`
- **Gejala:** Menambah pemasukan kategori apa pun menambah `currentSavings`, namun menghapus transaksi non-`Savings` atau mengedit nominal transaksi tidak memperbarui `currentSavings`.
- **Root Cause Analysis:** Add income menambah `currentSavings` untuk semua `tx.type == 'income'`, sementara `_deleteTransaction` hanya mengurangi bila `tx.category == 'Savings'` dan `_updateTransaction` tidak menghitung delta sama sekali.
- **Solusi Terimplementasi:** Dibuat `SavingsSyncCalculator.onAdd/onDelete/onUpdate` (`lib/utils/finance_calculators.dart`) dan dihubungkan ke seluruh handler mutasi transaksi di `lib/main.dart`.
- **Regression Test:** `test/finance_calculators_test.dart` (`SavingsSyncCalculator` — PASS).

### `ERR-007` — Risiko `QuotaExceededError` (5MB `localStorage`) akibat Base64 `receiptUrl`
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-008`) | **Severity:** `P1` | **Status:** `Fixed / Verified`
- **Gejala:** Menyimpan beberapa transaksi hasil scan struk beresolusi tinggi berpotensi memenuhi batas 5MB `localStorage` browser dan menyebabkan kegagalan simpan seluruh transaksi.
- **Root Cause Analysis:** `Transaction` tetap menyimpan string data URI base64 mentah ke `receiptUrl` di `SharedPreferences` (`finpal_txs`) tanpa batas ukuran atau error handling.
- **Solusi Terimplementasi:** Dibuat `StorageGuard.prepareTransactionsForStorage` (`lib/utils/storage_guard.dart`) dengan cap 180k char/struk & 3.5MB total + `try/catch` di `_saveTransactions`.
- **Regression Test:** `test/storage_guard_test.dart` (2/2 PASS).

### `ERR-008` — Data Dummy Hutang/Piutang Hardcoded Muncul untuk User Baru
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-008`) | **Severity:** `P1` | **Status:** `Fixed / Verified`
- **Gejala:** Setiap user baru langsung melihat catatan hutang/piutang palsu (`Budi 150k`, `Ani 100k`, `Candra 50k`).
- **Root Cause Analysis:** `_hutangPiutangList` diinisialisasi langsung dengan array dummy di `lib/main.dart`.
- **Solusi Terimplementasi:** Inisialisasi `_hutangPiutangList = []` di `lib/main.dart`.
- **Regression Test:** `test/widget_test.dart` (`Fresh HutangPiutangScreen` memverifikasi tidak ada `Budi`, `Ani`, `Candra` — PASS).

### `ERR-009` — Metrik AI Critique Tidak Konsisten & Hardcoded `daysSinceLastSaving: 99`
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-008`) | **Severity:** `P1` | **Status:** `Fixed / Verified`
- **Gejala:** AI Insights menyebut kondisi tabungan seolah user tidak menabung 99 hari, dan membandingkan pengeluaran *hari ini* dengan top category *sepanjang waktu*.
- **Root Cause Analysis:** `_fetchAICritique` memfilter `totalExpenses` untuk hari ini saja, `categoriesMap` tanpa filter periode, dan mengirim konstanta `daysSinceLastSaving: 99`.
- **Solusi Terimplementasi:** Dibuat `CritiqueMetricsCalculator.compute` (`lib/utils/finance_calculators.dart`) dengan window bulan berjalan yang konsisten, perhitungan `daysSinceLastSaving` nyata dari `SavingsGoal`, serta signature cache guard `_lastCritiqueSignature`.
- **Regression Test:** `test/finance_calculators_test.dart` (`CritiqueMetricsCalculator` — PASS).

### `ERR-010` — Klik Edit Pending Transaction Menimpa Input Chat
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-008`) | **Severity:** `P1` | **Status:** `Fixed / Verified`
- **Gejala:** Saat user klik tombol Edit pada kartu konfirmasi transaksi AI, kolom chat di belakang dialog ikut terisi `"Ubah menjadi: "`.
- **Root Cause Analysis:** `_editPendingTransaction` masih menyisakan mutasi `_chatController.text = "Ubah menjadi: ";` sebelum membuka dialog.
- **Solusi Terimplementasi:** Baris mutasi tersebut dihapus dari `_editPendingTransaction` di `lib/main.dart`.
- **Regression Test:** Verifikasi kode & widget suite PASS.

### `ERR-011` — Inkonsistensi `baseServerUrl` & `web/manifest.json` Belum Siap Produksi
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-009`) | **Severity:** `P2` | **Status:** `Fixed / Verified`
- **Gejala:** Pengaturan `baseServerUrl` (`10.0.2.2:3000`) tidak pernah digunakan oleh call API; PWA ter-install dengan nama `gen_z_personal_finance_tracker` dan theme color biru `#0175C2`.
- **Root Cause Analysis:** Call API langsung menggunakan `Uri.base.origin`; `web/manifest.json` masih default `flutter create`.
- **Solusi Terimplementasi:** Dibuat `ApiConfig.resolveBaseUrl` (`lib/utils/api_config.dart`) dan diperbarui `web/manifest.json` (`FinPal Wallet`, `#0D0E15`, `#7C3AED`).
- **Regression Test:** `test/api_config_test.dart` (PASS).

### `ERR-012` — Monolith `lib/main.dart` (37.788 Baris), Dead Duplicates & Test Mengabaikan Overflow
- **Tanggal:** 2026-12-04 | **Fase:** Fase 2 (`T-009`, `T-010`) | **Severity:** `P2` | **Status:** `Fixed / Verified`
- **Gejala:** `lib/main.dart` membengkak dengan baris kosong berulang, class model/util diduplikasi, dan `test/widget_test.dart` membungkam error `overflowed`.
- **Root Cause Analysis:** Kode hasil ekspor berulang menumpuk di satu file dan file modular tidak di-import; smoke test memakai filter error agar lulus cepat saat demo.
- **Solusi Terimplementasi:** Menghapus dead duplicates, mengekstrak `lib/services/`, `lib/utils/`, `lib/widgets/`, dan 6 screen ke `lib/screens/`, serta menghapus error suppression di `test/widget_test.dart`.
- **Regression Test:** `flutter analyze --no-pub` (0 issues) dan `flutter test --no-pub` (18/18 PASS tanpa suppression).

### `ERR-013` — Temuan Lint Baseline Flutter & Kerentanan Dependensi NPM
- **Tanggal:** 2026-12-05 (Ditutup 2026-12-08) | **Fase:** Fase 0 → Fase 4 (`T-019`) | **Severity:** `P3` | **Status:** `Fixed / Verified`
- **Gejala:**
  1. *(Resolved Fase 2)* 3 info lint Flutter (`avoid_print` & `dangling_library_doc_comments`).
  2. *(Resolved Fase 4)* `npm audit` menyisakan 2 `moderate` pada `qs` (`2.2.5 - 6.16.0`) dari `express` 4.x.
- **Root Cause Analysis:** `print` & missing `library;` di kode lama sudah diperbaiki di Fase 2; package lock lama mengikat `qs` versi rentan sampai `npm audit fix` dijalankan pada Fase 4.
- **Solusi Terimplementasi:** `print` diganti `debugPrint`, `library;` ditambahkan di `lib/models/models.dart`, `.github/workflows/ci.yml` dikembalikan ke strict `flutter analyze`, dan dependensi NPM diperbarui lewat `npm audit fix`.
- **Regression Test:** `flutter analyze --no-pub` (`No issues found!`) dan `npm audit --omit=dev` (`found 0 vulnerabilities`).

### `ERR-014` — `flutter analyze` Mengembalikan Exit Code 1 karena `info` Level Lints
- **Tanggal:** 2026-12-05 | **Fase:** Fase 1 (`T-007`) | **Severity:** `P3` | **Status:** `Fixed / Verified`
- **Gejala:** Perintah `flutter analyze --no-pub` keluar dengan kode `1` meskipun 0 error dan 0 warning (hanya 3 `info` dari `ERR-013`).
- **Root Cause Analysis:** Di Flutter SDK `3.50.1`, flag default memperlakukan level `info` sebagai fatal sehingga memutus command chaining (`&&`) dan berisiko menggagalkan CI sebelum Fase 2 selesai membersihkan lint.
- **Solusi Terimplementasi:** Menggunakan `flutter analyze --no-fatal-infos` pada `.github/workflows/ci.yml` selama Fase 1, lalu akan dikembalikan ke mode ketat setelah `ERR-013` dibersihkan di Fase 2.
- **Regression Test:** `flutter analyze --no-fatal-infos --no-pub` keluar dengan kode `0`.

### `ERR-015` — 3 Real `RenderFlex` Overflow Tersembunyi pada TopBar, BottomAppBar, & Home Header
- **Tanggal:** 2026-12-06 | **Fase:** Fase 2 (`T-009` — ditemukan saat mencabut suppression di `widget_test.dart`) | **Severity:** `P1` | **Status:** `Fixed / Verified`
- **Gejala:** Setelah menghapus filter pengabaian `overflowed` di `test/widget_test.dart`, widget test langsung gagal karena 3 overflow: `11px` di `_buildTopBar`, `1.3px` di `_buildBottomAppBar`/`_buildNavItem`, dan `21px` di header `Riwayat Transaksi` pada `_buildHomeRoom`.
- **Root Cause Analysis:** `Row` pada ketiga komponen tersebut tidak membungkus teks panjang / item navigasi dengan `Expanded` atau `Flexible` + `TextOverflow.ellipsis`, sehingga saat nama akun/font fallback lebih lebar, anak `Row` menembus batas kanan layar. Masalah ini sebelumnya tertutup oleh suppression di `widget_test.dart`.
- **Solusi Terimplementasi:** Membungkus sisi kiri `_buildTopBar` dengan `Expanded` dan nama akun dengan `Flexible(..., overflow: TextOverflow.ellipsis)`, membungkus tiap `_buildNavItem` dengan `Expanded` (padding horizontal `4`), serta membungkus judul `Riwayat Transaksi` di `_buildHomeRoom` dengan `Expanded(..., overflow: TextOverflow.ellipsis)`.
- **Regression Test:** `test/widget_test.dart` lulus ketat (`0` overflow errors).

### `ERR-016` — Undefined `js.allowInterop` & `SwitchListTile` Material Ancestor Assertion (`T-011`)
- **Tanggal:** 2026-12-06 | **Fase:** Fase 3 P1 (`T-011`) | **Severity:** `P2` | **Status:** `Fixed / Verified`
- **Gejala:** (1) `flutter analyze` melaporkan `allowInterop` tidak terdefinisi pada `dart:js` di `lib/utils/web_file_helper_web.dart`; (2) `test/cloud_sync_widget_test.dart` gagal dengan assertion *"ListTile is wrapped in a DecoratedBox that has a background color"* pada `SwitchListTile.adaptive`.
- **Root Cause Analysis:** (1) `allowInterop` berada di `dart:js_util`, sedangkan `dart:js` cukup menerima closure Dart langsung pada `js.context[...]`; (2) `SwitchListTile.adaptive` diletakkan langsung di dalam `Container` berlatar belakang warna tanpa widget `Material` perantara.
- **Solusi Terimplementasi:** (1) Menghapus wrapper `js.allowInterop` di `lib/utils/web_file_helper_web.dart`; (2) Membungkus `SwitchListTile.adaptive` dengan `Material(type: MaterialType.transparency, ...)` di `lib/screens/cloud_sync_screen.dart`.
- **Regression Test:** `flutter analyze --no-pub` (0 issues) dan `test/cloud_sync_widget_test.dart` (2/2 PASS).

### `ERR-017` — `DropdownButtonFormField` 4px Overflow & Premature `TextEditingController.dispose()` di Dialog (`T-014`)
- **Tanggal:** 2026-12-07 | **Fase:** Fase 3 P4 (`T-014`) | **Severity:** `P2` | **Status:** `Fixed / Verified`
- **Gejala:** Pada widget test `RecurringBillsScreen` viewport sempit (`375x812`): (1) `DropdownButtonFormField<String>` mengalami *RenderFlex overflowed by 4.0 pixels on the right*; (2) Setelah `Navigator.pop(ctx)` pada simpan dialog, muncul assertion *"A TextEditingController was used after being disposed"*.
- **Root Cause Analysis:** (1) `DropdownButtonFormField` default tidak mengaktifkan `isExpanded: true`, sehingga item dropdown tanpa `ellipsis` melebar melampaui lebar dialog 375px; (2) Pemanggilan `.dispose()` tepat setelah `await showDialog(...)` berjalan sebelum animasi keluar route dialog selesai membongkar tree `TextField`.
- **Solusi Terimplementasi:** Menambahkan `isExpanded: true`, `Text(..., overflow: TextOverflow.ellipsis)`, dan `insetPadding` proporsional di `lib/screens/recurring_bills_screen.dart`, serta membungkus isi dialog dengan `_DialogLifecycleHost` agar controller hanya di-dispose di `State.dispose()` setelah route benar-benar tertutup.
- **Regression Test:** `test/recurring_bills_test.dart` & seluruh `flutter test --no-pub` (`50/50 PASS`, 0 overflow & 0 disposal exception).

### `ERR-018` — `FUNCTION_INVOCATION_FAILED` (`ERR_MODULE_NOT_FOUND`) pada Vercel Node.js 22 ESM (`T-020`)
- **Tanggal:** 2026-12-08 | **Fase:** Fase 4 (`T-020`) | **Severity:** `P0` | **Status:** `Fixed / Verified`
- **Gejala:** Pada deploy produksi perdana ke Vercel (`dpl_E171h2pdgRfgQQsxvb5TmKJ4929S`), halaman utama `https://finpal-wallet-v2.vercel.app/` mengembalikan `HTTP 200`, tetapi seluruh endpoint `/api/*` (`/api/health`, `/api/config`, `/api/ai/chat`) mengembalikan `HTTP 500 FUNCTION_INVOCATION_FAILED` dengan error log `Error [ERR_MODULE_NOT_FOUND]: Cannot find module '/var/task/api/_lib/httpHelpers' imported from /var/task/api/health.js`.
- **Root Cause Analysis:** `package.json` menggunakan `"type": "module"`. Kompilasi serverless TypeScript di Vercel menghasilkan file `.js` ESM murni dengan mempertahankan path import relatif tanpa ekstensi (`'./_lib/httpHelpers'`), yang ditolak oleh Node.js 22 native ESM loader. (Hal ini tidak muncul di lokal karena `server.ts` di-bundle tunggal oleh `esbuild` dan `tsx` mengizinkan ekstensi implisit.)
- **Solusi Terimplementasi:** Menambahkan ekstensi eksplisit `.js` pada seluruh import relatif di 10 file `api/**/*.ts`.
- **Regression Test:** Test otomatis baru di `tests/backend/apiHandlers.test.ts` memverifikasi seluruh import relatif di `api/**/*.ts` wajib berakhiran `.js` (`20/20` backend tests PASS), serta verifikasi live Vercel produksi (`TC-402`).
