#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

KEY_DIR="$HOME/.ssh"
ROLE="${SSH_ROLE:-user}"

for key in "$KEY_DIR"/id_ed25519_*; do
  [[ -f "$key.pub" ]] || continue

  cert="${key}-cert.pub"

  if [[ -f "$cert" ]] && ssh-keygen -L -f "$cert" | grep -q "Valid"; then
    continue
  fi

  echo "[*] Signing $key (role=$ROLE)"
  "$REPO_ROOT/scripts/ssh/sign-key.sh" "$key" "$ROLE"
done
