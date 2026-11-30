#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
echo "TMX health check"
for c in bash tar awk find date; do command -v "$c" >/dev/null 2>&1 && echo "[OK] $c" || echo "[MISSING] $c"; done
echo "Storage:"
df -h "$HOME" 2>/dev/null | tail -n 1 || true
