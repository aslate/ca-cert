# SSH Policy

## Overview

This environment uses an SSH Certificate Authority model.

- Servers trust a CA, not individual keys
- User access is granted via short-lived certificates
- Each device has its own keypair
- Roles are expressed as certificate principals

## Identity Model

### CA

- Stored securely and backed up
- Not used for direct SSH
- Only used to sign user keys

### Device Keys

- One key per device and OS
- Example:
  - `laptop-fedora`
  - `laptop-debian`
  - `phone`

### Certificates

- Signed by the CA
- Default lifetime: 7 days
- Contain principals for access control
- The identity label records the device and role, for example `laptop-fedora-admin`
- Default role: `user`
- Default admin lifetime: `+1d`
- Phone certificates are `user` only
- OPNsense should only accept `admin` certificates

## Certificate Structure

Signing uses an identity label plus a principal:

```bash
ssh-keygen -s ssh_ca \
  -I laptop-fedora-admin \
  -n admin \
  -V +7d \
  id_ed25519_laptop-fedora.pub
```

- `-n admin` sets the role principal
- `-I` sets the identity label
- The principal is what the server checks against its allowed roles

## Access Model

Servers trust:

```text
TrustedUserCAKeys /etc/ssh/ssh_ca.pub
```

Optional:

```text
AuthorizedPrincipalsFile /etc/ssh/auth_principals/%u
```

Example allowed principals for `aslate`:

```text
admin
user
```

This means `aslate` can log in only with `admin` or `user` certificates.
Any other role is rejected by sshd.

Recommended defaults for this setup:

- Normal workstations and VMs: `user`
- Admin sessions: `admin` with a short TTL
- Phone: `user` only
- OPNsense: `admin` only

## Role Behaviour

### Simple starting point

- Use Unix permissions and `sudo`
- Grant admin capabilities to the `admin` role via sudoers

Example:

```text
%admin ALL=(ALL:ALL) ALL
```

### Advanced command restriction

- Use forced commands or role-specific shells
- Keep the role list explicit in the principals file

Example principals file entries:

```text
admin command="/usr/local/bin/admin-shell"
readonly command="/usr/local/bin/readonly-shell"
```

## Security Rules

- All private keys must be passphrase protected
- No private keys in Git
- CA key must be backed up offline
- No SSH inside containers unless explicitly required

## Revocation

- Primary: certificate expiry
- Secondary: remove CA trust or use `RevokedKeys`

## Operational Notes

- Role selection happens in the local shell via `SSH_ROLE`
- SSH config can document host patterns, but it does not choose the local signing role by itself
- Re-signing is required when changing a role
- Admin certs should be short-lived, with `+1d` as the default target

## GitHub

- Uses separate SSH keys
- Not part of the CA system
