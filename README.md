# TMX Command Center

A local-first command center for Android Termux. It provides a small shell CLI for diagnostics, configuration, backups, job execution, and local audit logs.

## Principles
- Termux / Android friendly; no root required.
- Local-only by default: no network listener, cloud sync, telemetry, or automatic publishing.
- Read-only diagnostics by default.
- Destructive operations require explicit confirmation.
- Backups are staged outside their own archive tree and never include the active backup output.
- Preserve user data; uninstall removes only TMX-owned files.

## Install
```bash
git clone https://github.com/mechristjesus-code/TMX-Command-Center.git
cd TMX-Command-Center
bash install.sh
```

After installation, run `tmx help`, `tmx doctor`, and `tmx self-test`.

Current development version: **0.3.2**.

## COMMANDS
- `tmx status` — installation and runtime status
- `tmx doctor` — read-only dependency and storage checks
- `tmx config show|set` — validated local settings
- `tmx backup` — create a timestamped archive
- `tmx backups` — list archives
- `tmx backup-verify FILE` — verify archive checksum
- `tmx restore-preview FILE` — list archive entries without extracting
- `tmx job list|run NAME` — inspect/run allowlisted jobs
- `tmx log [LINES]` — view local activity log
- `tmx self-test` — isolated smoke tests

## END COMMANDS

## Data locations
- Config: `~/.config/tmx/config`
- State and logs: `~/.local/share/tmx`
- Backups: `~/.local/share/tmx/backups`

## Validation
Run `bash -n install.sh bin/tmx lib/core.sh jobs/health-check.sh tests/smoke.sh` and `bash tests/smoke.sh`. CI runs these checks on pushes and pull requests. Checksum verification is tested from a different working directory. Physical Android/Termux validation is still required before production use.

## Safety
TMX does not automatically restore, delete, upload, publish, or change Android settings. Review `docs/SECURITY.md` before use. This project is under active development; test backups and restore procedures on disposable data first.
