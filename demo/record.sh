#!/usr/bin/env bash
#
# Records demo.gif, demo.mp4 and a PNG still of each step from the working copy,
# in the e2e sandbox. They are release assets and are never committed.
#
# thurbox runs in a private tmux server, driven with tmux keys (F7 is an F-key,
# which vhs cannot send). Each tick the pane is captured with its colours into
# an asciicast, which agg renders.
#
#   demo/record.sh [out-dir]          # default: .demo/
#   SRC=<checkout> demo/record.sh     # record another checkout of this mod
#   THURBOX_BIN=/dir/with/release/binaries demo/record.sh
set -euo pipefail

OUT="$(mkdir -p "${1:-$(dirname "$0")/../.demo}" && cd "${1:-$(dirname "$0")/../.demo}" && pwd)"
for tool in agg ffmpeg; do
  command -v "$tool" >/dev/null || { echo "$tool not found" >&2; exit 1; }
done

# shellcheck source=tests/lib/sandbox.sh
. "$(dirname "$0")/../tests/lib/sandbox.sh"
HERE="${SRC:-$HERE}"

snapshot_working_copy "$ROOT/thurbox-code-review"
thurbox-cli mod install "git+file://$ROOT/thurbox-code-review" >/dev/null || die "mod install failed"
thurbox-cli mod check --text >"$OUT/mod-check.txt" 2>&1 || die "mod check failed"

start_fleet
REPO="$ROOT/repos/weather-cli"
mkdir -p "$REPO/src"
cat >"$REPO/src/forecast.py" <<'PY'
def forecast(city):
    data = fetch(city)
    return data["temp"]


def fetch(city):
    return http_get(f"https://api.example/{city}")
PY
git -C "$REPO" init -q -b main
git -C "$REPO" -c user.email=demo@thurbox -c user.name=demo add -A
git -C "$REPO" -c user.email=demo@thurbox -c user.name=demo commit -q -m init
cat >"$REPO/src/forecast.py" <<'PY'
def forecast(city, units="metric"):
    data = fetch(city, units)
    if "temp" not in data:
        raise ValueError(f"no temperature for {city}")
    return round(data["temp"], 1)


def fetch(city, units):
    return http_get(f"https://api.example/{city}?units={units}")
PY
printf '%s\n' '# weather-cli' '' 'forecast <city> [--units imperial]' >"$REPO/README.md"
session weather-cli "$REPO" "$(stub_agent idle)"

COLS=130 ROWS=36 launch
wait_for 'weather-cli' "thurbox drew no session" 150
focus_agent
sleep 2

CAST="$ROOT/demo.cast"
printf '{"version": 2, "width": 130, "height": 36}\n' >"$CAST"
START="$(python3 -c 'import time; print(time.time())')"
frame() {
  capture_colour | python3 -c '
import json, sys, time
at = time.time() - float(sys.argv[1])
screen = sys.stdin.read().rstrip("\n").replace("\n", "\r\n")
print(json.dumps([round(at, 3), "o", "\x1b[H\x1b[2J" + screen]))
' "$START" >>"$CAST"
}
hold() {
  local seconds="$1"
  for _ in $(seq "$(python3 -c 'import sys; print(int(float(sys.argv[1]) * 5))' "$seconds")"); do
    frame
    sleep 0.2
  done
}
still() {
  frame
  local cast="$ROOT/still.cast"
  head -1 "$CAST" >"$cast"
  tail -1 "$CAST" | python3 -c 'import json, sys; f = json.loads(sys.stdin.read()); f[0] = 0; print(json.dumps(f))' >>"$cast"
  agg --font-size 16 --theme monokai --last-frame-duration 1 "$cast" "$ROOT/still.gif" >/dev/null 2>&1
  ffmpeg -loglevel error -y -i "$ROOT/still.gif" -frames:v 1 "$OUT/$1.png"
}

hold 2
still 1-agent
send F7
hold 3
still 2-review
send j
hold 0.6
send j
hold 0.6
send j
hold 1
send v
hold 3
still 3-side-by-side
send v
hold 1
send c
hold 1
send -l "keep one decimal in the CLI output too"
hold 1.5
send Enter
hold 2
still 4-note
send Tab
hold 1.5
send m
hold 2
send Escape
hold 2
still 5-back
send F7
hold 3

agg --font-size 16 --theme monokai "$CAST" "$OUT/demo.gif" >/dev/null 2>&1
ffmpeg -loglevel error -y -i "$OUT/demo.gif" -movflags +faststart -pix_fmt yuv420p \
  -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" "$OUT/demo.mp4"
echo "demo: $OUT/demo.gif $OUT/demo.mp4 and stills in $OUT"
