-- Personal look'n'feel overrides on top of Omarchy's defaults.
-- https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
  general = {
    -- No gaps, thin border.
    gaps_in = 0,
    gaps_out = 0,
    border_size = 1,
  },

  decoration = {
    -- Used only if dim_inactive is ever enabled.
    dim_strength = 0.15,
  },

  animations = {
    enabled = false,
  },

  misc = {
    -- If the screen locker ever crashes (hibernate resume is the stressful
    -- path), let a new one attach instead of being stuck on the solid-color
    -- fallback until a TTY rescue.
    allow_session_lock_restore = true,
  },
})

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.
