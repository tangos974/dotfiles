-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Personal overrides, loaded after Omarchy's defaults so package updates can
-- improve the defaults without rewriting these files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Extra personal modules (not part of the Omarchy template).
require("hypr.envs")        -- GDK_SCALE and PATH order for overrides
require("hypr.windowrules") -- opacity/float overrides on top of default/hypr/apps
require("hypr.workspaces")  -- split-monitor-workspaces (per-monitor numbering)

-- Toggle config flags dynamically.
require("default.hypr.toggles")
