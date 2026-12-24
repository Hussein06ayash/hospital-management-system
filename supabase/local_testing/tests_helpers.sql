-- tests_helpers.sql - LOCAL TESTING ONLY (never run on Supabase).
-- Small assertion functions used by the test scripts. Each one runs a statement
-- and prints one line: PASS or FAIL, the test label, and what happened.
-- They run with the rights of the current role, so row-level security and
-- GRANT/REVOKE apply exactly as they would for that user.

create schema if not exists test;
grant usage on schema test to public;

-- The statement must be stopped; `expected` is an SQLSTATE code or a phrase
-- of the message, so a test only passes when it is stopped for the right reason.
create or replace function test.blocked(label text, what text, stmt text, expected text)
returns text language plpgsql as $$
begin
    execute stmt;
    return format('FAIL  %s  %s  (it was accepted)', label, what);
exception when others then
    if sqlstate = expected or sqlerrm ilike '%' || expected || '%' then
        return format('PASS  %s  %s  [stopped: %s]', label, what, sqlerrm);
    end if;
    return format('FAIL  %s  %s  (stopped for another reason: %s)', label, what, sqlerrm);
end $$;

-- The statement must succeed.
create or replace function test.allowed(label text, what text, stmt text)
returns text language plpgsql as $$
begin
    execute stmt;
    return format('PASS  %s  %s', label, what);
exception when others then
    return format('FAIL  %s  %s  (%s)', label, what, sqlerrm);
end $$;

-- The query's first value must equal `expected`.
create or replace function test.equals(label text, what text, query text, expected text)
returns text language plpgsql as $$
declare
    actual text;
begin
    execute query into actual;
    if actual is not distinct from expected then
        return format('PASS  %s  %s  [%s]', label, what, actual);
    end if;
    return format('FAIL  %s  %s  (expected %s, got %s)', label, what, expected, actual);
exception when others then
    return format('FAIL  %s  %s  (%s)', label, what, sqlerrm);
end $$;

grant execute on all functions in schema test to public;
