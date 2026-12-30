# Moving from the prototype to the kit

A checklist for switching the running orchestrator to `kit/`. Do it outside the check times, with no agent in the
middle of a task.

## Before

- [ ] This repository is on GitHub, and the orchestrator can read it.
- [ ] Every instruction in the shared doc has been acted on or has expired.

## Set up

- [ ] Follow steps 1 to 4 of [kit/README.md](kit/README.md). Use your running orchestrator chat, which already has
      your connectors.
- [ ] Check that the fingerprint you trusted is the one shown in that chat.

## Move the rules

Copy the three files over the templates, then edit them: they describe the shared doc and the sheet.

```sh
STATE=~/orchestrator-state
git -C "$STATE" pull
cp policy.md checks.md references.md "$STATE/rules/"
```

- [ ] `checks.md`: read `agents/` instead of the shared doc. Update ticket files and run `bin/dashboard` instead of
      editing the tracker sheet.
- [ ] `references.md`: remove the "Shared doc" and "Tracker" sections.
- [ ] `policy.md`: rename "Standing rules" to "Team rules", the section agents read. Keep in it what agents must do:
      follow `tussell-powers` and `my-coding-agent-skills`, and no AI attribution on commits, pull requests or comments.
- [ ] `checks.md`: keep the quiet hours. Agents that poll use them. Your agents polled at 7 and 37 minutes past the
      hour; say so to each agent if you want that again.
- [ ] `policy.md`: replace "Read the shared doc (`sinceRev` ...)" and "Log every production write in the shared doc".
      Rename agents in "Agent authority" to the new form, for example `harvester-7e9ad3`.
- [ ] Publish:

```sh
kit/bin/publish "$STATE" "move rules from the prototype" rules
```

- [ ] Ask the orchestrator to read `rules/`, and approve what it shows you.

## Move the tracker

- [ ] Ask the orchestrator to write a ticket file for each unfinished row on both tabs of the sheet, then build the
      dashboard. Finished rows can stay in the sheet as history.
- [ ] Compare `dashboard.md` with the sheet. Note anything missing.

## Switch

- [ ] Ask the orchestrator to cancel its scheduled checks and schedule new ones from the new `rules/checks.md`.
- [ ] Tell it to stop writing to the shared doc and the sheet.
- [ ] Start each local agent on the `orchestrator-agent` skill. Do not load `orchestrated-agent` in the same session.
- [ ] Send one test instruction, and check that the agent accepts it and its status appears on your side.

To go back before "Tidy up": restore the old checks and use the shared doc again. Nothing has been deleted.

## Tidy up

After a few working days:

- [ ] Delete `policy.md`, `checks.md`, `references.md`, `signed-instructions.md` and `keys/` from this repository.
- [ ] Move `kit/` to the top level, replace `README.md` with the kit's, and delete this file.
- [ ] Remove `orchestrated-agent` from your skills repository.
- [ ] Delete the `orchspike` test repository.
- [ ] Before inviting your colleague, decide whether the history is acceptable. It keeps the deleted files, including
      your Slack and tracker ids. If not, give them a fresh repository containing only the kit.
