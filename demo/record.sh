#!/usr/bin/env bash
#
# Records demo.gif and demo.mp4 from the working copy, in the e2e sandbox.
# They are release assets and are never committed.
#
#   demo/record.sh [out-dir]          # default: .demo/
#   THURBOX_BIN=/dir/with/release/binaries demo/record.sh
set -euo pipefail

OUT="$(mkdir -p "${1:-$(dirname "$0")/../.demo}" && cd "${1:-$(dirname "$0")/../.demo}" && pwd)"
command -v vhs >/dev/null || { echo "vhs not found" >&2; exit 1; }

# shellcheck source=tests/lib/sandbox.sh
. "$(dirname "$0")/../tests/lib/sandbox.sh"

snapshot_working_copy "$ROOT/thurbox-code-review"
thurbox-cli mod install "git+file://$ROOT/thurbox-code-review" >/dev/null || die "mod install failed"
thurbox-cli mod check --json >/dev/null || die "mod check failed"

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

cat >"$ROOT/demo.tape" <<TAPE
Output "$OUT/demo.gif"
Output "$OUT/demo.mp4"
Set Shell "bash"
Set FontSize 16
Set Width 1400
Set Height 760
Set Padding 12
Set Framerate 12
Set Theme "Catppuccin Mocha"

Hide
Type "exec env PATH='$PATH' '$THURBOX'"
Enter
Sleep 6s
Show
Sleep 2s
F7
Sleep 3s
Type "j"
Sleep 600ms
Type "j"
Sleep 600ms
Type "j"
Sleep 1s
Type "v"
Sleep 3s
Type "v"
Sleep 1s
Type "c"
Sleep 800ms
Type "keep one decimal in the CLI output too"
Sleep 800ms
Enter
Sleep 2s
Tab
Sleep 2s
Type "m"
Sleep 2s
Escape
Sleep 2s
F7
Sleep 3s
TAPE
vhs "$ROOT/demo.tape"
echo "demo: $OUT/demo.gif $OUT/demo.mp4"
