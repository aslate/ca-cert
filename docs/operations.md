# Operations Guide

## Daily

- SSH works via agent plus certificate
- No manual key handling
- Use `SSH_ROLE=user` for normal access
- Use `SSH_ROLE=admin` only when elevated access is needed

## Weekly

Rotate certs:

```bash
SSH_ROLE=user scripts/ssh/rotate-certs.sh
```

## Adding a New Device

```bash
scripts/ssh/create-device-key.sh <device>
scripts/ssh/sign-key.sh ~/.ssh/id_ed25519_<device> user
```

For admin-only access:

```bash
scripts/ssh/sign-key.sh ~/.ssh/id_ed25519_<device> admin
```

## Using a Role

Normal session:

```bash
SSH_ROLE=user ssh lab-node1
```

Admin session:

```bash
SSH_ROLE=admin ssh lab-node1
```

Readonly session:

```bash
SSH_ROLE=readonly ssh lab-node1
```

Device/host guidance:

- Phone: sign and use `user` only
- OPNsense: sign and use `admin` only
- Admin certs should normally use `+1d`

## OPNsense Shortcut

Use the helper script to open OPNsense with the admin role automatically:

```bash
scripts/ssh/opnsense-ssh.sh
```

## Adding a New Host

```bash
scripts/ssh/install-ca-on-host.sh <host>
```

## Interactive Bootstrap

Use the interactive runner to create the CA, loop over devices, and record the chosen fields in an env journal:

```bash
scripts/ssh/bootstrap-certs.sh
```

If your CA key already exists and you only want the device/signing portion, start it with `--skip-ca`.

The runner writes its field journal to `state/ssh-bootstrap.env` and reuses the same CA by default if it already exists.
If you choose not to install a host immediately, it prints the commands that should be run from the bootstrap machine against the target host.
If you need to rerun the create-and-sign step for an existing device, choose the regenerate prompt in the device loop; the old keypair and cert are backed up with a timestamped suffix first.

## Troubleshooting

### Check cert

```bash
ssh-keygen -L -f ~/.ssh/id_ed25519_*-cert.pub
```

### Check SSH debug

```bash
ssh -vvv host
```
