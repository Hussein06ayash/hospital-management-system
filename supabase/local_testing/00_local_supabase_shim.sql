-- LOCAL TESTING ONLY. Do not run on Supabase.
-- Recreates the minimum pieces of the Supabase platform that the project scripts
-- depend on (auth.users, auth.uid(), the anon/authenticated roles and Supabase's
-- default privileges) so the scripts can be executed on a plain PostgreSQL server.

do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin bypassrls; end if;
end $$;

create schema if not exists auth;
create table if not exists auth.users (
    id uuid primary key,
    email text unique
);

-- Supabase reads the signed-in user's id from the request JWT; here it is a session setting.
create or replace function auth.uid()
returns uuid
language sql
stable
as $$
    -- Same definition as Supabase: PostgREST v10+ sets request.jwt.claims (JSON);
    -- the older request.jwt.claim.sub setting is still accepted for psql tests.
    select coalesce(
        nullif(current_setting('request.jwt.claim.sub', true), ''),
        (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')
    )::uuid
$$;

grant usage on schema auth to anon, authenticated;
grant execute on function auth.uid() to anon, authenticated;
grant usage on schema public to anon, authenticated, service_role;

-- Supabase grants these by default on objects created in the public schema.
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to anon, authenticated, service_role;
alter default privileges in schema public grant all on functions to anon, authenticated, service_role;
