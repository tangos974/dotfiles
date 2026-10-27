-- Extra autostart processes.

-- The Omarchy shell owns screensaver + lock timings (shell.json "idle").
-- hypridle only adds the deep-idle step: suspend-then-hibernate.
-- See hypridle.conf next to this file. Install with: sudo pacman -S hypridle
if o.cmd_present("hypridle") then
  o.launch_on_start("hypridle")
end
