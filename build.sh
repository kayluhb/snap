#!/bin/bash
# Builds build/Snap.app.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release -Xswiftc -warnings-as-errors
app="build/Snap.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Snap" "$app/Contents/MacOS/"
cp Info.plist "$app/Contents/"
cp AppIcon.icns "$app/Contents/Resources/"
codesign --force --sign - "$app"
echo "Built $PWD/$app"
