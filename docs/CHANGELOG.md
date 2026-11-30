# Changelog

## 0.3.0
- Modular CLI for status, diagnostics, configuration, backups, jobs, logs, and self-tests.
- Atomic config updates with strict key/range validation.
- Staged backups avoid including the backup destination in the archive.
- SHA-256 sidecar verification with sha256sum/shasum fallback.
- Read-only restore preview; no automatic extraction.
- Allowlisted health-check job and isolated smoke tests.
- Termux-oriented installer preserves an existing install before replacement.
