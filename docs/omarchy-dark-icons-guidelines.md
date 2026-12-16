# Omarchy Dark Icons — In-Machine Agent Guidelines & Setup Context

Hand this document (along with the unzipped `omarchy-icons/` folder) to your in-machine agent (OpenCode, Pi, Antigravity, Claude Code, etc.) or save it into your dotfiles / `AGENTS.md`. It contains the **exact visual spec**, **how to install and match the 21 finished icons**, **how to contain any newly installed free-shape app icons**, and **how to set up instant Rounded ↔ Squared toggling on Omarchy**.

---

## 1. Visual Design System (Non-Negotiable Spec)

Every icon in this system MUST follow these exact rules on a `1024 × 1024` canvas:

- **Two Variants Always Kept in Lockstep**:
  - **`rounded/`**: Apple `60%` continuous corner-smoothing squircle (`R = 22.37%` of width = `229.07px` on `1024px`).
  - **`squared/`**: Sharp `0px` corners (`<rect x="0" y="0" width="1024" height="1024" />`).
- **Tile Background Gradient**: Pure 2-stop vertical gradient:
  - `0%` (top): `#232323`
  - `100%` (bottom): `#0E0E0E`
- **Tile Inner Shadows (2 layers)**:
  1. Top overhead light catch: `#FFFFFF`, opacity `0.25`, `dy = +4`, blur `8px` (`stdDeviation="4"`)
  2. Complementary bottom bevel: `#000000`, opacity `0.65`, `dy = -6`, blur `12px` (`stdDeviation="6"`)
- **Logo / Glyph Lighting**:
  - Top-lit vertical brand gradient (lighter top stop → core brand color → deeper bottom stop) so overhead light appears to hit the top edge of the mark.
  - Glyph inner shadow filter: `#FFFFFF` `0.35` (`dy = +3`, `stdDeviation="3"`) + `#000000` `0.30` (`dy = -3`, `stdDeviation="3"`).
  - Skip `glyph-inner-shadow` **only** when embedding already-shaded 3D raster artwork (like Superwhisper).
- **ZERO Outer Drop Shadows**: Never add drop shadows to tiles or glyphs.
- **Optical Sizing (Apple `1024 × 1024` Keylines)**:
  - Optically center the inner mark around `(512, 512)`.
  - Square / dense silhouettes: **~`540–580px`** (`53%–57%` of tile).
  - Circular / triangular / organic marks: **~`590–640px`** (`58%–62%` of tile).
  - Wide horizontal marks: **~`600–650px`** wide (`height` proportional).
  - Never let glyphs crowd the rounded corners (stay comfortably inside a `~190px` margin from tile edges).

---

## 2. Exact Canonical SVG Shell (Copy Verbatim)

### Rounded Variant (`rounded/<slug>.svg`)

```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024" fill="none">
  <title>APP_NAME (Omarchy Rounded)</title>
  <defs>
    <clipPath id="tile-clip">
      <path d="M 0.00 366.51 C 0.00 238.22 0.00 174.07 24.97 125.07 A 229.07 229.07 0 0 1 125.07 24.97 C 174.07 0.00 238.22 0.00 366.51 0.00 L 657.49 0.00 C 785.78 0.00 849.93 0.00 898.93 24.97 A 229.07 229.07 0 0 1 999.03 125.07 C 1024.00 174.07 1024.00 238.22 1024.00 366.51 L 1024.00 657.49 C 1024.00 785.78 1024.00 849.93 999.03 898.93 A 229.07 229.07 0 0 1 898.93 999.03 C 849.93 1024.00 785.78 1024.00 657.49 1024.00 L 366.51 1024.00 C 238.22 1024.00 174.07 1024.00 125.07 999.03 A 229.07 229.07 0 0 1 24.97 898.93 C 0.00 849.93 0.00 785.78 0.00 657.49 Z" />
    </clipPath>

    <linearGradient id="tile-bg" x1="512" y1="0" x2="512" y2="1024" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#232323" />
      <stop offset="100%" stop-color="#0E0E0E" />
    </linearGradient>

    <filter id="tile-inner-shadows" x="0" y="0" width="1024" height="1024" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
      <feOffset in="SourceAlpha" dx="0" dy="4" result="topOff" />
      <feGaussianBlur in="topOff" stdDeviation="4" result="topBlur" />
      <feComposite in="SourceAlpha" in2="topBlur" operator="out" result="topCut" />
      <feFlood flood-color="#FFFFFF" flood-opacity="0.25" result="topColor" />
      <feComposite in="topColor" in2="topCut" operator="in" result="innerLight" />

      <feOffset in="SourceAlpha" dx="0" dy="-6" result="botOff" />
      <feGaussianBlur in="botOff" stdDeviation="6" result="botBlur" />
      <feComposite in="SourceAlpha" in2="botBlur" operator="out" result="botCut" />
      <feFlood flood-color="#000000" flood-opacity="0.65" result="botColor" />
      <feComposite in="botColor" in2="botCut" operator="in" result="innerDark" />

      <feMerge>
        <feMergeNode in="SourceGraphic" />
        <feMergeNode in="innerDark" />
        <feMergeNode in="innerLight" />
      </feMerge>
    </filter>

    <filter id="glyph-inner-shadow" x="0" y="0" width="1024" height="1024" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
      <feOffset in="SourceAlpha" dx="0" dy="3" result="gTopOff" />
      <feGaussianBlur in="gTopOff" stdDeviation="3" result="gTopBlur" />
      <feComposite in="SourceAlpha" in2="gTopBlur" operator="out" result="gTopCut" />
      <feFlood flood-color="#FFFFFF" flood-opacity="0.35" result="gTopCol" />
      <feComposite in="gTopCol" in2="gTopCut" operator="in" result="gInnerTop" />

      <feOffset in="SourceAlpha" dx="0" dy="-3" result="gBotOff" />
      <feGaussianBlur in="gBotOff" stdDeviation="3" result="gBotBlur" />
      <feComposite in="SourceAlpha" in2="gBotBlur" operator="out" result="gBotCut" />
      <feFlood flood-color="#000000" flood-opacity="0.30" result="gBotCol" />
      <feComposite in="gBotCol" in2="gBotCut" operator="in" result="gInnerBot" />

      <feMerge>
        <feMergeNode in="SourceGraphic" />
        <feMergeNode in="gInnerBot" />
        <feMergeNode in="gInnerTop" />
      </feMerge>
    </filter>

    <!-- Optional brand gradient(s) go here -->
  </defs>

  <g clip-path="url(#tile-clip)">
    <path d="M 0.00 366.51 C 0.00 238.22 0.00 174.07 24.97 125.07 A 229.07 229.07 0 0 1 125.07 24.97 C 174.07 0.00 238.22 0.00 366.51 0.00 L 657.49 0.00 C 785.78 0.00 849.93 0.00 898.93 24.97 A 229.07 229.07 0 0 1 999.03 125.07 C 1024.00 174.07 1024.00 238.22 1024.00 366.51 L 1024.00 657.49 C 1024.00 785.78 1024.00 849.93 999.03 898.93 A 229.07 229.07 0 0 1 898.93 999.03 C 849.93 1024.00 785.78 1024.00 657.49 1024.00 L 366.51 1024.00 C 238.22 1024.00 174.07 1024.00 125.07 999.03 A 229.07 229.07 0 0 1 24.97 898.93 C 0.00 849.93 0.00 785.78 0.00 657.49 Z" fill="url(#tile-bg)" filter="url(#tile-inner-shadows)" />
    <g filter="url(#glyph-inner-shadow)">
      <!-- Place optically centered mark here (nested <svg>, <g transform=...>, or <image>) -->
    </g>
  </g>
</svg>
```

### Squared Variant (`squared/<slug>.svg`)

Identical to the rounded template, replacing ONLY the two `<path d="M 0.00 366.51 ...">` elements with:
- Inside `<clipPath id="tile-clip">`: `<rect x="0" y="0" width="1024" height="1024" />`
- Tile background element: `<rect x="0" y="0" width="1024" height="1024" fill="url(#tile-bg)" filter="url(#tile-inner-shadows)" />`

*(Reference implementation of the Apple 60% corner-smoothing math and all 21 icons is included in `generate_omarchy_icons.py` inside the zip.)*

---

## 3. Guidelines for Your In-Machine Agent: Containing Newly Installed Free-Shape Icons

Whenever a new app is installed (via `pacman`, AUR, Flatpak, AppImage, or Omarchy Web App) or when asked to "clean up my app drawer icons", follow this workflow:

### Step 1 — Discover Installed `.desktop` Entries & Icon Names
Inspect all active desktop entries visible to the Omarchy launcher:
- `/usr/share/applications/*.desktop`
- `~/.local/share/applications/*.desktop`
- `/var/lib/flatpak/exports/share/applications/*.desktop`
- `~/.local/share/flatpak/exports/share/applications/*.desktop`

Skip entries with `NoDisplay=true` or `Hidden=true`. For each visible app, record:
1. `Name=`
2. `Icon=` (either a Freedesktop icon name like `org.gnome.DiskUtility` / `spotify-client`, OR an absolute file path like `~/.local/share/applications/icons/App.png`)
3. Resolved source icon file from `/usr/share/icons/`, `/usr/share/pixmaps/`, `~/.local/share/icons/`, or the absolute path.

### Step 2 — Detect Free-Shape / Out-of-Shape Icons
Flag an app as needing containment if:
- It is not yet present in our dark icon store (`rounded/` + `squared/`), **OR**
- Its resolved icon has a free-form silhouette (transparent corners, non-square silhouette, bright white square box, or mismatched visual style compared to the `#232323 → #0E0E0E` dark tile).

### Step 3 — Prepare the Inner Artwork (Never Fake Brand Logos)
1. **Prefer the real official mark**:
   - First inspect the app's own installed `.svg` (usually in `/usr/share/icons/hicolor/scalable/apps/` or `/usr/share/pixmaps/`).
   - If the installed icon is low-res, ugly, or baked into a bright white box, fetch the official public SVG from Simple Icons, Wikimedia Commons, Dashboard Icons, or the project's official repo/site.
   - **Never hand-draw approximations of branded app logos.**
2. **If the source is an SVG**:
   - Strip `<?xml ...?>`, `<metadata>`, `<title>`, `<sodipodi:namedview>`, and foreign namespace attributes (`inkscape:*`, `sodipodi:*`, `sketch:*`). Convert `xlink:href=` → `href=`.
   - If the source SVG already has a full-bleed white/colored square or circle container behind the brand mark, remove that outer background container so only the clean inner mark sits on our dark `#232323 → #0E0E0E` tile.
   - Embed the cleaned SVG using a **nested `<svg x="..." y="..." width="..." height="..." viewBox="ORIG_VB" overflow="visible">`** so all internal gradients, masks, and coordinates stay intact.
   - If the mark is **solid black or very dark**, recolor it with a **top-lit brand gradient** (or silver/white `#F5F6F8 → #B8BFC8` for monochrome marks) so it has crisp contrast on `#232323 → #0E0E0E`.
   - If the mark is **multi-color**, keep its authentic brand colors (optionally brighten flat fills slightly at the top) and let `filter="url(#glyph-inner-shadow)"` give it the matching overhead rim highlight.
3. **If the source is a high-res raster PNG (e.g., 3D artwork)**:
   - Trim excess transparent margins and remove any solid light/square background cleanly with anti-aliased alpha (no white/gray edge halos).
   - Base64-embed it losslessly via `<image href="data:image/png;base64,..." x="..." y="..." width="..." height="..." preserveAspectRatio="xMidYMid meet" />`.
   - Skip `glyph-inner-shadow` if the raster art already has 3D lighting; keep it if the raster is flat.

### Step 4 — Generate Both Variants & Validate
- Write **both** `rounded/<icon-key>.svg` AND `squared/<icon-key>.svg` (never just one).
- Validate XML well-formedness on every generated SVG (e.g., `python3 -c "import xml.etree.ElementTree as ET; ET.parse(path)"`) — unbound namespaces or duplicate IDs will silently fail to render in GTK/Quickshell/librsvg!
- If the target launcher/dock prefers PNGs (or for Omarchy `preview.png`), rasterize `1024×1024` transparent PNGs using `rsvg-convert -w 1024 -h 1024`, `resvg`, or `inkscape` (never drop shadows).
- **Important**: If the user has an app whose `.desktop` file hardcodes an absolute `Icon=/path/to/foo.png` (common for Omarchy web apps and Electron/AppImage installs), do **not** edit `/usr/share/applications/` directly (pacman updates overwrite it). Instead, copy the `.desktop` file to `~/.local/share/applications/` and point `Icon=` either to the theme icon name OR to `~/.local/share/omarchy-dark-icons/active/<slug>.svg`.

---

## 4. How Omarchy Resolves Icons & How to Wire Up Easy Rounded ↔ Squared Toggling

Your in-machine agent should check which Omarchy icon pipeline your machine is currently running (`ls ~/.config/omarchy/icons /usr/share/omarchy/icons 2>/dev/null` and `omarchy --help` / `gsettings get org.gnome.desktop.interface icon-theme`) and wire up the matching path (or both):

### Single Source of Truth Folder
Store the unzipped pack at a stable location such as:
```text
~/.local/share/omarchy-dark-icons/
├── rounded/        # 1024x1024 SVGs (Apple 60% squircle)
├── squared/        # 1024x1024 SVGs (0px sharp corners)
├── png-rounded/    # 1024x1024 PNGs
├── png-squared/    # 1024x1024 PNGs
└── active -> rounded   # symlink flipped between rounded <-> squared
```

### Mode A — Omarchy 4 (Quattro) Native Icon Sets (`~/.config/omarchy/icons/`)
Per the Omarchy manual, Omarchy natively supports custom icon sets under `~/.config/omarchy/icons/<set-name>/`:
- Create **two** sets:
  - `~/.config/omarchy/icons/omarchy-dark-rounded/`
  - `~/.config/omarchy/icons/omarchy-dark-squared/`
- Inside each folder, symlink each icon SVG named after the exact `Icon=` value from each app's `.desktop` file (e.g., `discord.svg`, `chromium.svg`, `org.gnome.Nautilus.svg`, `org.gnome.DiskUtility.svg`, `org.gnome.Calculator.svg`, `org.gnome.Loupe.svg`, `nvim.svg`, `gvim.svg`, `foot.svg`, `obsidian.svg`, `zen-browser.svg`, `org.localsend.localsend_app.svg`, `system-config-printer.svg`, etc.).
- Add a `preview.png` (you can use the contact sheet or a 2×2 grid crop) to each folder so both sets show up visually in **Omarchy Menu → Appearance → Icons**!
- **Toggle**: Switch right from **Appearance → Icons** in the Omarchy menu, OR ask your agent to add a tiny shell function / Hyprland hotkey (`~/.config/hypr/bindings.conf` or `bindings.lua`) that toggles between `omarchy-dark-rounded` and `omarchy-dark-squared` and reloads the shell (`omarchy-restart-shell`).

### Mode B — Freedesktop / GTK / Walker (Omarchy 3 or Custom Launcher Fallback)
If your Omarchy setup uses Freedesktop/GTK icon themes (Walker / Elephant / Quickshell GTK lookup):
- Create **two** minimal Freedesktop icon themes:
  - `~/.local/share/icons/omarchy-dark-rounded/`
  - `~/.local/share/icons/omarchy-dark-squared/`
- Each needs:
  - `scalable/apps/<desktop-Icon-name>.svg` (symlinks pointing into `~/.local/share/omarchy-dark-icons/rounded/` or `squared/`)
  - `index.theme`:
    ```ini
    [Icon Theme]
    Name=Omarchy Dark Rounded
    Comment=Dark top-lit icons with Apple 60% corner smoothing
    Inherits=Yaru-dark,Papirus-Dark,Adwaita,hicolor
    Directories=scalable/apps

    [scalable/apps]
    Size=128
    MinSize=16
    MaxSize=1024
    Type=Scalable
    Context=Applications
    ```
    *(Replace `Inherits=` with your machine's current fallback icon theme so any uncontained system icons still resolve.)*
- **Toggle**: A tiny toggle script in `~/.local/bin/omarchy-icons-toggle` (optionally bound to a Hyprland shortcut like `Super + Ctrl + I`) simply:
  1. Checks current mode (`rounded` vs `squared`).
  2. Flips `~/.local/share/omarchy-dark-icons/active` symlink (`ln -sfn rounded active` or `squared`) — this immediately swaps any web apps / `.desktop` overrides pointing to `active/`.
  3. Switches the active theme (`gsettings set org.gnome.desktop.interface icon-theme ...`, updates `~/.config/gtk-3.0/settings.ini` & `~/.config/gtk-4.0/settings.ini`, or sets Omarchy's icon theme / `icons.theme` file).
  4. Runs `gtk-update-icon-cache` (if present) and refreshes the launcher (`omarchy-restart-walker` or `omarchy-restart-shell`) and sends a quick `notify-send` confirmation.

### Handling Absolute `Icon=` Paths (Web Apps & Custom `.desktop` Files)
- For any `.desktop` entry whose `Icon=` is a hardcoded file path (e.g., `Notion`, `Discord` web app, `Superwhisper`, `OpenCode`, `Pi`), pointing `Icon=/home/<user>/.local/share/omarchy-dark-icons/active/<slug>.svg` in `~/.local/share/applications/<app>.desktop` ensures it **automatically switches** between rounded and squared the moment `active` is flipped — zero `.desktop` edits needed during toggles!

---

## 5. Prompt You Can Paste Directly to Your In-Machine Agent

> "Unzip `omarchy-dark-icons.zip` into `~/.local/share/omarchy-dark-icons/`. Read `omarchy_agent_guidelines.md` carefully.
> 1. Inspect how my Omarchy install resolves app drawer icons (`~/.config/omarchy/icons`, GTK icon theme, Walker/Quickshell, and all `.desktop` files in `/usr/share/applications` + `~/.local/share/applications` + Flatpak).
> 2. Wire up all 21 icons from the zip to match the exact `Icon=` names on my machine (including any web apps or custom `.desktop` files, using `~/.local/share/applications/` overrides — never editing `/usr/share/applications/`).
> 3. Create a clean `omarchy-icons-toggle` command (and optional Hyprland hotkey) to instantly toggle between `rounded` (Apple 60% squircle) and `squared` (`0px` corners), refreshing the app drawer automatically.
> 4. Save these guidelines into my agent instructions so whenever I install a new app with a free-shape icon, you can wrap it into both `rounded/` and `squared/` following the exact `#232323 → #0E0E0E` spec."
