-- FinPal Wallet v2 — Supabase Free Tier Schema & Row Level Security (RLS)
-- Jalankan seluruh script ini di Supabase Dashboard -> SQL Editor.

create table if not exists public.finpal_vaults (
  user_id uuid primary key references auth.users (id) on delete cascade,
  schema_version integer not null default 2,
  updated_at timestamptz not null default now(),
  device_id text not null default '',
  payload jsonb not null default '{}'::jsonb
);

create or replace function public.update_finpal_vaults_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_finpal_vaults_updated_at on public.finpal_vaults;

create trigger trg_finpal_vaults_updated_at
  before update on public.finpal_vaults
  for each row
  execute function public.update_finpal_vaults_updated_at();

alter table public.finpal_vaults enable row level security;

drop policy if exists "finpal_vaults_select_own" on public.finpal_vaults;
create policy "finpal_vaults_select_own"
  on public.finpal_vaults
  for select
  using (auth.uid() = user_id);

drop policy if exists "finpal_vaults_insert_own" on public.finpal_vaults;
create policy "finpal_vaults_insert_own"
  on public.finpal_vaults
  for insert
  with check (auth.uid() = user_id);

drop policy if exists "finpal_vaults_update_own" on public.finpal_vaults;
create policy "finpal_vaults_update_own"
  on public.finpal_vaults
  for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "finpal_vaults_delete_own" on public.finpal_vaults;
create policy "finpal_vaults_delete_own"
  on public.finpal_vaults
  for delete
  using (auth.uid() = user_id);
