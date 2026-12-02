-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Ten global workspaces instead of Omarchy's per-monitor ones: answer the
-- defaults' require of their workspace module with hypr/global_workspaces.lua.
package.preload["default.hypr.monitor-workspaces"] = function()
  return require("hypr.global_workspaces")
end

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Personal overrides, loaded after Omarchy's defaults so package updates can
-- improve the defaults without rewriting these files.
-- monitors.lua is written by nwg-displays and kept out of git; without it
-- (fresh machine) Hyprland places the screens on its own.
pcall(require, "hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Extra personal modules (not part of the Omarchy template).
require("hypr.envs")        -- GDK_SCALE and PATH order for overrides
require("hypr.windowrules") -- opacity/float overrides on top of default/hypr/apps
require("hypr.workspace_deal") -- 10 global workspaces dealt across screens

-- Toggle config flags dynamically.
require("default.hypr.toggles")
