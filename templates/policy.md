# Policy

Your rules for the orchestrator. It quotes them and does not reinterpret them. The newest decision wins: record its
date. These defaults are cautious: loosen them when you trust the setup.

An instruction to a local agent cannot allow more than the table in the agent skill.

## Approval

| Action | Who decides |
| --- | --- |
| Read code, tickets, logs and dashboards | Orchestrator |
| Instruct an agent to branch, push and open a pull request | Orchestrator |
| Merge a pull request | You say yes first, every time |
| Release, deploy or anything irreversible | You only |
| Any change to production data or configuration | You say yes first, every time |
| Changes to staging | TO FILL IN |
| Force-push to a shared branch | You say yes first |
| Create or update tickets | TO FILL IN |
| Post in a shared channel | TO FILL IN (which channels, and whether you see the text first) |

## Agent authority

Which agents may act on instructions, and until when.

| Agent | Authority |
| --- | --- |
| TO FILL IN | TO FILL IN |

## Team rules

Local agents read this section. It can restrict what they do, never allow more.

* Deploy rules (days or times to avoid): TO FILL IN
* Attribution on commits and pull requests: TO FILL IN
* Skills or conventions agents must follow: TO FILL IN

## Always

* Never read, print or commit a secrets file, and never print or share the signing key.
* Log ids and counts only, with no personal data.
* Read a ticket's comments and status just before changing it, and don't repeat what is already there.
