begin;

create table public.stok_pangan (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid()
    references auth.users(id) on delete cascade,
  nama_bahan text not null
    check (char_length(btrim(nama_bahan)) between 1 and 100),
  jumlah numeric(10, 2) not null
    check (jumlah > 0),
  status_pakai text not null
    check (char_length(btrim(status_pakai)) between 1 and 50),
  tanggal_kadaluarsa date not null,
  created_at timestamptz not null default now()
);

create index stok_pangan_user_id_idx on public.stok_pangan (user_id);

alter table public.stok_pangan enable row level security;
revoke all on public.stok_pangan from public, anon, authenticated;
grant select, delete on public.stok_pangan to authenticated;
grant insert (nama_bahan, jumlah, status_pakai, tanggal_kadaluarsa),
  update (nama_bahan, jumlah, status_pakai, tanggal_kadaluarsa)
  on public.stok_pangan to authenticated;

create policy stok_pangan_baca on public.stok_pangan
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy stok_pangan_tambah on public.stok_pangan
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy stok_pangan_ubah on public.stok_pangan
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy stok_pangan_hapus on public.stok_pangan
  for delete to authenticated
  using ((select auth.uid()) = user_id);

commit;
