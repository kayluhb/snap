#!/bin/bash
# Publishes the version in Info.plist as a GitHub release.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/signing.sh

fail() {
  echo "$1" >&2
  exit 1
}

version="$(plutil -extract CFBundleShortVersionString raw Info.plist)"
tag="v$version"

# Every release needs the same certificate. If it changes, users must give the permission again.
has_signing_identity || fail "\"$SIGNING_IDENTITY\" is not in the keychain."
[ -z "$(git status --porcelain)" ] || fail "Commit your changes first."
git fetch --quiet --tags origin
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "HEAD is not the same as origin/main."
[ -z "$(git tag --list "$tag")" ] || fail "$tag already exists. Change the version in Info.plist."

swift test -Xswiftc -warnings-as-errors
./build.sh
codesign --verify --strict build/Snap.app
archive="build/Snap.zip"
rm -f "$archive"
ditto -c -k --keepParent build/Snap.app "$archive"

gh release create "$tag" "$archive" --target "$(git rev-parse HEAD)" --title "Snap $version" --generate-notes \
  --notes "Apple did not notarize this app, so macOS blocks it the first time. See [Install](https://github.com/kayluhb/snap#install)."
