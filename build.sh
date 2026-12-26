#!/bin/bash
# Builds build/Snap.app for Apple silicon and Intel.
set -euo pipefail
cd "$(dirname "$0")"
source scripts/signing.sh

build_options=(-c release --arch arm64 --arch x86_64)
swift build "${build_options[@]}" -Xswiftc -warnings-as-errors
app="build/Snap.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build "${build_options[@]}" --show-bin-path)/Snap" "$app/Contents/MacOS/"
# Debug symbols contain the paths of the source files on this machine.
strip -S "$app/Contents/MacOS/Snap"
cp Info.plist "$app/Contents/"
cp AppIcon.icns "$app/Contents/Resources/"

if has_signing_identity; then
  codesign --force --sign "$SIGNING_IDENTITY" "$app"
else
  echo "Using an ad-hoc signature. To keep the Accessibility permission between builds, run scripts/create-signing-cert.sh."
  codesign --force --sign - "$app"
fi
echo "Built $PWD/$app"
