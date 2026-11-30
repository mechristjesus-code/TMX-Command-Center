#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
: "${TMX_CONFIG_DIR:=$HOME/.config/tmx}"
: "${TMX_DATA_DIR:=$HOME/.local/share/tmx}"
: "${TMX_HOME:=$HOME/.local/opt/tmx}"
TMX_CONFIG="$TMX_CONFIG_DIR/config"
TMX_LOG="$TMX_DATA_DIR/activity.log"
TMX_BACKUPS="$TMX_DATA_DIR/backups"
mkdir -p "$TMX_CONFIG_DIR" "$TMX_DATA_DIR" "$TMX_BACKUPS"
tmx_init_config() {
  [[ -f "$TMX_CONFIG" ]] || { umask 077; printf 'backup_retention=10\nlog_lines=100\n' > "$TMX_CONFIG"; }
}
tmx_validate_config_file() {
  local file="${1:-$TMX_CONFIG}"
  [[ -f "$file" ]] || return 1
  awk -F= '
    /^[[:space:]]*($|#)/ {next}
    NF != 2 {exit 1}
    $1 !~ /^(backup_retention|log_lines)$/ {exit 1}
    seen[$1]++ {exit 1}
    $2 !~ /^[0-9]+$/ {exit 1}
    $1=="backup_retention" && ($2<1 || $2>100) {exit 1}
    $1=="log_lines" && ($2<10 || $2>5000) {exit 1}
    END {if (!seen["backup_retention"] || !seen["log_lines"]) exit 1}
  ' "$file"
}
tmx_log() {
  printf '%s\t%s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$*" >> "$TMX_LOG"
}
tmx_checksum() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"
  elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1"
  else echo "No SHA-256 utility found (install coreutils or perl)." >&2; return 1; fi
}
tmx_config_show() { tmx_init_config; tmx_validate_config_file || { echo "Invalid config: $TMX_CONFIG" >&2; return 1; }; cat "$TMX_CONFIG"; }
tmx_config_set() {
  local key="${1:-}" value="${2:-}" tmp
  case "$key" in
    backup_retention) [[ "$value" =~ ^[0-9]+$ ]] && (( 10#$value>=1 && 10#$value<=100 )) || { echo "backup_retention must be 1..100" >&2; return 2; } ;;
    log_lines) [[ "$value" =~ ^[0-9]+$ ]] && (( 10#$value>=10 && 10#$value<=5000 )) || { echo "log_lines must be 10..5000" >&2; return 2; } ;;
    *) echo "Unknown setting: $key" >&2; return 2 ;;
  esac
  tmx_init_config
  tmp="$(mktemp "$TMX_CONFIG_DIR/config.XXXXXX")"
  awk -F= -v k="$key" -v v="$value" 'BEGIN{done=0} $1==k {if(!done){print k "=" v; done=1}; next} {print} END{if(!done) print k "=" v}' "$TMX_CONFIG" > "$tmp"
  if ! tmx_validate_config_file "$tmp"; then rm -f "$tmp"; echo "Configuration rejected; existing file preserved." >&2; return 1; fi
  chmod 600 "$tmp"; mv "$tmp" "$TMX_CONFIG"
  tmx_log "config.set $key=$value"
}
tmx_backup() (
  local stamp dest tmp stage retention count file item checksum_tmp
  command -v tar >/dev/null 2>&1 || { echo "tar is required" >&2; return 1; }
  command -v mktemp >/dev/null 2>&1 || return 1
  stamp="$(date '+%Y%m%d-%H%M%S')"
  dest="$TMX_BACKUPS/tmx-$stamp.tar.gz"
  [[ ! -e "$dest" ]] || dest="$TMX_BACKUPS/tmx-$stamp-$$.tar.gz"
  stage="$(mktemp -d "${TMPDIR:-/tmp}/tmx-stage.XXXXXX")"
  tmp="$(mktemp "${TMPDIR:-/tmp}/tmx-backup.XXXXXX.tar.gz")"
  checksum_tmp="$(mktemp "$TMX_BACKUPS/.tmx-checksum.XXXXXX")"
  trap 'rm -rf "$stage"; rm -f "$tmp" "$checksum_tmp"' EXIT
  mkdir -p "$stage/config" "$stage/data"
  [[ ! -d "$TMX_CONFIG_DIR" ]] || cp -R "$TMX_CONFIG_DIR/." "$stage/config/"
  if [[ -d "$TMX_DATA_DIR" ]]; then
    [[ ! -f "$TMX_LOG" ]] || cp "$TMX_LOG" "$stage/data/activity.log"
    for item in "$TMX_DATA_DIR"/*; do
      [[ -f "$item" ]] || continue
      [[ "$item" == "$TMX_LOG" ]] && continue
      cp "$item" "$stage/data/"
    done
  fi
  tar -czf "$tmp" -C "$stage" .
  mv "$tmp" "$dest"
  (cd "$TMX_BACKUPS" && tmx_checksum "$(basename "$dest")" > "$checksum_tmp")
  mv "$checksum_tmp" "$dest.sha256"
  tmx_log "backup.created $(basename "$dest")"
  retention="$(awk -F= '$1=="backup_retention"{print $2}' "$TMX_CONFIG")"
  count=0
  for file in "$TMX_BACKUPS"/tmx-*.tar.gz; do
    [[ -f "$file" ]] && ((count+=1))
  done
  if (( count > retention )); then
    echo "Notice: $count backups exceed the configured threshold ($retention); no backups were deleted." >&2
  fi
  echo "$dest"
)
tmx_backups_list() {
  mkdir -p "$TMX_BACKUPS"
  for file in "$TMX_BACKUPS"/tmx-*.tar.gz; do
    [[ -f "$file" ]] && printf '%s\n' "$file"
  done
}
tmx_backup_verify() {
  local file="${1:-}"
  [[ -n "$file" && -f "$file" && -f "$file.sha256" ]] || { echo "Archive and .sha256 sidecar required." >&2; return 2; }
  (cd "$(dirname "$file")" && if command -v sha256sum >/dev/null 2>&1; then sha256sum -c "$(basename "$file").sha256"; else shasum -a 256 -c "$(basename "$file").sha256"; fi)
}
tmx_restore_preview() {
  local file="${1:-}"
  [[ -n "$file" && -f "$file" ]] || { echo "Usage: tmx restore-preview ARCHIVE" >&2; return 2; }
  tar -tzf "$file"
}
tmx_doctor() {
  local failed=0
  for cmd in bash tar awk date mktemp cp mv; do
    if command -v "$cmd" >/dev/null 2>&1; then printf '[OK] %s\n' "$cmd"; else printf '[MISSING] %s\n' "$cmd"; failed=1; fi
  done
  if command -v sha256sum >/dev/null 2>&1 || command -v shasum >/dev/null 2>&1; then echo '[OK] SHA-256 utility'; else echo '[MISSING] SHA-256 utility'; failed=1; fi
  printf 'HOME: %s\n' "$HOME"
  if command -v df >/dev/null 2>&1; then df -h "$HOME" 2>/dev/null | tail -n 1 || true; fi
  return "$failed"
}
tmx_job_list() { printf '%s\n' health-check; }
tmx_job_run() {
  case "${1:-}" in
    health-check) "$TMX_HOME/jobs/health-check.sh" ;;
    *) echo "Job not allowlisted. Available: health-check" >&2; return 2 ;;
  esac
  tmx_log "job.run ${1}"
}
tmx_main() {
  local cmd="${1:-help}"; shift || true
  case "$cmd" in
    help|-h|--help) sed -n '/^## COMMANDS/,/^## END COMMANDS/p' "$TMX_HOME/README.md" | sed '1d;$d' ;;
    version) cat "$TMX_HOME/VERSION" ;;
    status) echo "TMX $(cat "$TMX_HOME/VERSION")"; echo "Install: $TMX_HOME"; echo "Data: $TMX_DATA_DIR"; echo "Config: $TMX_CONFIG"; tmx_validate_config_file && echo "Config: valid" || { echo "Config: INVALID"; return 1; } ;;
    doctor) tmx_doctor ;;
    config) case "${1:-show}" in show) tmx_config_show ;; set) shift; tmx_config_set "${1:-}" "${2:-}" ;; *) echo "Usage: tmx config show | set KEY VALUE" >&2; return 2 ;; esac ;;
    backup) tmx_backup ;;
    backups) tmx_backups_list ;;
    backup-verify) tmx_backup_verify "${1:-}" ;;
    restore-preview) tmx_restore_preview "${1:-}" ;;
    job) case "${1:-list}" in list) tmx_job_list ;; run) shift; tmx_job_run "${1:-}" ;; *) echo "Usage: tmx job list | run NAME" >&2; return 2 ;; esac ;;
    log) local n="${1:-100}"; [[ "$n" =~ ^[0-9]+$ ]] || return 2; tail -n "$n" "$TMX_LOG" 2>/dev/null || true ;;
    self-test) bash "$TMX_HOME/tests/smoke.sh" ;;
    *) echo "Unknown command: $cmd (try: tmx help)" >&2; return 2 ;;
  esac
}
tmx_init_config
