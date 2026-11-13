-- Stand-in for Omarchy's default/hypr/monitor-workspaces.lua (see hyprland.lua,
-- which registers this file under that module name before the defaults load).
--
-- Since Omarchy 4.5 that module gives every monitor its own workspaces 1-10
-- (blocks 1-10, 11-20, 21-30) and renumbers any workspace it finds on the
-- "wrong" monitor at every start, reload and monitor change. This setup instead
-- keeps ten GLOBAL workspaces dealt across the screens (workspace_deal.lua), so
-- the two fight: keys send windows to 13 or 24, and dealt workspaces get
-- renumbered.
--
-- Replacing the module, rather than rebinding its keys afterwards, is what
-- survives updates: Omarchy's own bindings, whatever keys they move to, call
-- o.workspaces.focus / move_window / ... and land here.

local M = { slots = 10 }

-- Same bookkeeping as upstream: lets `hyprctl dispatch 'o.workspaces.focus(3)'`
-- and the keybindings menu replay a bind.
local function action(fn, expression)
  if o.bind_expressions then
    o.bind_expressions[fn] = expression
  end
  return fn
end

-- Slot n is workspace n, whichever monitor asks.
function M.workspace_id(_, slot)
  return slot
end

function M.focus(slot)
  return action(function()
    hl.dispatch(hl.dsp.focus({ workspace = tostring(slot) }))
  end, "o.workspaces.focus(" .. slot .. ")")
end

function M.move_window(slot, follow)
  return action(function()
    local window = hl.get_active_window()
    if window then
      hl.dispatch(hl.dsp.window.move({ workspace = tostring(slot), follow = follow ~= false, window = "address:" .. window.address }))
    end
  end, "o.workspaces.move_window(" .. slot .. (follow == false and ", false" or "") .. ")")
end

function M.move_to_monitor(direction)
  return action(function()
    -- Hyprland reports a move toward no monitor as an error on screen.
    local target = hl.get_monitor(direction)
    if target then
      hl.dispatch(hl.dsp.workspace.move({ monitor = target.name }))
    end
  end, string.format("o.workspaces.move_to_monitor(%q)", direction))
end

function M.move_window_to_monitor(direction)
  return action(function()
    local target = hl.get_monitor(direction)
    if target then
      hl.dispatch(hl.dsp.window.move({ monitor = target.name }))
    end
  end, string.format("o.workspaces.move_window_to_monitor(%q)", direction))
end

-- Nothing to put back: workspace_deal.lua owns which screen holds which number.
function M.reconcile() end

-- An Omarchy update may start calling something this file doesn't have. Rather
-- than break the whole config on a nil call, hand back a bind action that does
-- nothing and say so once, so the gap is visible and can be filled in here.
local warned = {}
setmetatable(M, {
  __index = function(_, name)
    return function()
      return function()
        if not warned[name] then
          warned[name] = true
          hl.exec_cmd("notify-send 'global_workspaces.lua' 'Omarchy now uses o.workspaces." .. tostring(name) .. ", which this override does not implement.'")
        end
      end
    end
  end,
})

o.workspaces = M

return M
