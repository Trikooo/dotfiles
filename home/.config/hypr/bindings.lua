-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })



hl.bind("XF86Tools", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), { submap_universal = true })

-- universal clipboard by keycode, so it works on non-Latin layouts
local function sk(mods, key)
  return function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

local function is_term()
  local w = hl.get_active_window()
  if not w then return false end
  for _, t in ipairs(w.tags or {}) do
    if t:gsub("%*$", "") == "terminal" then return true end
  end
  return false
end

local function uni(dm, dk, tm, tk)
  return function()
    if is_term() then sk(tm, tk)() else sk(dm, dk)() end
  end
end

-- Universal copy/paste/cut/select-all live on CTRL, which is the physical
-- Command key after the keyd Super/Control swap, so they work inside terminals
-- too. SUPER + C/V/X/A are deliberately left unbound: with the swap they are
-- the physical Control key, and foot maps them back to the terminal control
-- keys (SUPER + C = SIGINT, SUPER + V = quoted insert, etc.).
hl.unbind("SUPER + A")
hl.unbind("SUPER + C")
hl.unbind("SUPER + V")
hl.unbind("SUPER + X")
o.bind("CTRL + A", "Select all", sk("CTRL", "code:38"), { submap_universal = true })
o.bind("CTRL + C", "Universal copy", uni("CTRL", "code:54", "CTRL SHIFT", "code:54"), { submap_universal = true })
o.bind("CTRL + V", "Universal paste", uni("CTRL", "code:55", "CTRL SHIFT", "code:55"), { submap_universal = true })
o.bind("CTRL + X", "Universal cut", sk("CTRL", "code:53"), { submap_universal = true })

-- Mac-style delete to beginning of line (keyd maps Ctrl+Backspace -> F15).
-- Terminals receive Ctrl+U (code:30); GUI apps receive Shift+Home then BackSpace.
local function delete_to_line_start()
  if is_term() then
    sk("CTRL", "code:30")()
  else
    hl.dispatch(hl.dsp.send_key_state({ mods = "SHIFT", key = "code:110", state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = "SHIFT", key = "code:110", state = "up" }))
      hl.dispatch(hl.dsp.send_key_state({ mods = "", key = "code:22", state = "down" }))
      hl.timer(function()
        hl.dispatch(hl.dsp.send_key_state({ mods = "", key = "code:22", state = "up" }))
      end, { timeout = 30, type = "oneshot" })
    end, { timeout = 30, type = "oneshot" })
  end
end

o.bind("code:193", "Delete to beginning of line", delete_to_line_start, { submap_universal = true, ignore_mods = true })

-- Close windows with CTRL + Q only (the physical Command key); SUPER + Q and
-- SUPER + W are unbound.
hl.unbind("SUPER + Q")
hl.unbind("SUPER + W")
o.bind("CTRL + Q", "Close window", hl.dsp.window.close())

-- Dictation only on ALT + SPACE; Right Alt (Alt_R) no longer starts push-to-talk.
hl.unbind("ALT + Alt_R")

-- Tab switching: CTRL + D / CTRL + E send CTRL + TAB / CTRL + SHIFT + TAB to
-- the focused window (browser, terminal, editor, etc.). The physical Control
-- key (Command) stays held for the whole gesture, so the switcher stays open
-- until it is released; no synthetic Control key is needed.
-- Note: send_key_state takes XKB keycodes (evdev + 8): Tab = 23.
local function tab_switch(mods)
  return function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = "code:23", state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = "code:23", state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

o.bind("CTRL + D", "Next tab", tab_switch("CTRL"), { submap_universal = true })
o.bind("CTRL + E", "Previous tab", tab_switch("CTRL SHIFT"), { submap_universal = true })

-- Workspaces: unbind default SUPER + 1..0 and use ALT + key (switch) /
-- ALT + SHIFT + key (move window) for 1..9 and a..z except f, i, v, p.
for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9)
  hl.unbind("SUPER + " .. key)
  hl.unbind("SUPER + SHIFT + " .. key)
  hl.unbind("SUPER + SHIFT + ALT + " .. key)
end

for workspace = 1, 9 do
  local key = "code:" .. tostring(workspace + 9)
  o.bind("ALT + " .. key, "Switch to workspace " .. workspace, o.workspaces.focus(workspace), { submap_universal = true })
  o.rebind("ALT + SHIFT + " .. key, "Move window to workspace " .. workspace, o.workspaces.move_window(workspace), { submap_universal = true })
end

-- Hyprland resolves keysym binds against the first kb_layout ("us"), so
-- uppercase letter keysyms work on both US and Arabic layouts.
local letter_workspaces = {
  "a", "b", "c", "d", "e",
  "g", "h", "j", "k", "l",
  "m", "n", "o", "q", "r",
  "s", "t", "u", "w", "x",
  "y", "z",
}

for _, letter in ipairs(letter_workspaces) do
  local ws = "name:" .. letter
  local label = letter:upper()
  o.bind("ALT + " .. label, "Switch to workspace " .. label, hl.dsp.focus({ workspace = ws }), { submap_universal = true })
  o.rebind("ALT + SHIFT + " .. label, "Move window to workspace " .. label, hl.dsp.window.move({ workspace = ws, follow = true }), { submap_universal = true })
end

-- Terminal on Hyper (MOD3) + Enter instead of Super + Enter;
-- Browser on Ctrl + Hyper + Enter.
hl.unbind("SUPER + RETURN")
o.bind("MOD3 + RETURN", "Terminal", o.launch_terminal())
o.bind("CTRL + MOD3 + RETURN", "Browser", { omarchy = "browser" })

o.bind("SUPER + ALT + I", "Toggle rounded/squared icons", os.getenv("HOME") .. "/.local/bin/omarchy-icons-toggle")
