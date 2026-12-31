# Local HTML dashboard

## Problem

In `dashboard.md` the progress marks sit in one cell and the stage names in a sentence above the table, so a reader has
to count along to know what a mark means.

## Decision

Build an HTML page on the person's machine from the ticket files. Nothing is published, so it cannot be read from
another device. `dashboard.md` stays as it is, for reading on GitHub.

Rejected: SVG bars inside `dashboard.md` (no folding, cramped tables), a Claude artifact (copies ticket data to
claude.ai) and GitHub Pages (public outside Enterprise Cloud).

## Use

```sh
./bin/view ~/orchestrator-state
```

This pulls the state repository, builds the page, opens it in the browser, then repeats every 60 seconds until stopped.
`--once` builds a single time and `--no-open` leaves the browser alone.

## Parts

* `bin/dashboard STATE_DIR --html FILE` writes the page, using the same ticket reading and next-step rules as the
  Markdown.
* `bin/view` runs `git pull --ff-only`, calls `bin/dashboard`, and opens the page (`wslview`, `explorer.exe`, `xdg-open` or `open`).
* The page is written to `~/.cache/orchestrator/`, outside the state repository, so it cannot be committed.

## Page

In order: files with mistakes, "Needs you", blocked work, code changes, data tasks, not started, done (folded).

Each started ticket is a card with its title, next step, links, agent and a labelled stage bar. Notes are folded. Stages
are grouped into phases. A ticket not started is one line, which opens to show its
notes and says if it is blocked.

The phases are:

| Type | Phase | Stages |
| --- | --- | --- |
| Code | Build | In sprint, agent started, pushed |
| Code | Review | PR open, reviewed |
| Code | Staging | On staging, ticket updated |
| Code | QA | Prepared, complete, passed |
| Code | Release | Merged, in production |
| Data | Staging | Dry run, confirmed, checks |
| Data | Production | Dry run, confirmed, checks |
| Data | Report | Counts posted |

A stage is done (filled green, with a tick), next (outlined, with a halo and a highlighted label), to do (hollow) or skipped (dashed). Shape carries the meaning as well as
colour. Blocked work and open review comments mark the card with a warning. The page follows the system's light or dark
setting and needs no network.

The page reloads itself every 60 seconds. A short script keeps folded sections as the reader left them.

For code, review runs beside staging and QA once the pull request is open, so a card can name and mark two next stages.
Both must be done or skipped before the merge is next.

## Errors

* If the pull fails, the page is still built and says that it may be out of date, with the reason.
* The page shows when it was built and when the state repository last changed.
* A ticket file with a mistake is listed at the top and the others still show.
* All ticket text is escaped. Only `http` and `https` addresses become links.

## Tests

* `test/dashboard_test.py`: stage states and phases, skipped and blocked work, escaping, unsafe links.
* `test/run.sh`: `bin/view --once --no-open` against a local remote, including a failed pull.
* By eye: the page with the real tickets, in light and dark.

## Also changes

The "Seeing progress" section of `README.md`.
