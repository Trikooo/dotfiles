# dotfiles

Yacine's Omarchy setup. One line:

```sh
curl -fsSL https://raw.githubusercontent.com/Trikooo/dotfiles/master/install.sh | bash
```

Re-runnable; existing files are backed up as `*.bak.<timestamp>`. Skip parts with
`SKIP="packages debloat apps keyd emoji cursor icons plugins"`.

## Updating & Syncing

- **Update this machine from dotfiles:**
  ```sh
  ~/.local/share/trikoo-dotfiles/update.sh          # pull dotfiles + apply configs + update plugins
  ~/.local/share/trikoo-dotfiles/update.sh --dry-run
  ~/.local/share/trikoo-dotfiles/update.sh --packages
  ```
- **Sync live configs from this machine back into dotfiles:**
  ```sh
  ~/.local/share/trikoo-dotfiles/sync.sh            # collect live changes and show diff
  ~/.local/share/trikoo-dotfiles/sync.sh --push     # collect, commit, and push to GitHub
  ~/.local/share/trikoo-dotfiles/sync.sh --push -m "update shell layout"
  ```

| What | Where |
|---|---|
| keyd remap: unified `SUPER \| ALT \| CTRL \| SPACE \| CTRL \| ALT \| SUPER` (Apple + PC auto-detect), `ijkl` arrows, Mac text editing, Space = F13/F14 | `system/etc/keyd/` |
| Hyprland keybindings (universal copy/paste, ALT workspaces, kite) | `home/.config/hypr/` |
| Apple Color Emoji + fontconfig | font from the `assets` release, config in `home/.config/fontconfig` |
| macOS 27 Golden Gate cursor | `home/.local/share/icons/macOS27-GoldenGate`, env in `home/.config/uwsm/env` |
| Omarchy Dark Icons (rounded Apple 60% squircle ↔ squared `0px`, `omarchy-icons-toggle`, `Super+Alt+I`) | `home/.local/share/omarchy-dark-icons`, `setup-icons.sh`, `docs/omarchy-dark-icons-guidelines.md` |
| [kite](https://github.com/Trikooo/kite), [quran](https://github.com/Trikooo/quran) | installed from AUR, or built from GitHub |
| [omarchy-control-center](https://github.com/Trikooo/omarchy-control-center) | customizable Control Center plugin (`control-center.json`) + built-in LocalSend |
| [omarchy-lock-explorer](https://github.com/SirJul1337/omarchy-lock-explorer) | lock screen explorer plugin |
| Omarchy shell layout, my plugins, foot, nvim, Arabic xkb layout, XCompose | `home/` |
| Extra packages | `packages.txt` |
| Omarchy debloat (unwanted packages + web apps) | `debloat.sh`, `remove-packages.txt`, `remove-webapps.txt` |

Not included: `monitors.lua` (machine-specific), [kin](https://github.com/Trikooo/kin) (prototype).

> Apple Color Emoji and the cursor theme are Apple assets, published here for personal use.
