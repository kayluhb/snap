#!/bin/bash
# Creates a self-signed certificate in the login keychain. Run this once per machine.
#
# macOS ties the Accessibility permission to the app's signature. An ad-hoc signature changes with
# each build, but this certificate stays the same, so the permission stays too.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/signing.sh

if has_signing_identity; then
  echo "\"$SIGNING_IDENTITY\" already exists"
  exit 0
fi

# The built-in LibreSSL writes PKCS#12 files that the macOS keychain can import.
openssl=/usr/bin/openssl
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

cat > "$work/cert.conf" <<CONF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $SIGNING_IDENTITY
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CONF

"$openssl" req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -config "$work/cert.conf" -keyout "$work/key.pem" -out "$work/cert.pem" 2>/dev/null

# The password only protects the temporary file during the import.
password="$(uuidgen)"
"$openssl" pkcs12 -export -inkey "$work/key.pem" -in "$work/cert.pem" \
  -name "$SIGNING_IDENTITY" -passout "pass:$password" -out "$work/cert.p12"

# -T lets codesign use the private key without a prompt.
security import "$work/cert.p12" -k "$HOME/Library/Keychains/login.keychain-db" \
  -P "$password" -T /usr/bin/codesign
echo "Created \"$SIGNING_IDENTITY\" in the login keychain"
