"""Tests for bin/dashboard. Run by test/run.sh."""

import pathlib
import subprocess
import tempfile
import unittest

DASHBOARD = pathlib.Path(__file__).resolve().parent.parent / "bin" / "dashboard"

CODE_STAGES = (
    "in_sprint agent_started pushed pr_open reviewed on_staging ticket_updated "
    "qa_prepared qa_complete qa_passed merged in_production"
).split()
DATA_STAGES = (
    "staging_dry_run staging_confirmed staging_checks production_dry_run "
    "production_confirmed production_checks counts_posted"
).split()


def code(up_to=None, **fields):
    done = CODE_STAGES[: CODE_STAGES.index(up_to) + 1] if up_to else []
    return {"type": "code", "title": "Fix it", **{stage: "yes" for stage in done}, **fields}


def data(up_to=None, **fields):
    done = DATA_STAGES[: DATA_STAGES.index(up_to) + 1] if up_to else []
    return {"type": "data", "title": "Backfill", **{stage: "done" for stage in done}, **fields}


class DashboardTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.state = pathlib.Path(directory.name)
        (self.state / "tickets").mkdir()

    def ticket(self, name, fields):
        text = "".join(f"{key}: {value}\n" for key, value in fields.items())
        (self.state / "tickets" / f"{name}.ticket").write_text(text)

    def render(self, expected_status=0):
        result = subprocess.run([str(DASHBOARD), str(self.state)], capture_output=True, text=True)
        self.assertEqual(result.returncode, expected_status, result.stderr)
        return (self.state / "dashboard.md").read_text()

    def section(self, page, heading):
        parts = page.split(f"## {heading}\n")
        return parts[1].split("\n## ")[0] if len(parts) > 1 else ""

    def row(self, page, name):
        return next(line for line in page.splitlines() if line.startswith((f"| {name} ", f"| [{name}]")))

    def test_code_next_steps_follow_the_furthest_stage(self):
        expected = {
            None: "Bring into sprint",
            "in_sprint": "Start agent",
            "agent_started": "Push commits",
            "pushed": "Open PR",
            "pr_open": "Get review",
            "reviewed": "Deploy to staging",
            "on_staging": "Update ticket",
            "ticket_updated": "Prepare QA steps",
            "qa_prepared": "Run automated QA",
            "qa_complete": "Review the QA notes",
            "qa_passed": "Approve the merge",
            "merged": "Release to production",
            "in_production": "Done",
        }
        for index, stage in enumerate(expected):
            self.ticket(f"T-{index}", code(stage))
        page = self.render()
        for index, step in enumerate(expected.values()):
            if step != "Done":
                self.assertIn(step, self.row(page, f"T-{index}"), step)
        self.assertIn("T-12", self.section(page, "Done"))

    def test_work_waiting_on_the_person_comes_first(self):
        self.ticket("T-merge", code("qa_passed"))
        self.ticket("T-agent", code("in_sprint"))
        self.ticket("T-ask", code("pushed", needs_you="Block the save or not?"))
        page = self.render()
        needs = self.section(page, "Needs you")
        self.assertIn("T-merge", needs)
        self.assertIn("Block the save or not?", needs)
        self.assertNotIn("T-agent", needs)
        self.assertLess(page.index("## Needs you"), page.index("## Code changes"))

    def test_open_review_comments_override_later_stages(self):
        self.ticket("T-1", code("qa_passed", review_comments="2"))
        self.ticket("T-2", code("reviewed", review_comments="none"))
        page = self.render()
        self.assertIn("Address review comments", self.row(page, "T-1"))
        self.assertIn("Deploy to staging", self.row(page, "T-2"))

    def test_skipped_stages_are_not_asked_for(self):
        self.ticket("T-1", code("reviewed", skip="on_staging, ticket_updated, qa_prepared, qa_complete, qa_passed"))
        row = self.row(self.section(self.render(), "Code changes"), "T-1")
        self.assertIn("Approve the merge", row)
        self.assertIn("➖", row)

    def test_data_task_next_steps(self):
        self.ticket("D-new", data())
        self.ticket("D-checks", data("staging_confirmed"))
        self.ticket("D-counts", data("production_checks"))
        self.ticket("D-done", data("counts_posted"))
        page = self.render()
        tasks = self.section(page, "Data tasks")
        self.assertIn("Staging dry run", self.row(tasks, "D-new"))
        self.assertIn("Staging checks", self.row(tasks, "D-checks"))
        self.assertIn("Post counts on the ticket", self.row(tasks, "D-counts"))
        self.assertIn("D-done", self.section(page, "Done"))

    def test_a_production_run_waits_for_approval(self):
        self.ticket("D-1", data("production_dry_run"))
        self.ticket("D-2", data("production_dry_run", production_approved="yes, 1 Jan"))
        page = self.render()
        self.assertIn("Approve the production run", self.row(self.section(page, "Needs you"), "D-1"))
        self.assertIn("Production confirmed run", self.row(self.section(page, "Data tasks"), "D-2"))
        self.assertNotIn("D-2", self.section(page, "Needs you"))

    def test_data_task_shows_counts_and_what_it_waits_on(self):
        self.ticket("D-1", data(staging_dry_run="497 rows", waits_on="the release"))
        row = self.row(self.section(self.render(), "Data tasks"), "D-1")
        self.assertIn("the release", row)
        self.assertIn("497 rows", row)

    def test_blocked_work_says_so(self):
        self.ticket("T-1", code("pushed", blocked="waiting for the API key"))
        self.assertIn("Blocked: waiting for the API key", self.row(self.render(), "T-1"))

    def test_links_and_table_characters(self):
        self.ticket("T-1", code("pr_open", title="a | b <i>", url="https://x.test/t/1", pr="https://x.test/pull/7"))
        row = self.row(self.render(), "T-1")
        self.assertIn("a \\| b &lt;i>", row)
        self.assertIn("[T-1](https://x.test/t/1)", row)
        self.assertIn("[#7](https://x.test/pull/7)", row)

    def test_a_mistake_in_a_file_is_reported_and_the_rest_still_show(self):
        self.ticket("T-good", code("pushed"))
        self.ticket("T-typo", {**code("pushed"), "mergd": "yes"})
        self.ticket("T-type", {"type": "other", "title": "x"})
        page = self.render(expected_status=1)
        self.assertIn("T-good", page)
        self.assertIn("unknown field: mergd", self.section(page, "Files with mistakes"))
        self.assertIn("type must be code or data", page)

    def test_empty_cells_are_lint_clean(self):
        self.ticket("T-1", code("pushed"))
        self.assertNotIn("|  |", self.render())

    def test_no_tickets(self):
        self.assertIn("No tickets yet.", self.render())


if __name__ == "__main__":
    unittest.main()
