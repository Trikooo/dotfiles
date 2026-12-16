#!/usr/bin/env bash
# Wire up Omarchy Dark Icons (rounded + squared) into Freedesktop/GTK/Qt and Omarchy 4 icon sets.
# Usage:
#   ./setup-icons.sh [--dry-run]
set -euo pipefail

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

BASE="$HOME/.local/share/omarchy-dark-icons"
[[ -d "$BASE/rounded" && -d "$BASE/squared" ]] || exit 0

mode="rounded"
if [[ -L "$BASE/active" ]]; then
  cur="$(basename "$(readlink "$BASE/active")")"
  [[ "$cur" == "rounded" || "$cur" == "squared" ]] && mode="$cur"
fi

if [[ $DRY_RUN -eq 1 ]]; then
  log "[dry-run] Would wire omarchy-dark theme + Omarchy Dark Rounded/Squared sets (active: $mode)"
  exit 0
fi

ln -sfn "$mode" "$BASE/active"
ln -sfn ".cache/$mode" "$BASE/active-cache"
ln -sfn "png-$mode" "$BASE/active-png"

python3 - "$BASE" <<'PY'
import base64, os, shutil, subprocess, sys

base = sys.argv[1]
icons_root = os.path.expanduser("~/.local/share/icons")
omarchy_icons = os.path.expanduser("~/.config/omarchy/icons")
os.makedirs(omarchy_icons, exist_ok=True)
has_magick = shutil.which("magick") is not None

MAPPING = {
    "antigravity": ["omarchy-agent-agy", "antigravity"],
    "browser": ["omarchy-browser", "web-browser"],
    "calculator": ["omacalc", "org.gnome.Calculator", "accessories-calculator"],
    "chromium": ["chromium", "chromium-browser"],
    "discord": ["omarchy-discord", "discord", "com.discordapp.Discord"],
    "disks": ["org.gnome.DiskUtility"],
    "files": ["folio", "system-file-manager", "org.gnome.Nautilus"],
    "foot": ["foot"],
    "localsend": ["localsend", "org.localsend.localsend_app"],
    "media-viewer": ["omaview", "org.gnome.Loupe", "accessories-image-viewer"],
    "monologue": ["monologue"],
    "neovim": ["nvim", "neovim"],
    "notion": ["com.notion.app.desktop.notion", "notion"],
    "obsidian": ["obsidian", "md.obsidian.Obsidian"],
    "omacut": ["omacut"],
    "opencode": ["omarchy-agent-opencode", "ai.opencode", "opencode"],
    "pi": ["omarchy-agent-pi"],
    "print-settings": ["printer", "system-config-printer", "cups"],
    "screenshot": ["omasnap", "accessories-screenshot"],
    "superwhisper": ["superwhisper"],
    "terminal": ["omarchy-terminal", "utilities-terminal"],
    "vim": ["gvim", "vim"],
    "zen-browser": ["zen-browser", "app.zen_browser.zen"],
}

def link(src, dst):
    if os.path.lexists(dst):
        os.unlink(dst)
    os.symlink(src, dst)

# Remove old colliding side-by-side themes so Kite/Qt only ever sees one active tree
for old in ("omarchy-dark-rounded", "omarchy-dark-squared"):
    shutil.rmtree(os.path.join(icons_root, old), ignore_errors=True)

# 1. Build caches and Mode A Omarchy native sets for both rounded and squared
for variant in ("rounded", "squared"):
    cache_128 = os.path.join(base, ".cache", variant, "128x128")
    cache_256 = os.path.join(base, ".cache", variant, "256x256")
    cache_qt6 = os.path.join(base, ".cache", variant, "qt6-svg")
    for d in (cache_128, cache_256, cache_qt6):
        os.makedirs(d, exist_ok=True)

    omarchy_dir = os.path.join(omarchy_icons, f"omarchy-dark-{variant}")
    os.makedirs(omarchy_dir, exist_ok=True)
    preview_src = os.path.join(base, f"preview-{variant}.png")
    if os.path.isfile(preview_src):
        shutil.copy2(preview_src, os.path.join(omarchy_dir, "preview.png"))

    for slug, names in MAPPING.items():
        src_1024 = os.path.join(base, f"png-{variant}", f"{slug}.png")
        assert os.path.isfile(src_1024), f"Missing {src_1024}"

        png_128 = os.path.join(cache_128, f"{slug}.png")
        png_256 = os.path.join(cache_256, f"{slug}.png")
        if has_magick:
            src_mtime = os.path.getmtime(src_1024)
            for size, dst_png in ((128, png_128), (256, png_256)):
                if not os.path.isfile(dst_png) or os.path.getmtime(dst_png) < src_mtime:
                    subprocess.run(
                        ["magick", src_1024, "-filter", "Lanczos", "-resize", f"{size}x{size}", dst_png],
                        check=True,
                    )
        else:
            png_128 = src_1024
            png_256 = src_1024

        qt6_svg = os.path.join(cache_qt6, f"{slug}.svg")
        if not os.path.isfile(qt6_svg) or os.path.getmtime(qt6_svg) < os.path.getmtime(png_256):
            with open(png_256, "rb") as pf:
                b64 = base64.b64encode(pf.read()).decode("ascii")
            with open(qt6_svg, "w") as sf:
                sf.write(
                    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256">\n'
                    f'  <image href="data:image/png;base64,{b64}" width="256" height="256"/>\n'
                    '</svg>\n'
                )

        for icon_name in names:
            link(qt6_svg, os.path.join(omarchy_dir, f"{icon_name}.svg"))

# 2. Build single unified Freedesktop theme ~/.local/share/icons/omarchy-dark/
#    pointing through active-cache/ and active-png/ symlinks
tdir = os.path.join(icons_root, "omarchy-dark")
dir_scalable = os.path.join(tdir, "scalable", "apps")
dir_128 = os.path.join(tdir, "128x128", "apps")
dir_256 = os.path.join(tdir, "256x256", "apps")
dir_1024 = os.path.join(tdir, "1024x1024", "apps")
for d in (dir_scalable, dir_128, dir_256, dir_1024):
    os.makedirs(d, exist_ok=True)

with open(os.path.join(tdir, "index.theme"), "w") as f:
    f.write(
        "[Icon Theme]\n"
        "Name=Omarchy Dark\n"
        "Comment=Dark top-lit icons (rounded Apple 60% squircle / squared 0px)\n"
        "Inherits=MacTahoe,Adwaita,hicolor\n"
        "Example=folder\n\n"
        "Directories=scalable/apps,128x128/apps,256x256/apps,1024x1024/apps\n\n"
        "[scalable/apps]\n"
        "Size=64\nMinSize=16\nMaxSize=1024\nType=Scalable\nContext=Applications\n\n"
        "[128x128/apps]\n"
        "Size=128\nMinSize=16\nMaxSize=128\nType=Scalable\nContext=Applications\n\n"
        "[256x256/apps]\n"
        "Size=256\nMinSize=129\nMaxSize=256\nType=Scalable\nContext=Applications\n\n"
        "[1024x1024/apps]\n"
        "Size=1024\nMinSize=257\nMaxSize=1024\nType=Scalable\nContext=Applications\n"
    )

active_cache = os.path.join(base, "active-cache")
active_png = os.path.join(base, "active-png")
for slug, names in MAPPING.items():
    for icon_name in names:
        link(os.path.join(active_cache, "qt6-svg", f"{slug}.svg"), os.path.join(dir_scalable, f"{icon_name}.svg"))
        link(os.path.join(active_cache, "128x128", f"{slug}.png"), os.path.join(dir_128, f"{icon_name}.png"))
        link(os.path.join(active_cache, "256x256", f"{slug}.png"), os.path.join(dir_256, f"{icon_name}.png"))
        link(os.path.join(active_png, f"{slug}.png"), os.path.join(dir_1024, f"{icon_name}.png"))

if shutil.which("gtk-update-icon-cache"):
    subprocess.run(["gtk-update-icon-cache", "-f", "-t", tdir], check=True)
PY

target_theme="omarchy-dark"
target_omarchy="Omarchy Dark ${mode^}"
cur_omarchy_icons="$(command -v omarchy >/dev/null && omarchy icons current 2>/dev/null || true)"
cur_gtk_icons="$(command -v gsettings >/dev/null && gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'" || true)"
cur_qt_icons="$([[ -f "$HOME/.config/qtengine/config.json" ]] && command -v python3 >/dev/null && python3 -c 'import json, os; print(json.load(open(os.path.expanduser("~/.config/qtengine/config.json"))).get("theme", {}).get("iconTheme", ""))' 2>/dev/null || true)"

if [[ "$cur_omarchy_icons" != "$target_omarchy" || "$cur_gtk_icons" != "$target_theme" || "$cur_qt_icons" != "$target_theme" ]]; then
  toggle="$HOME/.local/bin/omarchy-icons-toggle"
  if [[ -x "$toggle" ]]; then
    "$toggle" "$mode"
  fi
fi
