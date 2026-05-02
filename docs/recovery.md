# Recovery Procedure

## Scenario: Lost Machine

### 1. Restore repo

Clone the dotfiles repo.

### 2. Restore secrets

Decrypt:

- CA key
- Device key

### 3. Reinstall keys

```bash
cp restored/* ~/.ssh/
chmod 600 ~/.ssh/*
```

### 4. Start agent

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519_<device>
```

### 5. Re-sign key

```bash
scripts/ssh/sign-key.sh ~/.ssh/id_ed25519_<device> user
```

## Scenario: CA Compromised

1. Generate a new CA
2. Replace the CA public key on all hosts
3. Re-sign all device keys

## Scenario: Device Compromised

1. Stop signing that key
2. Optionally revoke
3. Generate a new device key
4. Sign the new key
