#!/usr/bin/env bash
# Tests for the kit scripts. Uses throwaway keys and local repos; touches nothing outside a temp directory.
set -u

kit=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export ORCHESTRATOR_CONFIG="$tmp/config"
export ORCHESTRATOR_KEY_DIR="$tmp/cloud"
export GIT_CONFIG_GLOBAL="$tmp/gitconfig"
printf '[user]\n\tname = Person\n\temail = person@example.invalid\n[init]\n\tdefaultBranch = main\n' >"$GIT_CONFIG_GLOBAL"

failures=0
out=""
status=0

run() {
  out=$("$@" 2>&1)
  status=$?
}

check() {
  local name=$1 want_status=$2 want_text=$3
  if { [ "$want_status" = 0 ] && [ "$status" = 0 ]; } || { [ "$want_status" != 0 ] && [ "$status" != 0 ]; }; then
    case $out in
      *"$want_text"*) echo "ok   $name"; return ;;
    esac
  fi
  echo "FAIL $name (status $status): $out"
  failures=$((failures + 1))
}

# A signed instruction written by hand, so that bad headers can be tested.
forge() {
  local file=$1 id=$2 to=$3 expires=$4
  printf 'SIGNED INSTRUCTION\nid: %s\nissued: 2000-01-01T00:00:00Z\nexpires: %s\nto: %s\n---\nDo the thing.\n' \
    "$id" "$expires" "$to" >"$file"
  rm -f "$file.sig"
  ssh-keygen -q -Y sign -f "$ORCHESTRATOR_KEY_DIR/key" -n orchestrator "$file" 2>/dev/null
}

future=2999-01-01T00:00:00Z
state="$tmp/state"

run "$kit/bin/init-state" "$state"
check "init-state creates the layout" 0 ""
run ls "$state/instructions" "$state/agents" "$state/tickets"
check "layout has its directories" 0 ""

run cat "$state/rules/policy.md" "$state/rules/checks.md" "$state/rules/references.md"
check "init-state copies the rule templates" 0 "TO FILL IN"
echo "my own policy" >"$state/rules/policy.md"
run "$kit/bin/init-state" "$state"
run cat "$state/rules/policy.md"
check "init-state never overwrites filled-in rules" 0 "my own policy"

run "$kit/bin/cloud-setup" "$state"
check "cloud-setup prints the fingerprint" 0 "SHA256:"
fingerprint=$(ssh-keygen -lf "$ORCHESTRATOR_KEY_DIR/key.pub" | awk '{print $2}')
run cat "$state/orchestrator.pub"
check "cloud-setup publishes the public key" 0 "ssh-ed25519"
run "$kit/bin/cloud-setup" "$state"
check "cloud-setup keeps an existing key" 0 "$fingerprint"

forge "$state/instructions/2000-01-01-001.txt" 2000-01-01-001 all "$future"
run "$kit/bin/instruction" accept alpha "$state/instructions/2000-01-01-001.txt"
check "nothing verifies before a key is trusted" 1 "no trusted key"

run "$kit/bin/trust" "$state/orchestrator.pub" SHA256:wrong
check "trust rejects a wrong fingerprint" 1 "does not match"
cat "$state/orchestrator.pub" "$state/orchestrator.pub" >"$tmp/two.pub"
run "$kit/bin/trust" "$tmp/two.pub" "$fingerprint"
check "trust rejects a file with more than one key" 1 "exactly one"
run "$kit/bin/trust" "$state/orchestrator.pub" "$fingerprint"
check "trust accepts the matching fingerprint" 0 "trusted"

run "$kit/bin/instruction" accept alpha "$state/instructions/2000-01-01-001.txt"
check "accept prints a verified instruction" 0 "Do the thing."
run "$kit/bin/instruction" accept alpha "$state/instructions/2000-01-01-001.txt"
check "accept refuses a replay" 1 "not newer"

forge "$state/instructions/2000-01-01-002.txt" 2000-01-01-002 alpha-2 "$future"
run "$kit/bin/instruction" accept alpha "$state/instructions/2000-01-01-002.txt"
check "addressee must match exactly" 1 "addressed to"

forge "$state/instructions/2000-01-01-003.txt" 2000-01-01-003 alpha 2000-01-02T00:00:00Z
run "$kit/bin/instruction" accept alpha "$state/instructions/2000-01-01-003.txt"
check "expired instruction is refused" 1 "expired"

forge "$state/instructions/2000-01-01-004.txt" 2000-01-01-004 alpha tomorrow
run "$kit/bin/instruction" accept alpha "$state/instructions/2000-01-01-004.txt"
check "unreadable expiry is refused" 1 "expires"

forge "$state/instructions/2000-01-01-005.txt" 2000-01-01-005 alpha "$future"
echo "And another thing." >>"$state/instructions/2000-01-01-005.txt"
run "$kit/bin/instruction" accept alpha "$state/instructions/2000-01-01-005.txt"
check "tampered instruction is refused" 1 "signature"

forge "$state/instructions/2000-01-01-006.txt" 2999-01-01-001 alpha "$future"
run "$kit/bin/instruction" accept alpha "$state/instructions/2000-01-01-006.txt"
check "id must match the file name" 1 "file name"

rm -f "$state"/instructions/*
run bash -c 'echo "Reply with the time." | "$1" "$2" alpha 4' _ "$kit/bin/send" "$state"
check "send writes a signed instruction" 0 "instructions/"
sent=$(ls "$state"/instructions/*.txt)
run "$kit/bin/instruction" list alpha "$state"
check "list shows a pending instruction" 0 "OK $sent"
run "$kit/bin/instruction" list beta "$state"
check "list ignores other agents' instructions" 0 ""
[ -z "$out" ] || { echo "FAIL list for beta printed: $out"; failures=$((failures + 1)); }
run "$kit/bin/instruction" accept alpha "$sent"
check "a sent instruction is accepted" 0 "Reply with the time."
run "$kit/bin/instruction" list alpha "$state"
check "an accepted instruction is no longer pending" 0 ""
run bash -c 'echo "Second." | "$1" "$2" alpha 4' _ "$kit/bin/send" "$state"
check "send numbers ids in order" 0 "-002.txt"

git init -q --bare "$tmp/remote.git"
git -C "$state" remote add origin "$tmp/remote.git"
run "$kit/bin/publish" "$state" "start state" .
check "publish commits and pushes" 0 ""
run git -C "$tmp/remote.git" log -1 --format=%an
check "publish uses the person's identity by default" 0 "Person"
git clone -q "$tmp/remote.git" "$tmp/other"
mkdir -p "$tmp/other/agents/beta" && echo "online" >"$tmp/other/agents/beta/status.md"
run "$kit/bin/publish" "$tmp/other" "beta online" agents/beta
check "a second writer can publish" 0 ""
echo "note" >"$state/tickets/T-1.yml"
run env ORCHESTRATOR_ROLE=orchestrator "$kit/bin/publish" "$state" "ticket" tickets
check "publish rebases onto the other writer" 0 ""
run git -C "$tmp/remote.git" log -1 --format='%an %cn'
check "the orchestrator role sets its own identity" 0 "orchestrator orchestrator"
run "$kit/bin/publish" "$state" "nothing" tickets
check "publish with no change succeeds" 0 "nothing new to commit"

git -C "$tmp/other" pull -q --rebase origin main
echo "busy" >>"$tmp/other/agents/beta/status.md"
echo "more" >"$tmp/other/agents/beta/log.md"
echo "v2" >"$state/tickets/T-1.yml"
run env ORCHESTRATOR_ROLE=orchestrator "$kit/bin/publish" "$state" "ticket again" tickets
run "$kit/bin/publish" "$tmp/other" "beta log" agents/beta/log.md
check "an uncommitted edit elsewhere does not block publish" 0 ""

mv "$tmp/remote.git" "$tmp/remote.away"
echo "v3" >"$state/tickets/T-1.yml"
run "$kit/bin/publish" "$state" "offline" tickets
check "publish reports a failed push" 1 ""
mv "$tmp/remote.away" "$tmp/remote.git"
run "$kit/bin/publish" "$state" "offline" tickets
run git -C "$tmp/remote.git" log -1 --format=%s
check "running publish again pushes the waiting commit" 0 "offline"

export ORCHESTRATOR_VIEW_DIR="$tmp/view"
page="$ORCHESTRATOR_VIEW_DIR/state-dashboard.html"
git -C "$state" branch -q --set-upstream-to=origin/main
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
git clone -q "$tmp/remote.git" "$tmp/diverged"
git -C "$tmp/diverged" commit -q --allow-empty -m "local only"
git clone -q "$tmp/remote.git" "$tmp/ahead"
git -C "$tmp/ahead" commit -q --allow-empty -m "remote only"
git -C "$tmp/ahead" push -q origin HEAD:main
run "$kit/bin/view" "$tmp/diverged" --once --no-open
check "view reports why a diverged pull failed, not git's hint" 0 "out of date: fatal: Not possible to fast-forward"
git clone -q "$tmp/remote.git" "$tmp/viewer"
git clone -q "$tmp/remote.git" "$tmp/writer"
ticket() {
  printf 'type: code\ntitle: %s\n' "$1" >"$tmp/writer/tickets/T-9.ticket"
  git -C "$tmp/writer" add tickets/T-9.ticket
  git -C "$tmp/writer" commit -q -m "$1"
  git -C "$tmp/writer" push -q origin HEAD:main
}
viewed="$ORCHESTRATOR_VIEW_DIR/viewer-dashboard.html"
ticket "Freshly published ticket"
run "$kit/bin/view" "$tmp/viewer" --once --no-open
run cat "$viewed"
check "view brings new tickets in" 0 "Freshly published ticket"

cp "$GIT_CONFIG_GLOBAL" "$tmp/gitconfig.plain"
git config --global pull.rebase true
git config --global merge.autoStash true
git config --global rebase.autoStash true
echo "scratch" >>"$tmp/viewer/README.md"
ticket "Arrives despite a dirty file"
run "$kit/bin/view" "$tmp/viewer" --once --no-open
run cat "$viewed"
check "view fast-forwards past an unrelated uncommitted file" 0 "Arrives despite a dirty file"
echo "title: my own edit" >>"$tmp/viewer/tickets/T-9.ticket"
cp "$tmp/viewer/tickets/T-9.ticket" "$tmp/mine.ticket"
ticket "Conflicts with a dirty file"
run "$kit/bin/view" "$tmp/viewer" --once --no-open
run cat "$viewed"
check "view warns when an uncommitted file blocks the update" 0 "may be out of date"
run cmp "$tmp/mine.ticket" "$tmp/viewer/tickets/T-9.ticket"
check "view leaves the uncommitted file untouched" 0 ""
run git -C "$tmp/viewer" stash list
check "view makes no stash" 0 ""
[ -z "$out" ] || { echo "FAIL view stashed: $out"; failures=$((failures + 1)); }
cp "$tmp/gitconfig.plain" "$GIT_CONFIG_GLOBAL"

run "$kit/bin/view" "$tmp/nowhere" --once --no-open
check "view rejects a missing state directory" 1 "nowhere"
run "$kit/bin/view" "$tmp/config" --once --no-open
check "view rejects a directory without tickets" 1 "no tickets folder"

run python3 "$kit/test/dashboard_test.py"
check "dashboard tests" 0 "OK"

echo
[ "$failures" = 0 ] && echo "all passed" || echo "$failures failed"
exit "$((failures > 0))"
