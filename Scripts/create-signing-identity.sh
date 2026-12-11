#!/bin/bash
# One-time local credential setup; no local compilation or extra software.
set -euo pipefail
umask 077
# Use the macOS system OpenSSL/LibreSSL for compatible PKCS#12 encoding.
OPENSSL=openssl
if [[ "$(uname -s)" == Darwin ]]; then OPENSSL=/usr/bin/openssl; fi
out="$HOME/.wakelane-signing"
if [[ -e "$out" ]]; then
  echo "Identity already exists at $out; reuse it. Do not overwrite it." >&2
  exit 1
fi
mkdir -m 700 "$out"
tmp=$(mktemp -d "$out/.temporary.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/openssl.cnf" <<'CONFIG'
[req]
distinguished_name = dn
prompt = no
x509_extensions = extensions
[dn]
CN = Wakelane Local Code Signing
[extensions]
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature
extendedKeyUsage = codeSigning
subjectKeyIdentifier = hash
CONFIG
"$OPENSSL" rand -hex 32 > "$out/password.txt"
"$OPENSSL" req -new -x509 -newkey rsa:3072 -nodes -sha256 -days 1825 \
  -config "$tmp/openssl.cnf" -keyout "$tmp/key.pem" -out "$tmp/cert.pem"
"$OPENSSL" x509 -in "$tmp/cert.pem" -outform DER -out "$out/certificate.cer"
"$OPENSSL" pkcs12 -export -inkey "$tmp/key.pem" -in "$tmp/cert.pem" \
  -name 'Wakelane Local Code Signing' -passout "file:$out/password.txt" \
  -out "$out/wakelane.p12"
"$OPENSSL" base64 -A -in "$out/wakelane.p12" -out "$out/p12-base64.txt"
"$OPENSSL" x509 -in "$tmp/cert.pem" -noout -fingerprint -sha1 | cut -d= -f2 | tr -d ':' > "$out/identity.txt"
chmod 600 "$out"/*
echo "Created persistent signing identity in $out (outside the repository)."
echo 'Keep the P12 and password private; do not commit them or share them in chat.'
echo 'Use the three clipboard commands in Docs/FREE-SIGNING.md to configure GitHub Secrets.'
"$OPENSSL" x509 -in "$tmp/cert.pem" -noout -fingerprint -sha256
