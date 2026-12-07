#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

status=0

fail() {
  echo "FAIL: $*" >&2
  status=1
}

while IFS= read -r path; do
  fail "commits demo media, which belong in a release: $path"
done < <(git ls-files | grep -i -E '\.(png|jpe?g|gif|webp|bmp|tiff?|mp4|webm|mov|mkv|avi|cast)$|(^|/)(media|captures)/' || true)

for script in demo/*.sh; do
  [ -e "$script" ] || continue
  grep -q '"theme": "doom"' "$script" || fail "$script does not set thurbox's theme to doom"
  if grep -n -E '\$\{?THEME' "$script"; then fail "$script reads the theme from a variable"; fi
done

[ "$status" = 0 ] && echo "media: none committed, the demo records in Doom"
exit "$status"
