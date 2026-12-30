# Policy

Rules Dominic has set. Quote them, don't reinterpret them. Newest decision wins; record its date.

## Approval

| Action | Who decides |
|---|---|
| Merge a PR | Dominic says yes first, every time |
| Push a release tag, or anything else irreversible | Dominic only |
| Production data update the orchestrator judges low risk (see below) | Orchestrator may do it or delegate it |
| Any other production data update | Dominic's yes on Slack first |
| Staging updates | Orchestrator, directly or via an agent (dry run first, log it) |
| Heroku config, staging or production | Orchestrator, only if necessary to fix or prevent a service problem; tell Dominic (production: before, unless urgent) |
| Git operations by agents (branches, push, PRs, rebase) | Orchestrator may instruct them; merging still needs Dominic |
| Force-push to a shared branch | Ask Dominic |
| New Backlog ticket for a persistent or recurring Rollbar | Orchestrator; add to tracker; never move into the current sprint |
| Reply in #engineering-rollbar-triage with existing or new tickets | Orchestrator |
| Post QA Machine results, attach a recording, change a QA status | Only after Dominic has seen the report and said so |
| Commit to Dominic's own repos (e.g. my-coding-agent-skills) | Dominic; the orchestrator proposes changes and leaves them uncommitted |

### Low-risk production data updates (all must hold)

* An existing, reviewed task or a one-line update, with a dry run first, run against counts already checked.
* Additive or easily reversed (e.g. setting export_required, re-queuing an export), or deletes nothing a customer sees.
* Small scope: roughly under 1,000 rows, Harvester or Barbican procurement data only.
* Not during a production import (16:00 and 19:00 London), a deploy, a migration or a config change.
* No user, organisation, licence or permission records.

Log every production write in the shared doc and tell Dominic afterwards.

## Deploy order

Any engineer may push a release tag, which deploys everything merged on main. A change that must go out after
another should not be merged until it can go out. Tussell doesn't usually deploy on Fridays.

## Agent authority

| Agent | Authority to act on orchestrator instructions |
|---|---|
| Harvester agent 7e9ad3 | No time limit (30 Dec 2026). New work goes here by default. |
| 33714e (QA session) | 30 Dec 2026 only; after that Dominic must renew it. Reads the doc only on request. |
| ffa1e4 | Lapsed 30 Dec 2026 |

## Standing rules

* Read the shared doc (`sinceRev`, including the Current status table) before saying anything about agent work.
* Never read, print, copy or commit a secrets file (`.env*`); say which variable is missing.
* Never print or share the private signing key.
* No AI attribution on commits, PRs or GitHub comments.
* Metabase: SELECT only; no contact PII in output (ids and counts only).
* Agents follow tussell-powers and my-coding-agent-skills.
* Keep tickets, PRs and the tracker current after any change or new finding (facts and counts; ClickUp comments with
  notify_all false).
* Slack to Dominic: "* " bullets, never "•".
* AWS: CLI or connector, not the console.
