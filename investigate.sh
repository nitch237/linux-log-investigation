#!/bin/bash
# Runs each step of the investigation against a log file (default: app.log).
LOG=${1:-app.log}
[ -r "$LOG" ] || { echo "Cannot read $LOG. Run ./make_log.sh first." >&2; exit 1; }

step() { printf '\n== %s ==\n' "$1"; }

step "1. How many errors?"
grep -c "ERROR" "$LOG"

step "2. First and last error"
grep "ERROR" "$LOG" | head -n 1
grep "ERROR" "$LOG" | tail -n 1

step "3. Which components failed?"
grep "ERROR" "$LOG" | awk '{print $4}' | sort | uniq -c

step "4. Who was affected?"
grep "ERROR" "$LOG" | grep -o "user=[a-z]*" | sort | uniq -c

step "5. Any warnings?"
grep "WARN" "$LOG"

step "6. What were the database and batch jobs doing?"
grep -E "\[batch\]|\[db\]" "$LOG" | grep -v "ERROR"

step "7. Did reports recover?"
grep "\[report\]" "$LOG" | grep "08:3[0-3]"

grep -E "WARN|ERROR|batch" "$LOG" > evidence.txt
step "Evidence saved"
wc -l evidence.txt
