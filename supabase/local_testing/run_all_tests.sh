#!/bin/sh
# run_all_tests.sh - LOCAL TESTING ONLY (never on Supabase).
# Builds the database from scratch twice with 00-07, then runs every test
# and writes the results_*.txt files next to this script.
# Usage: sh run_all_tests.sh "psql -X -h HOST -p PORT -U postgres" DBNAME
PSQL="$1"; DB="$2"; cd "$(dirname "$0")"
# Works both in the submission pack (all files together) and in the repository
# (01-07 in supabase/, this script and the tests in supabase/local_testing/).
S=.; [ -f 01_schema.sql ] || S=..
$PSQL -d postgres -qc "drop database if exists $DB" -c "create database $DB" 2>/dev/null
build() {
  for f in 00_local_supabase_shim.sql $S/01_schema.sql $S/02_functions_triggers.sql $S/03_views.sql $S/04_seed_data.sql; do
    $PSQL -d $DB -q -v ON_ERROR_STOP=1 -f $f > /dev/null 2>&1 || { echo "BUILD FAILED in $f"; exit 1; }
  done
  $PSQL -d $DB -qc "insert into auth.users (id, email) values
    ('11111111-1111-1111-1111-111111111111', 'admin@hospital.local'),
    ('22222222-2222-2222-2222-222222222222', 'staff@hospital.local'),
    ('33333333-3333-3333-3333-333333333333', 'pending@hospital.local'),
    ('44444444-4444-4444-4444-444444444444', 'inactive@hospital.local') on conflict do nothing"
  sed 's/REPLACE_WITH_ADMIN_EMAIL/admin@hospital.local/' $S/07_security.sql > /tmp/07_security_local.sql
  $PSQL -d $DB -v ON_ERROR_STOP=1 -f /tmp/07_security_local.sql > results_07_security.txt 2>&1 || { echo "BUILD FAILED in 07"; exit 1; }
}
build && build && echo "Build 00-07 ran twice from scratch without errors." > results_build.txt
$PSQL -d $DB -c "select 'department' t, count(*) from department union all select 'doctor', count(*) from doctor union all select 'patient', count(*) from patient union all select 'room', count(*) from room union all select 'appointment', count(*) from appointment union all select 'admission', count(*) from admission union all select 'medical_record', count(*) from medical_record union all select 'prescription', count(*) from prescription union all select 'medication', count(*) from medication union all select 'prescription_item', count(*) from prescription_item union all select 'bill', count(*) from bill union all select 'payment', count(*) from payment" >> results_build.txt
$PSQL -d $DB -c "select tablename, indexname, indexdef from pg_indexes where schemaname='public' order by tablename, indexname" > results_indexes.txt
$PSQL -d $DB -c "select event_object_table as table_name, trigger_name, action_timing, string_agg(event_manipulation, ' OR ') as events from information_schema.triggers where trigger_schema='public' group by 1,2,3 order by 1,2" > results_triggers.txt
$PSQL -d $DB -f tests_integrity.sql > results_integrity_tests.txt 2>&1
$PSQL -d $DB -f tests_access_control.sql > results_07_access_tests.txt 2>&1
$PSQL -d $DB -f tests_features.sql > results_features.txt 2>&1
sh tests_concurrency.sh "$PSQL -d $DB" > results_concurrency_test.txt 2>&1
$PSQL -d $DB -f $S/05_queries.sql > results_05_queries.txt 2>&1
$PSQL -d $DB -f $S/06_transactions.sql > results_06_transactions.txt 2>&1
cat results_integrity_tests.txt results_07_access_tests.txt results_concurrency_test.txt results_features.txt > /tmp/all_checks.txt
P=$(grep -c "^PASS" /tmp/all_checks.txt); F=$(grep -c "^FAIL" /tmp/all_checks.txt)
{ echo "Checks run: $((P + F))   PASS: $P   FAIL: $F"
  for t in T1 T2 T3 T4 T5 T6 T7 T8 T9 T10 T11 T12 T13 T14; do
    n=$(grep -c "^PASS  ${t}[a-z]" /tmp/all_checks.txt); f=$(grep -c "^FAIL  ${t}[a-z]" /tmp/all_checks.txt)
    [ "$f" = 0 ] && echo "$t: all $n checks passed" || echo "$t: $f of $((n + f)) checks failed"
  done
  echo "Report Section 4.1 (F checks): $(grep -c '^PASS  F' /tmp/all_checks.txt) passed, $(grep -c '^FAIL  F' /tmp/all_checks.txt) failed"; } > results_summary.txt
cat results_summary.txt
