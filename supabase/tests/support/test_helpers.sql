-- Tiny assertion framework used by supabase/tests/database/*.sql.
-- Each test file runs inside BEGIN ... ROLLBACK and calls tests.finish(),
-- which raises if any assertion in the file failed.

create schema if not exists tests;
grant usage on schema tests to anon, authenticated, service_role;

create table if not exists tests.results (
  id bigserial primary key,
  name text not null,
  ok boolean not null,
  detail text
);
grant all on tests.results to anon, authenticated, service_role;
grant usage on sequence tests.results_id_seq to anon, authenticated, service_role;

create or replace function tests.record(p_ok boolean, p_name text, p_detail text default null)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into tests.results (name, ok, detail) values (p_name, p_ok, p_detail);
  if p_ok then
    raise notice 'ok - %', p_name;
  else
    raise warning 'not ok - % %', p_name, coalesce('(' || p_detail || ')', '');
  end if;
  return p_ok;
end
$$;

create or replace function tests.ok(p_condition boolean, p_name text)
returns boolean
language sql
as $$
  select tests.record(coalesce(p_condition, false), p_name,
    case when p_condition is null then 'condition was NULL' end)
$$;

create or replace function tests.eq(p_actual anyelement, p_expected anyelement, p_name text)
returns boolean
language sql
as $$
  select tests.record(p_actual is not distinct from p_expected, p_name,
    format('expected %s, got %s', p_expected, p_actual))
$$;

-- Executes p_sql with the caller's role and expects it to fail.
create or replace function tests.throws(
  p_sql text,
  p_name text,
  p_errcode text default null,
  p_message_like text default null
)
returns boolean
language plpgsql
as $$
declare
  v_state text;
  v_message text;
begin
  begin
    execute p_sql;
  exception when others then
    get stacked diagnostics v_state = returned_sqlstate, v_message = message_text;
    if (p_errcode is null or v_state = p_errcode)
       and (p_message_like is null or v_message like p_message_like) then
      return tests.record(true, p_name);
    end if;
    return tests.record(false, p_name, format('raised %s: %s', v_state, v_message));
  end;
  return tests.record(false, p_name, 'statement succeeded');
end
$$;

-- Executes p_sql with the caller's role and expects it to succeed.
create or replace function tests.lives(p_sql text, p_name text)
returns boolean
language plpgsql
as $$
declare
  v_state text;
  v_message text;
begin
  execute p_sql;
  return tests.record(true, p_name);
exception when others then
  get stacked diagnostics v_state = returned_sqlstate, v_message = message_text;
  return tests.record(false, p_name, format('raised %s: %s', v_state, v_message));
end
$$;

-- Executes a DML statement and checks how many rows it affected. Useful for
-- RLS, which silently filters UPDATE/DELETE instead of raising.
create or replace function tests.affects(p_sql text, p_expected integer, p_name text)
returns boolean
language plpgsql
as $$
declare
  v_count integer;
  v_state text;
  v_message text;
begin
  execute p_sql;
  get diagnostics v_count = row_count;
  return tests.record(v_count = p_expected, p_name,
    format('expected %s rows, got %s', p_expected, v_count));
exception when others then
  get stacked diagnostics v_state = returned_sqlstate, v_message = message_text;
  return tests.record(false, p_name, format('raised %s: %s', v_state, v_message));
end
$$;

create or replace function tests.create_user(p_email text, p_display_name text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at)
  values (
    gen_random_uuid(),
    p_email,
    jsonb_build_object('display_name', coalesce(p_display_name, split_part(p_email, '@', 1))),
    now()
  )
  returning id into v_id;
  return v_id;
end
$$;

-- Sets the JWT claims PostgREST would set. Follow with `set role authenticated`.
create or replace function tests.login(p_user uuid, p_aal text default 'aal1')
returns void
language sql
as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated', 'aal', p_aal)::text, false);
  select set_config('request.jwt.claim.sub', p_user::text, false);
$$;

create or replace function tests.login_service()
returns void
language sql
as $$
  select set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, false);
  select set_config('request.jwt.claim.sub', '', false);
$$;

-- Named ids shared between statements of a test file (session GUCs).
create or replace function tests.set_id(p_name text, p_id uuid)
returns uuid
language sql
as $$
  select set_config('tests.' || p_name, p_id::text, false)::uuid
$$;

create or replace function tests.id(p_name text)
returns uuid
language sql
stable
as $$
  select current_setting('tests.' || p_name)::uuid
$$;

-- Creates an approved company with a valid license, bypassing the review
-- workflow (setup helper; runs as the database owner).
create or replace function tests.create_approved_company(p_owner uuid, p_slug text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  insert into public.companies (slug, name_en, country_id, owner_id, created_by, status, approved_at, license_expires_at, phone, email)
  values (p_slug, initcap(replace(p_slug, '-', ' ')), (select id from public.countries where code = 'KW'),
          p_owner, p_owner, 'approved', now(), now() + interval '1 year', '+96550000000', p_slug || '@example.com')
  returning id into v_id;
  return v_id;
end
$$;

-- Creates and publishes a listing as the database owner (setup helper).
create or replace function tests.create_live_listing(
  p_owner uuid,
  p_title text,
  p_category_slug text default 'miscellaneous',
  p_company uuid default null,
  p_price numeric default 100
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  insert into public.listings (owner_id, company_id, category_id, country_id, title, description, price_kwd,
                               status, published_at, ranked_at, expires_at)
  values (p_owner, p_company, (select id from public.categories where slug = p_category_slug),
          (select id from public.countries where code = 'KW'), p_title, 'Description of ' || p_title, p_price,
          'active', now(), now(), now() + interval '7 days')
  returning id into v_id;
  return v_id;
end
$$;

create or replace function tests.put_object(p_bucket text, p_name text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into storage.objects (bucket_id, name, owner_id) values (p_bucket, p_name, null)
  on conflict (bucket_id, name) do nothing;
$$;

create or replace function tests.logout()
returns void
language sql
as $$
  select set_config('request.jwt.claims', json_build_object('role', 'anon')::text, false);
  select set_config('request.jwt.claim.sub', '', false);
$$;

create or replace function tests.finish()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total integer;
  v_failed integer;
begin
  select count(*), count(*) filter (where not ok) into v_total, v_failed from tests.results;
  if v_failed > 0 then
    raise exception 'TEST FILE FAILED: % of % assertions failed', v_failed, v_total;
  end if;
  raise notice 'SUMMARY: % assertions passed', v_total;
end
$$;

grant execute on all functions in schema tests to anon, authenticated, service_role;
