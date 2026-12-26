# Shared by the build scripts. Source this file, do not run it.
SIGNING_IDENTITY="Snap Code Signing"

has_signing_identity() {
  security find-identity -p codesigning | grep -F "\"$SIGNING_IDENTITY\"" >/dev/null
}
