#!/bin/bash
# Builds build/WindowSnap.app.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release -Xswiftc -warnings-as-errors
app="build/WindowSnap.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/WindowSnap" "$app/Contents/MacOS/"
cp Info.plist "$app/Contents/"
cp AppIcon.icns "$app/Contents/Resources/"
codesign --force --sign - "$app"
echo "Built $PWD/$app"
