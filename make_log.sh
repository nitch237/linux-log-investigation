#!/bin/bash
# Creates a simulated application log for troubleshooting practice.
LOG=app.log
> "$LOG"
users=(asmith bjones cpatel dkhan)

for h in 07 08; do
  for m in $(seq -w 0 59); do
    u=${users[$((10#$m % 4))]}
    t="2026-12-22 $h:$m"
    echo "$t:05 INFO  [web] User $u logged in" >> "$LOG"
    echo "$t:20 INFO  [pricing] Price refresh completed" >> "$LOG"

    case "$h:$m" in
      07:12|07:41|08:50) echo "$t:30 WARN  [web] Slow response 2100ms user=$u" >> "$LOG" ;;
      08:02) echo "$t:30 INFO  [batch] Job position-load started (scheduled 06:00, delayed)" >> "$LOG" ;;
      08:09) echo "$t:30 WARN  [db] Connection pool at 90% (18/20)" >> "$LOG" ;;
      08:31) echo "$t:30 INFO  [batch] Job position-load finished, 15 connections released" >> "$LOG"
             echo "$t:40 INFO  [db] Connection pool at 20% (4/20)" >> "$LOG" ;;
    esac

    if [ "$h" = "08" ] && [ $((10#$m)) -ge 14 ] && [ $((10#$m)) -le 30 ]; then
      echo "$t:35 ERROR [db] Connection pool exhausted (20/20)" >> "$LOG"
      echo "$t:36 ERROR [report] P&L report failed user=$u reason=no database connection" >> "$LOG"
    else
      echo "$t:45 INFO  [report] P&L report generated user=$u" >> "$LOG"
    fi
  done
done
echo "Created $LOG with $(wc -l < "$LOG") lines"
