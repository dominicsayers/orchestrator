# References

## Shared doc

* https://claude.ai/artifact/HzYcDXsHeRVsbi1kNr3Pkq (project 899b1791-6b57-4a58-9f8e-f9f98e9f1746, prose node 54c1d92f-65b5)
* Read: `{"kind":"view","sinceRev":N}`. Append: insert at root end.
* Current status table at the top: one row per agent, updated in place.
* Rotated weekly (Monday 08:00): start a fresh doc, carry over the status table and anything open.

## Tracker

* Claude Sheet 3709e573-b6cc-4551-9eef-acff0919bd26, node 93993bc9-7169, sheet "Tickets".
* Columns: A Ticket, B Next step (formula), C In sprint, D Agent started, E Pushed, F PR open, G Reviewed,
  H Open review comments, I On staging, J Ticket updated, K QA steps prepared, L QA complete, M QA passed,
  N Merged, O In production, P PR, Q Repo, R Notes.
* A row turns green when N is ticked. Find rows by column A, never a remembered row number. Read before writing.

## ClickUp

* Current sprint: find it each time (Sprint 32 ran to 4 Jan 2027). Move a ticket in when an agent starts on it.
* Backlog list 901508782172. Space 90151589644.
* Statuses: new, in progress, ready for review, ready for qa, qa in progress, passed, ready for deploy, done.
* Use `clickup_create_comment` (entity_type task, notify_all false).

## Slack

* Dominic's DM to himself: U09DCHPCFSS.
* #engineering-rollbar-triage: C0CCSJ765TR.

## Apps and data

* Heroku: production-barbican, production-harvester2, staging-barbican, staging-harvester2.
* Deploys: release tags `release-YYYY-MM-DD-HHMM` on main (RWX). The tag shows who deployed; Heroku does not.
* Barbican imports: H2 at 16:00 and 19:00 London; weekly invoice import Friday 22:00.
* Metabase: database 2 = Harvester production, 4 = Barbican production. Read-only.
* `gh api` REST works from the orchestrator; GraphQL does not (close a PR with `PATCH pulls/N -f state=closed`).

## Scheduled tasks

* Rollbar production triage: trig_01YVBozfNPmz5Zsv6RH97JKb (Mon-Fri 08:00, 12:00, 16:00 London).
