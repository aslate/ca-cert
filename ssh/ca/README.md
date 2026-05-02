# SSH CA

## Purpose

This directory contains the public key for the SSH Certificate Authority.

## Rules

- `ssh_ca.pub` is safe to distribute
- `ssh_ca` (private key) must never be stored here
- The private CA key is stored encrypted under `secrets/`

## Usage

Servers must include:

```text
TrustedUserCAKeys /etc/ssh/ssh_ca.pub
```
