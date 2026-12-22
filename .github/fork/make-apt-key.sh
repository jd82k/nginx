#!/bin/bash
# Make the one key that signs the apt repositories of all this account's projects.
# Its secret half goes to ~/apt-signing-key.asc: keep it in a password manager, delete the file,
# and set it as the secret APT_SIGNING_KEY of each repository that publishes apt repositories:
#   gh secret set APT_SIGNING_KEY --repo <owner/repo> <apt-signing-key.asc
# Its public half goes to .github/fork/apt-key.asc: commit that.
#
#   bash .github/fork/make-apt-key.sh [owner]
set -euo pipefail

owner="${1:-jd82k}"
out="$HOME/apt-signing-key.asc"
[ ! -e "$out" ] || { echo "$out exists: put it away first" >&2; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"
GNUPGHOME="$(mktemp -d)"
export GNUPGHOME
trap 'gpgconf --kill gpg-agent 2>/dev/null || true; rm -rf "$GNUPGHOME"' EXIT

gpg --quiet --batch --passphrase '' --quick-gen-key "$owner apt repositories" rsa4096 sign never
(umask 077; gpg --armor --export-secret-keys >"$out")
gpg --armor --export >"$here/apt-key.asc"
echo "Fingerprint: $(gpg --with-colons --list-keys | awk -F: '/^fpr/ { print $10; exit }')"
echo "Secret key written to $out"
echo "Public key written to $here/apt-key.asc"
