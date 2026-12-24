-- tests_features.sql - the Expert SQL of report Section 4.1, checked one by one.
-- LOCAL TESTING ONLY. Run on a fresh build (00-07) as the database owner:
--   psql -f tests_features.sql
-- Everything runs inside BEGIN ... ROLLBACK, so the sample data is not changed.

\set QUIET on
\set ON_ERROR_STOP on
\pset tuples_only on
\pset format unaligned
\ir tests_helpers.sql

begin;
\echo '== 1a Signing in (what the website reads after sign-in)'
set local request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}';
select test.equals('F1a', 'role of the signed-in account', $$select role || ', active=' || is_active from staff_profiles where user_id = auth.uid()$$, 'admin, active=true');

\echo '== 1b Adding a patient'
select test.allowed('F1b', 'INSERT INTO patient VALUES (DEFAULT, ...) saves one row',
  $$insert into patient values (default, 'Test Patient', '1999-02-14', 'Female', '71-222-307', 'Zahle', 'B+', 'Test Contact 03-441-207')$$);
select test.blocked('F1c', 'a second patient with phone 71-222-307',
  $$insert into patient values (default, 'Second Person', '2000-01-01', 'Male', '71-222-307', 'Beirut', 'O+', 'None')$$, 'patient_phone_number_key');

\echo '== 1c Booking an appointment'
select test.allowed('F1d', 'appointment for patient 2 with doctor 5 at 2026-12-05 09:00',
  $$insert into appointment values (default, 2, 5, '2026-12-05 09:00', 'Follow-up visit', 'Scheduled')$$);
select test.blocked('F1e', 'a second booking for doctor 5 at the same time',
  $$insert into appointment values (default, 3, 5, '2026-12-05 09:00', 'Check-up', 'Scheduled')$$, 'appointment_doctor_id_appointment_datetime_key');

\echo '== 2a Admitting and discharging a patient'
select test.allowed('F2a', 'patient 2 admitted to A202', $$insert into admission values (default, 2, 5, 'A202', '2026-11-30', null)$$);
select test.equals('F2b', 'A202 status', $$select availability_status from room where room_number = 'A202'$$, 'Beds Available');
select test.blocked('F2c', 'patient 6 admitted to full room A201', $$insert into admission values (default, 6, 1, 'A201', '2026-11-30', null)$$, 'no available beds');
select test.allowed('F2d', 'admission 3 discharged', $$update admission set discharge_date = '2026-11-30' where admission_id = 3$$);
select test.equals('F2e', 'A201 status', $$select availability_status from room where room_number = 'A201'$$, 'Available');

\echo '== 2b Prescribing a medicine'
select test.equals('F2f', 'stock of medicine 2 before', $$select quantity_available from medication where medication_id = 2$$, '99');
select test.allowed('F2g', 'INSERT INTO prescription_item VALUES (DEFAULT, 1, 2, ...)',
  $$insert into prescription_item values (default, 1, 2, '500 mg', 'When needed', '2026-11-30', '2026-12-05')$$);
select test.equals('F2h', 'stock of medicine 2 after', $$select quantity_available from medication where medication_id = 2$$, '98');

\echo '== 2c Recording a payment'
select test.equals('F2i', 'bill 1 before', $$select total_amount || ' ' || payment_status from bill where bill_id = 1$$, '75.00 Unpaid');
select test.allowed('F2j', 'INSERT INTO payment VALUES (DEFAULT, 1, ..., 25.00, ''Cash'')', $$insert into payment values (default, 1, '2026-11-30', 25.00, 'Cash')$$);
select test.equals('F2k', 'bill 1 after', $$select payment_status from bill where bill_id = 1$$, 'Partially Paid');
rollback;

\echo '== 3a Viewing a report (Outstanding Bills)'
select test.equals('F3a', 'bills with a balance', $$select count(*) from bill_balance where balance > 0$$, '9');
select test.equals('F3b', 'largest balance first', $$select bill_id || ' (' || balance || ')' from bill_balance where balance > 0 order by balance desc limit 1$$, '16 (1250.00)');
select test.equals('F3c', 'smallest balance last', $$select bill_id || ' (' || balance || ')' from bill_balance where balance > 0 order by balance asc limit 1$$, '9 (45.00)');

\echo '== 3b Searching for and deleting a doctor'
select test.equals('F3d', 'doctors whose specialization contains "cardio"', $$select string_agg(name, ', ' order by doctor_id) from doctor where specialization ilike '%cardio%'$$, 'Rana Khoury, Lina Daher');
begin;
select test.blocked('F3e', 'doctor 1 deleted while she has appointments', $$delete from doctor where doctor_id = 1$$, '23503');
rollback;
