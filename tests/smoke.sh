#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home"
mkdir -p "$HOME"
export TMX_HOME="$ROOT"
export TMX_CONFIG_DIR="$HOME/.config/tmx"
export TMX_DATA_DIR="$HOME/.local/share/tmx"
run_tmx() { bash "$ROOT/bin/tmx" "$@"; }
run_tmx help >/dev/null
run_tmx version | grep -qx '0.3.2'
run_tmx status | grep -q 'Config: valid'
run_tmx config set log_lines 250
grep -q '^log_lines=250$' "$TMX_CONFIG_DIR/config"
if run_tmx config set log_lines 999999 >/dev/null 2>&1; then echo "Invalid setting unexpectedly accepted" >&2; exit 1; fi
grep -q '^log_lines=250$' "$TMX_CONFIG_DIR/config"
if run_tmx config set backup_retention 000 >/dev/null 2>&1; then echo "Zero retention unexpectedly accepted" >&2; exit 1; fi
run_tmx job list | grep -qx health-check
if run_tmx job run 'health-check; id' >/dev/null 2>&1; then echo "Unallowlisted job unexpectedly accepted" >&2; exit 1; fi
archive="$(run_tmx backup)"
[[ -f "$archive" && -f "$archive.sha256" ]]
(cd "$TMP" && run_tmx backup-verify "$archive" >/dev/null)
run_tmx backups | grep -Fqx "$archive"
run_tmx restore-preview "$archive" | grep -q './config'
if run_tmx backup-verify "$TMP/missing.tar.gz" >/dev/null 2>&1; then echo "Missing archive unexpectedly verified" >&2; exit 1; fi
cp "$archive" "$TMP/tampered.tar.gz"
cp "$archive.sha256" "$TMP/tampered.tar.gz.sha256"
printf 'tamper' >> "$TMP/tampered.tar.gz"
if run_tmx backup-verify "$TMP/tampered.tar.gz" >/dev/null 2>&1; then echo "Tampered archive unexpectedly verified" >&2; exit 1; fi
printf 'log_lines=0\nbackup_retention=10\n' > "$TMX_CONFIG_DIR/config"
if run_tmx status >/dev/null 2>&1; then echo "Invalid config status unexpectedly succeeded" >&2; exit 1; fi
printf 'log_lines=250\nbackup_retention=10\n' > "$TMX_CONFIG_DIR/config"
run_tmx log 20 | grep -q 'backup.created'
echo "TMX smoke tests passed"
