#!/bin/sh
# Usage: sign.sh FILE  -> prints the base64 Ed25519 signature of FILE's exact bytes.
# The private key is never in this repo. Set ORCHESTRATOR_KEY to its path.
set -e
: "${ORCHESTRATOR_KEY:?set ORCHESTRATOR_KEY to the private key path}"
openssl pkeyutl -sign -inkey "$ORCHESTRATOR_KEY" -rawin -in "$1" | base64 -w0; echo
