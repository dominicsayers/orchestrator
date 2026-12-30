# Checks

Checks run in the orchestrator's chat as a chain of send_later reminders. The last check of each day schedules the
next day's set. Quiet hours: no checks 20:00-08:00 London.

## Schedule (London, Mon-Fri)

| Time | Check |
|---|---|
| 09:30 | Full |
| 12:30 | Light, plus the 12:00 triage post |
| 14:30 | Full |
| 16:25 | Light, plus the 16:00 triage post and the 16:00 import |
| 19:30 | Full, plus the 19:00 import; schedule the next day |

Weekends and bank holidays: one check at 09:30 and 19:30, unless something is in progress.

## Every check

1. Read the shared doc since the last revision. Answer agent questions. Note status-row changes.
2. Agent PRs: `gh api "repos/tussell-dev/harvester_v2/pulls?state=all&sort=updated&direction=desc&per_page=10"`
   and the same for barbican. Reviews, CI, merges.
3. Release tags on both repos (`gh api repos/tussell-dev/<repo>/tags`). For each newly live PR: tick In production,
   note the release, move ClickUp to done if needed.
4. Update ClickUp, PRs and the tracker for anything that moved.

## Full check, in addition

* Mezmo: `(host:production-barbican OR host:production-harvester2) ("H2 Import >>>> Complete" OR R14 OR R15 OR H10 OR H12 OR "Error R")`.
  Expect "Complete" after the 16:00 and 19:00 imports. Mezmo's time picker is UK local time; logs are UTC.
* Rollbar barbican and harvester production, active, error/critical: anything first seen since the last check, or spiking.
* Heroku `ps_list` for both production apps if anything looks wrong; Harvester should have at least 2 web dynos.

## Triage posts

The "Rollbar production triage" scheduled task posts in #engineering-rollbar-triage at 08:00, 12:00 and 16:00
London, Mon-Fri including bank holidays. Read each new post at the next check. Reply in its thread with existing or
new tickets for anything worse than "Keep watching". Create Backlog tickets for persistent or recurring items.

## Telling Dominic

* Straight away (Slack DM to himself): anything service-affecting, or anything that needs him (a merge, a production
  write that isn't low risk, a QA verdict to review, an agent question for him).
* End of day: one short summary at the 19:30 check, only if something happened.
