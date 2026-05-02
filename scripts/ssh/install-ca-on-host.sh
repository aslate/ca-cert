#!/usr/bin/env bash
set -euo pipefail

HOST="${1:?host required}"
CA_PUB="$HOME/.ssh/ca/ssh_ca.pub"

scp "$CA_PUB" "$HOST:/tmp/ssh_ca.pub"

ssh "$HOST" << 'EOF'
set -e

DEST="/etc/ssh/ssh_ca.pub"

if command -v sudo >/dev/null; then
  SUDO="sudo"
else
  SUDO=""
fi

$SUDO mkdir -p /etc/ssh
$SUDO mv /tmp/ssh_ca.pub "$DEST"

CONFIG="/etc/ssh/sshd_config"

if ! $SUDO grep -q TrustedUserCAKeys "$CONFIG"; then
  echo "TrustedUserCAKeys $DEST" | $SUDO tee -a "$CONFIG"
fi

if ! $SUDO grep -q AuthorizedPrincipalsFile "$CONFIG"; then
  echo "AuthorizedPrincipalsFile /etc/ssh/auth_principals/%u" | $SUDO tee -a "$CONFIG"
fi

if command -v systemctl >/dev/null; then
  $SUDO systemctl restart sshd || $SUDO systemctl restart ssh
else
  $SUDO service ssh restart || true
fi
EOF

echo "[+] CA installed on $HOST"
