# Linux log investigation: failed P&L reports

A practice incident, investigated with standard Linux commands. The log is **simulated**: `make_log.sh` generates it, and it contains no real company, user or trading data.

## Incident summary

| | |
|---|---|
| **Issue** | P&L reports failed because the application couldn't get a database connection |
| **Start** | 08:14:35 (first error) |
| **Last error** | 08:30:36 |
| **Recovered** | 08:31:45 (first successful report) |
| **Users affected** | All 4: asmith, bjones, cpatel, dkhan |
| **Impact** | 17 failed reports; none succeeded between 08:14 and 08:30 |

## Investigation

| Question | Command | Finding |
|---|---|---|
| How many errors? | `grep -c "ERROR" app.log` | 34 |
| When did they start and stop? | `grep "ERROR" app.log \| head -n 1` (then `tail -n 1`) | 08:14:35 to 08:30:36 |
| Which components failed? | `grep "ERROR" app.log \| awk '{print $4}' \| sort \| uniq -c` | 17 database, 17 report |
| Who was affected? | `grep "ERROR" app.log \| grep -o "user=[a-z]*" \| sort \| uniq -c` | All 4 users, so not one person's account |
| Any warning signs? | `grep "WARN" app.log` | Connection pool at 90% at 08:09, five minutes before the first error |
| What else was running? | `grep -E "\[batch\]\|\[db\]" app.log \| grep -v "ERROR"` | `position-load` started at 08:02 instead of 06:00 |
| Did it recover? | `grep "\[report\]" app.log \| grep "08:3[0-3]"` | Reports worked again from 08:31:45 |

There were also three slow-response warnings, at 07:12, 07:41 and 08:50. They fall outside the incident and no errors followed them, so they were ruled out as the cause.

## Timeline

| Time | Event |
|---|---|
| 06:00 | `position-load` was due to start |
| 08:02:30 | `position-load` starts, two hours late |
| 08:09:30 | Connection pool reaches 90% (18/20) |
| 08:14:35 | Pool exhausted (20/20); reports start failing |
| 08:31:30 | `position-load` finishes and releases 15 connections |
| 08:31:40 | Pool drops to 20% (4/20) |
| 08:31:45 | First successful report |

## Root cause

The `position-load` batch job ran two hours late, so it overlapped with users running reports. It was holding 15 of the 20 database connections when it finished. With so few left, the pool ran out and reports failed.

The log doesn't show **why** the job started late. The next step would be to check the scheduler and any job it depends on.

## Resolution

The service recovered without intervention once the job finished and released its connections.

## Prevention

1. **Alert on late jobs.** If `position-load` hasn't started by 06:15, support has time to act before users log in.
2. **Limit the job's connections.** A cap or a separate pool would stop one batch job from blocking users.

The pool warning at 08:09 should also raise an alert, as it came five minutes before the first failure.

## What I learned

- **`uniq -c` needs `sort` first.** I ran the user count without `sort` and got 17 separate lines instead of 4 totals, because `uniq` only compares lines that are next to each other.
- **Check who is affected early.** The failures were spread across all four users, which pointed to something shared rather than one account.
- **Not every warning matters.** Comparing times with the first error separated the connection pool warning from three unrelated slow responses.
- **The cause may not be logged as an error.** The late batch job only appeared as an `INFO` line, so searching for `ERROR` alone would have missed it.

## Run it yourself

Needs Linux or WSL with Bash.

```bash
chmod +x make_log.sh investigate.sh
./make_log.sh
./investigate.sh
```

| File | Purpose |
|---|---|
| `make_log.sh` | Generates the simulated log |
| `investigate.sh` | Runs each investigation step in order |
| `app.log` | The generated log (384 lines) |
| `evidence.txt` | Warnings, errors and batch events (40 lines) |
