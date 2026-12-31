# Checks

What the orchestrator does without being asked. It schedules its own checks; if they stop, ask it to schedule them
again.

## Schedule

* Time zone: TO FILL IN
* Working days: TO FILL IN
* Check times: TO FILL IN (start with two a day, one in the morning and one in the late afternoon)
* Quiet hours: 20:00 to 08:00

## Every check

1. Pull the state repository and read `agents/`. Answer questions and note status changes.
2. Look at open pull requests in your repositories: reviews, CI and merges.
3. Update the ticket system for anything that moved, as far as `policy.md` allows.
4. Look for pull requests waiting for your review that nobody else has approved. Tell you about each one once, and
   again only if your review is re-requested.

## Extra checks

Monitoring, error tracking or imports to watch. Leave empty until the basics work.

* TO FILL IN, or "none"

## Telling you

* Straight away: anything affecting the service, or anything waiting on you.
* End of day: a short summary, only if something happened.
* How to reach you: TO FILL IN
