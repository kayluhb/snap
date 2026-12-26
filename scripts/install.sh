#!/bin/bash
# Builds Snap, replaces the copy in /Applications and opens it.
set -euo pipefail
cd "$(dirname "$0")/.."

installed_app="/Applications/Snap.app"
process_pattern='/Snap\.app/Contents/MacOS/Snap$'
quit_checks=50 # 5 seconds

is_running() {
  pgrep -U "$UID" -f "$process_pattern" >/dev/null
}

./build.sh

if is_running; then
  # The process can stop by itself before pkill finds it.
  pkill -U "$UID" -f "$process_pattern" || true
fi
for ((check = 0; check < quit_checks; check++)); do
  is_running || break
  sleep 0.1
done
if is_running; then
  echo "Snap did not quit. Quit it from the menu bar, then run this script again." >&2
  exit 1
fi

rm -rf "$installed_app"
# Move the app instead of copying it, so that there is only one Snap to open.
mv build/Snap.app "$installed_app"
open "$installed_app"
echo "Installed $installed_app"
