-- Auto System v2.0 - Supabase Postgres Schema
-- Safe to run multiple times (idempotent).
-- Each user enters their OWN Supabase URL + Anon Key in the app -> 0 Rs central cost & complete data isolation.

create extension if not exists "pgcrypto";

-- 1) Create all core tables with per-user Row Level Security (RLS)
do $$
declare
  t text;
begin
  foreach t in array array[
    'users',
    'brand_settings',
    'keys',
    'ideas',
    'videos',
    'posts',
    'dms',
    'comments',
    'clients',
    'offers',
    'reports',
    'schedules'
  ] loop
    execute format($f$
      create table if not exists public.%I (
        id bigint generated always as identity primary key,
        user_id uuid not null default auth.uid() references auth.users on delete cascade,
        data jsonb not null default '{}'::jsonb,
        status text not null default 'pending',
        created_at timestamptz not null default now(),
        updated_at timestamptz not null default now()
      )
    $f$, t);

    execute format('alter table public.%I enable row level security', t);

    if not exists (
      select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = 'own_rows'
    ) then
      execute format(
        'create policy own_rows on public.%I for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid())',
        t
      );
    end if;

    execute format('grant select, insert, update, delete on public.%I to authenticated, service_role', t);
    execute format('create index if not exists %I on public.%I (user_id, created_at desc)', t || '_user_created_idx', t);
  end loop;
end $$;

-- 2) Extended columns & uniqueness constraints
alter table public.users add column if not exists email text;
alter table public.users add column if not exists role text not null default 'user';
create unique index if not exists users_user_id_uniq on public.users (user_id);

alter table public.brand_settings add column if not exists style jsonb not null default '{}'::jsonb;
alter table public.brand_settings add column if not exists voice_sample_url text;
create unique index if not exists brand_settings_user_id_uniq on public.brand_settings (user_id);

create unique index if not exists schedules_user_id_uniq on public.schedules (user_id);

alter table public.keys add column if not exists name text;
alter table public.keys add column if not exists value text;
alter table public.keys add column if not exists is_connected boolean not null default false;
alter table public.keys add column if not exists last_checked_at timestamptz;
create unique index if not exists keys_user_name_uniq on public.keys (user_id, name);

alter table public.ideas add column if not exists score integer default 0;
alter table public.ideas add column if not exists platform_hint text;

alter table public.videos add column if not exists idea_id bigint references public.ideas(id) on delete set null;
alter table public.videos add column if not exists video_url text;
alter table public.videos add column if not exists ai_suggestions jsonb not null default '[]'::jsonb;

alter table public.posts add column if not exists video_id bigint references public.videos(id) on delete set null;
alter table public.posts add column if not exists platform text;
alter table public.posts add column if not exists scheduled_for timestamptz;
alter table public.posts add column if not exists external_post_id text;

alter table public.dms add column if not exists platform text not null default 'instagram';
alter table public.dms add column if not exists sender_name text;
alter table public.dms add column if not exists sender_handle text;
alter table public.dms add column if not exists message_text text;
alter table public.dms add column if not exists reply_text text;
alter table public.dms add column if not exists tag text not null default 'general'; -- general | client | offer

alter table public.comments add column if not exists platform text not null default 'instagram';
alter table public.comments add column if not exists author_name text;
alter table public.comments add column if not exists comment_text text;
alter table public.comments add column if not exists reply_text text;
alter table public.comments add column if not exists tag text not null default 'general'; -- general | client | offer

alter table public.clients add column if not exists source text; -- dm | comment
alter table public.clients add column if not exists platform text;
alter table public.clients add column if not exists summary text;

alter table public.offers add column if not exists source text;
alter table public.offers add column if not exists platform text;
alter table public.offers add column if not exists details text;
alter table public.offers add column if not exists urgent_notified boolean not null default false;

alter table public.reports add column if not exists report_date date not null default current_date;
create unique index if not exists reports_user_date_uniq on public.reports (user_id, report_date);

-- 3) Automatic updated_at trigger
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

do $$
declare t text;
begin
  foreach t in array array[
    'users','brand_settings','keys','ideas','videos','posts','dms','comments','clients','offers','reports','schedules'
  ] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_set_updated_at') then
      execute format(
        'create trigger %I before update on public.%I for each row execute function public.set_updated_at()',
        t || '_set_updated_at', t
      );
    end if;
  end loop;
end $$;
