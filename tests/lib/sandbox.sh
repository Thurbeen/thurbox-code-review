#!/usr/bin/env bash
# shellcheck disable=SC2034
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() {
  printf '\033[1;31mFAIL:\033[0m %s\n' "$*" >&2
  if [ -n "${LAUNCHED:-}" ]; then
    printf '%s\n' '--- last frame ---' >&2
    capture >&2 || true
  fi
  exit 1
}

bin() {
  if [ -n "${THURBOX_BIN:-}" ]; then echo "$THURBOX_BIN/$1"; else command -v "$1"; fi
}
THURBOX="$(bin thurbox)" || die "thurbox not found"
THURBOX_CLI="$(bin thurbox-cli)" || die "thurbox-cli not found"
FLEET="$(bin fleet)" || die "fleet not found"
RUNTIME_MUX="$(bin runtime-mux)" || die "runtime-mux not found"
for tool in tmux python3 git; do
  command -v "$tool" >/dev/null || die "$tool not found"
done

ROOT="$(mktemp -d "${TMPDIR:-/tmp}/thurbox-code-review-e2e.XXXXXX")"
export HOME="$ROOT/home" XDG_CONFIG_HOME="$ROOT/config" XDG_DATA_HOME="$ROOT/data"
export XDG_STATE_HOME="$ROOT/state" XDG_CACHE_HOME="$ROOT/cache"
export TMUX_TMPDIR="$ROOT/tmux" THURBOX_SOCKET="code-review-e2e-agents"
unset THURBOX_CONFIG_DIR THURBOX_DATA_DIR THURBOX_UI_DIR TMUX
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$TMUX_TMPDIR"
BIN="$ROOT/bin"
mkdir -p "$BIN"
for tool in "$THURBOX" "$THURBOX_CLI" "$FLEET" "$RUNTIME_MUX"; do ln -s "$tool" "$BIN/"; done
export PATH="$BIN:$PATH"
SOCKET="code-review-e2e"
WINDOW="review"
FLEET_PID=""
cleanup() {
  tmux -L "$SOCKET" kill-server >/dev/null 2>&1 || true
  tmux -L "$THURBOX_SOCKET" kill-server >/dev/null 2>&1 || true
  [ -n "$FLEET_PID" ] && kill "$FLEET_PID" >/dev/null 2>&1 || true
  if [ -n "${KEEP:-}" ]; then echo "sandbox kept at $ROOT"; else rm -rf "$ROOT"; fi
}
trap cleanup EXIT INT TERM

capture() { tmux -L "$SOCKET" capture-pane -p -t "$WINDOW"; }
capture_colour() { tmux -L "$SOCKET" capture-pane -p -e -t "$WINDOW"; }
send() { tmux -L "$SOCKET" send-keys -t "$WINDOW" "$@"; }
ui_state() { thurbox-cli ui state --json; }
focused() { ui_state | python3 -c 'import json, sys; print(json.load(sys.stdin).get("focused_pane") or "")'; }
wait_for() {
  local pattern="$1" what="$2" tries="${3:-75}"
  for _ in $(seq "$tries"); do
    if capture | grep -Eq -- "$pattern"; then return 0; fi
    sleep 0.2
  done
  die "$what"
}
wait_focus() {
  for _ in $(seq 50); do
    [ "$(focused)" = "$1" ] && return 0
    sleep 0.2
  done
  die "$2 (focused: '$(focused)')"
}
focus_agent() {
  thurbox-cli ui action session.focus --session "$(ui_state |
    python3 -c 'import json, sys; print(json.load(sys.stdin).get("selected_session") or "")')" >/dev/null
  wait_focus agent "the agent pane never took focus"
}

interface_dir() {
  local dir
  dir="$(thurbox-cli mod dir | sed -n 's/^dir: //p')"
  case "$dir" in "$ROOT"/*) ;; *) die "interface '$dir' is outside the sandbox" ;; esac
  echo "$dir"
}

snapshot_working_copy() {
  local into="$1"
  mkdir -p "$into"
  (cd "$HERE" && git ls-files -co --exclude-standard -z | tar --null -T - -cf -) | tar -xf - -C "$into"
  git -C "$into" init -q -b main
  git -C "$into" -c user.email=e2e@thurbox -c user.name=e2e add -A
  git -C "$into" -c user.email=e2e@thurbox -c user.name=e2e commit -q -m snapshot
}

start_fleet() {
  local dir="$ROOT/fleet"
  mkdir -p "$dir/workspaces"
  export FLEET_CONFIG="$dir/config.toml" RUNTIME_MUX_CONFIG="$dir/runtime-mux.toml"
  cat >"$FLEET_CONFIG" <<'TOML'
version = 1

[data]
dir = "store"

[runtimes.mux]
program = "runtime-mux"
callTimeoutMs = 10000
keyPrefix = "code-review-e2e"
TOML
  printf "[workspace]\nroot = '%s'\n" "$dir/workspaces" >"$RUNTIME_MUX_CONFIG"
  fleet init >/dev/null
  fleet up >"$dir/up.log" 2>&1 </dev/null &
  FLEET_PID=$!
}

stub_agent() {
  local path="$ROOT/stubs/$1"
  mkdir -p "$ROOT/stubs"
  printf '#!/bin/sh\nfleet signal idle %s\nexec cat >/dev/null\n' "'{}'" >"$path"
  chmod +x "$path"
  echo "$path"
}

repo_with_change() {
  local dir="$ROOT/repos/$1"
  mkdir -p "$dir"
  printf 'one\ntwo\nthree\n' >"$dir/greeting.txt"
  git -C "$dir" init -q -b main
  git -C "$dir" -c user.email=e2e@thurbox -c user.name=e2e add -A
  git -C "$dir" -c user.email=e2e@thurbox -c user.name=e2e commit -q -m init
  printf 'one\ntwo, changed\nthree\nfour\n' >"$dir/greeting.txt"
  echo "$dir"
}

session() {
  local name="$1" dir="$2" harness="$3"
  printf '{"apiVersion":"fleet/v1alpha1","kind":"Task","metadata":{"name":"%s","labels":{"thurbox.dev/name":"%s"}},"spec":{"harness":"%s","host":"local","workspace":["file://%s"],"dispatch":true}}\n' \
    "$name" "$name" "$harness" "$dir" | fleet apply --create-only -f - >/dev/null
}

launch() {
  tmux -L "$SOCKET" new-session -d -s "$WINDOW" -x "${COLS:-140}" -y "${ROWS:-40}" "env PATH='$PATH' '$THURBOX'"
  LAUNCHED=1
}
