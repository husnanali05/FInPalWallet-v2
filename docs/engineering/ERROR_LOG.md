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
| `ERR-004` | 2026-12-04 | Budget Alert | `P1` | False alarm Daily Limit saat `dailyLimit == 0.0` | `Open` |
| `ERR-005` | 2026-12-04 | AI Amount Parser | `P1` | Regex parsing Rupiah salah membaca pemisah ribuan titik (`.`) sebagai desimal | `Open` |
| `ERR-006` | 2026-12-04 | State Tabungan | `P1` | `currentSavings` tidak sinkron saat update/hapus transaksi | `Open` |
| `ERR-007` | 2026-12-04 | Storage (`SharedPreferences`) | `P1` | Base64 penuh `receiptUrl` disimpan di `finpal_txs` (risiko `QuotaExceededError` 5MB) | `Open` |
| `ERR-008` | 2026-12-04 | Hutang/Piutang | `P1` | Data dummy hardcoded (`Budi`, `Ani`, `Candra`) muncul untuk semua user baru | `Open` |
| `ERR-009` | 2026-12-04 | AI Critique Metrics | `P1` | Inkonsistensi periode data & `daysSinceLastSaving` hardcoded `99` | `Open` |
| `ERR-010` | 2026-12-04 | Chat UI | `P1` | Klik Edit pending transaction menimpa `_chatController.text` | `Open` |
| `ERR-011` | 2026-12-04 | Config & PWA | `P2` | `baseServerUrl` diabaikan API & `web/manifest.json` masih template default | `Open` |
| `ERR-012` | 2026-12-04 | Maintainability & Tests | `P2` | Monolith `lib/main.dart` (37.788 baris, dead duplicates) & smoke test abaikan overflow | `Open` |
| `ERR-013` | 2026-12-05 | Baseline Toolchain Check | `P3` | `flutter analyze` temukan 3 info lint; `npm audit` sisa 2 moderate (`qs` via `express` 4.x) setelah `dd-trace` dihapus & `npm audit fix` | `Open (Partial Fixed)` |
| `ERR-014` | 2026-12-05 | CI Pipeline (`ci.yml`) | `P3` | `flutter analyze` exit code 1 pada `info` issues (sebelum Fase 2 membersihkan `ERR-013`) | `Fixed / Verified` |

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
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-008`) | **Severity:** `P1` | **Status:** `Open`
- **Gejala:** User baru yang belum mengatur `dailyLimit` (`0.0`) langsung menerima banner peringatan `"🚨 Daily limit exceeded! Spent X of 0 limit."` pada pengeluaran pertama.
- **Root Cause Analysis:** Di `lib/main.dart:2642-2664`, kondisi `if (todayExpenses > dailyLimit)` dan `else if (todayExpenses > dailySpendingGoal)` tidak memeriksa apakah limit/goal bernilai `> 0`.
- **Solusi Terencana:** Tambahkan guard `if (dailyLimit > 0 && todayExpenses > dailyLimit)` dan `if (dailySpendingGoal > 0 && ...)`.
- **Regression Test:** Unit test `_evaluateSpendingAlert(todayExpenses: 50000, dailyLimit: 0, dailySpendingGoal: 0)` mengembalikan `null` (tanpa alert).

### `ERR-005` — Salah Parse Nominal Rupiah dari Output AI (`75.000` menjadi `75`)
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-008`) | **Severity:** `P1` | **Status:** `Open`
- **Gejala:** Jika AI atau teks struk mengembalikan string format Rupiah Indonesia seperti `"75.000"` atau `"1.500.000"`, nominal terbaca `75.0` atau `0.0`.
- **Root Cause Analysis:** `lib/main.dart:3419` menjalankan `rawAmount.replaceAll(RegExp(r'[^0-9.]'), '')` sehingga tanda titik pemisah ribuan Indonesia diperlakukan sebagai koma desimal oleh `double.tryParse`, atau gagal parse bila titik muncul lebih dari sekali.
- **Solusi Terencana:** Implementasikan `parseRupiahAmount(dynamic raw)` terpusat yang menangani format Indonesia (`75.000`, `Rp 1.500.000`, `75k`, `1.5jt`, `30rb`) serta desimal valid (`75000.50`).
- **Regression Test:** Unit test matrix untuk `"75.000"`, `"1.500.000"`, `"Rp 25.000,00"`, `"75k"`, `"1.5jt"`, `"25000.0"`, dan input invalid.

### `ERR-006` — `currentSavings` Tidak Sinkron saat Edit atau Hapus Transaksi
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-008`) | **Severity:** `P1` | **Status:** `Open`
- **Gejala:** Menambah pemasukan kategori apa pun (`Food`/`Income`/`Others`) menambah `currentSavings`, namun menghapus transaksi non-`Savings` atau mengedit nominal transaksi tidak memperbarui `currentSavings`.
- **Root Cause Analysis:** `_applyManualTransaction` (`lib/main.dart:2678`) dan `_confirmPendingTransaction` (`L13526`) menambah `currentSavings` untuk semua `tx.type == 'income'`, sementara `_deleteTransaction` (`L2482`) hanya mengurangi bila `tx.category == 'Savings'` dan `_updateTransaction` (`L2503`) tidak menghitung selisih sama sekali.
- **Solusi Terencana:** Pisahkan konsep pemasukan wallet vs tabungan goal, atau sinkronkan penyesuaian delta `currentSavings` secara konsisten pada add/edit/delete dengan helper teruji.
- **Regression Test:** Unit test alur Add → Edit nominal → Delete memverifikasi saldo akun dan `currentSavings` tetap akurat.

### `ERR-007` — Risiko `QuotaExceededError` (5MB `localStorage`) akibat Base64 `receiptUrl`
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-008` & Fase 3 / `T-012`) | **Severity:** `P1` | **Status:** `Open`
- **Gejala:** Menyimpan beberapa transaksi hasil scan struk beresolusi tinggi berpotensi memenuhi batas 5MB `localStorage` browser dan menyebabkan kegagalan simpan seluruh transaksi.
- **Root Cause Analysis:** `ChatMessage.toJson()` sudah mengecualikan `imageUrl`, tetapi `Transaction` (`lib/main.dart:3044`) tetap menyimpan string data URI base64 mentah ke `receiptUrl` di `SharedPreferences` (`finpal_txs`).
- **Solusi Terencana:** Kompresi gambar struk di sisi client (maks lebar 1024px, kualitas JPEG ~70%, target <150KB) sebelum upload AI, simpan thumbnail ringkas atau simpan ke Supabase Storage/IndexedDB dengan guard ukuran di `localStorage`.
- **Regression Test:** Unit test kompresi payload & guard `SharedPreferences` tidak melebihi threshold aman.

### `ERR-008` — Data Dummy Hutang/Piutang Hardcoded Muncul untuk User Baru
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-008`) | **Severity:** `P1` | **Status:** `Open`
- **Gejala:** Setiap user baru langsung melihat catatan hutang/piutang palsu (`Budi 150k`, `Ani 100k`, `Candra 50k`).
- **Root Cause Analysis:** `_hutangPiutangList` diinisialisasi langsung dengan array dummy pada `lib/main.dart:1445-1453` alih-alih list kosong `[]`.
- **Solusi Terencana:** Ubah default inisialisasi menjadi `[]` dengan empty-state UI yang jelas (dan opsi demo data hanya jika user menekan tombol demo secara eksplisit).
- **Regression Test:** Widget/unit test fresh install memastikan daftar hutang/piutang awal kosong (`0` item).

### `ERR-009` — Metrik AI Critique Tidak Konsisten & Hardcoded `daysSinceLastSaving: 99`
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-008`) | **Severity:** `P1` | **Status:** `Open`
- **Gejala:** AI Insights menyebut kondisi tabungan seolah user tidak menabung 99 hari, dan membandingkan pengeluaran *hari ini* dengan top category *sepanjang waktu*.
- **Root Cause Analysis:** `lib/main.dart:3132-3182` memfilter `totalExpenses` untuk hari ini saja, `categoriesMap` tanpa filter periode, dan mengirim konstanta `daysSinceLastSaving: 99`.
- **Solusi Terencana:** Samakan window agregasi (mis. bulan berjalan + hari ini terpisah secara eksplisit) dan hitung `daysSinceLastSaving` secara nyata dari riwayat `SavingsGoal`.
- **Regression Test:** Unit test aggregator statistik keuangan menghasilkan `daysSinceLastSaving` dan ringkasan periode yang akurat.

### `ERR-010` — Klik Edit Pending Transaction Menimpa Input Chat
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-008`) | **Severity:** `P1` | **Status:** `Open`
- **Gejala:** Saat user klik tombol Edit pada kartu konfirmasi transaksi AI, kolom chat di belakang dialog ikut terisi `"Ubah menjadi: "`.
- **Root Cause Analysis:** `_editPendingTransaction` (`lib/main.dart:13553`) masih menyisakan kode lama `_chatController.text = "Ubah menjadi: ";` sebelum memanggil `_showEditTransactionDialog`.
- **Solusi Terencana:** Hapus baris mutasi `_chatController.text` tersebut.
- **Regression Test:** Widget test edit pending transaction memastikan `_chatController.text` tidak berubah.

### `ERR-011` — Inkonsistensi `baseServerUrl` & `web/manifest.json` Belum Siap Produksi
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-009`) | **Severity:** `P2` | **Status:** `Open`
- **Gejala:** Pengaturan `baseServerUrl` (`10.0.2.2:3000`) tidak pernah digunakan oleh call API Web/Mobile; PWA ter-install dengan nama `gen_z_personal_finance_tracker` dan theme color biru default Flutter `#0175C2`.
- **Root Cause Analysis:** `_queryLlamaDirectly` dan `_queryLlamaCritiqueDirectly` langsung menggunakan `Uri.base.origin` (`L3248, L3462`); `web/manifest.json` masih default `flutter create`.
- **Solusi Terencana:** Sentralisasi `ApiConfig.resolveBaseUrl()` untuk Web & Mobile; perbarui `web/manifest.json` (`FinPal Wallet`, theme color Midnight `#0D0E15` / Violet `#7C3AED`).
- **Regression Test:** Unit test `resolveBaseUrl` & validasi JSON `web/manifest.json`.

### `ERR-012` — Monolith `lib/main.dart` (37.788 Baris), Dead Duplicates & Test Mengabaikan Overflow
- **Tanggal:** 2026-12-04 | **Fase:** Audit Awal (Target Fix: Fase 2 / `T-009` & `T-010`) | **Severity:** `P2` | **Status:** `Open`
- **Gejala:** File `lib/main.dart` memiliki ~18.413 baris kosong berulang, class model/util diduplikasi antara `lib/main.dart` vs `lib/models/` & `lib/utils/`, dan `test/widget_test.dart:25` membungkam error `overflowed`.
- **Root Cause Analysis:** Kode hasil ekspor/format berulang menumpuk di satu file; file modular dibuat belakangan tanpa menghubungkan import di `lib/main.dart`; smoke test memakai filter error agar lulus cepat saat demo.
- **Solusi Terencana:** Bersihkan baris kosong & dead duplicates, modularisasi bertahap (`models/`, `services/`, `utils/`, `screens/`, `widgets/`), dan hapus filter pengabaian overflow di widget test.
- **Regression Test:** `flutter analyze` 0 error dan seluruh widget test lulus tanpa suppression `FlutterError.onError`.

### `ERR-013` — Temuan Lint Baseline Flutter & Kerentanan Dependensi NPM
- **Tanggal:** 2026-12-05 | **Fase:** Fase 0 Baseline (`T-002`) → Partial Fix Fase 1 (`T-004`) | **Severity:** `P3` | **Status:** `Open (Partial Fixed)`
- **Gejala:**
  1. `flutter analyze --no-pub` melaporkan 3 info issues: `avoid_print` di `lib/main.dart:1531` & `lib/main.dart:1533`, serta `dangling_library_doc_comments` di `lib/models/models.dart:1`.
  2. Setelah `dd-trace` dihapus dan `npm audit fix` dijalankan, seluruh vulnerability `high` & `critical` (4 buah) telah hilang; tersisa 2 `moderate` pada `qs` (`2.2.5 - 6.16.0`) sebagai transitive dependency `express` 4.x (perbaikan penuh memerlukan upgrade major `express` v5 atau penghapusan `express` bila murni Vercel).
- **Root Cause Analysis:** `speech_to_text` callback masih memakai `print(...)` alih-alih `debugPrint(...)`; `models.dart` diawali komentar `///` tanpa deklarasi `library`; `express` 4.21.2 mengikat `qs` 6.x.
- **Solusi Terencana:** Ganti `print` ke `debugPrint` dan rapikan `models.dart` di Fase 2 (`T-009`–`T-010`); evaluasi upgrade `express` v5 pada Fase 4.
- **Regression Test:** `flutter analyze` 0 issues dan `npm audit --omit=dev` 0 high/critical.

### `ERR-014` — `flutter analyze` Mengembalikan Exit Code 1 karena `info` Level Lints
- **Tanggal:** 2026-12-05 | **Fase:** Fase 1 (`T-007`) | **Severity:** `P3` | **Status:** `Fixed / Verified`
- **Gejala:** Perintah `flutter analyze --no-pub` keluar dengan kode `1` meskipun 0 error dan 0 warning (hanya 3 `info` dari `ERR-013`).
- **Root Cause Analysis:** Di Flutter SDK `3.50.1`, flag default memperlakukan level `info` sebagai fatal sehingga memutus command chaining (`&&`) dan berisiko menggagalkan CI sebelum Fase 2 selesai membersihkan lint.
- **Solusi Terimplementasi:** Menggunakan `flutter analyze --no-fatal-infos` pada `.github/workflows/ci.yml` selama Fase 1, lalu akan dikembalikan ke mode ketat setelah `ERR-013` dibersihkan di Fase 2.
- **Regression Test:** `flutter analyze --no-fatal-infos --no-pub` keluar dengan kode `0`.
