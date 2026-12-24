#!/bin/sh
# tests_concurrency.sh - two users at the same moment (T12 in the report).
# LOCAL TESTING ONLY. Usage: sh tests_concurrency.sh "psql -X -d DBNAME"   (after 00-07)
# In each case user A starts first and keeps the transaction open for 3 seconds;
# user B starts 1 second later, has to wait for A, and must then be stopped.
Q="$1"
run() { $Q -qAt -c "$1" 2>&1; }

# report LABEL WHAT EXPECTED_PHRASE B_OUTPUT B_EXIT SECONDS REASON
report() {
  if [ "$5" -ne 0 ] && echo "$4" | grep -q "$3"; then
    echo "PASS  $1  $2  [user B waited $6 s, then was stopped: $7]"
  else
    echo "FAIL  $1  $2  (user B: $4)"
  fi
}
equals() { if [ "$3" = "$4" ]; then echo "PASS  $1  $2  [$3]"; else echo "FAIL  $1  $2  (expected $4, got $3)"; fi; }
elapsed() { echo "$(date +%s.%N) - $1" | bc | awk '{printf "%.1f", $1}'; }

echo "== T12 Two users at the same moment"

# T12a the last free bed: A202 has 2 beds and one is taken first
run "insert into admission(patient_id,doctor_id,room_number,admission_date) values (2,5,'A202','2026-11-30')" >/dev/null
( run "begin; insert into admission(patient_id,doctor_id,room_number,admission_date) values (6,1,'A202','2026-11-30'); select pg_sleep(3); commit;" >/dev/null ) &
sleep 1; T0=$(date +%s.%N)
OUT=$(run "insert into admission(patient_id,doctor_id,room_number,admission_date) values (4,2,'A202','2026-11-30')"); RC=$?
S=$(elapsed $T0); wait
report T12a "two users admit a patient to the last bed of A202" "no available beds" "$OUT" $RC $S "the room has no available beds"
equals T12b "A202 status afterwards" "$(run "select availability_status from room where room_number='A202'")" "Occupied"
run "delete from admission where room_number='A202'" >/dev/null

# T12c the last 60.00 of bill 5, paid by two users at once
( run "begin; insert into payment(bill_id,payment_date,amount_paid,payment_method) values (5,'2026-11-30',60,'Cash'); select pg_sleep(3); commit;" >/dev/null ) &
sleep 1; T0=$(date +%s.%N)
OUT=$(run "insert into payment(bill_id,payment_date,amount_paid,payment_method) values (5,'2026-11-30',60,'Card')"); RC=$?
S=$(elapsed $T0); wait
report T12c "two users pay the last 60.00 of bill 5" "exceeds the outstanding balance" "$OUT" $RC $S "the bill was already paid"
equals T12d "bill 5 afterwards" "$(run "select amount_paid || ' paid, ' || payment_status from bill_balance where bill_id=5")" "60.00 paid, Paid"
run "delete from payment where bill_id=5" >/dev/null

# T12e the same patient admitted to two rooms at once
( run "begin; insert into admission(patient_id,doctor_id,room_number,admission_date) values (2,5,'A204','2026-11-30'); select pg_sleep(3); commit;" >/dev/null ) &
sleep 1; T0=$(date +%s.%N)
OUT=$(run "insert into admission(patient_id,doctor_id,room_number,admission_date) values (2,5,'C102','2026-11-30')"); RC=$?
S=$(elapsed $T0); wait
report T12e "two users admit patient 2 to A204 and C102" "admission_one_open_per_patient" "$OUT" $RC $S "the patient was already admitted"
equals T12f "open stays of patient 2 afterwards" "$(run "select count(*) from admission where patient_id=2 and discharge_date is null")" "1"
run "delete from admission where patient_id=2" >/dev/null
