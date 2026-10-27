-- Per-monitor workspace numbering via split-monitor-workspaces (pure Lua).
-- Install: git clone https://github.com/zjeffer/split-monitor-workspaces ~/.config/hypr/plugins/split-monitor-workspaces
-- Each monitor gets its own 1..N range; SUPER+n means "workspace n on the
-- focused monitor". Replaces the old hyprpm plugin + adapt-workspaces.sh.

-- Hyprland's package.path searches "?/init.lua" relative to ~/.config/hypr,
-- so the module name is relative to that directory (per the plugin README).
local ok, smw = pcall(require, "plugins.split-monitor-workspaces")
if not ok then
  hl.exec_cmd(o.notify("split-monitor-workspaces plugin missing: see ~/.config/hypr/workspaces.lua"))
  return
end

smw.setup({
  workspace_count = 10,
  keep_focused = true,
  enable_notifications = false,
  enable_persistent_workspaces = true,
  restore_workspaces_on_monitor_reconnect = true,
  enable_wrapping = true,
  link_monitors = false,
})

-- Replace Omarchy's global workspace binds with the per-monitor ones.
for workspace = 1, smw.get_amount_of_workspaces() do
  local key = "code:" .. tostring(workspace + 9) -- 1..9,0 keys, layout independent
  local n = tostring(workspace)
  hl.unbind("SUPER + " .. key)
  hl.unbind("SUPER + SHIFT + " .. key)
  hl.unbind("SUPER + SHIFT + ALT + " .. key)
  o.bind("SUPER + " .. key, "Workspace " .. n .. " (this monitor)", smw.workspace(n))
  o.bind("SUPER + SHIFT + " .. key, "Move window silently to workspace " .. n, smw.move_to_workspace_silent(n))
  o.bind("SUPER + SHIFT + ALT + " .. key, "Move window to workspace " .. n, smw.move_to_workspace(n))
end

hl.unbind("SUPER + mouse_down")
hl.unbind("SUPER + mouse_up")
o.bind("SUPER + mouse_down", "Next workspace (this monitor)", smw.cycle_workspaces("next"))
o.bind("SUPER + mouse_up", "Previous workspace (this monitor)", smw.cycle_workspaces("prev"))
