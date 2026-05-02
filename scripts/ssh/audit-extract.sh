#!/usr/bin/env bash
set -euo pipefail

LOG_SOURCE="${1:-journal}"
AUDIT_LOG="${AUDIT_LOG_FILE:-/var/log/ssh-audit.log}"

if [[ "$LOG_SOURCE" == "journal" ]]; then
  journalctl -u sshd --since "1 hour ago" -o cat
else
  cat /var/log/auth.log 2>/dev/null || true
fi | grep "Accepted publickey" | while read -r line; do
  user=$(echo "$line" | awk '{print $4}')
  ip=$(echo "$line" | grep -oE 'from [^ ]+' | awk '{print $2}')
  key_id=$(echo "$line" | grep -oE 'ID "[^"]+"' | cut -d'"' -f2)

  role=$(echo "$key_id" | awk -F'-' '{print $NF}')
  device=$(echo "$key_id" | sed "s/-$role$//")

  timestamp=$(date -Iseconds)

  echo "$timestamp,user=$user,ip=$ip,device=$device,role=$role"
done >> "$AUDIT_LOG"
