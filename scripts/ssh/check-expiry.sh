#!/usr/bin/env bash
set -euo pipefail

for cert in ~/.ssh/*-cert.pub; do
  echo "== $cert =="
  ssh-keygen -L -f "$cert" | grep Valid
done
