#!/usr/bin/env bash
set -euo pipefail

KEY="${1:-}"
ROLE="${2:-}"
VALIDITY="${3:-+7d}"

if [[ -z "$KEY" ]]; then
  echo "Usage: sign-key.sh <key-path> <role> [validity]"
  exit 1
fi

if [[ -z "$ROLE" ]]; then
  echo "Usage: sign-key.sh <key-path> <role> [validity]"
  exit 1
fi

CA_KEY="$HOME/.ssh/ca/ssh_ca"
IDENTITY="$(basename "$KEY")-$ROLE"

if [[ "$ROLE" == "admin" && "$VALIDITY" == "+7d" ]]; then
  VALIDITY="+1d"
fi

echo "[*] Signing $KEY.pub as role=$ROLE for $VALIDITY"

ssh-keygen -s "$CA_KEY" \
  -I "$IDENTITY" \
  -n "$ROLE" \
  -V "$VALIDITY" \
  "${KEY}.pub"

echo "[+] Created ${KEY}-cert.pub (role=$ROLE)"
