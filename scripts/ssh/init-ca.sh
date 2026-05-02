#!/usr/bin/env bash
set -euo pipefail

CA_DIR="$HOME/.ssh/ca"
mkdir -p "$CA_DIR"
chmod 700 "$CA_DIR"

if [[ -f "$CA_DIR/ssh_ca" ]]; then
  echo "[!] CA already exists"
  exit 1
fi

ssh-keygen -t ed25519 -f "$CA_DIR/ssh_ca" -C "ssh-ca"

chmod 600 "$CA_DIR/ssh_ca"
chmod 644 "$CA_DIR/ssh_ca.pub"

echo "[+] CA created at $CA_DIR"
echo "[!] BACK THIS UP NOW (encrypted + offline)"
