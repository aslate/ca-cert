#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

KEY="$HOME/.ssh/id_ed25519_laptop-$(. /etc/os-release && echo ${ID:-unknown})"
CERT="${KEY}-cert.pub"
ROLE="${SSH_ROLE:-user}"

RENEW_THRESHOLD_HOURS=24

needs_renewal() {
  [[ ! -f "$CERT" ]] && return 0

  expiry=$(ssh-keygen -L -f "$CERT" 2>/dev/null | grep "Valid" | awk '{print $NF}' || true)
  [[ -z "$expiry" ]] && return 0

  expiry_epoch=$(date -d "$expiry" +%s)
  now_epoch=$(date +%s)

  remaining=$(( (expiry_epoch - now_epoch) / 3600 ))

  (( remaining < RENEW_THRESHOLD_HOURS ))
}

if needs_renewal; then
  echo "[SSH] Renewing certificate for $(basename "$KEY") (role=$ROLE)"

  "$REPO_ROOT/scripts/ssh/sign-key.sh" "$KEY" "$ROLE"

  echo "[SSH] Certificate renewed"
fi
