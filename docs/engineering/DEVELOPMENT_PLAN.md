# Development Plan & Architecture Blueprint — FInPalWallet-v2

**Versi Dokumen:** 1.0  
**Tanggal:** 4 Desember 2026  
**Status:** Fase 0 (Governance & Baseline)  
**Repository Asli (Read-Only, Tidak Diubah):** `https://github.com/husnanali05/FinPalWallet`  
**Repository Baru (Aktif):** `FInPalWallet-v2` (Target biaya operasional: **Rp 0 / bulan**)

---

## 1. Ringkasan Eksekutif & Keputusan Arsitektur (Confirmed)

`FInPalWallet-v2` adalah evolusi production-ready dari aplikasi demo kantor `FinPalWallet`. Seluruh ketergantungan berbayar (**GKE Autopilot**, **2× NVIDIA L4 GPU**, **vLLM Llama 3.2 11B**, dan **Datadog RUM/APM/LLM Observability**) dimigrasikan menuju arsitektur **100% gratis (Rp 0/bulan)** tanpa mengorbankan keandalan, keamanan, maupun pengalaman pengguna.

### Keputusan Final yang Disetujui
1. **Nama Repository Baru:** `FInPalWallet-v2` (isolasi penuh; repo lama `FinPalWallet` tetap utuh).
2. **Penghapusan Fitur:** **Slay Mode dihapus** seluruhnya (`slayMode` state, toggle UI, prompt sarkastik, dan key `finpal_slay_mode`). FIN-PAL difokuskan sebagai asisten keuangan Gen-Z yang ramah, suportif, cerdas, dan akurat.
3. **Hosting & Compute (Rp 0):** **Vercel** — melayani static build **Flutter Web** (`build/web`) dan **Vercel Serverless Functions** (`/api/*`).
4. **Database & Sync (Rp 0):** **Guest Mode (Offline-First) + Supabase Free Tier** (Auth + PostgreSQL 500MB + Row Level Security/RLS) dilengkapi Export/Import file `.json`.
5. **AI Gateway Architecture (Rp 0):** **Built-in 4-Tier Resilient AI Router** di dalam Vercel Serverless Functions:
   - **Tier 1 (Primary):** Google Gemini Free Tier (`gemini-2.5-flash` — mendukung Text + Vision OCR struk + Structured JSON).
   - **Tier 2 (Fast Backup):** Groq Free Tier (Llama / Qwen untuk text chat & parsing cepat saat Gemini terkena limit RPM/RPD).
   - **Tier 3 (Extra Backup, Opsional):** OpenRouter `:free` models (cadangan jika Tier 1 & Tier 2 rate-limited).
   - **Tier 4 (Guaranteed Offline/Zero-Quota Fallback):** Deterministic Smart Regex Parser lokal (menjamin fitur catat transaksi seperti `"jajan sate 75k"` atau `"gaji 5jt"` tetap 100% berjalan meski seluruh API AI sedang limit/offline).
   - **Proteksi Kuota:** Per-IP Rate Limiter, validasi payload, kompresi gambar struk sisi client (`~150KB`), cache AI Insights/Critique (agar tidak hit API di setiap buka aplikasi), dan opsi **BYOK (Bring Your Own Key)** di Settings bagi power user.

---

## 2. Evaluasi Opsi AI Free-Tier & Router (Best Practice)

| Opsi | Cara Kerja | Kelebihan (Pros) | Kekurangan (Cons) | Kecocokan untuk Vercel |
| :--- | :--- | :--- | :--- | :--- |
| **9Router** | Proxy open-source self-hosted (`localhost:20128`) dengan multi-account rotation & RTK token compression | Bagus untuk coding assistant lokal (Claude Code, Cursor), mendukung rotasi akun | Butuh proses long-running / VPS 24/7 (tidak bisa jalan di Vercel Serverless stateless); rotasi multi-akun berisiko melanggar ToS provider untuk app publik | **Tidak Disarankan** untuk produksi di Vercel |
| **OpenRouter (`:free`)** | Satu endpoint OpenAI-compatible ke berbagai model gratis komunitas | 1 API key untuk banyak model; fallback mudah | Kuota harian/RPM ketat (sering `429` saat jam sibuk); variasi kualitas JSON & dukungan Vision OCR antar model gratis | **Cocok sebagai Tier 3 Backup** |
| **Official Free Tier (Gemini / Groq)** | Akses langsung API resmi Google AI Studio & Groq | Latensi rendah, `gemini-2.5-flash` sangat kuat untuk Vision OCR struk Indonesia & JSON mode | Punya batas RPM/RPD per project; single-provider bisa gagal saat spike traffic | **Sangat Cocok sebagai Tier 1 & 2** |
| **Built-in 4-Tier Resilient AI Router (Dipilih)** | Router ringan langsung di Vercel `/api/ai/*` menggabungkan Gemini → Groq → OpenRouter `:free` → Regex Parser | **Rp 0**, stateless (native Vercel), zero extra server/VPS, anti-downtime saat kena limit, tanpa risiko ToS multi-account | Perlu merapikan adapter 2–3 format response provider di backend | **Terbaik & Production-Ready** |

---

## 3. Prioritas 7 Fitur Baru (Paling Sulit / Rawan Error → Paling Mudah)

Urutan eksekusi disusun dari risiko teknis tertinggi lebih awal agar arsitektur inti stabil sebelum fitur turunan dibangun:

| Prioritas | Kode | Nama Fitur | Tingkat Risiko & Alasan Teknis |
| :---: | :---: | :--- | :--- |
| **P1** | `F-01` | **Guest Mode + Cloud Sync (Supabase Free Tier) & Backup/Restore `.json`** | **Paling Sulit / Rawan Error.** Melibatkan Auth, skema PostgreSQL + RLS, migrasi data lokal Guest → akun login tanpa duplikasi, dan resolusi konflik (*offline-first sync*). |
| **P2** | `F-02` | **Smart AI v2 (4-Tier Router, Multi-Transaksi 1 Chat, Auto-Compress Struk)** | **Tinggi.** Rawan error pada schema JSON AI, parsing nominal multi-item Rupiah, timeout serverless Vercel (10s), dan kompresi gambar canvas/bytes di Flutter Web sebelum upload. |
| **P3** | `F-03` | **Split Bill Nongkrong Terintegrasi Hutang/Piutang & Tombol "Tandai Lunas"** | **Menengah–Tinggi.** Rawan bug pembulatan pajak/diskon/service charge dan inkonsistensi saldo wallet saat piutang/hutang ditandai lunas. |
| **P4** | `F-04` | **Transaksi Berulang & Pengingat Tagihan (Recurring & Bills)** | **Menengah.** Rawan duplikasi generasi transaksi di akhir bulan (tanggal 29/30/31, zona waktu lokal) dan skema jadwal berulang. |
| **P5** | `F-05` | **Financial Health Score & Monthly FinPal Wrapped (Shareable Card)** | **Menengah–Rendah.** Perlu akurasi rumus agregasi (menghindari division-by-zero untuk user baru) serta rendering canvas/image export di Flutter Web. |
| **P6** | `F-06` | **Gamifikasi Retensi (Daily Tracking Streak & No-Spend Challenge)** | **Rendah–Menengah.** Perhitungan tanggal streak lokal & state challenge harian berbasis `SharedPreferences` + sync Supabase. |
| **P7** | `F-07` | **Privacy & Security Upgrade (App PIN Lock & Full Privacy Masking)** | **Paling Mudah.** Murni UI overlay, hashing PIN lokal (SHA-256 + salt), dan perluasan flag masking saldo pada widget nominal & chart. |

---

## 4. Roadmap Pengembangan Per Fase

- **Fase 0 — Duplikasi Aman, Setup Toolchain & IT Governance (`T-001` s/d `T-003`):**
  Duplikasi bersih ke `FInPalWallet-v2`, instalasi Node.js & Flutter lokal, verifikasi baseline, inisialisasi 5 dokumen engineering (`DEVELOPMENT_PLAN.md`, `TASK_BOARD.md`, `CHANGELOG.md`, `TEST_PLAN_AND_RESULTS.md`, `ERROR_LOG.md`).
- **Fase 1 — Migrasi Serverless Vercel & Free AI Gateway (`T-004` s/d `T-007`):**
  Hapus Datadog, k8s GCP, & Slay Mode; bangun Vercel Serverless API (`/api/health`, `/api/ai/chat`, `/api/ai/receipt`, `/api/ai/critique`) dengan 4-Tier AI Router + Rate Limiter + Unit/Integration Tests + GitHub Actions CI.
- **Fase 2 — Bug Fixing Kritis & Modularisasi Codebase (`T-008` s/d `T-010`):**
  Perbaiki semua bug `ERR-004` s/d `ERR-012` dengan regression tests wajib, rapikan `lib/main.dart` menjadi modul terpisah (`models/`, `services/`, `utils/`, `screens/`, `widgets/`), lengkapi PWA `manifest.json`.
- **Fase 3 — Implementasi 7 Fitur Baru Secara Iteratif (`T-011` s/d `T-017`):**
  Eksekusi berurutan dari P1 → P7. Setiap fitur wajib melalui siklus: *Design → Implement → Unit/Widget/API Test → E2E Check → Update `CHANGELOG.md`, `TEST_PLAN_AND_RESULTS.md`, dan `ERROR_LOG.md`*.
- **Fase 4 — Full QA, Security Audit & Go-Live Vercel (`T-018` s/d `T-020`):**
  Full regression test, audit keamanan (zero leaked secrets, RLS check, CORS, CSP), deployment produksi ke Vercel, dan verifikasi live URL.

---

## 5. Definition of Done (DoD) Tim IT

Sebuah task **hanya boleh ditandai `DONE`** jika seluruh syarat berikut terpenuhi:
1. Kode bersih, modular, lolos linter (`flutter analyze` / `tsc --noEmit`), dan tidak ada secret hardcoded.
2. Seluruh unit test, widget test, dan/atau API integration test yang relevan lulus **100%**.
3. `TASK_BOARD.md` diperbarui ke status `DONE`.
4. `CHANGELOG.md` diperbarui dengan ringkasan perubahan.
5. `TEST_PLAN_AND_RESULTS.md` diperbarui dengan ID test case dan bukti hasil eksekusi terbaru.
6. Jika ditemukan error atau bug selama pengerjaan/testing, **wajib dicatat di `ERROR_LOG.md`** lengkap dengan Root Cause Analysis (alasan kenapa error terjadi), perbaikan, dan regression test-nya.
