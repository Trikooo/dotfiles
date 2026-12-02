# dotfiles

Yacine's Omarchy setup. One line:

```sh
curl -fsSL https://raw.githubusercontent.com/Trikooo/dotfiles/master/install.sh | bash
```

Re-runnable; existing files are backed up as `*.bak.<timestamp>`. Skip parts with
`SKIP="packages apps keyd emoji cursor plugins"`.

| What | Where |
|---|---|
| keyd remap: unified `SUPER \| ALT \| CTRL \| SPACE \| CTRL \| ALT \| SUPER` (Apple + PC auto-detect), `ijkl` arrows, Mac text editing, Space = F13/F14 | `system/etc/keyd/` |
| Hyprland keybindings (universal copy/paste, ALT workspaces, kite) | `home/.config/hypr/` |
| Apple Color Emoji + fontconfig | font from the `assets` release, config in `home/.config/fontconfig` |
| macOS 27 Golden Gate cursor | `home/.local/share/icons/macOS27-GoldenGate`, env in `home/.config/uwsm/env` |
| [kite](https://github.com/Trikooo/kite), [quran](https://github.com/Trikooo/quran) | installed from AUR, or built from GitHub |
| Omarchy shell layout, my plugins, foot, nvim, Arabic xkb layout, XCompose | `home/` |
| Extra packages | `packages.txt` |

Not included: `monitors.lua` (machine-specific), [kin](https://github.com/Trikooo/kin) (prototype).

> Apple Color Emoji and the cursor theme are Apple assets, published here for personal use.
