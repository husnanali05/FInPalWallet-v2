# Changelog — FInPalWallet-v2

Semua perubahan signifikan pada project ini dicatat mengikuti format [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/) dan [Semantic Versioning](https://semver.org/).

---

## [2.0.0-dev] - Unreleased (Fase 0: Governance & Baseline)

### Added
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
