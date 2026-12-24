-- =====================================================================
-- Hospital Management Database System
-- 02_functions_triggers.sql - functions, trigger functions, triggers, procedure
-- Run in order: 01 -> 07 (Supabase SQL Editor, or psql on a local replica
-- after 00_local_supabase_shim.sql).
-- =====================================================================

-- Ordinary (non-trigger) function used by every RLS policy (see 07_security.sql).
create function private.is_active_staff()
returns boolean
language sql
stable
security definer
set search_path = public, auth, pg_temp
as $$
    select exists (
        select 1
        from public.staff_profiles
        where user_id = (select auth.uid())
          and is_active = true
    );
$$;

-- Ordinary function: true only for an approved, active administrator.
-- Used by the trigger that limits deleting records to administrators.
create function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public, auth, pg_temp
as $$
    select exists (
        select 1
        from public.staff_profiles
        where user_id = (select auth.uid())
          and is_active = true
          and role = 'admin'
    );
$$;

create function private.check_room_available()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
    current_status text;
    room_capacity integer;
    active_admissions integer;
    should_check boolean;
begin
    should_check := new.discharge_date is null;

    if tg_op = 'UPDATE' then
        should_check := should_check and (
            new.room_number is distinct from old.room_number
            or old.discharge_date is not null
        );
    end if;

    if should_check then
        select availability_status, capacity
        into current_status, room_capacity
        from public.room
        where room_number = new.room_number
        for update;

        if current_status = 'Maintenance' then
            raise exception 'The selected room is under maintenance';
        end if;

        select count(*)
        into active_admissions
        from public.admission
        where room_number = new.room_number
          and discharge_date is null
          and admission_id is distinct from new.admission_id;

        if active_admissions >= room_capacity then
            raise exception 'The selected room has no available beds';
        end if;
    end if;

    return new;
end;
$$;

create function private.refresh_room_status(target_room_number text)
returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
    room_capacity integer;
    current_status text;
    active_admissions integer;
begin
    select capacity, availability_status
    into room_capacity, current_status
    from public.room
    where room_number = target_room_number
    for update;

    if current_status = 'Maintenance' then
        return;
    end if;

    select count(*)
    into active_admissions
    from public.admission
    where room_number = target_room_number
      and discharge_date is null;

    update public.room
    set availability_status = case
        when active_admissions = 0 then 'Available'
        when active_admissions < room_capacity then 'Beds Available'
        else 'Occupied'
    end
    where room_number = target_room_number;
end;
$$;

create function private.refresh_admission_room_status()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
    if tg_op = 'DELETE' then
        if old.discharge_date is null then
            perform private.refresh_room_status(old.room_number);
        end if;
        return old;
    end if;

    if tg_op = 'UPDATE' and old.discharge_date is null and (
        new.discharge_date is not null
        or old.room_number is distinct from new.room_number
    ) then
        perform private.refresh_room_status(old.room_number);
    end if;

    if new.discharge_date is null then
        perform private.refresh_room_status(new.room_number);
    end if;

    return new;
end;
$$;

create function private.check_medication_stock()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
    current_quantity integer;
    usable_quantity integer;
    med_name text;
begin
    select quantity_available, medication_name
    into current_quantity, med_name
    from public.medication
    where medication_id = new.medication_id
    for update;

    if not found then
        return new;  -- the foreign key reports a medication that does not exist
    end if;

    usable_quantity := current_quantity;
    if tg_op = 'UPDATE' and old.medication_id = new.medication_id then
        usable_quantity := usable_quantity + old.quantity;  -- the old amount goes back first
    end if;

    if usable_quantity <= 0 then
        raise exception 'Medication is out of stock';
    end if;

    if new.quantity > usable_quantity then
        raise exception 'Not enough stock of %: only % left', med_name, usable_quantity;
    end if;

    return new;
end;
$$;

create function private.decrease_medication_stock()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
    update public.medication
    set quantity_available = quantity_available - new.quantity
    where medication_id = new.medication_id;
    return new;
end;
$$;

create function private.restore_medication_stock()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
    update public.medication
    set quantity_available = quantity_available + old.quantity
    where medication_id = old.medication_id;
    return old;
end;
$$;

create function private.change_prescription_medication_stock()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
    update public.medication
    set quantity_available = quantity_available + old.quantity
    where medication_id = old.medication_id;

    update public.medication
    set quantity_available = quantity_available - new.quantity
    where medication_id = new.medication_id;
    return new;
end;
$$;

create function private.refresh_bill_status()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
    affected_bill_id bigint;
begin
    if tg_op = 'DELETE' then
        affected_bill_id := old.bill_id;
    else
        affected_bill_id := new.bill_id;
    end if;

    update public.bill b
    set payment_status = case
        when coalesce((select sum(p.amount_paid) from public.payment p where p.bill_id = affected_bill_id), 0) >= b.total_amount then 'Paid'
        when coalesce((select sum(p.amount_paid) from public.payment p where p.bill_id = affected_bill_id), 0) > 0 then 'Partially Paid'
        else 'Unpaid'
    end
    where b.bill_id = affected_bill_id;

    if tg_op = 'UPDATE' and old.bill_id is distinct from new.bill_id then
        update public.bill b
        set payment_status = case
            when coalesce((select sum(p.amount_paid) from public.payment p where p.bill_id = old.bill_id), 0) >= b.total_amount then 'Paid'
            when coalesce((select sum(p.amount_paid) from public.payment p where p.bill_id = old.bill_id), 0) > 0 then 'Partially Paid'
            else 'Unpaid'
        end
        where b.bill_id = old.bill_id;
    end if;

    if tg_op = 'DELETE' then
        return old;
    end if;
    return new;
end;
$$;

create trigger admission_room_check
before insert or update of room_number, discharge_date on public.admission
for each row execute function private.check_room_available();

create trigger admission_room_status_insert
after insert on public.admission
for each row execute function private.refresh_admission_room_status();

create trigger admission_room_status_update
after update of room_number, discharge_date on public.admission
for each row execute function private.refresh_admission_room_status();

create trigger admission_room_status_delete
after delete on public.admission
for each row execute function private.refresh_admission_room_status();

create trigger prescription_stock_check
before insert on public.prescription_item
for each row execute function private.check_medication_stock();

create trigger prescription_stock_decrease
after insert on public.prescription_item
for each row execute function private.decrease_medication_stock();

create trigger prescription_stock_restore
after delete on public.prescription_item
for each row execute function private.restore_medication_stock();

create trigger prescription_stock_change_check
before update of medication_id, quantity on public.prescription_item
for each row when (old.medication_id is distinct from new.medication_id or old.quantity is distinct from new.quantity)
execute function private.check_medication_stock();

create trigger prescription_stock_change
after update of medication_id, quantity on public.prescription_item
for each row when (old.medication_id is distinct from new.medication_id or old.quantity is distinct from new.quantity)
execute function private.change_prescription_medication_stock();

create trigger payment_bill_status_insert
after insert on public.payment
for each row execute function private.refresh_bill_status();

create trigger payment_bill_status_update
after update on public.payment
for each row execute function private.refresh_bill_status();

create trigger payment_bill_status_delete
after delete on public.payment
for each row execute function private.refresh_bill_status();

-- ---------------------------------------------------------------------
-- Extra integrity rules (close the gaps found in testing)
-- ---------------------------------------------------------------------

-- Room status is always calculated from the open admissions; only
-- 'Maintenance' can be chosen by hand, and only for an empty room.
create function private.check_room()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
    active_admissions integer;
begin
    select count(*)
    into active_admissions
    from public.admission
    where room_number = new.room_number
      and discharge_date is null;

    if new.capacity < active_admissions then
        raise exception 'Capacity cannot be lower than the % patients now in room %', active_admissions, new.room_number;
    end if;

    if new.availability_status = 'Maintenance' then
        if active_admissions > 0 then
            raise exception 'Room % still has admitted patients and cannot be put under maintenance', new.room_number;
        end if;
    else
        new.availability_status := case
            when active_admissions = 0 then 'Available'
            when active_admissions < new.capacity then 'Beds Available'
            else 'Occupied'
        end;
    end if;

    return new;
end;
$$;

-- A patient can have only one open admission.
create function private.check_open_admission()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
    other_admission bigint;
begin
    if new.discharge_date is null then
        select admission_id
        into other_admission
        from public.admission
        where patient_id = new.patient_id
          and discharge_date is null
          and admission_id is distinct from new.admission_id
        limit 1;

        if found then
            raise exception 'This patient is already admitted (admission %); discharge the patient first', other_admission;
        end if;
    end if;
    return new;
end;
$$;

-- A bill belongs to the patient of its source (filled in when left empty),
-- its total cannot drop below what was already paid, and its payment
-- status is always calculated, never typed by hand.
create function private.check_bill()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
    source_patient bigint;
    source_name text;
    paid numeric(10, 2);
begin
    if new.appointment_id is not null then
        select patient_id into source_patient from public.appointment where appointment_id = new.appointment_id;
        source_name := 'appointment';
    elsif new.admission_id is not null then
        select patient_id into source_patient from public.admission where admission_id = new.admission_id;
        source_name := 'admission';
    elsif new.prescription_id is not null then
        select patient_id into source_patient from public.prescription where prescription_id = new.prescription_id;
        source_name := 'prescription';
    end if;

    if source_patient is not null then
        if new.patient_id is null then
            new.patient_id := source_patient;
        elsif new.patient_id <> source_patient then
            raise exception 'The bill''s patient must be the patient of its %', source_name;
        end if;
    end if;

    select coalesce(sum(amount_paid), 0)
    into paid
    from public.payment
    where bill_id = new.bill_id;

    if new.total_amount < paid then
        raise exception 'The bill total (%) cannot be less than the % already paid', new.total_amount, paid;
    end if;

    new.payment_status := case
        when paid >= new.total_amount then 'Paid'
        when paid > 0 then 'Partially Paid'
        else 'Unpaid'
    end;
    return new;
end;
$$;

-- Once a bill exists, the patient of its appointment, admission or
-- prescription cannot be changed (the bill would point to someone else).
create function private.protect_billed_source()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
    source_id bigint := (to_jsonb(old) ->> (tg_table_name || '_id'))::bigint;
begin
    if exists (
        select 1
        from public.bill b
        where (tg_table_name = 'appointment' and b.appointment_id = source_id)
           or (tg_table_name = 'admission' and b.admission_id = source_id)
           or (tg_table_name = 'prescription' and b.prescription_id = source_id)
    ) then
        raise exception 'This % already has a bill, so its patient cannot be changed', tg_table_name;
    end if;
    return new;
end;
$$;

-- A payment cannot be larger than what is still owed, and cannot be dated
-- before the bill. The bill row is locked so that two payments made at the
-- same time cannot both pass the check.
create function private.check_payment()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
    v_total numeric(10, 2);
    v_issue date;
    v_paid numeric(10, 2);
begin
    select total_amount, issue_date
    into v_total, v_issue
    from public.bill
    where bill_id = new.bill_id
    for update;

    if not found then
        return new;  -- the foreign key reports a bill that does not exist
    end if;

    if new.payment_date < v_issue then
        raise exception 'A payment cannot be dated before its bill was issued (%)', v_issue;
    end if;

    select coalesce(sum(amount_paid), 0)
    into v_paid
    from public.payment
    where bill_id = new.bill_id
      and payment_id is distinct from new.payment_id;

    if v_paid + new.amount_paid > v_total then
        raise exception 'Payment of % exceeds the outstanding balance of % on bill %',
            new.amount_paid, v_total - v_paid, new.bill_id;
    end if;
    return new;
end;
$$;

-- A department's manager must be one of its own doctors.
create function private.check_department_manager()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
    if new.manager_doctor_id is not null
       and exists (select 1 from public.doctor where doctor_id = new.manager_doctor_id)
       and not exists (
           select 1 from public.doctor
           where doctor_id = new.manager_doctor_id
             and department_id = new.department_id
       ) then
        raise exception 'A department manager must be a doctor of that department';
    end if;
    return new;
end;
$$;

create function private.check_doctor_department()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
    if exists (
        select 1 from public.department
        where manager_doctor_id = new.doctor_id
          and department_id <> new.department_id
    ) then
        raise exception 'This doctor manages a department; choose a new manager before moving the doctor';
    end if;
    return new;
end;
$$;

-- Only administrators may delete records through the website or Data API.
-- (auth.uid() is empty in the SQL Editor, where the project owner works.)
create function private.require_admin_to_delete()
returns trigger
language plpgsql
set search_path = public, auth, pg_temp
as $$
begin
    if (select auth.uid()) is not null and not private.is_admin() then
        raise exception 'Only administrators can delete records';
    end if;
    return old;
end;
$$;

create trigger room_status_check
before insert or update on public.room
for each row execute function private.check_room();

create trigger admission_one_open_check
before insert or update of patient_id, discharge_date on public.admission
for each row execute function private.check_open_admission();

create trigger bill_check
before insert or update on public.bill
for each row execute function private.check_bill();

create trigger appointment_billed_patient_lock
before update of patient_id on public.appointment
for each row when (old.patient_id is distinct from new.patient_id)
execute function private.protect_billed_source();

create trigger admission_billed_patient_lock
before update of patient_id on public.admission
for each row when (old.patient_id is distinct from new.patient_id)
execute function private.protect_billed_source();

create trigger prescription_billed_patient_lock
before update of patient_id on public.prescription
for each row when (old.patient_id is distinct from new.patient_id)
execute function private.protect_billed_source();

create trigger payment_check
before insert or update on public.payment
for each row execute function private.check_payment();

create trigger department_manager_check
before insert or update of manager_doctor_id on public.department
for each row execute function private.check_department_manager();

create trigger doctor_department_check
before update of department_id on public.doctor
for each row when (old.department_id is distinct from new.department_id)
execute function private.check_doctor_department();

do $$
declare
    t text;
begin
    foreach t in array array['department', 'doctor', 'patient', 'room', 'appointment', 'admission',
                             'medical_record', 'prescription', 'medication', 'prescription_item',
                             'bill', 'payment']
    loop
        execute format(
            'create trigger %I before delete on public.%I for each row execute function private.require_admin_to_delete()',
            t || '_delete_admin_only', t);
    end loop;
end
$$;

-- ---------------------------------------------------------------------
-- Stored procedure (added for the course requirement).
-- Records a payment only if it does not exceed the bill's outstanding
-- balance. The bill row is locked FOR UPDATE so that two concurrent
-- payments cannot both pass the balance check. The AFTER INSERT trigger
-- payment_bill_status_insert then recalculates bill.payment_status.
-- Usage: call private.record_payment(2, 200.00, 'Card');
-- ---------------------------------------------------------------------
create procedure private.record_payment(
    p_bill_id bigint,
    p_amount numeric,
    p_method text,
    p_payment_date date default current_date
)
language plpgsql
set search_path = public, pg_temp
as $$
declare
    v_total numeric(10, 2);
    v_paid numeric(10, 2);
    v_status text;
begin
    select total_amount
    into v_total
    from public.bill
    where bill_id = p_bill_id
    for update;

    if not found then
        raise exception 'Bill % does not exist', p_bill_id;
    end if;

    select coalesce(sum(amount_paid), 0)
    into v_paid
    from public.payment
    where bill_id = p_bill_id;

    if p_amount is null or p_amount <= 0 then
        raise exception 'Payment amount must be positive';
    end if;

    if p_amount > v_total - v_paid then
        raise exception 'Payment of % exceeds the outstanding balance of % on bill %',
            p_amount, v_total - v_paid, p_bill_id;
    end if;

    insert into public.payment (bill_id, payment_date, amount_paid, payment_method)
    values (p_bill_id, p_payment_date, p_amount, p_method);

    select payment_status into v_status from public.bill where bill_id = p_bill_id;
    raise notice 'Bill % is now % (remaining balance %)', p_bill_id, v_status, v_total - v_paid - p_amount;
end;
$$;

revoke all on procedure private.record_payment(bigint, numeric, text, date) from public;
