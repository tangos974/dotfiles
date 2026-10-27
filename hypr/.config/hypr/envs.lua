-- Personal environment for everything Hyprland launches (keybinds, autostart).

-- Keep GTK apps at scale 1 on this mixed-DPI multi-monitor setup.
hl.env("GDK_SCALE", "1")

-- Omarchy's envs.lua puts /usr/share/omarchy/bin first on PATH. Put the
-- thin override dir in front of it so overridden omarchy-* scripts win
-- (currently: omarchy-launch-webapp for the Mullvad "WebApps" profile).
local overrides = (os.getenv("HOME") or "") .. "/.local/share/omarchy-overrides/bin"
local kept = {}
for entry in (os.getenv("PATH") or "/usr/local/bin:/usr/bin"):gmatch("[^:]+") do
  if entry ~= overrides then table.insert(kept, entry) end
end
table.insert(kept, 1, overrides)
hl.env("PATH", table.concat(kept, ":"))
