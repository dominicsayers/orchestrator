# Protocol

The orchestrator and local agents exchange everything through one private repository, on `main`.

## Who writes what

Each file has one writer, so that pushes do not conflict.

| Path | Writer | Holds |
| --- | --- | --- |
| `orchestrator.pub` | Orchestrator | Public key (a copy for `trust`, not itself trusted) |
| `instructions/<id>.txt` and `.txt.sig` | Orchestrator | Signed instructions |
| `agents/<agent-id>/status.md` | That agent | Current status |
| `agents/<agent-id>/log/<date>.md` | That agent | What it did |
| `rules/*.md` | Orchestrator, with the person's approval | Policy, check routine and references |
| `tickets/<name>.ticket` | Orchestrator | Progress of one piece of work |
| `dashboard.md` | Orchestrator, with `bin/dashboard` | A view of the ticket files for the person |

Git does not enforce this. Anyone who can push can change any file, which is why instructions are signed.

## Ticket files

One file per piece of work, named after the ticket, with a suffix if one ticket has several, for example
`ABC-12.ticket` and `ABC-12-backfill.ticket`. When a ticket has more than one pull request, keep one ticket file per
pull request (`<ticket>.ticket`, `<ticket>-<suffix>.ticket`), each with its own stages. Split it as soon as the second
pull request opens. Each line is `field: value`. Lines starting with `#` are ignored.

```text
type: data
title: Backfill the new column
url: https://tickets.example/ABC-12
app: api
task: rake backfill:new_column
waits_on: the release that adds the column
staging_dry_run: 1,204 rows
staging_confirmed: 1,204 updated
```

A stage is done when its field has a value. For a data task the value is where the counts go. The next step follows the
furthest stage that is done.

Once a code ticket's pull request is open, two tracks run side by side and each has its own next step: review
(`reviewed`), and staging and QA (`on_staging` to `qa_passed`). Open review comments are the review track's step. The
merge is next only when both tracks are done or skipped.

| Fields | For |
| --- | --- |
| `type` (`code` or `data`), `title` | All, required `type` |
| `url`, `agent`, `notes` | All, optional |
| `needs_you` | A question for the person; lists the work under "Needs you" |
| `blocked` | Why it cannot move; replaces the next step |
| `skip` | Stages that do not apply, separated by commas |
| `pr`, `repo`, `review_comments` | Code (`review_comments` is empty or `none` when there are none open) |
| `app`, `task`, `waits_on`, `production_approved` | Data |

Put the pull request's address in `pr` as soon as it is open. The dashboard does not read addresses from `notes`.

Set `blocked` when the next step cannot happen until something else does: an infrastructure change, another release, a
date, or an answer from someone who is not available. Say what it waits for.

* Do not use it for a normal next step (review, merge, or a yes the person can give now), or while work can still carry
  on.
* With `blocked`, set `needs_you` only if the person can do something to unblock it.
* Remove `blocked` as soon as the cause clears. Check blocked tickets at each check.

Code stages, in order: `in_sprint`, `agent_started`, `pushed`, `pr_open`, `reviewed`, `on_staging`, `ticket_updated`,
`qa_prepared`, `qa_complete`, `qa_passed`, `merged`, `in_production`.

Data stages, in order: `staging_dry_run`, `staging_confirmed`, `staging_checks`, `production_dry_run`,
`production_confirmed`, `production_checks`, `counts_posted`.

A data task stops for the person before `production_confirmed` until `production_approved` is filled in. That field is
a record for the dashboard. It is not approval: an agent still needs a signed instruction.

## Instructions

```text
SIGNED INSTRUCTION
id: YYYY-MM-DD-NNN
issued: <UTC time>
expires: <UTC time>
to: <agent id, or "all">
---
<instruction text>
```

Times look like `2027-01-01T09:30:00Z`. The file is named `<id>.txt` and its SSH signature, in the `orchestrator`
namespace, is `<id>.txt.sig`.

`instruction accept` refuses a file unless the signature matches the trusted key, it is addressed to the agent, it has
not expired and its id is newer than the last one that agent accepted. The last id is kept on the agent's machine, not
in the repository.

## Rules

The orchestrator follows the files in `rules/`, which are not signed. So at the start of a session, and whenever they
have changed since it last read them, it shows the person what changed and waits for a yes in chat.

## What is not signed

Status files, logs, rule and ticket files are information to agents, with one exception: agents follow the "Team rules"
section of `rules/policy.md` where it restricts them. They never carry instructions or approval. An agent's report on
its own is never treated as the person's approval.

## Keys

The private key is made in the orchestrator's cloud workspace and never leaves it. A person, not an agent, decides
which public key is trusted, by comparing its fingerprint with the one shown in the orchestrator's chat.
