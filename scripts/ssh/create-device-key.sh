#!/usr/bin/env bash
set -euo pipefail

DEVICE="${1:-}"
if [[ -z "$DEVICE" ]]; then
  echo "Usage: create-device-key.sh <device-name>"
  exit 1
fi

KEY_PATH="$HOME/.ssh/id_ed25519_${DEVICE}"

ssh-keygen -t ed25519 -f "$KEY_PATH" -C "$DEVICE"

chmod 600 "$KEY_PATH"
chmod 644 "$KEY_PATH.pub"

echo "[+] Created $KEY_PATH"
