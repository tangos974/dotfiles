-- Personal input overrides. Anything set here replaces Omarchy's defaults.
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input

hl.config({
  input = {
    -- gb-intl first (dead keys for accents), then plain us and fr.
    -- Super + I cycles layouts/input methods in Omarchy 4 (via fcitx5).
    kb_layout = "gb,us,fr",
    kb_variant = "intl,,",
    kb_options = "compose:caps",

    repeat_rate = 40,
    repeat_delay = 600,

    numlock_by_default = true,

    touchpad = {
      scroll_factor = 0.4,
    },
  },
})

-- App-specific touchpad scroll speeds.
o.window("(Alacritty|kitty)", { scroll_touchpad = 1.5 })
o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.2 })
