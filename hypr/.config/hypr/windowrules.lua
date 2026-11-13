-- Personal window rules on top of Omarchy's default/hypr/apps/*.lua.
-- Loaded after them so these win. Opacity uses `override` to set absolute
-- values: Hyprland multiplies opacity rules by default.
-- https://wiki.hypr.land/Configuring/Basics/Window-Rules/

-- Mullvad webapp launcher (--class WebApp): treat as a foreground app even
-- when not focused: no dim, no blur, fully opaque.
o.window("WebApp", { tag = "-default-opacity" })
o.window("WebApp", { opacity = "1 1 override", no_dim = true, no_blur = true })

-- nwg-displays (screen arrangement GUI): float like a settings dialog.
o.window("nwg-displays", { float = true, size = "1100 720", center = true })

-- gnome-network-displays (Miracast "cast screen" picker): float like a dialog.
o.window("org.gnome.NetworkDisplays", { float = true, size = "700 500", center = true })

-- GNOME Calculator floats, like the Omacalc it replaces.
o.window("org.gnome.Calculator", { float = true })

-- Less aggressive transparency than Omarchy's defaults.
o.window({ tag = "default-opacity" }, { opacity = "1.0 0.97 override" })
o.window({ tag = "terminal" }, { opacity = "1.0 0.97 override" })
o.window({ tag = "chromium-based-browser" }, { opacity = "1.0 0.995 override" })
o.window({ tag = "firefox-based-browser" }, { opacity = "1.0 0.995 override" })
