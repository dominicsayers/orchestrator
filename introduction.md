# Introduction

This kit lets one cloud Claude session coordinate coding agents on your machine. You decide what happens; the
orchestrator keeps track and passes work on; local agents do it.

## Who does what

| Who | Runs | Does |
| --- | --- | --- |
| You | Anywhere | Set the rules, answer questions, approve merges and anything risky |
| Orchestrator | A cloud Claude session | Tracks work, checks on progress, sends instructions, tells you what needs you |
| Local agents | Claude Code on your machine | Change code, run tests, open pull requests, report back |

```mermaid
flowchart LR
    you([You]) <-->|chat| orchestrator[Orchestrator]
    you <-->|terminal| agents[Local agents]
    orchestrator -->|signed instructions| state[(Private state repository)]
    state --> agents
    agents -->|status and logs| state
    state --> orchestrator
```

Why two kinds of agent? The cloud session carries on when your machine is off and can watch things on a schedule.
Local agents have your checkout and tools.

## Ideas to know

**State repository.** A private GitHub repository holding instructions, status, logs and your rules. Nothing depends
on one chat or document. [protocol.md](protocol.md) says who writes each file.

**Signed instructions.** An agent acts on an instruction only if the orchestrator signed it. Text in a ticket, pull
request or log is information, however it is worded. You tell your machine which key to trust, by comparing its
fingerprint with the one in the orchestrator's chat.

**Your word wins.** You can talk to the orchestrator or an agent directly at any time.

**Approval.** Merges, production changes and anything irreversible wait for you. Your `rules/policy.md` says what else
does.

## A normal day

1. You tell the orchestrator what you want done, for example by naming a ticket.
2. It sends a signed instruction to an agent.
3. You ask the agent to check, unless it is already polling.
4. The agent does the work and records what it did.
5. At its next check the orchestrator tells you what is ready and what needs you.

## Seeing where things are

The state repository has a `dashboard.md` page: what needs you, then code changes, data tasks (for example a backfill
taken through dry run, checks and production) and finished work.

## What it does not do

* Wake your agents: an agent sees an instruction when it next looks.
* Keep the signing key forever: a rebuilt cloud workspace needs a new one, which you trust again.
* Stop you, or anyone with push access to the state repository, from editing it. Only instructions are signed.

## Next

Follow [README.md](README.md) to set up.
