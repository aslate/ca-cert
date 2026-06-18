#!/usr/bin/env bash
set -euo pipefail

HOST="${1:?host required}"
CA_PUB="$HOME/.ssh/ca/ssh_ca.pub"

is_local_host() {
  case "$1" in
    localhost|127.0.0.1|::1)
      return 0
      ;;
  esac

  local current_host
  current_host="$(hostname -s 2>/dev/null || true)"
  [[ -n "$current_host" && "$1" == "$current_host" ]] && return 0

  current_host="$(hostname 2>/dev/null || true)"
  [[ -n "$current_host" && "$1" == "$current_host" ]] && return 0

  return 1
}

install_local() {
  local dest="/etc/ssh/ssh_ca.pub"
  local sudo_cmd=()

  if command -v sudo >/dev/null; then
    sudo_cmd=(sudo)
  fi

  "${sudo_cmd[@]}" mkdir -p /etc/ssh
  "${sudo_cmd[@]}" install -m 0644 "$CA_PUB" "$dest"

  local config="/etc/ssh/sshd_config"

  if ! "${sudo_cmd[@]}" grep -q '^TrustedUserCAKeys ' "$config"; then
    printf '%s\n' "TrustedUserCAKeys $dest" | "${sudo_cmd[@]}" tee -a "$config" >/dev/null
  fi

  if ! "${sudo_cmd[@]}" grep -q '^AuthorizedPrincipalsFile ' "$config"; then
    printf '%s\n' "AuthorizedPrincipalsFile /etc/ssh/auth_principals/%u" | "${sudo_cmd[@]}" tee -a "$config" >/dev/null
  fi

  if command -v systemctl >/dev/null; then
    "${sudo_cmd[@]}" systemctl restart sshd || "${sudo_cmd[@]}" systemctl restart ssh
  else
    "${sudo_cmd[@]}" service ssh restart || true
  fi
}

if is_local_host "$HOST"; then
  install_local
  echo "[+] CA installed on $HOST"
  exit 0
fi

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
