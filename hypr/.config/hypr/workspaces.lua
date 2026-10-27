-- Ten workspaces dealt across the connected screens, left to right, with the
-- remainder on the rightmost (3 / 3 / 4 on three screens, 5 / 5 on two), and
-- re-dealt whenever a monitor comes or goes. Workspace numbers are global:
-- Omarchy's default SUPER+n focuses workspace n wherever it lives, and each
-- screen's bar lists the numbers it owns (tang.workspaces). This is the Lua
-- port of the old adapt-workspaces.sh + watch-monitor-events.sh pair.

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

-- Hyprland reports a new output before its geometry settles; give it a beat.
hl.on("monitor.added", function()
  hl.timer(deal, { timeout = 500, type = "oneshot" })
end)
hl.on("monitor.removed", function()
  hl.timer(deal, { timeout = 200, type = "oneshot" })
end)
