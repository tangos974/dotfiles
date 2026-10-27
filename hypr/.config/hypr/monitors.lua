-- Monitors. Keep ONLY monitor lines in this file: nwg-displays regenerates
-- it wholesale (Setup > Monitors / the bar's display widget). Env vars such
-- as GDK_SCALE live in envs.lua for that reason.
-- List outputs: hyprctl monitors all

-- Match by description so the config survives connector renames
-- (DP-2 became DP-4/DP-5 after a dock change).
hl.monitor({ output = "desc:BOE 0x091D", mode = "1920x1080@60", position = "auto", scale = 1 })
hl.monitor({ output = "desc:AOC 27G2G4 GYGM3HA347934", mode = "1920x1080@60", position = "auto", scale = 1 })
hl.monitor({ output = "desc:Samsung Electric Company SMB2430L H9XZ505232", mode = "1920x1080@60", position = "auto", scale = 1 })

-- Anything else that gets plugged in.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
