-- tests_access_control.sql - access tests for Table 1 of the report (T9, T10).
-- LOCAL TESTING ONLY. Run by run_all_tests.sh after 00-07, with these made-up Auth users:
--   11111111-... admin@hospital.local    approved by 07_security.sql as 'admin'
--   22222222-... staff@hospital.local    approved below as ordinary 'staff'
--   33333333-... pending@hospital.local  signed up but never approved
--   44444444-... inactive@hospital.local approved, then deactivated
-- request.jwt.claims is the setting PostgREST fills from the login token, so each
-- check runs exactly as a request from that user would.

\set QUIET on
\set ON_ERROR_STOP on
\pset tuples_only on
\pset format unaligned
\ir tests_helpers.sql

insert into public.staff_profiles (user_id, full_name, role, is_active) values
('22222222-2222-2222-2222-222222222222', 'Test Staff Member', 'staff', true),
('44444444-4444-4444-4444-444444444444', 'Former Staff Member', 'staff', false)
on conflict (user_id) do nothing;

\echo '== T9 Who can read patient records'
begin;
set local role anon;
select test.blocked('T9a', 'visitor who is not signed in reads patients', $$select count(*) from public.patient$$, '42501');
rollback;
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"33333333-3333-3333-3333-333333333333","role":"authenticated"}';
select test.equals('T9b', 'signed in but not approved: patients visible', $$select count(*) from public.patient$$, '0');
set local request.jwt.claims = '{"sub":"44444444-4444-4444-4444-444444444444","role":"authenticated"}';
select test.equals('T9c', 'deactivated account: patients visible', $$select count(*) from public.patient$$, '0');
set local request.jwt.claims = '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}';
select test.equals('T9d', 'approved staff: patients visible', $$select count(*) from public.patient$$, '30');
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}';
select test.equals('T9e', 'approved admin: patients visible', $$select count(*) from public.patient$$, '30');
rollback;
begin;
set local role hms_readonly;
select test.equals('T9f', 'read-only role: rooms visible', $$select count(*) from public.room$$, '20');
select test.blocked('T9g', 'read-only role reads patients', $$select count(*) from public.patient$$, '42501');
select test.blocked('T9h', 'read-only role adds a room', $$insert into public.room (room_number, room_type, floor, capacity) values ('Z999', 'Private', 1, 1)$$, '42501');
rollback;

\echo '== T10 Roles'
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"33333333-3333-3333-3333-333333333333","role":"authenticated"}';
select test.blocked('T10a', 'unapproved user approves their own account',
  $$insert into public.staff_profiles (user_id, full_name) values ('33333333-3333-3333-3333-333333333333', 'Self Approved')$$, '42501');
set local request.jwt.claims = '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}';
select test.blocked('T10b', 'staff member changes their own role to admin',
  $$update public.staff_profiles set role = 'admin' where user_id = '22222222-2222-2222-2222-222222222222'$$, '42501');
select test.allowed('T10c', 'staff member admits patient 2 to A202',
  $$insert into public.admission (patient_id, doctor_id, room_number, admission_date) values (2, 5, 'A202', '2026-11-30')$$);
select test.equals('T10d', 'room status updated by the trigger for staff', $$select availability_status from public.room where room_number = 'A202'$$, 'Beds Available');
select test.allowed('T10e', 'staff member records 25.00 on bill 1',
  $$insert into public.payment (bill_id, payment_date, amount_paid, payment_method) values (1, '2026-11-30', 25, 'Cash')$$);
select test.equals('T10f', 'bill 1 status for staff', $$select payment_status from public.bill where bill_id = 1$$, 'Partially Paid');
select test.blocked('T10g', 'staff member overpays bill 1',
  $$insert into public.payment (bill_id, payment_date, amount_paid, payment_method) values (1, '2026-11-30', 100, 'Cash')$$, 'exceeds the outstanding balance');
select test.blocked('T10h', 'staff member deletes medical record 25',
  $$delete from public.medical_record where record_id = 25$$, 'Only administrators');
select test.blocked('T10i', 'website user calls the SQL-injection demo function',
  $$select count(*) from private.demo_find_patient_unsafe('x')$$, '42501');
rollback;
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}';
select test.allowed('T10j', 'admin deletes medical record 25', $$delete from public.medical_record where record_id = 25$$);
select test.equals('T10k', 'medical records left', $$select count(*) from public.medical_record$$, '24');
rollback;
