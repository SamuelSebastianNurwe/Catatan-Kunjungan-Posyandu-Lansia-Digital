-- Jalankan sekali di Supabase > SQL Editor
create table if not exists public.kunjungan_posyandu (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id uuid not null,
  judul text not null,          -- inisial warga
  isi text not null,            -- hasil pemeriksaan / tensi
  kategori text not null check (kategori in ('Ibu Hamil', 'Balita', 'Lansia')),
  waktu text not null,          -- YYYY-MM-DD HH:mm waktu kunjungan
  deleted boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

alter table public.kunjungan_posyandu enable row level security;

create policy "Kader membaca kunjungan sendiri"
  on public.kunjungan_posyandu for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Kader menambah kunjungan sendiri"
  on public.kunjungan_posyandu for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Kader mengubah kunjungan sendiri"
  on public.kunjungan_posyandu for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
