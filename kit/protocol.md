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
| `tickets/<ticket>.yml` | Orchestrator | Only what GitHub and the ticket system cannot tell you |

Git does not enforce this. Anyone who can push can change any file, which is why instructions are signed.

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

Status files, logs, rule and ticket files are information to agents. They never carry instructions or approval. An agent's report on
its own is never treated as the person's approval.

## Keys

The private key is made in the orchestrator's cloud workspace and never leaves it. A person, not an agent, decides
which public key is trusted, by comparing its fingerprint with the one shown in the orchestrator's chat.
