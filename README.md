# FinPal Wallet v2 (`FInPalWallet-v2`)

Asisten & pencatat keuangan pribadi Gen-Z berbasis **Flutter Web + Vercel Serverless + 4-Tier Resilient AI Router + Supabase Free Tier** yang dirancang untuk berjalan dengan biaya operasional **Rp 0 / bulan**.

---

## Arsitektur Rp 0 / Bulan

| Layer | Teknologi | Keterangan |
| :--- | :--- | :--- |
| **Frontend & PWA** | Flutter Web (`build/web`) | SPA responsif + PWA manifest (`FinPal Wallet`), bahasa ID & EN, Dark/Light theme |
| **Serverless API** | Vercel Serverless Functions (`api/*.ts`) | Endpoint `/api/health`, `/api/config`, `/api/ai/chat`, `/api/ai/receipt`, `/api/ai/critique` |
| **4-Tier AI Router** | Gemini Free → Groq Free → OpenRouter `:free` → Local Regex Parser | Anti-downtime saat kuota/RPM limit; tetap jalan offline untuk catat transaksi cepat |
| **Database & Auth** | Guest Mode (Offline-First) + Supabase Free Tier | PostgreSQL + Row Level Security (`supabase/schema.sql`) & Export/Import file `.json` |
| **Security Headers** | `vercel.json` + Local PIN Security | `X-Content-Type-Options`, `X-Frame-Options`, `Permissions-Policy`, salted SHA-256 PIN |

---

## Fitur Utama (Fase 1–3)

1. **P1 — Guest Mode, Cloud Sync & Backup `.json`:** Langsung pakai tanpa wajib login; sinkronisasi opsional ke Supabase Auth + PostgreSQL RLS (`VaultSnapshot` v2 merge tanpa duplikasi), plus unduh/restore backup `.json` (termasuk kompatibilitas kode Base64 v1).
2. **P2 — Smart AI v2:** Ekstraksi **multi-transaksi dalam 1 pesan chat** (mis. *"beli kopi 25k sama parkir 5rb"*), auto-kompresi foto struk sisi client (~150 KB / 1024 px), dan badge indikator sumber provider AI (`🔑 BYOK`, `⚡ Gemini`, `🚀 Groq`, `🌐 OpenRouter`, `🧠 Smart Offline`).
3. **P3 — Split Bill Nongkrong & Pelunasan Wallet:** Bagi rata / per item dengan diskon (`Rp`/`%`), service charge, pajak/PB1, pembulatan Hamilton bebas selisih, salin rincian ke clipboard, dan integrasi **Hutang/Piutang → Tandai Lunas ke Wallet**.
4. **P4 — Transaksi Berulang & Pengingat Tagihan:** Jadwal harian/mingguan/bulanan/tahunan dengan `anchorDay` (aman untuk tgl 29–31 & tahun kabisat), ID transaksi deterministik anti-duplikasi, dan banner tagihan jatuh tempo/segera di Beranda.
5. **P5 — Financial Health Score (0–100) & Monthly FinPal Wrapped:** Skor 4 pilar (*Rasio Tabungan*, *Disiplin Anggaran*, *Keamanan Hutang*, *Konsistensi & Cadangan*) bebas error pada user kosong, persona bulanan, salin ringkasan, dan unduh kartu **PNG**.
6. **P6 — Gamifikasi Retensi:** *Daily Tracking Streak*, tombol *Check-In Hari Tanpa Jajan*, *No-Spend Challenge* (1/3/7 hari dengan pengecualian kebutuhan esensial), dan 5 lencana pencapaian.
7. **P7 — Privasi & Keamanan:** **App PIN Lock** (4–6 digit dengan random salt + 1.000-round SHA-256 lokal + *lockout* 30 detik setelah 5x salah) dan **Full Privacy Masking** (`Rp ••••••` / `••••`) di seluruh layar.

---

## Struktur Direktori

```text
├── api/                     # Vercel Serverless Functions + 4-Tier AI Router (_lib/)
├── docs/
│   ├── SUPABASE_SETUP.md    # Panduan setup database Supabase Free Tier
│   ├── VERCEL_DEPLOYMENT.md # Panduan deploy production ke Vercel (Rp 0/bulan)
│   └── engineering/         # Governance: DEVELOPMENT_PLAN, TASK_BOARD, CHANGELOG, TEST_PLAN, ERROR_LOG
├── lib/
│   ├── models/              # Domain models (Transaction, Account, Savings, RecurringRule, Gamification)
│   ├── screens/             # Layar fitur modular (SplitBill, HutangPiutang, RecurringBills, Wrapped, Gamification, PinLock, CloudSync, dll.)
│   ├── services/            # AiService & SupabaseSyncService
│   ├── utils/               # Calculators, Schedulers, PinSecurity, AmountParser, StorageGuard, Formatters
│   ├── widgets/             # Reusable widgets & CustomPainters
│   └── main.dart            # App chassis & navigasi 4 tab
├── scripts/vercel-build.sh  # Build script Flutter Web untuk Vercel
├── supabase/schema.sql      # Skema tabel & Row Level Security (RLS)
├── test/                    # Flutter unit & widget tests (68 tests)
├── tests/backend/           # Backend TypeScript unit & API tests (19 tests)
├── server.ts                # Express runner lokal/portabel membungkus handler /api/* + build/web
└── vercel.json              # Konfigurasi routing, fungsi serverless, & HTTP security headers
```

---

## Pengembangan & Pengujian Lokal

```bash
# 1. Backend typecheck, unit/API tests, & bundle build
npm ci
npm run typecheck
npm test
npm run build

# 2. Flutter static analysis, tests, & Web release build
flutter pub get
flutter analyze
flutter test
flutter build web --release --no-tree-shake-icons

# 3. Jalankan full-stack lokal (SPA + Serverless API) di http://localhost:3000
cp .env.example .env   # isi GEMINI_API_KEY / SUPABASE_URL / SUPABASE_ANON_KEY (opsional)
PORT=3000 node dist/server.cjs
```

---

## Dokumentasi Lanjutan

- [Panduan Setup Supabase Free Tier](docs/SUPABASE_SETUP.md)
- [Panduan Deploy Production ke Vercel](docs/VERCEL_DEPLOYMENT.md)
- [Papan Tugas Engineering](docs/engineering/TASK_BOARD.md)
- [Riwayat Rilis & Perubahan](docs/engineering/CHANGELOG.md)
- [Hasil Uji & QA](docs/engineering/TEST_PLAN_AND_RESULTS.md)
