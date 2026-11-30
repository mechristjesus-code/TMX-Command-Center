# Changelog

## 0.3.2
- Write SHA-256 sidecars using archive-relative filenames so verification works from any working directory.
- Publish checksum sidecars atomically after successful generation.
- Expand regression tests for cross-directory verification and invalid-configuration status.


## 0.3.1
- Fix backup cleanup scope so the EXIT trap runs inside a subshell with valid local paths.
- Expand smoke coverage for version, config bounds, allowlisted jobs, backup listing, checksum tampering, and activity logging.
- Keep retention as a warning threshold only; no automatic deletion.
- Improve diagnostics to check copy and move dependencies.
- Make status return a failure code when configuration is invalid.

## 0.3.0
- Modular CLI for status, diagnostics, configuration, backups, jobs, logs, and self-tests.
- Atomic config updates with strict key/range validation.
- Staged backups avoid including the backup destination in the archive.
- SHA-256 sidecar verification with sha256sum/shasum fallback.
- Read-only restore preview; no automatic extraction.
- Allowlisted health-check job and isolated smoke tests.
- Termux-oriented installer preserves an existing install before replacement.
