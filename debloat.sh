#!/usr/bin/env bash
# Remove unwanted preinstalled Omarchy web apps and bloat packages.
# Usage:
#   ./debloat.sh [--dry-run]
set -euo pipefail

DEST="${DOTFILES_DIR:-$HOME/.local/share/trikoo-dotfiles}"
DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=1 ;;
    -h|--help)
      sed -n '2,4p' "${BASH_SOURCE[0]}"
      exit 0
      ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }

[[ $EUID -eq 0 ]] && { echo "Run as your normal user, not root." >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [[ -f "$SCRIPT_DIR/debloat.sh" && -f "$SCRIPT_DIR/remove-packages.txt" ]]; then
  DEST="$SCRIPT_DIR"
fi

# --- 1. Remove unwanted web apps / desktop launchers -------------------------
APPS_DIR="$HOME/.local/share/applications"
removed_webapps=0
if [[ -f "$DEST/remove-webapps.txt" ]]; then
  while IFS= read -r entry; do
    entry="${entry#"${entry%%[![:space:]]*}"}"
    entry="${entry%"${entry##*[![:space:]]}"}"
    [[ -z "$entry" || "$entry" == \#* ]] && continue
    target="$APPS_DIR/$entry"
    [[ -e "$target" || -L "$target" ]] || continue
    removed_webapps=$((removed_webapps + 1))
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '  [dry-run] remove %s\n' "$target"
    else
      rm -f "$target"
      printf '  removed %s\n' "$entry"
    fi
  done < "$DEST/remove-webapps.txt"
fi

if [[ $removed_webapps -gt 0 && $DRY_RUN -eq 0 ]]; then
  command -v update-desktop-database >/dev/null && update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
fi

# --- 2. Uninstall unwanted packages ------------------------------------------
installed_bloat=()
if command -v pacman >/dev/null && [[ -f "$DEST/remove-packages.txt" ]]; then
  while IFS= read -r pkg; do
    pkg="${pkg#"${pkg%%[![:space:]]*}"}"
    pkg="${pkg%"${pkg##*[![:space:]]}"}"
    [[ -z "$pkg" || "$pkg" == \#* ]] && continue
    if pacman -Qq "$pkg" >/dev/null 2>&1; then
      installed_bloat+=("$pkg")
    fi
  done < "$DEST/remove-packages.txt"
fi

if [[ ${#installed_bloat[@]} -gt 0 ]]; then
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[dry-run] Would uninstall ${#installed_bloat[@]} package(s): ${installed_bloat[*]}"
  else
    log "Uninstalling ${#installed_bloat[@]} bloat package(s)"
    sudo pacman -Rns --noconfirm "${installed_bloat[@]}" || warn "could not remove some bloat packages"
  fi
elif [[ $removed_webapps -eq 0 ]]; then
  log "No bloat apps or packages found."
fi
