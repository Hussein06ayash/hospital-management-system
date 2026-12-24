-- =====================================================================
-- Hospital Management Database System
-- 07_security.sql - row-level security, GRANT/REVOKE, staff approval,
--                   read-only account demo and SQL-injection demo
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Access to the private helper schema (from the original setup script)
-- ---------------------------------------------------------------------
revoke all on function private.is_active_staff() from public;
revoke all on function private.is_admin() from public;
grant usage on schema private to authenticated;
grant execute on function private.is_active_staff() to authenticated;
grant execute on function private.is_admin() to authenticated;
-- Called inside the admission triggers, which run as the signed-in user.
grant execute on function private.refresh_room_status(text) to authenticated;
-- ---------------------------------------------------------------------
-- 2. Row-level security, policies and GRANT/REVOKE (original setup script)
--    anon (not signed in): no privileges at all.
--    authenticated: table privileges, but RLS only returns rows when
--    private.is_active_staff() is true for auth.uid().
-- ---------------------------------------------------------------------
alter table public.staff_profiles enable row level security;
alter table public.department enable row level security;
alter table public.doctor enable row level security;
alter table public.patient enable row level security;
alter table public.room enable row level security;
alter table public.appointment enable row level security;
alter table public.admission enable row level security;
alter table public.medical_record enable row level security;
alter table public.prescription enable row level security;
alter table public.medication enable row level security;
alter table public.prescription_item enable row level security;
alter table public.bill enable row level security;
alter table public.payment enable row level security;

create policy staff_profile_self_read on public.staff_profiles
for select to authenticated
using (user_id = (select auth.uid()));

create policy active_staff_department_access on public.department
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_doctor_access on public.doctor
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_patient_access on public.patient
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_room_access on public.room
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_appointment_access on public.appointment
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_admission_access on public.admission
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_medical_record_access on public.medical_record
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_prescription_access on public.prescription
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_medication_access on public.medication
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_prescription_item_access on public.prescription_item
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_bill_access on public.bill
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

create policy active_staff_payment_access on public.payment
for all to authenticated
using ((select private.is_active_staff()))
with check ((select private.is_active_staff()));

revoke all on all tables in schema public from anon;
revoke all on all sequences in schema public from anon;

grant select on public.staff_profiles to authenticated;
grant select, insert, update, delete on public.department to authenticated;
grant select, insert, update, delete on public.doctor to authenticated;
grant select, insert, update, delete on public.patient to authenticated;
grant select, insert, update, delete on public.room to authenticated;
grant select, insert, update, delete on public.appointment to authenticated;
grant select, insert, update, delete on public.admission to authenticated;
grant select, insert, update, delete on public.medical_record to authenticated;
grant select, insert, update, delete on public.prescription to authenticated;
grant select, insert, update, delete on public.medication to authenticated;
grant select, insert, update, delete on public.prescription_item to authenticated;
grant select, insert, update, delete on public.bill to authenticated;
grant select, insert, update, delete on public.payment to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant select on public.patient_history to authenticated;
grant select on public.upcoming_appointments to authenticated;
grant select on public.bill_balance to authenticated;
grant select on public.current_admissions to authenticated;
grant select on public.available_rooms to authenticated;
grant select on public.low_medication_stock to authenticated;
grant select on public.doctors_by_department to authenticated;
grant select on public.prescription_details to authenticated;
-- Defense in depth (added): staff_profiles is protected by RLS (no INSERT or
-- UPDATE policy exists), but Supabase's default privileges still give the
-- authenticated role INSERT/UPDATE/DELETE on it. Remove them explicitly so
-- that approval can only be done by the project administrator.
revoke insert, update, delete, truncate on public.staff_profiles from authenticated;

-- ---------------------------------------------------------------------
-- 3. Approve the first staff account (replaces 03_add_first_staff.sql).
--    Create the user in Supabase Authentication first, then put its email
--    below. If the email does not exist, nothing is inserted.
-- ---------------------------------------------------------------------
insert into public.staff_profiles (user_id, full_name, role, is_active)
select id, 'Hospital Administrator', 'admin', true
from auth.users
where email = 'REPLACE_WITH_ADMIN_EMAIL'
on conflict (user_id) do nothing;

-- Roles: 'admin' accounts can also delete records (enforced by the
-- *_delete_admin_only triggers in 02); 'staff' accounts can view, add and edit.
-- To approve another account as ordinary staff:
-- insert into public.staff_profiles (user_id, full_name, role, is_active)
-- select id, 'Staff Member Name', 'staff', true from auth.users where email = 'staff.member@example.com';

-- To deactivate an account without deleting its records:
-- update public.staff_profiles set is_active = false where user_id = '<auth user uuid>';

-- ---------------------------------------------------------------------
-- 4. Read-only account (GRANT/REVOKE demonstration).
--    hms_readonly is a NOLOGIN group role: a login user can be made a
--    member of it (password set outside the repository). It may read the
--    non-confidential reference tables only and can never modify data.
-- ---------------------------------------------------------------------
do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'hms_readonly') then
        create role hms_readonly nologin;
    end if;
end
$$;

revoke all on all tables in schema public from hms_readonly;
grant usage on schema public to hms_readonly;
grant select on public.department, public.doctor, public.room to hms_readonly;

create policy readonly_department_select on public.department for select to hms_readonly using (true);
create policy readonly_doctor_select on public.doctor for select to hms_readonly using (true);
create policy readonly_room_select on public.room for select to hms_readonly using (true);

-- ---------------------------------------------------------------------
-- 5. SQL-injection demonstration (for the expert evaluation only).
--    Both functions are in the private schema, which is not exposed by the
--    Data API, and only the database owner may execute them.
-- ---------------------------------------------------------------------

-- VULNERABLE: the input is concatenated into the SQL text.
create function private.demo_find_patient_unsafe(p_name text)
returns setof public.patient
language plpgsql
set search_path = public, pg_temp
as $$
begin
    return query execute
        'select * from public.patient where name = ''' || p_name || '''';
end;
$$;

-- SAFE: the input is passed as a bound parameter ($1) and never parsed as SQL.
create function private.demo_find_patient_safe(p_name text)
returns setof public.patient
language plpgsql
set search_path = public, pg_temp
as $$
begin
    return query execute
        'select * from public.patient where name = $1' using p_name;
end;
$$;

revoke all on function private.demo_find_patient_unsafe(text) from public, authenticated;
revoke all on function private.demo_find_patient_safe(text) from public, authenticated;

-- Demonstration: the same malicious input against both functions.
select count(*) as rows_returned_unsafe
from private.demo_find_patient_unsafe($$x' or '1'='1$$);     -- returns every patient

select count(*) as rows_returned_safe
from private.demo_find_patient_safe($$x' or '1'='1$$);       -- returns nothing

-- ---------------------------------------------------------------------
-- 6. Verification: RLS must be enabled on every table.
-- ---------------------------------------------------------------------
select relname as table_name, relrowsecurity as rls_enabled
from pg_class
where relnamespace = 'public'::regnamespace
  and relkind = 'r'
order by relname;
