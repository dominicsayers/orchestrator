# HTML Dashboard Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use tussell-powers:executing-plans to implement this plan task-by-task.

**Goal:** A local HTML dashboard with a labelled stage bar for each open ticket, as designed in
`2026-12-31-html-dashboard-design.md`.

**Architecture:** `bin/dashboard` gains a `--html FILE` mode that reuses its ticket reading and next-step rules.
`bin/view` pulls the state repository, builds the page outside it and opens it, repeating every 60 seconds.

**Tech Stack:** Python 3 standard library, Bash, `unittest`, `test/run.sh`.

**Commits:** the person makes their own. Never run `git commit` or `git push` in this repository. At the end of each
task, leave the changes uncommitted and report the suggested message.

**Style:** no comments beyond the existing file headers, and no em dashes anywhere.

---

## Task 1: HTML page

**Files:**

* Modify: `bin/dashboard`
* Test: `test/dashboard_test.py`

### Step 1: Write the failing tests

Add to `DashboardTest`:

```python
    def page(self):
        target = self.state / "out" / "page.html"
        result = subprocess.run([str(DASHBOARD), str(self.state), "--html", str(target)], capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        return target.read_text()

    def card(self, page, name):
        return page.split(f'id="ticket-{name}"')[1].split("</article>")[0]

    def stage(self, card, stage):
        return card.split(f'data-stage="{stage}" data-state="')[1].split('"')[0]

    def test_html_marks_each_stage(self):
        self.ticket("T-1", code("reviewed", skip="ticket_updated"))
        card = self.card(self.page(), "T-1")
        self.assertEqual(self.stage(card, "reviewed"), "done")
        self.assertEqual(self.stage(card, "on_staging"), "next")
        self.assertEqual(self.stage(card, "ticket_updated"), "skip")
        self.assertEqual(self.stage(card, "merged"), "todo")
        self.assertIn("Deploy to staging", card)
        for phase in ("Build", "Review", "Staging", "QA", "Release"):
            self.assertIn(f">{phase}<", card)

    def test_html_data_phases(self):
        self.ticket("D-1", data("staging_checks", app="api", waits_on="the release"))
        card = self.card(self.page(), "D-1")
        self.assertEqual(self.stage(card, "production_dry_run"), "next")
        self.assertIn(">Production<", card)
        self.assertIn("the release", card)

    def test_html_warns_about_blocked_work_and_review_comments(self):
        self.ticket("T-1", code("pushed", blocked="no API key"))
        self.ticket("T-2", code("reviewed", review_comments="2"))
        self.ticket("T-3", code("pushed"))
        page = self.page()
        self.assertIn('class="card warn" id="ticket-T-1"', page)
        self.assertIn('class="card warn" id="ticket-T-2"', page)
        self.assertIn('class="card" id="ticket-T-3"', page)

    def test_html_order_and_folded_done_work(self):
        self.ticket("T-merge", code("qa_passed"))
        self.ticket("T-done", code("in_production"))
        self.ticket("T-new", code())
        page = self.page()
        self.assertLess(page.index("Needs you"), page.index("Code changes"))
        self.assertLess(page.index("Code changes"), page.index("Not started"))
        self.assertIn('<details id="done">', page)
        self.assertNotIn('id="ticket-T-done"', page)

    def test_html_escapes_text_and_refuses_unsafe_links(self):
        self.ticket("T-1", code("pushed", title="<script>x()</script>", url="javascript:alert(1)",
                                pr='https://x.test/pull/7"onmouseover="x'))
        page = self.page()
        self.assertNotIn("<script>x()", page)
        self.assertIn("&lt;script&gt;x()", page)
        self.assertNotIn("javascript:", page)
        self.assertNotIn('"onmouseover="', page)

    def test_html_reports_mistakes_and_warnings_and_leaves_the_markdown_alone(self):
        self.ticket("T-type", {"type": "other", "title": "x"})
        target = self.state / "page.html"
        subprocess.run([str(DASHBOARD), str(self.state), "--html", str(target),
                        "--warning", "Could not <update>", "--changed", "31 Dec 09:00"], check=True,
                       capture_output=True)
        page = target.read_text()
        self.assertIn("type must be code or data", page)
        self.assertIn("Could not &lt;update&gt;", page)
        self.assertIn("31 Dec 09:00", page)
        self.assertFalse((self.state / "dashboard.md").exists())
```

### Step 2: Run the tests to verify they fail

Run: `python3 test/dashboard_test.py`
Expected: the six new tests FAIL (usage error from `bin/dashboard`), the existing ones pass.

### Step 3: Implement

In `bin/dashboard`, change the docstring and imports:

```python
"""Usage: dashboard STATE_DIR  -> writes STATE_DIR/dashboard.md from STATE_DIR/tickets/*.ticket.
dashboard STATE_DIR --html FILE [--warning TEXT] [--changed TEXT]  -> writes an HTML page to FILE instead."""

import argparse
import datetime
import html
import pathlib
import sys
```

Add after `FIELDS`:

```python
PHASES = {
    "code": (
        ("Build", (("in_sprint", "In sprint"), ("agent_started", "Agent started"), ("pushed", "Pushed"))),
        ("Review", (("pr_open", "PR open"), ("reviewed", "Reviewed"))),
        ("Staging", (("on_staging", "On staging"), ("ticket_updated", "Ticket updated"))),
        ("QA", (("qa_prepared", "Prepared"), ("qa_complete", "Complete"), ("qa_passed", "Passed"))),
        ("Release", (("merged", "Merged"), ("in_production", "In production"))),
    ),
    "data": (
        ("Staging", (("staging_dry_run", "Dry run"), ("staging_confirmed", "Confirmed"), ("staging_checks", "Checks"))),
        ("Production", (("production_dry_run", "Dry run"), ("production_confirmed", "Confirmed"),
                        ("production_checks", "Checks"))),
        ("Report", (("counts_posted", "Counts posted"),)),
    ),
}
STATE_WORDS = {"done": "done", "next": "next", "todo": "to do", "skip": "skipped"}
STYLE = """
:root{color-scheme:light dark;--bg:#f6f7f9;--card:#fff;--text:#1d2330;--muted:#667085;--line:#d0d5dd;
--accent:#1f6feb;--warn:#b54708}
@media (prefers-color-scheme:dark){:root{--bg:#0f1217;--card:#181c23;--text:#e6e9ef;--muted:#98a2b3;
--line:#3a414d;--accent:#58a6ff;--warn:#f79009}}
body{margin:0 auto;max-width:68rem;padding:1rem;background:var(--bg);color:var(--text);
font:15px/1.45 system-ui,sans-serif}
a{color:var(--accent)}h1{margin:0}h2{margin:2rem 0 .5rem;font-size:1.15rem}h3{margin:0;font-size:1rem;font-weight:500}
.meta,.updated{color:var(--muted);font-size:.85rem}
.banner{border:2px solid var(--warn);border-radius:8px;padding:.5rem .75rem}
.card{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:.75rem 1rem;margin:.6rem 0}
.card.warn{border-left:6px solid var(--warn)}
.next{margin:.25rem 0 .6rem;font-weight:700}.warn .next{color:var(--warn)}
.bar{display:flex;flex-wrap:wrap;gap:.6rem}
.phase{border-top:3px solid var(--line);padding-top:.2rem}.phase.done{border-color:var(--accent)}
.phase-name{font-size:.7rem;letter-spacing:.05em;text-transform:uppercase;color:var(--muted)}
.phase ol{display:flex;margin:.3rem 0 0;padding:0;list-style:none}
.phase li{position:relative;width:4.6rem;text-align:center;font-size:.72rem;color:var(--muted)}
.phase li+li::before{content:"";position:absolute;top:7px;right:calc(50% + 9px);width:calc(100% - 18px);
border-top:2px solid var(--line)}
.dot{display:block;box-sizing:border-box;width:16px;height:16px;margin:0 auto .2rem;border-radius:50%;
border:2px solid var(--line)}
li[data-state=done] .dot{background:var(--accent);border-color:var(--accent)}
li[data-state=next] .dot{border:5px solid var(--accent)}
li[data-state=next]{color:var(--text);font-weight:700}
li[data-state=skip] .dot{border-style:dashed}li[data-state=skip] .label{text-decoration:line-through}
.warn li[data-state=next] .dot{border-color:var(--warn)}
summary{cursor:pointer;color:var(--muted)}
table{border-collapse:collapse;width:100%}td{border-top:1px solid var(--line);padding:.35rem;vertical-align:top}
"""
SCRIPT = """
for (const box of document.querySelectorAll("details[id]")) {
  const key = "open:" + box.id;
  box.open = localStorage.getItem(key) === "1";
  box.addEventListener("toggle", () => localStorage.setItem(key, box.open ? "1" : "0"));
}
"""
```

Replace `step_text`, `notes` and the head of `render` so both formats share the logic:

```python
def step_label(ticket):
    if ticket.get("blocked"):
        return "Blocked: " + ticket["blocked"]
    return next_step(ticket)


def step_text(ticket):
    return cell(step_label(ticket))


def notes_text(ticket):
    counts = "; ".join(f"{stage.replace('_', ' ')}: {ticket[stage]}"
                       for stage, _ in DATA_STAGES
                       if ticket["type"] == "data" and ticket.get(stage, "").lower() not in ("", "yes", "done"))
    return " ".join(part for part in (ticket.get("notes", ""), counts) if part)


def notes(ticket):
    return cell(notes_text(ticket))


def sections(tickets):
    done = [t for t in tickets if next_step(t) == "Done"]
    open_tickets = [t for t in tickets if t not in done]
    needs = [t for t in open_tickets if t.get("needs_you") or next_step(t) in FOR_THE_PERSON]
    code = [t for t in open_tickets if t["type"] == "code" and t.get("in_sprint")]
    data = [t for t in open_tickets if t["type"] == "data"]
    waiting = [t for t in open_tickets if t["type"] == "code" and not t.get("in_sprint")]
    return needs, code, data, waiting, done
```

In `render`, replace the six list comprehensions with:

```python
    needs, code, data, waiting, done = sections(tickets)
```

Add the HTML functions after `render`:

```python
def esc(text):
    return html.escape(text, quote=True)


def anchor(label, url):
    if url.lower().startswith(("http://", "https://")):
        return f'<a href="{esc(url)}">{esc(label)}</a>'
    return esc(label)


def pr_anchor(ticket):
    url = ticket.get("pr", "")
    return anchor("#" + url.rstrip("/").rsplit("/", 1)[-1], url) if url else ""


def stage_states(ticket):
    stages = [stage for stage, _ in STAGES[ticket["type"]]]
    states = {stage: "done" if ticket.get(stage) else "skip" if stage in ticket["skip"] else "todo"
              for stage in stages}
    if ticket["type"] == "code" and not ticket.get("in_sprint"):
        states["in_sprint"] = "next"
    else:
        furthest = max((index for index, stage in enumerate(stages) if ticket.get(stage)), default=-1)
        following = next((stage for stage in stages[furthest + 1:] if states[stage] == "todo"), None)
        if following:
            states[following] = "next"
    return states


def stage_bar(ticket):
    states = stage_states(ticket)
    phases = []
    for phase, stages in PHASES[ticket["type"]]:
        finished = all(states[stage] in ("done", "skip") for stage, _ in stages)
        dots = "".join(
            f'<li data-stage="{stage}" data-state="{states[stage]}" title="{label}: {STATE_WORDS[states[stage]]}">'
            f'<span class="dot"></span><span class="label">{label}</span></li>'
            for stage, label in stages)
        phases.append(f'<div class="phase{" done" if finished else ""}">'
                      f'<div class="phase-name">{phase}</div><ol>{dots}</ol></div>')
    return f'<div class="bar">{"".join(phases)}</div>'


def card(ticket):
    comments = ticket.get("review_comments", "").lower() not in ("", "none")
    warn = " warn" if ticket.get("blocked") or comments else ""
    facts = [pr_anchor(ticket), esc(ticket.get("agent", "")), esc(ticket.get("app", "")), esc(ticket.get("task", ""))]
    if ticket.get("waits_on"):
        facts.append("Waits on: " + esc(ticket["waits_on"]))
    text = notes_text(ticket)
    fold = (f'<details id="notes-{esc(ticket["name"])}"><summary>Notes</summary><p>{esc(text)}</p></details>'
            if text else "")
    return (f'<article class="card{warn}" id="ticket-{esc(ticket["name"])}">'
            f'<h3>{anchor(ticket["name"], ticket.get("url", ""))} {esc(ticket.get("title", ""))}</h3>'
            f'<p class="next">Next: {esc(step_label(ticket))}</p>{stage_bar(ticket)}'
            f'<p class="meta">{" · ".join(fact for fact in facts if fact)}</p>{fold}</article>')


def rows(cells):
    body = "".join("<tr>" + "".join(f"<td>{value}</td>" for value in row) + "</tr>" for row in cells)
    return f"<table>{body}</table>"


def render_html(tickets, mistakes, warning="", changed=""):
    def name(ticket):
        return anchor(ticket["name"], ticket.get("url", ""))

    def title(ticket):
        return esc(ticket.get("title", ""))

    needs, code, data, waiting, done = sections(tickets)
    updated = "Built " + datetime.datetime.now().strftime("%d %b %H:%M")
    if changed:
        updated += ". State last changed " + changed
    body = ["<h1>Dashboard</h1>", f'<p class="updated">{esc(updated)}</p>']
    if warning:
        body.append(f'<p class="banner">{esc(warning)}</p>')
    if mistakes:
        body.append("<h2>Files with mistakes</h2>")
        body.append(rows([[esc(path), esc(problem)] for path, problem in mistakes]))
    if not tickets:
        body.append("<p>No tickets yet.</p>")
    if needs:
        body.append("<h2>Needs you</h2>")
        body.append(rows([[name(t), title(t), esc(t.get("needs_you", "") or next_step(t)), pr_anchor(t)]
                          for t in needs]))
    for heading, group in (("Code changes", code), ("Data tasks", data)):
        if group:
            body.append(f"<h2>{heading}</h2>")
            body += [card(t) for t in group]
    if waiting:
        body.append("<h2>Not started</h2>")
        body.append(rows([[name(t), title(t), esc(step_label(t))] for t in waiting]))
    if done:
        body.append(f'<h2>Done</h2><details id="done"><summary>{len(done)} finished</summary>')
        body.append(rows([[name(t), title(t), pr_anchor(t)] for t in done]))
        body.append("</details>")
    return ('<!doctype html>\n<html lang="en"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width, initial-scale=1">'
            '<meta http-equiv="refresh" content="60"><title>Dashboard</title>'
            f"<style>{STYLE}</style></head><body>\n" + "\n".join(body) + f"\n<script>{SCRIPT}</script></body></html>\n")
```

Replace `main`:

```python
def main():
    parser = argparse.ArgumentParser(prog="dashboard")
    parser.add_argument("state", type=pathlib.Path, metavar="STATE_DIR")
    parser.add_argument("--html", type=pathlib.Path, metavar="FILE")
    parser.add_argument("--warning", default="")
    parser.add_argument("--changed", default="")
    options = parser.parse_args()
    tickets, mistakes = [], []
    for path in sorted((options.state / "tickets").glob("*.ticket")):
        try:
            tickets.append(read_ticket(path))
        except (ValueError, UnicodeDecodeError) as problem:
            mistakes.append((path.name, str(problem)))
    if options.html:
        options.html.parent.mkdir(parents=True, exist_ok=True)
        partial = options.html.with_name(options.html.name + ".partial")
        partial.write_text(render_html(tickets, mistakes, options.warning, options.changed), encoding="utf-8")
        partial.replace(options.html)
        return
    (options.state / "dashboard.md").write_text(render(tickets, mistakes), encoding="utf-8")
    if mistakes:
        sys.exit("\n".join(f"{path}: {problem}" for path, problem in mistakes))
```

### Step 4: Run the tests

Run: `python3 test/dashboard_test.py`
Expected: all pass.

Suggested commit: `feat: build an HTML dashboard with labelled stage bars`

## Task 2: View script and README

**Files:**

* Create: `bin/view` (executable)
* Modify: `test/run.sh` (before the `dashboard tests` run), `README.md` ("Seeing progress")

### Step 1: Write the failing view tests

In `test/run.sh`:

```bash
export ORCHESTRATOR_VIEW_DIR="$tmp/view"
page="$ORCHESTRATOR_VIEW_DIR/state-dashboard.html"
run "$kit/bin/view" "$state" --once --no-open
check "view builds the page outside the state repository" 0 "$page"
run cat "$page"
check "view writes the dashboard" 0 "<h1>Dashboard</h1>"
run git -C "$state" status --porcelain
check "view leaves the state repository clean" 0 ""
[ -z "$out" ] || { echo "FAIL state repository changed: $out"; failures=$((failures + 1)); }
mv "$tmp/remote.git" "$tmp/remote.away"
run "$kit/bin/view" "$state" --once --no-open
check "view still builds when the pull fails" 0 "$page"
run cat "$page"
check "view says the page may be out of date" 0 "may be out of date"
mv "$tmp/remote.away" "$tmp/remote.git"
run "$kit/bin/view" "$tmp/nowhere" --once --no-open
check "view rejects a missing state directory" 1 ""
```

`$state` has no upstream branch at this point, because `publish` pushes `HEAD:main` without `-u`. Add
`git -C "$state" branch -q --set-upstream-to=origin/main` above these lines.

### Step 2: Run to verify failure

Run: `./test/run.sh`
Expected: the new checks FAIL with "No such file or directory".

### Step 3: Implement `bin/view`

```bash
#!/usr/bin/env bash
# Usage: view STATE_DIR [--once] [--no-open]  -> pulls the state repository, builds the HTML dashboard outside it and
# opens it, then repeats every 60 seconds until stopped.
set -euo pipefail
usage="usage: view STATE_DIR [--once] [--no-open]"
state=${1:?$usage}
shift
once=false
open_page=true
for option in "$@"; do
  case $option in
    --once) once=true ;;
    --no-open) open_page=false ;;
    *) echo "$usage" >&2; exit 2 ;;
  esac
done

kit=$(cd "$(dirname "$0")/.." && pwd)
state=$(cd "$state" && pwd)
[ -d "$state/tickets" ] || { echo "no tickets folder in $state" >&2; exit 1; }
out=${ORCHESTRATOR_VIEW_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/orchestrator}/$(basename "$state")-dashboard.html

build() {
  local warning="" error changed
  if ! error=$(GIT_TERMINAL_PROMPT=0 git -C "$state" pull -q --ff-only 2>&1); then
    warning="Could not update, so this may be out of date: ${error%%$'\n'*}"
    echo "$warning" >&2
  fi
  changed=$(git -C "$state" log -1 --format=%cd --date=format:'%d %b %H:%M' 2>/dev/null || true)
  "$kit/bin/dashboard" "$state" --html "$out" --warning "$warning" --changed "$changed"
}

show() {
  if command -v wslview >/dev/null; then
    wslview "$out"
  elif command -v explorer.exe >/dev/null; then
    explorer.exe "$(wslpath -w "$out")" || true
  elif command -v xdg-open >/dev/null; then
    xdg-open "$out"
  elif command -v open >/dev/null; then
    open "$out"
  fi
}

build
echo "$out"
if $open_page; then
  show || echo "could not open a browser: open the file above" >&2
fi
if $once; then
  exit 0
fi
echo "updating every 60 seconds; press Ctrl-C to stop"
while sleep 60; do
  build || echo "could not build the page; trying again" >&2
done
```

Run: `chmod +x bin/view`

### Step 4: Update `README.md`

Replace the "Seeing progress" section with:

````markdown
## Seeing progress

For a graphical view, run this from the kit's folder and leave it running:

```sh
./bin/view ~/orchestrator-state
```

It opens a page in your browser with a stage bar for each open ticket, and updates it every 60 seconds. The page is
built on your machine, in `~/.cache/orchestrator/`, and is not published.

Away from your machine, open `dashboard.md` in your state repository on GitHub. Both list what needs you first. They are
built from `tickets/`, so tell the orchestrator about changes instead of editing them.
````

### Step 5: Verify

Run: `./test/run.sh` (expected: `all passed`) and `npx --yes markdownlint-cli2 README.md` (expected: 0 issues).

Suggested commit: `feat: add a script that keeps the HTML dashboard open and current`

## Task 3: Check by eye

Run: `./bin/view ../orchestrator-state --once --no-open`, then view the page in light and dark.

Note that this pulls the state clone. Check that no ticket is missing compared with `dashboard.md`, that labels do not
overlap and that the page is readable at a narrow width.
