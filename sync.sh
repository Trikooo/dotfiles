#!/usr/bin/env bash
# Collect live configs from this machine back into the Trikooo/dotfiles repo.
# Usage:
#   ./sync.sh [--push] [-m "commit message"] [--dry-run]
set -euo pipefail

DEST="${DOTFILES_DIR:-$HOME/.local/share/trikoo-dotfiles}"
DO_PUSH=0
DRY_RUN=0
COMMIT_MSG=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --push) DO_PUSH=1; shift ;;
    --dry-run|-n) DRY_RUN=1; shift ;;
    -m|--message)
      [[ $# -lt 2 ]] && { echo "Missing argument for $1" >&2; exit 2; }
      COMMIT_MSG="$2"; shift 2 ;;
    -h|--help)
      sed -n '2,4p' "${BASH_SOURCE[0]}"
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [[ -f "$SCRIPT_DIR/sync.sh" && -d "$SCRIPT_DIR/home" ]]; then
  DEST="$SCRIPT_DIR"
fi
[[ -d "$DEST/.git" ]] || { echo "Dotfiles git repo not found at $DEST" >&2; exit 1; }

copy_if_changed() {
  local src="$1" dst="$2" label="$3"
  [[ -f "$src" ]] || return 0
  if [[ -f "$dst" ]] && cmp -s "$src" "$dst"; then
    return 0
  fi
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '  [dry-run] sync %s\n' "$label"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cp -a "$src" "$dst"
  printf '  synced %s\n' "$label"
}

# --- 1. Sync all tracked home/ files from $HOME ------------------------------
log "Collecting tracked configs from \$HOME into $DEST"
while IFS= read -r -d '' repo_file; do
  rel="${repo_file#"$DEST/home/"}"
  # Never pull machine-specific monitor config or backups
  [[ "$rel" == ".config/hypr/monitors.lua" || "$rel" == *.bak.* ]] && continue
  live_file="$HOME/$rel"
  if [[ -f "$live_file" ]]; then
    copy_if_changed "$live_file" "$repo_file" "$rel"
  fi
done < <(find "$DEST/home" -type f -print0)

# --- 2. Optional extra tracked configs (e.g. Control Center layout) ----------
if [[ -f "$HOME/.config/omarchy/control-center.json" ]]; then
  copy_if_changed \
    "$HOME/.config/omarchy/control-center.json" \
    "$DEST/home/.config/omarchy/control-center.json" \
    ".config/omarchy/control-center.json"
fi

# --- 3. Sync /etc/keyd/*.conf if present and readable ------------------------
if [[ -d "$DEST/system/etc/keyd" ]]; then
  for repo_conf in "$DEST/system/etc/keyd"/*.conf; do
    [[ -f "$repo_conf" ]] || continue
    name="$(basename "$repo_conf")"
    if [[ -r "/etc/keyd/$name" ]]; then
      copy_if_changed "/etc/keyd/$name" "$repo_conf" "system/etc/keyd/$name"
    fi
  done
fi

# --- 4. Remind if standalone plugin repos have unpushed local changes --------
for pdir in "$HOME/.config/omarchy/plugins"/*; do
  [[ -d "$pdir/.git" ]] || continue
  pname="$(basename "$pdir")"
  dirty="$(git -C "$pdir" status --porcelain 2>/dev/null || true)"
  ahead="$(git -C "$pdir" rev-list --count @{u}..HEAD 2>/dev/null || echo 0)"
  if [[ -n "$dirty" || "${ahead:-0}" -gt 0 ]]; then
    warn "Standalone plugin $pname has local changes/commits (push from $pdir)"
  fi
done

# --- 5. Review / optional commit & push --------------------------------------
echo
git -C "$DEST" status -s
if [[ -z "$(git -C "$DEST" status --porcelain)" ]]; then
  log "Dotfiles repo is already in sync with this machine."
  exit 0
fi

echo
git -C "$DEST" diff --stat

if [[ $DO_PUSH -eq 1 ]]; then
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[dry-run] Would commit and push changes in $DEST"
    exit 0
  fi
  msg="${COMMIT_MSG:-chore: sync dotfiles from $(hostname -s)}"
  log "Committing and pushing: $msg"
  git -C "$DEST" add -A
  git -C "$DEST" commit -m "$msg"
  git -C "$DEST" push
  log "Pushed updated dotfiles to origin."
else
  echo
  log "Review changes above, then run: $DEST/sync.sh --push"
fi
