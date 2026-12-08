# Panduan Deployment Production ke Vercel (`Rp 0 / bulan`)

Panduan ini menyiapkan `FInPalWallet-v2` agar berjalan penuh (Flutter Web PWA + Vercel Serverless `/api/*`) di **Vercel Hobby Plan (Gratis)**.

---

## Prasyarat

1. Seluruh commit terbaru sudah di-push ke repository GitHub: `https://github.com/husnanali05/FInPalWallet-v2` (branch `main`).
2. Jika mengaktifkan Cloud Sync: proyek Supabase sudah dibuat dan script [`supabase/schema.sql`](../supabase/schema.sql) sudah dijalankan di **SQL Editor** Supabase Dashboard (lihat [`SUPABASE_SETUP.md`](SUPABASE_SETUP.md)).

---

## Langkah 1 — Import Proyek ke Vercel

1. Buka [https://vercel.com/new](https://vercel.com/new) dan masuk menggunakan akun GitHub Anda.
2. Pilih **Import Git Repository** → cari dan klik **Import** pada **`husnanali05/FInPalWallet-v2`**.
3. Pada bagian **Build & Output Settings**, pastikan Vercel membaca [`vercel.json`](../vercel.json):
   - **Framework Preset:** `Other`
   - **Build Command:** `bash scripts/vercel-build.sh`
   - **Output Directory:** `build/web`
   - **Install Command:** `npm ci` (otomatis untuk fungsi TypeScript di `api/*.ts`).

---

## Langkah 2 — Isi Environment Variables

Tambahkan variable berikut di halaman **Settings → Environment Variables** Vercel (centang *Production* dan *Preview*):

| Name | Wajib? | Nilai / Sumber | Catatan |
| :--- | :---: | :--- | :--- |
| `GEMINI_API_KEY` | Disarankan | Google AI Studio Key | Tier 1 AI (Text + Vision struk) |
| `GROQ_API_KEY` | Opsional | Groq Console Key | Tier 2 Fast Backup AI |
| `OPENROUTER_API_KEY` | Opsional | OpenRouter Key | Tier 3 Free-Model Backup |
| `SUPABASE_URL` | Opsional* | URL proyek Supabase (mis. `https://xxxx.supabase.co`) | Diperlukan jika Cloud Sync aktif |
| `SUPABASE_ANON_KEY` | Opsional* | Publishable / `anon` key Supabase | Aman dikirim via `/api/config` |
| `ALLOWED_ORIGINS` | Opsional | Kosongkan jika same-origin `.vercel.app` | Atau isi domain custom dipisah koma |

> **Peringatan Keamanan:** **JANGAN PERNAH** memasukkan `SUPABASE_SERVICE_ROLE_KEY` ke Vercel Environment Variables proyek frontend/serverless ini. Mode Tamu (*Guest Mode*) dan parser lokal Tier 4 tetap berfungsi 100% walaupun key opsional dikosongkan.

Klik **Deploy** dan tunggu proses build Flutter Web + Serverless selesai (~3–5 menit pada build pertama).

---

## Langkah 3 — Daftarkan URL Vercel di Supabase Auth (Jika Pakai Cloud Sync)

1. Salin URL produksi Vercel Anda (misal `https://finpal-wallet-v2.vercel.app`).
2. Buka **Supabase Dashboard → Authentication → URL Configuration**.
3. Isi **Site URL** dengan URL Vercel Anda dan tambahkan `https://<project>.vercel.app/**` ke **Redirect URLs**, lalu klik **Save**.

---

## Langkah 4 — Verifikasi Live Post-Deploy (`TC-402`)

Setelah status deployment **Ready**:

```bash
# Ganti URL dengan domain Vercel produksi Anda
APP_URL="https://<project>.vercel.app"

curl -i "${APP_URL}/api/health"
curl -i "${APP_URL}/api/config"
curl -X POST "${APP_URL}/api/ai/chat" \
  -H "Content-Type: application/json" \
  -d '{"message":"beli kopi 25k sama parkir 5rb","language":"id"}'
```

Pastikan:
- Halaman utama `${APP_URL}` terbuka bersih di browser desktop & HP (`375x812`) tanpa error konsol.
- `/api/health` mengembalikan `200 OK` dan header keamanan (`X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`).
- `/api/ai/chat` mengembalikan 2 transaksi (`25000` dan `5000`).
- `/api/config` hanya mengembalikan `supabaseUrl` & `supabaseAnonKey` publik (nol kebocoran AI/service key).
