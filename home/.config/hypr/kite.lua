-- Kite launcher Hyprland integration.
-- Submap active while kite is open so Super+J/K and shortcuts reach kite cleanly.
hl.define_submap("kite", function()
  hl.bind("SUPER + F24", hl.dsp.no_op())
end)

-- Float and center the kite Settings window.
hl.window_rule({ match = { class = "^kite$", title = "^kite Settings$" }, float = true, center = true })

-- Load user-configured launcher hotkeys & blur rules (managed by kite Settings).
pcall(require, "hypr.kite-hotkeys")
