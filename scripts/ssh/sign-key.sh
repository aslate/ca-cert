#!/usr/bin/env bash
set -euo pipefail

KEY="${1:-}"
PRINCIPAL="${2:-$USER}"
VALIDITY="${3:-+7d}"

if [[ -z "$KEY" ]]; then
  echo "Usage: sign-key.sh <key-path> [principal] [validity]"
  exit 1
fi

CA_KEY="$HOME/.ssh/ca/ssh_ca"

echo "[*] Signing $KEY.pub as $PRINCIPAL for $VALIDITY"

ssh-keygen -s "$CA_KEY" \
  -I "$(basename "$KEY")" \
  -n "$PRINCIPAL" \
  -V "$VALIDITY" \
  "${KEY}.pub"

echo "[+] Created ${KEY}-cert.pub"
