#!/usr/bin/env bash
# Update this machine to match the latest Trikooo/dotfiles.
# Usage:
#   ./update.sh [--no-pull] [--packages] [--dry-run]
# Or one-liner:
#   curl -fsSL https://raw.githubusercontent.com/Trikooo/dotfiles/master/update.sh | bash
# Skip parts with: SKIP="plugins keyd restart" ./update.sh
set -euo pipefail

REPO="Trikooo/dotfiles"
DEST="${DOTFILES_DIR:-$HOME/.local/share/trikoo-dotfiles}"
STAMP="$(date +%s)"
NO_PULL=0
WITH_PACKAGES=0
DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    --no-pull) NO_PULL=1 ;;
    --packages) WITH_PACKAGES=1 ;;
    --dry-run|-n) DRY_RUN=1 ;;
    -h|--help)
      sed -n '2,7p' "${BASH_SOURCE[0]}"
      exit 0
      ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
skip() { [[ " ${SKIP:-} " == *" $1 "* ]]; }

[[ $EUID -eq 0 ]] && { echo "Run as your normal user, not root." >&2; exit 1; }

# Resolve repo location
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [[ -f "$SCRIPT_DIR/update.sh" && -d "$SCRIPT_DIR/home" ]]; then
  DEST="$SCRIPT_DIR"
elif [[ ! -d "$DEST/.git" ]]; then
  log "Cloning $REPO into $DEST"
  git clone -q "https://github.com/$REPO.git" "$DEST"
fi

# --- 1. Pull latest dotfiles -------------------------------------------------
if [[ $NO_PULL -eq 0 ]]; then
  if [[ -n "$(git -C "$DEST" status --porcelain)" ]]; then
    warn "Dotfiles repo at $DEST has local uncommitted changes — skipping git pull (run with --no-pull or commit/sync first)"
  elif [[ $DRY_RUN -eq 1 ]]; then
    log "[dry-run] Would pull latest $REPO in $DEST"
  else
    log "Pulling latest $REPO"
    git -C "$DEST" pull --ff-only -q
  fi
fi

# --- 2. Optional packages sync (--packages) ----------------------------------
if [[ $WITH_PACKAGES -eq 1 ]] && ! skip packages; then
  installer() { command -v yay >/dev/null && echo "yay" || echo "sudo pacman"; }
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[dry-run] Would install missing packages from packages.txt"
  else
    log "Checking packages from packages.txt"
    mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$DEST/packages.txt")
    for p in "${pkgs[@]}"; do
      $(installer) -S --needed --noconfirm "$p" >/dev/null 2>&1 || warn "could not install $p (skipping)"
    done
  fi
fi

# --- 3. Apply home/ dotfiles to $HOME ----------------------------------------
log "Applying dotfiles to \$HOME"
updated_files=0
while IFS= read -r -d '' src; do
  rel="${src#"$DEST/home/"}"
  dst="$HOME/$rel"
  if [[ -f "$dst" && ! -L "$dst" ]] && cmp -s "$src" "$dst"; then
    continue
  fi
  updated_files=$((updated_files + 1))
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '  [dry-run] update %s\n' "$rel"
    continue
  fi
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" || -L "$dst" ]]; then
    cp -a "$dst" "$dst.bak.$STAMP"
  fi
  cp -a "$src" "$dst"
  printf '  updated %s\n' "$rel"
done < <(find "$DEST/home" -type f -print0)
[[ $updated_files -eq 0 ]] && echo "  all tracked home/ files already up to date"

[[ $DRY_RUN -eq 0 && ! -e "$HOME/.config/hypr/monitors.lua" ]] && echo '-- machine-specific monitor config' > "$HOME/.config/hypr/monitors.lua"

# --- 4. Update Omarchy plugins -----------------------------------------------
plugins_changed=0
if ! skip plugins; then
  log "Updating Omarchy plugins"
  P="$HOME/.config/omarchy/plugins"
  mkdir -p "$P"

  sync_plugin() {
    local url="$1" id="$2" dir="$P/$2"
    if [[ ! -d "$dir/.git" ]]; then
      if [[ $DRY_RUN -eq 1 ]]; then
        printf '  [dry-run] clone %s -> %s\n' "$url" "$id"
      else
        git clone -q "$url" "$dir" && printf '  cloned %s\n' "$id" && plugins_changed=1 || warn "failed to clone $id"
      fi
      return
    fi
    if [[ -n "$(git -C "$dir" status --porcelain)" ]]; then
      warn "plugin $id has local uncommitted edits — skipping pull"
      return
    fi
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '  [dry-run] pull %s\n' "$id"
      return
    fi
    local before after
    before="$(git -C "$dir" rev-parse HEAD 2>/dev/null || true)"
    if git -C "$dir" pull --ff-only -q; then
      after="$(git -C "$dir" rev-parse HEAD 2>/dev/null || true)"
      if [[ "$before" != "$after" ]]; then
        printf '  updated %s (%s -> %s)\n' "$id" "${before:0:7}" "${after:0:7}"
        plugins_changed=1
      fi
    else
      warn "could not fast-forward $id"
    fi
  }

  sync_plugin https://github.com/typecraft-dev/oma-cast.git typecraft.omacast
  sync_plugin https://github.com/Trikooo/omarchy-control-center.git trikoo.control-center
  sync_plugin https://github.com/twiking/omacontrol.git io.github.twiking.omacontrol

  if [[ $DRY_RUN -eq 0 ]]; then
    [[ -x "$P/typecraft.omacast/bin/omacast" ]] && ln -sfn "$P/typecraft.omacast/bin/omacast" "$HOME/.local/bin/omacast"

    # Keep LocalSend Drop helper + systemd user unit in sync with trikoo.control-center
    CC="$P/trikoo.control-center"
    if [[ -f "$CC/scripts/localsend_drop.py" ]]; then
      ls_changed=0
      mkdir -p "$HOME/.local/share/localsend-drop" "$HOME/.config/systemd/user"
      if ! cmp -s "$CC/scripts/localsend_drop.py" "$HOME/.local/share/localsend-drop/localsend_drop.py" 2>/dev/null; then
        install -Dm755 "$CC/scripts/localsend_drop.py" "$HOME/.local/share/localsend-drop/localsend_drop.py"
        ls_changed=1
      fi
      if [[ -f "$CC/localsend-symbolic.svg" ]] && ! cmp -s "$CC/localsend-symbolic.svg" "$HOME/.local/share/localsend-drop/localsend-drop-symbolic.svg" 2>/dev/null; then
        install -Dm644 "$CC/localsend-symbolic.svg" "$HOME/.local/share/localsend-drop/localsend-drop-symbolic.svg"
      fi
      if [[ -f "$CC/systemd/localsend-drop.service" ]] && ! cmp -s "$CC/systemd/localsend-drop.service" "$HOME/.config/systemd/user/localsend-drop.service" 2>/dev/null; then
        install -Dm644 "$CC/systemd/localsend-drop.service" "$HOME/.config/systemd/user/localsend-drop.service"
        systemctl --user daemon-reload || true
        ls_changed=1
      fi
      if [[ $ls_changed -eq 1 ]] && systemctl --user is-active --quiet localsend-drop.service; then
        systemctl --user restart localsend-drop.service || true
        printf '  restarted localsend-drop.service\n'
      fi
    fi
  fi
fi

# --- 5. Update keyd configs only if changed ----------------------------------
if ! skip keyd && [[ -d "$DEST/system/etc/keyd" ]]; then
  keyd_dirty=0
  for conf in "$DEST/system/etc/keyd"/*.conf; do
    [[ -f "$conf" ]] || continue
    target="/etc/keyd/$(basename "$conf")"
    cmp -s "$conf" "$target" 2>/dev/null || keyd_dirty=1
  done
  if [[ $keyd_dirty -eq 1 ]]; then
    if [[ $DRY_RUN -eq 1 ]]; then
      log "[dry-run] Would update /etc/keyd/*.conf and restart keyd"
    else
      log "Updating /etc/keyd configs"
      for conf in "$DEST/system/etc/keyd"/*.conf; do
        sudo install -Dm644 "$conf" "/etc/keyd/$(basename "$conf")"
      done
      sudo systemctl restart keyd
    fi
  fi
fi

# --- 6. Reload desktop components --------------------------------------------
if [[ $DRY_RUN -eq 0 ]] && ! skip restart; then
  if [[ $updated_files -gt 0 || $plugins_changed -gt 0 ]]; then
    log "Reloading Hyprland and Omarchy shell"
    command -v omarchy-restart-xcompose >/dev/null && omarchy-restart-xcompose || true
    command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1 || true
    command -v omarchy >/dev/null && omarchy restart shell >/dev/null 2>&1 || true
  fi
fi

log "Machine is up to date."
