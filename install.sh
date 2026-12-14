#!/usr/bin/env bash
# Trikooo's Omarchy setup. One-liner:
#   curl -fsSL https://raw.githubusercontent.com/Trikooo/dotfiles/master/install.sh | bash
# Safe to re-run. Existing files are backed up as <file>.bak.<timestamp>.
set -euo pipefail

REPO="Trikooo/dotfiles"
DEST="${DOTFILES_DIR:-$HOME/.local/share/trikoo-dotfiles}"
STAMP="$(date +%s)"
log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }

[[ $EUID -eq 0 ]] && { echo "Run as your normal user, not root." >&2; exit 1; }
command -v pacman >/dev/null || { echo "This setup targets Arch/Omarchy." >&2; exit 1; }

# Parts can be skipped: SKIP="packages apps keyd emoji cursor plugins" bash install.sh
skip() { [[ " ${SKIP:-} " == *" $1 "* ]]; }

# --- 0. get the repo --------------------------------------------------------
if [[ -d "$DEST/.git" ]]; then
  log "Updating $DEST"; git -C "$DEST" pull --ff-only -q
elif [[ -f "$(dirname "${BASH_SOURCE[0]:-$0}")/install.sh" && -d "$(dirname "${BASH_SOURCE[0]:-$0}")/home" ]]; then
  DEST="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
  log "Cloning $REPO"; sudo pacman -S --needed --noconfirm git >/dev/null
  git clone -q "https://github.com/$REPO.git" "$DEST"
fi

# --- 1. packages -------------------------------------------------------------
installer() { command -v yay >/dev/null && echo "yay" || echo "sudo pacman"; }
if ! skip packages; then
  log "Installing packages"
  mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$DEST/packages.txt")
  for p in "${pkgs[@]}"; do
    $(installer) -S --needed --noconfirm "$p" >/dev/null 2>&1 || warn "could not install $p (skipping)"
  done
fi

# --- 2. my apps: kite + quran ------------------------------------------------
build_from_git() { # name
  local d; d="$(mktemp -d)"
  git clone -q "https://github.com/Trikooo/$1.git" "$d/$1"
  (cd "$d/$1/aur" && makepkg -fsi --noconfirm)
  rm -rf "$d"
}
if ! skip apps; then
  for app in kite quran; do
    pacman -Qq "$app" >/dev/null 2>&1 && { log "$app already installed"; continue; }
    log "Installing $app"
    if command -v yay >/dev/null && yay -Si "$app" 2>/dev/null | grep -q '^Repository *: aur'; then
      yay -S --needed --noconfirm "$app"
    else
      build_from_git "$app"
    fi
  done
fi

# --- 3. dotfiles (home/ mirrors $HOME) --------------------------------------
log "Linking config into \$HOME"
while IFS= read -r -d '' src; do
  rel="${src#"$DEST/home/"}"; dst="$HOME/$rel"
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" || -L "$dst" ]] && ! cmp -s "$src" "$dst"; then
    cp -a "$dst" "$dst.bak.$STAMP"
  fi
  cp -a "$src" "$dst"
done < <(find "$DEST/home" -type f -print0)
# hyprland.lua requires hypr.monitors; it is machine-specific so only stub it.
[[ -e "$HOME/.config/hypr/monitors.lua" ]] || echo '-- machine-specific monitor config' > "$HOME/.config/hypr/monitors.lua"

# --- 4. keyd -----------------------------------------------------------------
if ! skip keyd; then
  log "keyd remap (unified SUPER|ALT|CTRL|SPACE|CTRL|ALT|SUPER for Apple + PC keyboards)"
  for conf in "$DEST/system/etc/keyd"/*.conf; do
    sudo install -Dm644 "$conf" "/etc/keyd/$(basename "$conf")"
  done
  sudo systemctl enable --now keyd
  sudo systemctl restart keyd
fi

# --- 5. Apple Color Emoji (fetched from release asset) ----------------------
if ! skip emoji; then
  font="$HOME/.local/share/fonts/apple-color-emoji/AppleColorEmoji.ttf"
  if [[ ! -f "$font" ]]; then
    log "Downloading Apple Color Emoji"
    mkdir -p "$(dirname "$font")"
    curl -fL "https://github.com/$REPO/releases/download/assets/AppleColorEmoji.ttf.zst" | zstd -dc > "$font.part"
    mv "$font.part" "$font"
  fi
  fc-cache -f >/dev/null
fi

# --- 6. cursor ---------------------------------------------------------------
if ! skip cursor; then
  log "macOS 27 Golden Gate cursor"
  command -v gsettings >/dev/null && gsettings set org.gnome.desktop.interface cursor-theme 'macOS27-GoldenGate' || true
  command -v gsettings >/dev/null && gsettings set org.gnome.desktop.interface cursor-size 32 || true
fi

# --- 7. Omarchy shell plugins ------------------------------------------------
if ! skip plugins; then
  log "Omarchy plugins"
  P="$HOME/.config/omarchy/plugins"; mkdir -p "$P"
  clone() { [[ -d "$P/$2/.git" ]] || git clone -q "$1" "$P/$2" || warn "plugin $2 failed"; }
  clone https://github.com/typecraft-dev/oma-cast.git typecraft.omacast
  clone https://github.com/Trikooo/omarchy-control-center.git trikoo.control-center
  clone https://github.com/twiking/omacontrol.git io.github.twiking.omacontrol
  [[ -x "$P/typecraft.omacast/bin/omacast" ]] && ln -sfn "$P/typecraft.omacast/bin/omacast" "$HOME/.local/bin/omacast"
  # Install LocalSend Drop helper + systemd user unit bundled with trikoo.control-center
  if [[ -f "$P/trikoo.control-center/scripts/localsend_drop.py" ]]; then
    mkdir -p "$HOME/.local/share/localsend-drop" "$HOME/.config/systemd/user"
    install -Dm755 "$P/trikoo.control-center/scripts/localsend_drop.py" "$HOME/.local/share/localsend-drop/localsend_drop.py"
    [[ -f "$P/trikoo.control-center/localsend-symbolic.svg" ]] && install -Dm644 "$P/trikoo.control-center/localsend-symbolic.svg" "$HOME/.local/share/localsend-drop/localsend-drop-symbolic.svg"
    install -Dm644 "$P/trikoo.control-center/systemd/localsend-drop.service" "$HOME/.config/systemd/user/localsend-drop.service"
    systemctl --user daemon-reload || true
  fi
fi

# --- 8. apply ----------------------------------------------------------------
command -v omarchy-restart-xcompose >/dev/null && omarchy-restart-xcompose || true
command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1 || true
command -v omarchy >/dev/null && omarchy restart shell >/dev/null 2>&1 || true
log "Done. Log out and back in once so the cursor, keyboard layout and keyd changes apply everywhere."
