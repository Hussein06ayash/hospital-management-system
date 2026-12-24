-- tests_integrity.sql - integrity tests for Table 1 of the report
-- (T1-T8, T11, T13, T14; T9-T10 are in tests_access_control.sql, T12 in tests_concurrency.sh).
-- LOCAL TESTING ONLY. Run on a fresh build (00-07) as the database owner:
--   psql -f tests_integrity.sql
-- Every check prints one line: PASS or FAIL, its label, and what happened.
-- Each test runs inside BEGIN ... ROLLBACK, so the sample data is never changed.

\set QUIET on
\set ON_ERROR_STOP on
\pset tuples_only on
\pset format unaligned
\ir tests_helpers.sql

\echo '== T1 Keys and values'
begin;
select test.blocked('T1a', 'appointment for patient 999, who does not exist',
  $$insert into appointment (patient_id, doctor_id, appointment_datetime, reason_for_visit) values (999, 1, '2026-12-10 10:00+02', 'x')$$, '23503');
select test.blocked('T1b', 'blood type C+',
  $$insert into patient values (default, 'Test', '1990-05-05', 'Male', '71-000-001', 'Beirut', 'C+', 'x')$$, 'patient_blood_type_check');
select test.blocked('T1c', 'phone number "call me"',
  $$insert into patient values (default, 'Test', '1990-05-05', 'Male', 'call me', 'Beirut', 'O+', 'x')$$, 'patient_phone_number_check');
select test.blocked('T1d', 'doctor e-mail "not-an-email"',
  $$insert into doctor (name, specialization, phone_number, email, department_id) values ('Test', 'GP', '70-000-001', 'not-an-email', 1)$$, 'doctor_email_check');
select test.blocked('T1e', 'date of birth in 2099',
  $$insert into patient values (default, 'Test', '2099-01-01', 'Male', '71-000-002', 'Beirut', 'O+', 'x')$$, 'patient_date_of_birth_check');
select test.blocked('T1f', 'second patient with phone 71-222-301',
  $$insert into patient values (default, 'Test', '1990-05-05', 'Male', '71-222-301', 'Beirut', 'O+', 'x')$$, '23505');
select test.blocked('T1g', 'bill linked to an appointment and an admission',
  $$insert into bill (patient_id, appointment_id, admission_id, total_amount, issue_date) values (6, 6, 3, 10, '2026-11-30')$$, 'bill_check');
select test.blocked('T1h', 'discharge date before admission date',
  $$insert into admission (patient_id, doctor_id, room_number, admission_date, discharge_date) values (4, 2, 'B101', '2026-11-30', '2026-11-01')$$, 'admission_check');
select test.blocked('T1i', 'prescription item with quantity 0',
  $$insert into prescription_item (prescription_id, medication_id, dosage, frequency, start_date, end_date, quantity) values (2, 7, '20 mg', 'x', '2026-11-30', '2026-12-05', 0)$$, 'prescription_item_quantity_check');
select test.allowed('T1j', 'a correct new patient is saved',
  $$insert into patient values (default, 'Test Patient', '1990-05-05', 'Female', '71-000-003', 'Beirut', 'O+', 'Test Contact 03-000-003')$$);
rollback;

\echo '== T2 No double booking'
begin;
select test.blocked('T2a', 'doctor 1 booked again at 2026-12-01 10:00',
  $$insert into appointment (patient_id, doctor_id, appointment_datetime, reason_for_visit) values (3, 1, '2026-12-01 10:00+02', 'x')$$, 'appointment_doctor_id_appointment_datetime_key');
select test.blocked('T2b', 'patient 1 booked with another doctor at the same time',
  $$insert into appointment (patient_id, doctor_id, appointment_datetime, reason_for_visit) values (1, 2, '2026-12-01 10:00+02', 'x')$$, 'appointment_patient_id_appointment_datetime_key');
select test.allowed('T2c', 'a free time slot is booked',
  $$insert into appointment (patient_id, doctor_id, appointment_datetime, reason_for_visit) values (2, 5, '2026-12-05 09:00+02', 'Follow-up visit')$$);
rollback;

\echo '== T3 Beds'
begin;
select test.allowed('T3a', 'patient 2 admitted to A202 (2 beds)',
  $$insert into admission (patient_id, doctor_id, room_number, admission_date) values (2, 5, 'A202', '2026-11-30')$$);
select test.equals('T3b', 'A202 status after one patient', $$select availability_status from room where room_number = 'A202'$$, 'Beds Available');
select test.allowed('T3c', 'patient 6 admitted to A202',
  $$insert into admission (patient_id, doctor_id, room_number, admission_date) values (6, 1, 'A202', '2026-11-30')$$);
select test.equals('T3d', 'A202 status after two patients', $$select availability_status from room where room_number = 'A202'$$, 'Occupied');
select test.blocked('T3e', 'a third patient for A202',
  $$insert into admission (patient_id, doctor_id, room_number, admission_date) values (4, 2, 'A202', '2026-11-30')$$, 'no available beds');
select test.blocked('T3f', 'an admission to room E002 (maintenance)',
  $$insert into admission (patient_id, doctor_id, room_number, admission_date) values (4, 2, 'E002', '2026-11-30')$$, 'under maintenance');
select test.allowed('T3g', 'patient in A201 discharged',
  $$update admission set discharge_date = '2026-11-30' where admission_id = 3$$);
select test.equals('T3h', 'A201 status after the discharge', $$select availability_status from room where room_number = 'A201'$$, 'Available');
rollback;

\echo '== T4 Room status'
begin;
select test.allowed('T4a', 'A201 status typed as Available by hand',
  $$update room set availability_status = 'Available' where room_number = 'A201'$$);
select test.equals('T4b', 'A201 status is recalculated', $$select availability_status from room where room_number = 'A201'$$, 'Occupied');
select test.blocked('T4c', 'D101 capacity set to 1 with 2 patients inside',
  $$update room set capacity = 1 where room_number = 'D101'$$, 'Capacity cannot be lower');
select test.blocked('T4d', 'A201 closed for maintenance with a patient inside',
  $$update room set availability_status = 'Maintenance' where room_number = 'A201'$$, 'cannot be put under maintenance');
select test.allowed('T4e', 'empty room A202 closed for maintenance',
  $$update room set availability_status = 'Maintenance' where room_number = 'A202'$$);
select test.equals('T4f', 'A202 status', $$select availability_status from room where room_number = 'A202'$$, 'Maintenance');
rollback;

\echo '== T5 One open stay per patient'
begin;
select test.blocked('T5a', 'patient 1 (already in A201) admitted to B101',
  $$insert into admission (patient_id, doctor_id, room_number, admission_date) values (1, 1, 'B101', '2026-11-30')$$, 'already admitted');
select test.allowed('T5b', 'old stay of patient 8 reopened (no other open stay)',
  $$update admission set discharge_date = null where admission_id = 13$$);
rollback;

\echo '== T6 Medicine stock'
begin;
select test.equals('T6a', 'stock of medicine 2 before', $$select quantity_available from medication where medication_id = 2$$, '99');
select test.allowed('T6b', 'medicine 2 prescribed',
  $$insert into prescription_item (prescription_id, medication_id, dosage, frequency, start_date, end_date) values (1, 2, '500 mg', 'When needed', '2026-11-30', '2026-12-05')$$);
select test.equals('T6c', 'stock of medicine 2 after', $$select quantity_available from medication where medication_id = 2$$, '98');
select test.allowed('T6d', 'stock of medicine 3 set to 0', $$update medication set quantity_available = 0 where medication_id = 3$$);
select test.blocked('T6e', 'medicine 3 prescribed with no stock',
  $$insert into prescription_item (prescription_id, medication_id, dosage, frequency, start_date, end_date) values (2, 3, '500 mg', 'x', '2026-11-30', '2026-12-05')$$, 'out of stock');
select test.allowed('T6f', 'stock of medicine 3 set to 2', $$update medication set quantity_available = 2 where medication_id = 3$$);
select test.blocked('T6g', '3 units of medicine 3 when 2 are left',
  $$insert into prescription_item (prescription_id, medication_id, dosage, frequency, start_date, end_date, quantity) values (2, 3, '500 mg', 'x', '2026-11-30', '2026-12-05', 3)$$, 'Not enough stock');
select test.blocked('T6h', 'medicine 1 added twice to prescription 1',
  $$insert into prescription_item (prescription_id, medication_id, dosage, frequency, start_date, end_date) values (1, 1, '5 mg', 'x', '2026-11-30', '2026-12-05')$$, '23505');
rollback;

\echo '== T7 Payments and bill status'
begin;
select test.equals('T7a', 'bill 1 (75.00) before any payment', $$select payment_status from bill where bill_id = 1$$, 'Unpaid');
select test.allowed('T7b', '25.00 paid on bill 1', $$insert into payment (bill_id, payment_date, amount_paid, payment_method) values (1, '2026-11-30', 25, 'Cash')$$);
select test.equals('T7c', 'bill 1 after 25.00', $$select payment_status from bill where bill_id = 1$$, 'Partially Paid');
select test.allowed('T7d', '50.00 paid on bill 1', $$insert into payment (bill_id, payment_date, amount_paid, payment_method) values (1, '2026-11-30', 50, 'Card')$$);
select test.equals('T7e', 'bill 1 after 75.00', $$select payment_status from bill where bill_id = 1$$, 'Paid');
select test.blocked('T7f', '500.00 paid on bill 5, which owes 60.00',
  $$insert into payment (bill_id, payment_date, amount_paid, payment_method) values (5, '2026-11-30', 500, 'Cash')$$, 'exceeds the outstanding balance');
select test.blocked('T7g', 'payment dated before bill 5 was issued',
  $$insert into payment (bill_id, payment_date, amount_paid, payment_method) values (5, '2026-11-01', 10, 'Cash')$$, 'before its bill was issued');
select test.blocked('T7h', 'existing payment on bill 2 raised above the balance',
  $$update payment set amount_paid = 1100 where payment_id = 1$$, 'exceeds the outstanding balance');
select test.blocked('T7i', 'procedure record_payment asked to overpay bill 5',
  $$call private.record_payment(5, 500.00, 'Cash', '2026-11-30')$$, 'exceeds the outstanding balance');
select test.allowed('T7j', 'exactly 60.00 paid on bill 5', $$insert into payment (bill_id, payment_date, amount_paid, payment_method) values (5, '2026-11-30', 60, 'Card')$$);
select test.equals('T7k', 'bill 5 after 60.00', $$select payment_status from bill where bill_id = 5$$, 'Paid');
rollback;

\echo '== T8 Bills'
begin;
select test.blocked('T8a', 'bill for appointment 6 (patient 6) under patient 3',
  $$insert into bill (patient_id, appointment_id, total_amount, issue_date) values (3, 6, 10, '2026-11-30')$$, 'must be the patient');
select test.allowed('T8b', 'bill for appointment 6 with the patient left empty',
  $$insert into bill (appointment_id, total_amount, issue_date) values (6, 90, '2026-12-03')$$);
select test.equals('T8c', 'patient filled in on that bill', $$select patient_id from bill where appointment_id = 6$$, '6');
select test.blocked('T8d', 'second bill for appointment 1',
  $$insert into bill (appointment_id, total_amount, issue_date) values (1, 75, '2026-11-30')$$, 'bill_appointment_id_key');
select test.blocked('T8e', 'patient of billed appointment 1 changed',
  $$update appointment set patient_id = 3 where appointment_id = 1$$, 'already has a bill');
select test.allowed('T8f', 'total of paid bill 3 raised to 2000.00', $$update bill set total_amount = 2000 where bill_id = 3$$);
select test.equals('T8g', 'bill 3 status recalculated', $$select payment_status from bill where bill_id = 3$$, 'Partially Paid');
select test.allowed('T8h', 'bill 1 status typed as Paid by hand', $$update bill set payment_status = 'Paid' where bill_id = 1$$);
select test.equals('T8i', 'bill 1 status recalculated', $$select payment_status from bill where bill_id = 1$$, 'Unpaid');
select test.blocked('T8j', 'bill 2 total cut below the 850.00 already paid',
  $$update bill set total_amount = 100 where bill_id = 2$$, 'cannot be less than');
rollback;

\echo '== T11 Links between tables'
begin;
select test.equals('T11a', 'stock of medicines 1 and 5 before', $$select string_agg(quantity_available::text, ', ' order by medication_id) from medication where medication_id in (1, 5)$$, '49, 59');
select test.allowed('T11b', 'prescription 1 deleted (CASCADE)', $$delete from prescription where prescription_id = 1$$);
select test.equals('T11c', 'its items deleted with it', $$select count(*) from prescription_item where prescription_id = 1$$, '0');
select test.equals('T11d', 'stock returned', $$select string_agg(quantity_available::text, ', ' order by medication_id) from medication where medication_id in (1, 5)$$, '50, 60');
select test.blocked('T11e', 'doctor 1 deleted while she has appointments (RESTRICT)', $$delete from doctor where doctor_id = 1$$, '23503');
select test.allowed('T11f', 'temporary doctor made manager of department 4',
  $$with d as (insert into doctor (name, specialization, phone_number, email, department_id) values ('Temp Doctor', 'GP', '70-000-000', 'temp@hospital.com', 4) returning doctor_id)
    update department set manager_doctor_id = (select doctor_id from d) where department_id = 4$$);
select test.allowed('T11g', 'that doctor deleted', $$delete from doctor where email = 'temp@hospital.com'$$);
select test.equals('T11h', 'department 4 manager cleared (SET NULL)', $$select coalesce(manager_doctor_id::text, 'empty') from department where department_id = 4$$, 'empty');
select test.allowed('T11i', 'new patient with a medical record',
  $$with p as (insert into patient values (default, 'Test', '1990-01-01', 'Female', '71-000-004', 'Beirut', 'O+', 'x') returning patient_id)
    insert into medical_record (patient_id, doctor_id, diagnosis, treatment_details, record_date) select patient_id, 1, 'Test', 'Test', '2026-11-30' from p$$);
select test.blocked('T11j', 'that patient deleted (medical record is kept)', $$delete from patient where phone_number = '71-000-004'$$, '23503');
select test.blocked('T11k', 'bill 2 deleted (its payments are kept)', $$delete from bill where bill_id = 2$$, '23503');
select test.blocked('T11l', 'doctor 2 (Pediatrics) made manager of Cardiology', $$update department set manager_doctor_id = 2 where department_id = 1$$, 'must be a doctor of that department');
select test.blocked('T11m', 'doctor 1 (manager of Cardiology) moved to Emergency', $$update doctor set department_id = 3 where doctor_id = 1$$, 'manages a department');
rollback;

\echo '== T13 Transactions'
begin;
select test.allowed('T13a', 'appointment added inside a transaction',
  $$insert into appointment (patient_id, doctor_id, appointment_datetime, reason_for_visit) values (2, 5, '2026-12-05 09:00+02', 'Pre-admission check')$$);
rollback;
select test.equals('T13b', 'after ROLLBACK the appointment is gone', $$select count(*) from appointment$$, '30');
select test.blocked('T13c', 'transaction whose second step (admission to full A201) is refused',
  $q$do $t$ begin
      insert into appointment (patient_id, doctor_id, appointment_datetime, reason_for_visit) values (2, 5, '2026-12-05 09:00+02', 'Pre-admission check');
      insert into admission (patient_id, doctor_id, room_number, admission_date) values (2, 5, 'A201', '2026-12-05');
    end $t$ $q$, 'no available beds');
select test.equals('T13d', 'nothing from that transaction was saved', $$select count(*) from appointment$$, '30');

\echo '== T14 SQL injection'
select test.equals('T14a', 'unsafe function (text pasted into SQL) with x'' or ''1''=''1', $q$select count(*) from private.demo_find_patient_unsafe($$x' or '1'='1$$)$q$, '30');
select test.equals('T14b', 'safe function (text passed as a parameter) with the same input', $q$select count(*) from private.demo_find_patient_safe($$x' or '1'='1$$)$q$, '0');
