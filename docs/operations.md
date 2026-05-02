# Operations Guide

## Daily

- SSH works via agent plus certificate
- No manual key handling

## Weekly

Rotate certs:

```bash
scripts/ssh/rotate-certs.sh
```

## Adding a New Device

```bash
scripts/ssh/create-device-key.sh <device>
scripts/ssh/sign-key.sh ~/.ssh/id_ed25519_<device>
```

## Adding a New Host

```bash
scripts/ssh/install-ca-on-host.sh <host>
```

## Troubleshooting

### Check cert

```bash
ssh-keygen -L -f ~/.ssh/id_ed25519_*-cert.pub
```

### Check SSH debug

```bash
ssh -vvv host
```
