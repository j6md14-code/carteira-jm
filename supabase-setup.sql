-- Carteira João Matheus — configuração mínima da tabela principal no Supabase.
-- Script idempotente: pode ser executado novamente sem apagar registros.
-- IMPORTANTE: este arquivo configura apenas public.registros. Não provisiona
-- fotos, WhatsApp, Storage, Edge Functions nem as tabelas auxiliares do CRM.

create table if not exists public.registros (
  user_id       uuid         not null default auth.uid() references auth.users (id) on delete cascade,
  id            text         not null,
  colecao       text         not null,
  dados         jsonb        not null default '{}'::jsonb,
  atualizado_em timestamptz not null default now(),
  primary key (user_id, id)
);

-- Mantém a lista de coleções compatível com o CRM atual.
-- Antes de substituir a constraint, interrompe com mensagem clara se houver
-- alguma coleção inesperada; nenhum dado é removido ou convertido.
do $$
begin
  if exists (
    select 1
    from public.registros
    where colecao not in ('leads', 'imoveis', 'gastos', 'config', 'vendas')
  ) then
    raise exception 'Há valores de colecao fora da lista suportada. Revise os registros antes de atualizar a constraint.';
  end if;

  alter table public.registros
    drop constraint if exists registros_colecao_check;

  alter table public.registros
    add constraint registros_colecao_check
    check (colecao in ('leads', 'imoveis', 'gastos', 'config', 'vendas'));
end
$$;

create index if not exists registros_colecao_idx
  on public.registros (user_id, colecao);

-- Segurança: cada usuário autenticado só acessa as linhas do próprio user_id.
alter table public.registros enable row level security;

drop policy if exists "dono le"     on public.registros;
drop policy if exists "dono cria"   on public.registros;
drop policy if exists "dono altera" on public.registros;
drop policy if exists "dono apaga"  on public.registros;

create policy "dono le"
  on public.registros for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "dono cria"
  on public.registros for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "dono altera"
  on public.registros for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "dono apaga"
  on public.registros for delete to authenticated
  using ((select auth.uid()) = user_id);

revoke all on public.registros from anon;
grant select, insert, update, delete on public.registros to authenticated;

-- Publica a tabela no Realtime somente se ainda não estiver publicada.
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'registros'
  ) then
    alter publication supabase_realtime add table public.registros;
  end if;
end
$$;
