-- =====================================================================
-- Hospital Management Database System
-- 06_transactions.sql - COMMIT and ROLLBACK demonstrations (ACID)
-- Run each block separately in the Supabase SQL Editor, or the whole file
-- with psql. Block TX1 permanently adds bill and payment rows.
-- =====================================================================

-- TX1 COMMIT: check-out of completed appointment 5. Issuing the bill and
-- recording its payment form one unit of work: either both rows exist or
-- neither does (atomicity). The payment trigger marks the bill 'Paid'.
begin;
insert into public.bill (patient_id, appointment_id, total_amount, issue_date)
values (5, 5, 40.00, '2026-11-20');

insert into public.payment (bill_id, payment_date, amount_paid, payment_method)
values (currval(pg_get_serial_sequence('public.bill', 'bill_id')), '2026-11-20', 40.00, 'Cash');
commit;

select bill_id, patient_id, appointment_id, total_amount, payment_status
from public.bill where appointment_id = 5;

-- TX2 explicit ROLLBACK: deleting the payments of bill 2 makes the trigger
-- set the bill to 'Unpaid' inside the transaction; ROLLBACK undoes both the
-- deletion and the trigger's update.
begin;
delete from public.payment where bill_id = 2;
select bill_id, payment_status from public.bill where bill_id = 2;   -- Unpaid (inside TX)
rollback;
select bill_id, payment_status from public.bill where bill_id = 2;   -- Partially Paid again

-- TX3 all or nothing: the appointment insert succeeds, but the admission into
-- full room A201 is refused by trigger admission_room_check, so the database
-- cancels the whole transaction and the appointment is not kept either.
-- (The DO block plays the part of the application: it catches the refusal and
-- reports it, the way the website shows a message instead of crashing.)
do $$
begin
    insert into public.appointment (patient_id, doctor_id, appointment_datetime, reason_for_visit, status)
    values (2, 5, '2026-12-05 09:00:00+02', 'Pre-admission check', 'Scheduled');
    insert into public.admission (patient_id, doctor_id, room_number, admission_date)
    values (2, 5, 'A201', '2026-12-05');
exception when others then
    raise notice 'TX3: admission refused (%); the whole transaction was rolled back', sqlerrm;
end
$$;
select count(*) as appointments from public.appointment;   -- still 30 (the sample data)

-- TX4 SAVEPOINT: part of a transaction is undone without losing earlier work.
begin;
insert into public.appointment (patient_id, doctor_id, appointment_datetime, reason_for_visit, status)
values (2, 5, '2026-12-05 09:00:00+02', 'Pre-admission check', 'Scheduled');
savepoint before_admission;
insert into public.admission (patient_id, doctor_id, room_number, admission_date)
values (2, 5, 'A202', '2026-12-05');
select room_number, availability_status from public.room where room_number = 'A202';   -- Beds Available
rollback to savepoint before_admission;                                                -- undo the admission only
select room_number, availability_status from public.room where room_number = 'A202';   -- Available again
select count(*) as appointments_in_this_transaction from public.appointment;           -- 31: appointment kept
rollback;                                     -- demonstration only

-- TX5 stored procedure inside a transaction (rolled back for repeatability).
begin;
call private.record_payment(2, 200.00, 'Card', '2026-11-30');   -- accepted, balance 300.00
select bill_id, payment_status from public.bill where bill_id = 2;
do $$
begin
    call private.record_payment(2, 400.00, 'Card', '2026-11-30');   -- more than the 300.00 left
exception when others then
    raise notice 'TX5: second payment refused by the procedure (%)', sqlerrm;
end
$$;
rollback;
