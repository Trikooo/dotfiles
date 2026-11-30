-- Managed automatically by kite Settings. Do not edit by hand.

o.rebind("CTRL + SPACE", "kite launcher", "kite toggle", { submap_universal = true })
o.rebind("ALT + V", "kite: Clipboard History", "kite clipboard", { submap_universal = true })
o.rebind("ALT + I", "kite: Search Emoji & Symbols", "kite emoji", { submap_universal = true })
o.rebind("ALT + F", "kite: Search Files", "kite files", { submap_universal = true })

hl.layer_rule({ match = { namespace = "^kite$" }, blur = true, ignore_alpha = 0.83, xray = false })
hl.config({ decoration = { blur = { enabled = true, size = 6, passes = 3 } } })

hl.on("hyprland.start", function()
  hl.exec_cmd("kite daemon --hidden")
end)
