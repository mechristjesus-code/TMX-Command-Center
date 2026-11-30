#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)"
INSTALL_DIR="${TMX_INSTALL_DIR:-$HOME/.local/opt/tmx}"
case "$INSTALL_DIR/" in "$HOME"/*) ;; *) echo "Install path must be inside HOME" >&2; exit 2 ;; esac
case "$INSTALL_DIR/" in *"/../"*) echo "Install path cannot contain .." >&2; exit 2 ;; esac
[[ "$SOURCE_DIR" != "$INSTALL_DIR" ]] || { echo "Source and install paths must differ" >&2; exit 2; }
mkdir -p "$(dirname "$INSTALL_DIR")"
if [[ -e "$INSTALL_DIR" ]]; then
  backup="$INSTALL_DIR.backup.$(date '+%Y%m%d-%H%M%S')"
  cp -R "$INSTALL_DIR" "$backup"
  echo "Existing install backed up to: $backup"
fi
mkdir -p "$INSTALL_DIR"
cp -R "$SOURCE_DIR/." "$INSTALL_DIR/"
chmod 700 "$INSTALL_DIR/bin/tmx" "$INSTALL_DIR/install.sh"
chmod 700 "$INSTALL_DIR/jobs/"*.sh "$INSTALL_DIR/tests/"*.sh 2>/dev/null || true
BIN_DIR="${PREFIX:-$HOME/.local}/bin"
mkdir -p "$BIN_DIR"
cat > "$BIN_DIR/tmx" <<EOF
#!/data/data/com.termux/files/usr/bin/bash
export TMX_HOME="$INSTALL_DIR"
exec "$INSTALL_DIR/bin/tmx" "$@"
EOF
chmod 700 "$BIN_DIR/tmx"
echo "Installed TMX to $INSTALL_DIR"
echo "Command wrapper: $BIN_DIR/tmx"
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) echo "Add to PATH: export PATH=\"$BIN_DIR:\$PATH\"" ;; esac
echo "Run: tmx doctor && tmx self-test"
