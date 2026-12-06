# Panduan Setup Supabase Free Tier (Rp 0 / Bulan) — FInPalWallet-v2

FInPalWallet-v2 mendukung **Guest Mode (Offline-First)** tanpa login, plus **Cloud Sync opsional** menggunakan Supabase Free Tier (Auth + PostgreSQL 500MB + Row Level Security).

## Langkah Setup (~2 Menit)

1. **Buat Project Supabase Gratis:**
   - Buka https://supabase.com/dashboard → **New Project** (pilih paket **Free** — Rp 0, tanpa kartu kredit, region disarankan **Singapore**).
2. **Jalankan Skema SQL & RLS:**
   - Di dashboard Supabase, buka menu **SQL Editor** → **New query**.
   - Salin seluruh isi file `supabase/schema.sql` dan klik **Run**.
   - Pastikan tabel `public.finpal_vaults` dan kebijakan RLS (`auth.uid() = user_id`) terbuat tanpa error.
3. **Ambil Project URL & Anon Public Key:**
   - Buka **Project Settings → API**.
   - Salin **Project URL** (`https://xxxx.supabase.co`) dan **anon public key** *(jangan gunakan `service_role` key di frontend/public config!)*.
4. **Pasang ke Environment Variables:**
   - **Lokal:** isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` di file `.env`.
   - **Vercel:** buka **Project Settings → Environment Variables** di Vercel, tambahkan `SUPABASE_URL` dan `SUPABASE_ANON_KEY`, lalu **Redeploy**.
5. **Pengaturan Auth (Opsional untuk Login Langsung):**
   - Jika ingin user langsung login setelah Sign Up tanpa verifikasi email dulu, buka **Authentication → Providers → Email** di Supabase dan nonaktifkan *Confirm email* (opsional, untuk testing cepat).
