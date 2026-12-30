# Orchestrator

How the cloud Claude orchestrator works with Dominic and the local coding agents at Tussell.
The orchestrator reads this repo at the start of a session and keeps it up to date.

* [policy.md](policy.md): who may approve what, and what the orchestrator may do on its own
* [checks.md](checks.md): the daily check routine
* [signed-instructions.md](signed-instructions.md): how instructions to local agents are written and signed
* [references.md](references.md): ids, lists, channels and links the routine uses
* [kit/](kit/README.md): the version another person can set up, and [migration.md](migration.md) for moving to it

Local agents follow the `orchestrated-agent` skill in
[my-coding-agent-skills](https://github.com/dominicsayers/my-coding-agent-skills), not this repo.

Live state is not kept here: it is in the shared doc (agents' Current status table and log), the tracker sheet,
ClickUp and GitHub. This repo holds rules and routine only.

The private signing key is never committed. Only `keys/orchestrator.pub.pem` is here.
