-- Rode no Supabase: SQL Editor > New query
create table public.admins (user_id uuid primary key references auth.users on delete cascade);
alter table public.admins enable row level security;
create function public.is_admin() returns boolean language sql security definer set search_path='' stable
as $$ select exists(select 1 from public.admins where user_id = auth.uid()) $$;

create table public.pacientes (
  id uuid primary key default gen_random_uuid(),
  nome text not null, telefone text, nascimento date,
  alertas text, observacoes text,
  aceita_whatsapp boolean not null default true,
  criado_em timestamptz not null default now());
create table public.consultas (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes,
  inicio timestamptz not null, motivo text,
  status text not null default 'marcada' check (status in ('marcada','confirmada','compareceu','faltou','cancelada')));
create table public.prontuario (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes,
  data date not null default current_date,
  procedimento text not null, anotacoes text,
  retorno_em date, retorno_feito boolean not null default false);
create index on public.consultas (inicio);
create index on public.consultas (paciente_id);
create index on public.prontuario (paciente_id);
create index on public.prontuario (retorno_em) where not retorno_feito;

do $$ declare t text; begin
  foreach t in array array['pacientes','consultas','prontuario'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy equipe on public.%I for all to authenticated using (public.is_admin()) with check (public.is_admin())', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;

insert into storage.buckets (id, name, public) values ('exames','exames',false);
create policy exames_equipe on storage.objects for all to authenticated
  using (bucket_id='exames' and public.is_admin())
  with check (bucket_id='exames' and public.is_admin());

('maiconcruzsilva98@gmail.com','anateixeirasilva367@gmail.com');
