-- Ten workspaces dealt across the connected screens, left to right, with the
-- remainder on the rightmost (3 / 3 / 4 on three screens, 5 / 5 on two), and
-- re-dealt whenever a monitor comes or goes. Workspace numbers are global:
-- Omarchy's default SUPER+n focuses workspace n wherever it lives, and each
-- screen's bar lists the numbers it owns (tang.workspaces). This is the Lua
-- port of the old adapt-workspaces.sh + watch-monitor-events.sh pair.
--
-- Named workspace_deal.lua on purpose: nwg-displays' "Workspaces" dialog
-- writes ~/.config/hypr/workspaces.lua and would clobber a file of that name.

local TOTAL = 10

local function connected_monitors()
  local list = {}
  for _, m in ipairs(hl.get_monitors()) do
    if not m.disabled then list[#list + 1] = m end
  end
  table.sort(list, function(a, b) return (a.x or 0) < (b.x or 0) end)
  return list
end

local function deal()
  local monitors = connected_monitors()
  if #monitors == 0 then return end

  local base = math.floor(TOTAL / #monitors)
  local remainder = TOTAL % #monitors
  local ws = 1

  for i, monitor in ipairs(monitors) do
    -- Rightmost monitors absorb the remainder.
    local count = base + ((i > #monitors - remainder) and 1 or 0)
    for j = 1, count do
      local name = tostring(ws)
      hl.workspace_rule({ workspace = name, monitor = monitor.name, persistent = true, default = (j == 1) })
      -- A workspace that already exists (with windows) follows the new deal.
      if hl.get_workspace(name) then
        hl.dispatch(hl.dsp.workspace.move({ workspace = name, monitor = monitor.name }))
      end
      ws = ws + 1
    end
  end
end

deal()

-- The deal above runs while the config is still loading, before new monitor
-- positions (monitors.lua rewritten by nwg-displays, a toggled screen) are
-- applied, so it can see the old order. Re-deal once things have settled:
-- after every config reload, at session start, and when a monitor comes or
-- goes. Guarded so reloads don't stack duplicate handlers.
local function redeal_soon(delay)
  hl.timer(deal, { timeout = delay, type = "oneshot" })
end

if not _G.tang_workspaces_hooked then
  _G.tang_workspaces_hooked = true
  hl.on("hyprland.start", function() redeal_soon(800) end)
  hl.on("config.reloaded", function() redeal_soon(600) end)
  hl.on("monitor.added", function() redeal_soon(800) end)
  hl.on("monitor.removed", function() redeal_soon(300) end)
end
