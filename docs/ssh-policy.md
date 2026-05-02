# SSH Policy

## Overview

This environment uses an SSH Certificate Authority model.

- Servers trust a CA, not individual keys
- User access is granted via short-lived certificates
- Each device has its own keypair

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

## Access Model

Servers trust:

```text
TrustedUserCAKeys /etc/ssh/ssh_ca.pub
```

Optional:

```text
AuthorizedPrincipalsFile /etc/ssh/auth_principals/%u
```

## Security Rules

- All private keys must be passphrase protected
- No private keys in Git
- CA key must be backed up offline
- No SSH inside containers unless explicitly required

## Revocation

- Primary: certificate expiry
- Secondary: remove CA trust or use `RevokedKeys`

## GitHub

- Uses separate SSH keys
- Not part of the CA system
