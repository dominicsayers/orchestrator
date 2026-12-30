# Orchestrator kit

Sets up a cloud Claude session (the orchestrator) that hands work to local Claude Code agents, using a private GitHub
repository to hold state. Draft: see [Not yet covered](#not-yet-covered).

## You need

* Your GitHub account linked to your Claude account.
* Locally: Git, OpenSSH 8.2 or later and the `gh` CLI.
* This kit in a GitHub repository that your orchestrator can read.

## Set up

1. Create your private state repository. Run this from the kit's folder, replacing `OWNER`:

   ```sh
   gh repo create OWNER/orchestrator-state --private
   git clone https://github.com/OWNER/orchestrator-state.git ~/orchestrator-state
   ./bin/init-state ~/orchestrator-state
   ./bin/publish ~/orchestrator-state "start state" .
   ```

2. Paste [orchestrator-prompt.md](orchestrator-prompt.md) into your cloud session, with your repository names filled
   in. It replies with a key fingerprint.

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

5. Tell a local agent: "Use the orchestrator-agent skill. The state repository is at ~/orchestrator-state."

## When the key changes

A rebuilt cloud workspace loses the private key. The orchestrator then makes a new one and gives you its fingerprint
in chat. Repeat step 3. The old key stops being trusted.

## Tests

```sh
./test/run.sh
```

## Not yet covered

* Templates for approval policy and the check routine.
* The ticket file format.
* Testing on macOS.
