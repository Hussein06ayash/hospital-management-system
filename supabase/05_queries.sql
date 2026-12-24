-- =====================================================================
-- Hospital Management Database System
-- 05_queries.sql - expert-user test queries (read-only; data unchanged)
-- Results quoted in the report were obtained on the seed data of
-- 04_seed_data.sql, before 06_transactions.sql is executed.
-- =====================================================================

-- ---------------------------------------------------------------------
-- A. JOINS AND AGGREGATION
-- ---------------------------------------------------------------------

-- J1 (INNER JOIN, 4 relations): scheduled appointments with patient,
-- doctor and department names.
select a.appointment_datetime, p.name as patient, d.name as doctor,
       dep.department_name, a.reason_for_visit
from public.appointment a
join public.patient p on p.patient_id = a.patient_id
join public.doctor d on d.doctor_id = a.doctor_id
join public.department dep on dep.department_id = d.department_id
where a.status = 'Scheduled'
order by a.appointment_datetime;

-- J2 (LEFT OUTER JOIN + GROUP BY): number of admissions per patient,
-- including patients who were never admitted (count = 0).
select p.patient_id, p.name, count(a.admission_id) as admissions
from public.patient p
left join public.admission a on a.patient_id = p.patient_id
group by p.patient_id, p.name
order by admissions desc, p.patient_id;

-- J3 (three LEFT OUTER JOINs + GROUP BY): billed and collected amounts per
-- department. A bill has exactly one source (appointment, admission or
-- prescription); the responsible doctor is taken from that source.
select dep.department_name,
       count(*) as bills,
       sum(b.total_amount) as billed,
       sum(coalesce(paid.amount, 0)) as collected
from public.bill b
left join public.appointment ap on ap.appointment_id = b.appointment_id
left join public.admission ad on ad.admission_id = b.admission_id
left join public.prescription pr on pr.prescription_id = b.prescription_id
left join (select bill_id, sum(amount_paid) as amount
           from public.payment group by bill_id) paid on paid.bill_id = b.bill_id
join public.doctor d on d.doctor_id = coalesce(ap.doctor_id, ad.doctor_id, pr.doctor_id)
join public.department dep on dep.department_id = d.department_id
group by dep.department_name
order by billed desc;

-- J4 (SELF JOIN): pairs of doctors who work in the same department.
select d1.name as doctor_1, d2.name as doctor_2, dep.department_name
from public.doctor d1
join public.doctor d2 on d1.department_id = d2.department_id
                     and d1.doctor_id < d2.doctor_id
join public.department dep on dep.department_id = d1.department_id;

-- J5 (GROUP BY + HAVING): departments whose doctors handle more than one
-- appointment.
select dep.department_name, count(*) as appointments
from public.appointment a
join public.doctor d on d.doctor_id = a.doctor_id
join public.department dep on dep.department_id = d.department_id
group by dep.department_name
having count(*) > 1;

-- J6a (UNION ALL): chronological activity timeline of patient 1.
select 'Appointment' as event, appointment_datetime::date as event_date, reason_for_visit as detail
from public.appointment where patient_id = 1
union all
select 'Admission', admission_date, 'Room ' || room_number
from public.admission where patient_id = 1
union all
select 'Medical record', record_date, diagnosis
from public.medical_record where patient_id = 1
order by event_date;

-- J6b (INTERSECT): patients who have both an admission and a prescription.
select patient_id from public.admission
intersect
select patient_id from public.prescription
order by patient_id;

-- J6c (EXCEPT): patients with an appointment but no prescription.
select p.name from public.patient p
where p.patient_id in (
    select patient_id from public.appointment
    except
    select patient_id from public.prescription);

-- ---------------------------------------------------------------------
-- B. SUBQUERIES AND COMPLEX QUERIES
-- ---------------------------------------------------------------------

-- S1 (nested subquery with IN): patients who still owe money.
select name, phone_number
from public.patient
where patient_id in (select patient_id from public.bill where payment_status <> 'Paid')
order by name;

-- S2 (NOT IN): medications that have never been prescribed.
select medication_name, quantity_available
from public.medication
where medication_id not in (select medication_id from public.prescription_item);

-- S3 (correlated subquery): the most recent medical record of each patient.
select p.name, m.record_date, m.diagnosis
from public.medical_record m
join public.patient p on p.patient_id = m.patient_id
where m.record_date = (select max(m2.record_date)
                       from public.medical_record m2
                       where m2.patient_id = m.patient_id)
order by p.name;

-- S4 (EXISTS): patients who are currently admitted.
select p.name
from public.patient p
where exists (select 1 from public.admission a
              where a.patient_id = p.patient_id and a.discharge_date is null);

-- S5 (NOT EXISTS): doctors who have never written a prescription.
select d.name, d.specialization
from public.doctor d
where not exists (select 1 from public.prescription pr where pr.doctor_id = d.doctor_id);

-- S6 (nested scalar subquery): medications whose stock is below the average stock.
select medication_name, quantity_available
from public.medication
where quantity_available < (select avg(quantity_available) from public.medication)
order by quantity_available;

-- S7 (relational division, "for all"): doctors who wrote a medical record for
-- EVERY patient they saw in an appointment (documentation completeness).
-- Double NOT EXISTS: there is no patient of the doctor without a record.
select d.name
from public.doctor d
where exists (select 1 from public.appointment a where a.doctor_id = d.doctor_id)
  and not exists (
        select 1 from public.appointment a
        where a.doctor_id = d.doctor_id
          and not exists (select 1 from public.medical_record m
                          where m.doctor_id = d.doctor_id
                            and m.patient_id = a.patient_id))
order by d.name;

-- ---------------------------------------------------------------------
-- C. BASIC DATA MANIPULATION (wrapped in a transaction that is rolled back)
-- ---------------------------------------------------------------------
begin;
insert into public.patient (name, date_of_birth, gender, phone_number, address, blood_type, emergency_contact)
values ('Nadine Karam', '1999-02-14', 'Female', '71-222-307', 'Zahle', 'B+', 'Fadi Karam 03-441-207');

update public.appointment
set status = 'Cancelled'
where appointment_id = 6;

select appointment_id, status from public.appointment where appointment_id = 6;

delete from public.patient where phone_number = '71-222-307';

select count(*) as patients from public.patient;
rollback;
