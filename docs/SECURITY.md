# Security and data-safety model

## Defaults
- No network listener, telemetry, cloud sync, or remote execution.
- No root access required.
- Diagnostics are read-only.
- Jobs are allowlisted; arbitrary shell strings are never evaluated.
- Restore is preview-only. TMX does not extract archives automatically.
- Config changes are validated in a temporary file and atomically replaced only after validation.

## Backups
- Backup content is staged in a temporary directory outside the archive destination.
- The backup output directory is not copied into its own archive.
- A SHA-256 sidecar is written after archive creation.
- Verify with `tmx backup-verify PATH` before relying on an archive.
- Preview with `tmx restore-preview PATH`; this lists entries only.

## Operational cautions
- Keep copies of important files outside the phone.
- Test on disposable data before using backups for recovery.
- Review archive contents before any manual extraction.
- The installer preserves an existing installation in a timestamped sibling backup.
- Uninstall is intentionally not automated; remove only files you have reviewed.

## Reporting
Open a GitHub issue with reproduction steps and redact private paths, tokens, and personal data.
