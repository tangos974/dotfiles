-- Personal keybindings and overrides of Omarchy's defaults.
-- See current bindings: omarchy menu keybindings --print
-- Check conflicts before adding: omarchy menu keybindings --print | grep "<combo>"

-- Replace defaults that point at apps I don't use.
local function rebind(keys, description, dispatcher, options)
  hl.unbind(keys)
  o.bind(keys, description, dispatcher, options)
end

rebind("SUPER + SHIFT + C", "Cursor", { launch = "cursor" })
rebind("SUPER + SHIFT + G", "GitHub", { webapp = "https://github.com/" })
rebind("SUPER + SHIFT + M", "Music", { webapp = "https://www.deezer.com/" })
rebind("SUPER + SHIFT + E", "Email", { webapp = "https://mail.yahoo.com/" })
rebind("SUPER + SHIFT + ALT + E", "New email", { webapp = "https://compose.mail.yahoo.com/" })
rebind("SUPER + SHIFT + O", "Obsidian", { launch = "obsidian -disable-gpu --enable-wayland-ime", focus = "^obsidian$" })
-- GNOME Calculator instead of Omacalc (bin/install-gnome-calculator.sh).
rebind("SUPER + SHIFT + Q", "Calculator", "gnome-calculator")
rebind("XF86Calculator", "Calculator", "gnome-calculator")

-- cliamp is uninstalled (bin/remove-chat-and-media-apps.sh); drop its dead key.
hl.unbind("SUPER + SHIFT + ALT + M")

-- Herdr is uninstalled too: drop its terminal and keybindings-help keys.
hl.unbind("SUPER + CTRL + RETURN")
hl.unbind("SUPER + CTRL + K")

-- Omawrite and Typora are both uninstalled: nothing left for this key.
hl.unbind("SUPER + SHIFT + W")

-- Extra application bindings.
o.bind("SUPER + ALT + A", "Claude", { webapp = "https://claude.ai/" })
o.bind("SUPER + SHIFT + Z", "Zoom (Brave)", os.getenv("HOME") .. "/.local/bin/zoom-webapp.sh")
o.bind("SUPER + SHIFT + ALT + C", "Cast screen (Miracast)", { launch = "gnome-network-displays" })

-- Read selected text aloud via speech-dispatcher -> FastKoko (homelab TTS).
o.bind("SUPER + ALT + R", "Read selection aloud", "speak-selection")
o.bind("SUPER + ALT + SHIFT + R", "Stop reading aloud", "speak-selection stop")

-- Cycle keyboard layout (gb-intl / us / fr). Omarchy 4.0.6 ships no layout
-- hotkey yet; this intercepts fcitx5's CTRL+SPACE so both stay in sync.
o.bind("CTRL + SPACE", "Cycle keyboard layout", "keyboard-layout-cycle.sh")

-- Dictation push-to-talk that copes with mics muted by default: F9 unmutes
-- (if needed) before recording and re-mutes on release; SUPER+CTRL+X toggles
-- the same way. Replaces Omarchy's voxtype binds, which assume a live mic.
if o.cmd_present("voxtype") then
  hl.unbind("F9")
  hl.unbind("SUPER + CTRL + X")
  o.bind("F9", "Start dictation (push-to-talk)", "dictate-ptt.sh start")
  o.bind("F9", "Stop dictation (push-to-talk)", "dictate-ptt.sh stop", { release = true })
  o.bind("SUPER + CTRL + X", "Toggle dictation", "dictate-ptt.sh toggle")
end

-- Mute ALL capture devices, not just the default source (Omarchy default).
hl.unbind("XF86AudioMicMute")
o.bind("XF86AudioMicMute", "Mute all microphones", "mic-all.py toggle --osd", { locked = true })
