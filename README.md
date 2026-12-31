# Orchestrator kit

New to this? Read [introduction.md](introduction.md) first.

Sets up a cloud Claude session (the orchestrator) that hands work to local Claude Code agents, using a private GitHub
repository to hold state. Draft: see [Not yet covered](#not-yet-covered).

## You need

* Your GitHub account linked to your Claude account.
* Locally: Git, OpenSSH 8.2 or later, Python 3 and the `gh` CLI.
* This kit in a GitHub repository that your orchestrator can read.

## Set up

1. Create your private state repository. Run this from the kit's folder, putting your GitHub name or organisation in
   the first line:

   ```sh
   OWNER=your-github-name
   gh repo create "$OWNER/orchestrator-state" --private
   git clone "https://github.com/$OWNER/orchestrator-state.git" ~/orchestrator-state
   ./bin/init-state ~/orchestrator-state
   ./bin/publish ~/orchestrator-state "start state" .
   ```

2. Paste [orchestrator-prompt.md](orchestrator-prompt.md) into your cloud session. It asks which repositories to use:
   give it your state repository and this kit's repository. It replies with a key fingerprint.

3. Trust that key. Use the fingerprint shown in the chat, never one read from the state repository:

   ```sh
   git -C ~/orchestrator-state pull
   ./bin/trust ~/orchestrator-state/orchestrator.pub 'SHA256:paste-from-chat'
   ```

4. Give your local agents the skill:

   ```sh
   mkdir -p ~/.claude/skills
   ln -s "$PWD/skill" ~/.claude/skills/orchestrator-agent
   ```

5. Fill in `rules/policy.md`, `rules/checks.md` and `rules/references.md` in your state repository, replacing every
   TO FILL IN, then publish them:

   ```sh
   ./bin/publish ~/orchestrator-state "fill in rules" rules
   ```

6. Tell a local agent: "Use the orchestrator-agent skill. The state repository is at ~/orchestrator-state."

## Seeing progress

For a graphical view, run this from the kit's folder and leave it running:

```sh
./bin/view ~/orchestrator-state
```

It opens a page in your browser with a stage bar for each open ticket, and updates it every 60 seconds. The page is
built on your machine, in `~/.cache/orchestrator/`, and is not published.

Away from your machine, open `dashboard.md` in your state repository on GitHub. Both list what needs you first. They are
built from `tickets/`, so tell the orchestrator about changes instead of editing them.

## When the key changes

A rebuilt cloud workspace loses the private key. The orchestrator then makes a new one and gives you its fingerprint
in chat. Repeat step 3. The old key stops being trusted.

## Tests

```sh
./test/run.sh
```

## Not yet covered

* A user manual.
* A first-run interview that fills in the rules for you.
* A setup step that tests one instruction from end to end.
* Testing on macOS.
