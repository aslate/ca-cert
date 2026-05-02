# SSH Audit Logging

This repository includes a lightweight extraction flow for SSH certificate-based audit events.

## What is captured

- login timestamp
- username
- source IP
- device label from the certificate identity
- role from the certificate principal

## Logging flow

```text
SSH login
  ↓
sshd logs
  ↓
structured extraction
  ↓
append-only audit log
  ↓
optional central aggregation
```

## SSH logging requirement

Set `LogLevel VERBOSE` in `/etc/ssh/sshd_config` so sshd emits the certificate identity and source information needed by the parser.

## Audit extraction

Run:

```bash
scripts/ssh/audit-extract.sh
```

By default it reads recent sshd entries from the journal and appends parsed records to `/var/log/ssh-audit.log`.

## Optional systemd user timer

Suggested user units:

```ini
[Unit]
Description=Extract SSH audit logs

[Service]
Type=oneshot
ExecStart=/path/to/dotfiles/scripts/ssh/audit-extract.sh
```

```ini
[Unit]
Description=Run SSH audit extraction

[Timer]
OnBootSec=2m
OnUnitActiveSec=5m

[Install]
WantedBy=timers.target
```

## Hardening notes

- make the audit log append-only if your filesystem supports it
- restrict access with `chmod 600 /var/log/ssh-audit.log`
- forward or copy the log to a central host if you want longer retention

## Limitations

- the parser assumes certificate IDs end with the role name
- the log format depends on `LogLevel VERBOSE`
- `/var/log/auth.log` is only used as a fallback for non-journal systems
