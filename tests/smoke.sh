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
bash "$ROOT/bin/tmx" help >/dev/null
bash "$ROOT/bin/tmx" status | grep -q 'Config: valid'
bash "$ROOT/bin/tmx" config set log_lines 250
grep -q '^log_lines=250$' "$TMX_CONFIG_DIR/config"
if bash "$ROOT/bin/tmx" config set log_lines 999999 >/dev/null 2>&1; then echo "Invalid setting unexpectedly accepted" >&2; exit 1; fi
grep -q '^log_lines=250$' "$TMX_CONFIG_DIR/config"
bash "$ROOT/bin/tmx" job list | grep -q health-check
bash "$ROOT/bin/tmx" backup >/dev/null
archive="$(find "$TMX_DATA_DIR/backups" -name '*.tar.gz' | head -n 1)"
[[ -n "$archive" ]]
bash "$ROOT/bin/tmx" backup-verify "$archive" >/dev/null
bash "$ROOT/bin/tmx" restore-preview "$archive" | grep -q './config'
echo "TMX smoke tests passed"
