#!/usr/bin/env bash
#
# Acceptance: installing the mod is the only step. It adds a `review` pane beside
# thurbox's own agent pane, with no second `agent` and no shared chord; F7 opens
# the review of the selected session and leaves it; every action is in the
# palette; `mod remove review` gives back the stock interface.
#
# A real `fleet` with `runtime-mux` and a real `thurbox` in a private tmux
# server, all under a throwaway HOME. The mod is the working copy, committed
# into a scratch repository and installed from it with `git+file://`.
#
#   tests/e2e/review.sh
#   THURBOX_BIN=/dir/with/release/binaries tests/e2e/review.sh
#   KEEP=1 tests/e2e/review.sh
set -euo pipefail

# shellcheck source=tests/lib/sandbox.sh
. "$(dirname "$0")/../lib/sandbox.sh"

log "the stock interface"
UI_DIR="$(interface_dir)"
thurbox-cli mod new seed >/dev/null
rm -f "$UI_DIR"/mods/*_seed.lua
thurbox-cli mod check --json >"$ROOT/stock.json" || die "the stock interface does not load"
cp "$UI_DIR/mods/20_agent.lua" "$ROOT/stock-agent.lua"

log "installing the mod is the only step"
snapshot_working_copy "$ROOT/thurbox-code-review"
thurbox-cli mod install "git+file://$ROOT/thurbox-code-review" >/dev/null || die "mod install failed"
thurbox-cli mod check --json >"$ROOT/check.json" || die "mod check failed: $(cat "$ROOT/check.json")"
python3 - "$ROOT/check.json" <<'PY' || die "the installed interface is wrong: $(cat "$ROOT/check.json")"
import json, sys
check = json.load(open(sys.argv[1]))
assert check["ok"] is True, "mod check is not ok"
loaded = check["loaded"]
assert loaded.count("agent") == 1, f"agent loads {loaded.count('agent')} times: {loaded}"
assert loaded.count("review") == 1, f"review loads {loaded.count('review')} times: {loaded}"
ours = [w for w in check["warnings"] if "thurbox-code-review" in (w.get("file") or "")]
clashes = [w for w in ours if w.get("chord")]
assert not clashes, f"chord clashes: {clashes}"
slot = [w for w in ours if "slot" in w.get("warning", "")]
assert not slot, f"slot warnings: {slot}"
PY
cmp -s "$UI_DIR/mods/20_agent.lua" "$ROOT/stock-agent.lua" || die "the install touched the bundled agent pane"

log "a session with a working change"
start_fleet
session greeter "$(repo_with_change greeter)" "$(stub_agent idle)"
launch
wait_for 'greeter' "thurbox drew no greeter session" 150
focus_agent

log "F7 opens the review from the agent pane; esc and F7 go back"
send F7
wait_focus review "F7 from the agent pane did not focus the review"
wait_for 'greeting\.txt' "the review does not show the changed file" 100
wait_for 'two, changed' "the review does not show the change" 100
capture | grep -q 'Agent' || die "the review's border has no way back to the agent"
send Escape
wait_focus agent "esc in the review did not return to the agent pane"
send F7
wait_focus review "F7 did not open the review a second time"
send F7
wait_focus agent "F7 in the review did not return to the agent pane"

log "ctrl+h and ctrl+l never stop on the review"
focus_agent
for chord in C-l C-l C-l C-h C-h C-h; do
  send "$chord"
  sleep 0.3
  [ "$(focused)" != review ] || die "$chord stopped on the review"
done
focus_agent

log "inside the review, the shared letters work"
send F7
wait_focus review "F7 did not open the review"
send j
send v
sleep 0.5
wait_focus review "j or v left the review"

log "every action is in the palette, and F7 is the only global chord"
thurbox-cli ui actions --json >"$ROOT/actions.json"
python3 - "$ROOT/actions.json" <<'PY' || die "the review's actions are wrong: $(head -c 3000 "$ROOT/actions.json")"
import json, sys
actions = json.load(open(sys.argv[1]))
rows = actions if isinstance(actions, list) else actions.get("actions", [])
ours = {a["name"]: a for a in rows if a.get("owner") == "review"}
assert ours, "no action is owned by the review pane"
for name, chord in {
    "review.open": "f7", "review.next": "j", "review.side": "v", "review.close": "esc",
    "review.send": "e", "review.target": "t", "review.page_down": "pagedown",
}.items():
    assert name in ours, f"{name} is not listed"
    assert chord in (ours[name].get("chords") or []), f"{name} is not bound to {chord}: {ours[name]}"
    assert ours[name].get("description"), f"{name} has no description"
assert "ctrl+x" not in (ours["review.open"].get("chords") or []), "ctrl+x is still bound"
agent = [a for a in rows if a.get("owner") == "agent" and a["name"].startswith("review.")]
assert not agent, f"the agent pane still declares review actions: {agent}"
PY

log "mod remove gives back the stock interface"
tmux -L "$SOCKET" kill-server >/dev/null 2>&1 || true
export LAUNCHED=""
thurbox-cli mod remove review >/dev/null || die "mod remove review failed"
[ ! -e "$UI_DIR/thurbox-code-review" ] || die "mod remove left the clone behind"
! grep -q thurbox-code-review "$UI_DIR/mods.toml" || die "mod remove left the entry in mods.toml"
thurbox-cli mod check --json >"$ROOT/after.json" || die "mod check failed after remove"
python3 - "$ROOT/stock.json" "$ROOT/after.json" <<'PY' || die "the interface after remove is not the stock one"
import json, sys
stock, after = (json.load(open(p)) for p in sys.argv[1:])
assert after["loaded"] == stock["loaded"], f"{after['loaded']} != {stock['loaded']}"
PY
cmp -s "$UI_DIR/mods/20_agent.lua" "$ROOT/stock-agent.lua" || die "the bundled agent pane changed"

log "PASS"
