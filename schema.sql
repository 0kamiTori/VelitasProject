begin;

create table if not exists public.velitas (
  id uuid primary key default gen_random_uuid(),
  autor text not null default 'Anónimo'
    check (char_length(autor) between 1 and 40),
  mensaje text check (char_length(mensaje) <= 180),
  tipo text not null check (tipo in ('vela', 'farol')),
  color text not null check (color in ('blanca', 'dorada', 'roja', 'azul', 'verde')),
  es_publico boolean not null default true,
  pos_x numeric not null check (pos_x between 5 and 95),
  pos_y numeric not null check (pos_y between 12 and 88),
  created_at timestamptz not null default now(),
  constraint velitas_mensaje_privado_nulo check (es_publico or mensaje is null)
);

create index if not exists velitas_recientes_idx on public.velitas (created_at desc, id desc);

alter table public.velitas enable row level security;
revoke all on table public.velitas from public, anon, authenticated;
grant select on table public.velitas to anon;
grant insert (id, autor, mensaje, tipo, color, es_publico, pos_x, pos_y)
  on table public.velitas to anon;

drop policy if exists velitas_select_anon on public.velitas;
create policy velitas_select_anon on public.velitas for select to anon using (true);

drop policy if exists velitas_insert_anon on public.velitas;
create policy velitas_insert_anon on public.velitas for insert to anon with check (
  char_length(autor) between 1 and 40
  and (mensaje is null or char_length(mensaje) <= 180)
  and (es_publico or mensaje is null)
);

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'velitas'
  ) then
    alter publication supabase_realtime add table public.velitas;
  end if;
end
$$;

commit;
