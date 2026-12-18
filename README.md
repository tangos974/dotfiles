# dotfiles

Personal dotfiles for Omarchy (Arch + Hyprland). Managed with [GNU Stow](https://www.gnu.org/software/stow/): each top-level directory is a stow package whose contents mirror their target paths.

## Bootstrap

On a fresh Omarchy install:

```sh
git clone <this repo> ~/dotfiles
cd ~/dotfiles
./bin/master-installation.sh
```

The master script is idempotent — re-run it after pulling upstream and every step short-circuits if its work is already done.

## Layout

| Directory          | Stow target                          | What it provides                                                            |
|--------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `bash/`            | `~/.bashrc`                          | Omarchy-aware bash rc                                                       |
| `ghostty/`         | `~/.config/ghostty/`                 | Ghostty terminal config                                                     |
| `hypr/`            | `~/.config/hypr/`, `~/.local/bin/`   | Hyprland Lua config (see [Hyprland](#hyprland)) plus the small scripts its keybinds call |
| `mullvad-default/` | (linked manually into Mullvad profiles) | `user.js` + `userChrome.css` for non-WebApps profiles                    |
| `mullvad-webapp/`  | (linked manually into Mullvad WebApps profile) | `user.js` + `userChrome.css` for the dedicated WebApps profile     |
| `fastfetch/`       | `~/.config/fastfetch/`               | Omarchy's fastfetch config with the logo printed raw (colour art)           |
| `omarchy/`         | `~/.config/omarchy/`, `~/.local/share/icons/` | Great Wave branding (see [Branding](#branding)), the update hook that keeps it, and the shell plugins |
| `omarchy-bin/`     | `~/.local/share/omarchy-overrides/bin/` | Thin overrides that shadow upstream commands: `omarchy-launch-webapp` (web apps in the Mullvad WebApps profile), `omarchy-dns` (adds the DigiGes provider — Digitale Gesellschaft + FDN, encrypted; root half from `setup-dns-providers.sh`), `omarchy-capture-screenshot` (the old slurp + grim + Satty flow instead of Omasnap; packages from `install-satty.sh`) `nwg-displays` (see [Hyprland](#hyprland)) `omarchy-launch-shell` (Great Wave on the startup cover, see [Branding](#branding)) and `omarchy-launch-files{,-cwd}` (Super+Shift+F opens Nautilus, which `install-nautilus.sh` puts back in place of Omarchy 4.6's Folio, along with the folder default and the GTK Open/Save dialogs). Put ahead of `/usr/share/omarchy/bin` on `$PATH` by `bash/.bashrc`, `uwsm/default` and `hypr/envs.lua`. |
| `login-splash/`    | (installed, not stowed — `bin/setup-great-wave-login.sh`) | Great Wave on the login screen and the boot splash / disk unlock prompt (see [Branding](#branding)) |
| `ssh/`             | `~/.ssh/config.d/`                   | `terminal.conf`: every SSH session reports `TERM=xterm-256color` (Ghostty's `xterm-ghostty` is unknown to most servers; covers `gcloud compute ssh` and other tools that bypass Ghostty's `ssh` wrapper). `~/.ssh/config` stays untracked; `setup-ssh-term.sh` appends one `Include` to it. |
| `systemd-user/`    | `~/.config/systemd/user/`            | Slice drop-ins for UI CPU priority                                          |
| `uwsm/`            | `~/.config/uwsm/`                    | uwsm session env (default browser, editor, terminal)                        |
| `omarchy-plugins/` | (copied, not stowed — see [Shell plugins](#shell-plugins)) | Omarchy shell (Quickshell) plugins: a keyboard-layout bar widget that shows GB / US / FR |
| `bin/`             | (not stowed — invoked directly)      | All the install / setup / runtime scripts                                   |
| `opencode/`        | `~/.config/opencode/`                | OpenCode agent config (see [OpenCode](#opencode)): default model + homelab llama-swap provider, custom agents, SearXNG MCP server, and agent prompts. Runtime state (`opencode.db`, `node_modules/`, …) is gitignored. |
| `claude/`          | `~/.claude/CLAUDE.md`                | Claude Code user-level instructions for the homelab web tools (see [Claude Code](#claude-code)) |
| `mise/`            | `~/.config/mise/`                    | [mise](https://mise.jdx.dev) tool pins: `node` on the LTS line; `go`/`python`/`uv`/`terraform`/`ansible-core` tracking `latest`. Shell activation lives in `bash/.bashrc`; `install-mise.sh` installs mise + the tools. |

## `bin/` script naming

| Prefix    | What it does                                                                |
|-----------|-----------------------------------------------------------------------------|
| `install-`| Installs a package (yay/pacman/AUR). Short-circuits if already installed.   |
| `stow-`   | Stows a dotfiles package (no package install).                              |
| `setup-`  | Configures something already installed: writes drop-ins, links profiles, mutates live state. |

The master script invokes them in four phases (see `bin/master-installation.sh`):

1. **Prerequisites** — install GNU Stow.
2. **Packages and base config stows** — install tools (Mullvad, terminals, CLI tools) and stow their configs.
3. **Per-feature setup** — keyboard layouts, shell plugins, lid/sleep drop-ins, preload daemon, CPU priority.
4. **Webapps + Mullvad profile chrome**, then **optional cleanup**: `remove-chat-and-media-apps.sh` (packages) and `remove-undesired-webapps.sh` (bundled web app launchers). Omarchy updates can bring these back, so the `remove-undesired-apps` post-update hook reruns both at the end of every `omarchy update`.

## Common per-feature scripts

- `setup-keyboard-layouts.sh` — stows the fcitx5 profile (UK-intl / US / FR) and restarts fcitx5; CTRL+SPACE cycles layouts.
- `install-hypr-extras.sh` — installs hypridle (see [Hyprland](#hyprland)).
- `install-ghostty.sh` — Ghostty as the xdg default terminal; removes the 3.x local desktop entry whose `+new-window` broke every app-id launch (TUIs, floating terminals) on Omarchy 4, which ships its own preload service.
- `setup-systemd-lid-sleep.sh` — installs `/etc/systemd/{logind,sleep}.conf.d/` drop-ins for suspend-then-hibernate.
- `setup-battery-charge-limit.sh` — keeps the battery between 50 and 90% on AC through the kernel's Dell charge control (`charge_type=Custom` plus the start/end thresholds, persisted by a udev rule). Omarchy shows the thresholds even when the mode is still Fast, which is why the bar can say 50–90% while the cell sits at 100%.
- `setup-homelab-nas.sh` — on-demand CIFS mount of the homelab NAS at `/mnt/raspberrypi-shared` (by IP, not bound to the WireGuard interface, so it works over home WiFi directly and through the tunnel when away) plus a systemd-resolved delegate sending `*.home` lookups to the router. `~/.smbcredentials` is created by hand and stays out of git.
- `setup-limine-quiet-boot.sh` — optional: edits `/boot/limine.conf` for a quieter boot screen (run manually).
- `setup-mullvad-profiles.sh` / `setup-mullvad-policies.sh` — install Mullvad Browser configuration (see [Mullvad Browser profiles](#mullvad-browser-profiles)).
- `install-speech-dispatcher.sh` — installs speech-dispatcher wired to homelab TTS (see [Text-to-speech (FastKoko)](#text-to-speech-fastkoko)).

## Hyprland

Omarchy 4 ("Quattro") configures Hyprland in Lua and ships its own shell (bar, launcher, clipboard, notifications, lock screen, idle timers). The `hypr/` package keeps to the upstream override model: `hyprland.lua` loads Omarchy's defaults, then one small file per concern, each only stating deltas, so package updates keep flowing through:

- `input.lua` — gb-intl / us / fr layouts, repeat rate, touchpad speed.
- `looknfeel.lua` — no gaps, 1 px border, animations off, `allow_session_lock_restore`.
- `bindings.lua` — rebinds a handful of upstream app keys (Cursor, GitHub, Deezer, Yahoo mail, GNOME Calculator), unbinds the keys of removed apps and adds the webapp, cast, read-aloud, mute-all-mics and CTRL+SPACE layout-cycle keys. Check `omarchy menu keybindings --print` before adding one.
- `monitors.lua` — written by nwg-displays (Arrange displays in the display panel), so only monitor lines belong here. The `nwg-displays` override in `omarchy-bin/` fixes an upstream bug: nwg-displays pairs its boxes with physical screens by list position, but it lists a disabled laptop screen first while GTK only knows enabled outputs, so the on-screen indicator lit the wrong monitor and the last screen got none; the override pairs by monitor model instead. After Apply, click **Keep** within the 10-second countdown or it reverts.
- `envs.lua` — `GDK_SCALE=1` and the override dir ahead of `/usr/share/omarchy/bin` on the PATH Hyprland hands to everything it launches.
- `windowrules.lua` — opacity overrides (absolute, via `override`, since Hyprland multiplies opacity rules) and floating rules for the display and cast dialogs.
- `workspace_deal.lua` — the ten workspaces are dealt across the connected screens left to right (3 / 3 / 4 on three screens, 5 / 5 on two, remainder to the rightmost) and re-dealt when a monitor comes or goes, with existing workspaces following the new deal. Numbers stay global, so Omarchy's SUPER+n lands on workspace n wherever it lives. Lua port of the old adapt-workspaces + watch-monitor-events scripts. (Not named `workspaces.lua`: nwg-displays' Workspaces dialog writes that file.)
- `global_workspaces.lua` — since Omarchy 4.5 the defaults give every monitor its own workspaces 1–10 (blocks 1–10, 11–20, 21–30) and renumber anything they find on the "wrong" screen, which fights the deal above. `hyprland.lua` registers this file in place of Omarchy's `default/hypr/monitor-workspaces.lua` (via `package.preload`, before the defaults load), so Omarchy's own workspace bindings, on whatever keys, act on the ten global workspaces and nothing is renumbered. If an update starts calling an `o.workspaces` function this file lacks, the key does nothing and a notification names it.
- `hypridle.conf` + `autostart.lua` — the shell owns the screensaver (5 min) and lock (10 min) timings in `~/.config/omarchy/shell.json`; hypridle only adds suspend-then-hibernate at 10 min, and skips it while Omarchy's built-in *Stay awake* toggle (`SUPER+CTRL+I`) is on.

Scripts the keybinds call live in `hypr/.local/bin/`: `mic-all.py` mutes every PipeWire capture source (upstream only mutes the default one), `keyboard-layout-cycle.sh` steps the xkb layout and mirrors it into fcitx5, `share-picker-cached` is the screen-share picker from `xdph.conf`.

## Branding

Every Omarchy logo and icon is replaced by Hokusai's Great Wave, without editing anything under `/usr/share/omarchy` so that updates keep flowing through. `bin/setup-great-wave-branding.sh` applies all of it; the art lives in `omarchy/.config/omarchy/branding/` (stowed).

The wave comes in two renderings of the public-domain print (1280-wide Wikimedia scan). `bin/render-ascii-art.py` draws it as coloured ASCII, one glyph per cell picked by brightness, and writes either ANSI text or the same grid typeset into a transparent PNG. `bin/render-halfblock-art.py` draws 24-bit half-block art, which is denser but only works in a terminal.

- **Login screen and boot splash / disk unlock prompt** — since Omarchy 4.6 both are Quickshell (greetd's greeter, and `omarchy-splash` inside the initramfs) drawing the wordmark from a package-owned `Logo.qml`, so there is no image to publish over any more. `login-splash/Logo.qml` draws `unlock.png` instead, at its full 1280×864 when the screen has room, and pushes itself down so the picture, the password field and the message under it sit centred together. `bin/setup-great-wave-login.sh` installs it with the art in `/usr/local/share/great-wave-splash/`, a `great-wave-splash` mkinitcpio hook that overwrites `Logo.qml` in the image right after `omarchy-splash` adds it (ordered by `/etc/mkinitcpio.conf.d/zz-great-wave-splash.conf`), and `/usr/local/bin/great-wave-greeter`, which `/etc/greetd/config.toml` runs in place of Omarchy's greeter: at each start it copies Omarchy's greeter files into the runtime dir with our `Logo.qml` swapped in, and falls back to the stock greeter if anything no longer matches. The desktop's startup cover (the splash look held from Hyprland's first frame until the shell is ready) loads the same `Logo.qml` from `$OMARCHY_PATH`, so an `omarchy-bin/` shadow of `omarchy-launch-shell` starts it with an `OMARCHY_PATH` that mirrors the real one in symlinks, except `Logo.qml`. The `post-update.d/great-wave-unlock` hook re-runs the script after every update; it asks for sudo only when something was replaced (`omarchy system login` rewrites the greetd config, for example). The shutdown screen (Plymouth, and the shell's fade-out before it) draws `/var/lib/omarchy/login/shutdown.png` at native size, an Omarchy icon that `omarchy-theme-set-splash-colors` redraws as root on every theme change; the `great-wave-shutdown.path` unit puts `unlock.png` back over it whenever it changes.
- **Terminal banner** — `omarchy-show-logo`, printed above every update / install terminal, is shadowed in `omarchy-bin/` and prints `logo.txt` (80×18 crop of the crest and Fuji).
- **Bar and menu** — the bar's menu button is the `tang.menu-button` plugin (a wave glyph that opens the packaged `omarchy.menu`), and `extensions/omarchy-menu.jsonc` re-icons the two menu rows that used the logo glyph.
- **App icon** — `~/.local/share/icons/hicolor/256x256/apps/omarchy.png` shadows the packaged `omarchy` icon.
- **About and fastfetch** — `about.txt` is the half-block wave from a square crop (left 870×870 px, so 54 columns give 27 rows, the height of the info block). Because the art is ANSI, the `fastfetch/` package overrides Omarchy's system fastfetch config with one change: the logo is printed raw (`file-raw`).
- **Screensaver** — `screensaver.txt` is a pixel wave the screensaver animates with tte effects in a fullscreen terminal per monitor.

`omarchy branding about reset` / `screensaver reset` would overwrite those two files with the stock art; `git checkout` them to get the wave back. Not covered: the first-boot account wizard (`omarchy-provision-owner`, which never runs again on an installed machine) and the text "Omarchy Bootloader" in Limine.

## Shell plugins

Everything on the Omarchy 4 bar is a Quickshell plugin, and built-ins can be cloned and edited (`omarchy plugin clone <id>`). The plugins live in `omarchy/.config/omarchy/plugins/` and are stowed like everything else: the shell forbids symlinks *inside* a plugin folder, but stow folds the whole `plugins/` directory into a single symlink, so each plugin folder stays a real directory. `setup-omarchy-plugins.sh` validates them, swaps each cloned built-in for its clone, seeds the bar entries from `bin/omarchy-bar-entries.json`, turns off the app dock (which Omarchy 4.6 pops up at the screen edge on every workspace) and restarts the shell; re-run it after adding a plugin or an entry.

- `tang.keyboard-layout` — clone of the keyboard-layout widget. Upstream labels the layout by xkb language brief, which reads **EN** for both `gb` (UK-intl) and `us`; the clone labels by the layout code from `kb_layout` instead (**GB / US / FR**).
- `tang.workspaces` — clone of the workspaces widget made monitor-aware: each screen's bar lists only the workspaces dealt to that monitor (1–3, 4–6, 7–10), so the numbers on a bar are the ones that screen owns.
- `tang.monitor` — clone of the display panel with two extra rows: **Arrange displays** (nwg-displays, also on right-click of the icon; the built-in panel covers brightness, scale and the laptop display but not positions) and **Cast screen** (Miracast via gnome-network-displays).
- `tang.indicators` — clone of the indicators cluster with two extra indicators, mic mute (lit while muted; click mutes every capture source via `mic-all.py`) and read-aloud (lit while on; left toggles, middle forces the voice, right picks one; re-read right after each click), and dictation on the mic-with-bubble glyph (󰍮) so the three voice items stay apart: plain mic (󰍬/󰍭) is mute, mic-with-bubble is dictation, speech-bubble-with-waves (󰔊/󰔋) is read-aloud.
- `tang.network` — clone of the network panel with VPN folded in: the icon (Wi-Fi bars, a wired plug on Ethernet, crossed-out when offline) turns accent-coloured while a WireGuard or vortix OpenVPN tunnel is up (`vortix-status.py`), and a VPN row in the panel opens vortix. Below it, a printer row shows the default CUPS printer, its state and queued jobs (read when the panel opens), and opens the printer settings; a Scan button beside it opens Document Scanner and is greyed out while the printer is offline.
- `tang.power` — clone of the battery widget with a hover tooltip (charge, state, time left or to full, active power profile), middle-click cycling performance → balanced → power-saver for the current source, and right-click opening jolt, the same three things the old Waybar battery module did.
- `tang.bluetooth` — clone of the bluetooth widget that stays on the bar while Bluetooth is off. Omarchy's "off" is an rfkill soft block, and on this laptop BlueZ then drops the adapter, which made the upstream widget disappear; the clone shows the off glyph and a click runs `omarchy-bluetooth-power on`. It also audits the real power state (`omarchy-bluetooth-power is-on`) a few seconds after the adapter (re)appears and at every open, and writes it back into quickshell's adapter when they disagree: quickshell reads a new adapter's properties before subscribing to their changes, and after a resume from hibernate the shell is busy enough to miss BlueZ powering the adapter up, which left the switch stuck on "off".
The old Waybar custom modules come back as Omarchy's built-in **command modules**: a `shell.json` layout entry with `type: command` runs `exec` every `interval` seconds and shows the output (plain text or Waybar-style JSON `{text, tooltip, class}`, where `class: active` lights the accent colour), with `onClick` / `onMiddleClick` / `onRightClick` commands; `text` alone makes a static launcher button. `bin/omarchy-bar-entries.json` holds ours: swap gauge (`memory-swap-icon.py`), CPU with total and per-core usage in the tooltip (`cpu-usage.py`, btop on click) and disk gauge (`disk-usage-icon.py`). The gauge scripts pick their own tier glyph; they live in `hypr/.local/bin/`.

Built-ins that replaced old Waybar modules outright: menu, clock, update, tray drawer, network, audio, power (battery + profiles), microphone, active window, and the indicators cluster (stay awake, screen recording, do-not-disturb, dictation).

### Bar lock

Since Omarchy 4.5 any bar widget can be dragged, and one let go below the bar is deleted from `shell.json`; a click on a workspace number that slips is enough, and there is no setting to turn it off. `setup-omarchy-bar-lock.sh` disables widget dragging by changing one line of the packaged `Bar.qml` (`bin/omarchy-bar-lock`, installed to `/usr/local/bin`), and a pacman hook re-applies it after every `omarchy` upgrade. Rearrange with `omarchy bar move <id>` instead; `setup-omarchy-bar-lock.sh --uninstall` undoes it. Drop it once upstream ships its own lock.

## UI CPU priority

Under CPU load (builds, browser tabs, video encode) the default scheduler treats Hyprland like any other process, so the compositor misses frame deadlines and every monitor stutters — which wrecks video calls. uwsm already puts the compositor (plus pipewire/wireplumber) in `session.slice` and regular apps in `app.slice/app-graphical.slice`; the `systemd-user` package adds slice drop-ins that turn that placement into actual priority:

- `session.slice.d/50-cpuweight.conf` — `CPUWeight=500` (5x the default 100 of `app.slice`)
- `background.slice.d/50-cpuweight.conf` — `CPUWeight=25` (use `uwsm app -s b -- <cmd>` to launch something deprioritized)

Weights are relative between sibling slices and only bite under contention; an idle machine behaves identically. Applied via the normal `stow_pkg systemd-user` + `systemctl --user daemon-reload` in the master script.

Slice weights only protect the compositor from *sibling user slices*: they do nothing against `system.slice` load (docker containers), and a starved app still freezes its own window even when Hyprland composites smoothly. The second layer is `install-scx-scheduler.sh`, which enables `scx_bpfland` (sched_ext pluggable scheduler, `scx.service`): it detects interactive tasks by wakeup pattern — compositor, input handlers, app UI threads alike — and fast-paths them under load. While scx is active the cgroup weights above are not enforced (bpfland uses its own heuristics); they take over again on `sudo systemctl disable --now scx.service`, which is also the instant rollback.

Weights and scx both *proportion* CPU — neither *reserves* it, so neither is an absolute guarantee. The third layer, `setup-cpu-reservation.sh`, gives one. It uses the `cpuset` controller to fence every general workload off **CPU 7** (`AllowedCPUs=0-6` on `system.slice`, `init.scope`, and — in the user manager — `app.slice`/`background.slice`) while leaving `session.slice` on the full `0-7`. The compositor therefore always has CPU 7 available with nothing else queued on it, a hard floor that holds even under scx (sched_ext honours CPU affinity). Because the compositor and the browsers are siblings inside `user@1000.service`, splitting them requires the `cpuset` controller to be delegated to the user manager (it isn't by default — only `cpu memory pids`); the script adds that delegation system-side. A fresh login picks it up automatically; mid-install the script re-execs the user manager (`systemctl --user daemon-reexec`) so the `app.slice`/`background.slice` fences bind live without a logout. CPU 7 is the HT sibling of CPU 3, so this guarantees a runqueue slot rather than a fully isolated core — enough to kill frame-stutter; reserve `3,7` as a pair if one thread proves tight. Rollback: remove the `50-cpuset*.conf` drop-ins under `/etc/systemd/system/{system.slice.d,init.scope.d,user@.service.d}/`, `daemon-reload`, and relogin.

## Mullvad Browser profiles

Three profiles are defined by the dotfiles: **Perso** (default), **Easier**, **WebApps**. The full setup lives across five packages:

- `mullvad-profiles/profiles.ini` — names, fixed relative `Path=Perso|Easier|WebApps`, and `Default=1` on Perso. Installed as a **copy** (not stowed): the browser rewrites `profiles.ini` on first launch to add a machine-specific `[InstallXXXX]` hash, which would churn a stow symlink.
- `mullvad-perso/` / `mullvad-easier/` / `mullvad-webapp/` — each holds the profile's `user.js` and `userChrome.css`. `setup-mullvad-profiles.sh` symlinks them into the matching profile dir under `~/.mullvad/mullvadbrowser/`.
- `mullvad-policies/policies.json` — extension/policy settings shared by all profiles, copied (sudo) into `/opt/mullvad-browser/distribution/` by `setup-mullvad-policies.sh`.
- `mullvad-policies/foxyproxy-homelab.json` — FoxyProxy settings to **import by hand**: one SOCKS5 proxy, "Homelab" (`192.168.20.34:1080`, no auth, DNS through the proxy), no patterns, mode left on *Disable* so importing never turns it on. It is the homelab's `socks_proxy` role seen from the browser: one profile leaves through the home WAN IP while the rest of the laptop keeps its own egress, and it only answers WireGuard clients, so the tunnel must be up. `policies.json` force-installs the extension in every profile but leaves it unconfigured; in the profile that should use the proxy (Perso), open FoxyProxy → Options, press the **Import** button on the Options tab (next to Export), pick this file, then Save. The settings are not pushed through the policy file on purpose: FoxyProxy does read managed storage (`3rdparty.Extensions`), but that applies to all three profiles at once and locks its options page.

`setup-mullvad-profiles.sh` aborts if the browser is running, then renames any pre-existing random-prefix profile dirs (`xxxxxxxx.Easier`, `*.default-release`, …) to the deterministic names — preserving browsing data — before linking the templates.

## Video calls in Brave

Mullvad Browser is the default browser but breaks Google Meet and Zoom's web client, so Brave is installed only for those. Two paths lead there:

- **Links** — `bin/web-browser-router.sh` is the default browser (`mullvad-browser-webrouter.desktop`, named so Omarchy still sees a Mullvad default). It sends Meet, Zoom, Teams, Webex, Jitsi and Whereby hosts to Brave and everything else to Mullvad.
- **Launchers** — `bin/zoom-webapp.sh` (Super+Shift+Z, its own Brave profile in `~/.config/brave-webapps/zoom`, also the `zoommtg://` / `zoomus://` handler, rewritten to the `app.zoom.us/wc/<id>/join` form) and `bin/meet-webapp.sh` (Brave's default profile, the one Meet links already open in, so the Google sign-in is shared). `setup-conferencing-webapps.sh` installs their `Zoom` and `Google Meet` entries from `webapps/` (with the Meet icon); Omarchy migrations rewrite `Zoom.desktop` to open Mullvad, so the `post-update.d/conferencing-webapps` hook re-runs it after every update.
- **No reopened tabs** — `brave-policies/policies.json` (`RestoreOnStartup: 5`) is installed by `setup-brave-policies.sh` as a root-owned copy, `/etc/brave/policies/managed/dotfiles.json`: Omarchy keeps that dir root-only and deletes anything else in it. The same hook re-checks it (sudo only if missing).

## Runtimes (mise)

Language runtimes and CLI tools are pinned with [mise](https://mise.jdx.dev). The pins live in the `mise/` package (`~/.config/mise/config.toml`): `node` tracks the LTS line, while `go`, `python`, `uv`, `terraform`, and `ansible-core` (pipx backend) track `latest`. `latest` trades exact reproducibility for freshness — a fresh clone installs whatever is newest then, and `mise upgrade` bumps in place. `lts` is a node-only keyword; the others have no LTS line, so `latest` (or a fixed version) is the equivalent. Shell activation is already wired in `bash/.bashrc`. `install-mise.sh` installs mise (pacman, else yay, else `mise.run`), stows the pins, and runs `mise install`; it is a phase-0 prerequisite because later steps depend on it. `kubectl`/`kubectx`/`k9s` are installed separately via `install-kubernetes-tools.sh` (pacman), not mise.

## OpenCode

[OpenCode](https://opencode.ai) is the terminal AI agent configured for the homelab; the `opencode/` package stows into `~/.config/opencode/`. Only hand-authored config is tracked — the 1 GB+ `opencode.db`, `node_modules/`, logs and snapshots live under `~/.local/share/opencode/` and stay machine-local. `setup-opencode.sh` stows the package and wires the skill link; the `opencode` binary itself is installed separately.

- **Provider + model** — a `homelab` provider in `opencode.json` points at the llama-swap endpoint on the LAN and defaults to a local Qwen3 model, so no cloud key is needed (the `apiKey` there is a local llama-swap placeholder, not a secret).
- **Agents** — three custom agents (`explore`, `browser`, `research`), each with a system prompt under `prompts/` and scoped tool permissions.
- **Web search** — `mcp/searxng_mcp.py` is a zero-dependency MCP stdio server fronting the homelab SearXNG; it backs the `websearch` tool the agents use instead of guessing URLs.
- **Browser (stealth)** — the `browser` agent's only browser is the `stealth` MCP, a **remote server on the homelab** (headful Camoufox in a container, Ansible-managed there): real-browser fingerprint, humanized cursor/scroll, its own egress IP, so it gets through walls that block datacenter or headless browsers (Reddit / Cloudflare). Nothing runs on this desktop — `opencode.json` just registers the `type: remote` URL. When a page needs more than the agent's click/scroll toolset (image-grid captcha, login, any typed input), the agent calls `request_control`: the live browser is handed to the human over VNC on the same tab/cookies/fingerprint, they solve or type, and `release_control` resumes the agent on whatever page they left open. The takeover convention lives in `prompts/browser.txt`; the VNC/Xvfb plumbing is server-side in the homelab repo.

## Claude Code

[Claude Code](https://claude.com/claude-code) reaches the homelab through the same two servers as OpenCode. `setup-claude-code.sh` sets up both halves and is idempotent; the `claude` binary itself is installed separately.

- **Instructions** — the `claude/` package stows `~/.claude/CLAUDE.md`, the user-level file every Claude Code session reads in every project. It carries the homelab web-tool policy: one search at a time and never by hand with curl, what the challenge markers mean, one plain click on a "Verify" control then human takeover, and how to open the VNC window. It is a condensed version of the OpenCode `prompts/browser.txt` and `prompts/research.txt`; keep the three in step.
- **MCP servers** — `stealth` (remote, `http://192.168.20.34:7717/mcp`) and `searxng` (the stdio server from the `opencode/` package, with `SEARXNG_MAX_CONCURRENCY=1`) are registered at user scope with `claude mcp add`. They live in `~/.claude.json`, which Claude Code rewrites constantly, so that file is not stowed; the script registers whatever is missing. Override the addresses with `STEALTH_MCP_URL` / `SEARXNG_URL`.
- **Human takeover** — OpenCode opens the VNC window through its `stealth-takeover` plugin. Claude Code has no such hook: the instructions tell the agent to run `bin/stealth-vnc.sh open` itself after `request_control`, and `close` after `release_control`.

What a new machine needs, and where each piece comes from:

| Piece | Source |
|---|---|
| `claude` binary | Omarchy itself: the `omarchy-settings` package declares it in `/etc/mise/conf.d/omarchy-tools.toml` (lazy mise install, self-updating). Nothing to do here. |
| `searxng_mcp.py` | The `opencode/` package; the master script runs `setup-opencode.sh` before `setup-claude-code.sh`. |
| `vncviewer` | `install-tigervnc-viewer.sh` (AUR `tigervnc-viewer`), for the takeover window. |
| WireGuard tooling | `install-vortix.sh` (vortix + `wireguard-tools`). |
| The Homelab tunnel profile | `setup-homelab-tunnel.sh` pulls it from the homelab Infisical project (secret `HOMELAB_WG_PROFILE`, prod) into `~/.config/vortix/profiles/Homelab.conf` as root 600. It holds a private key, so it is never in this repo. Needs the `~/Homelab` checkout and `infisical login`. One key means one machine connected at a time; a machine that must be up alongside another needs its own peer on the router. Never drive the tunnel with `nmcli`. |
| SSH cert for the takeover tunnel | The `~/Homelab` checkout: `ansible/bin/issue-cert.sh`, which needs the Infisical login. |

## Text-to-speech (FastKoko)

System-wide TTS (`spd-say`, browser readers, Orca, anything speaking through speech-dispatcher) is served by FastKoko — the Kokoro-FastAPI container on the homelab inference box (`http://inference.home:8880`) — instead of a local synthesizer. The integration is speech-dispatcher's `sd_generic` module: no code, just config. The `speech-dispatcher/` package stows a thin `speechd.conf` (routes everything to the `kokoro` module), `modules/kokoro.conf` (voice map + rate scaling), and `~/.local/bin/kokoro-speak`, which builds the JSON request with `jq` (so quotes/newlines in the text can't break it), POSTs to the OpenAI-compatible `/v1/audio/speech` endpoint, and pipes the mp3 into `mpv`. speechd's −100…+100 rate maps onto the API's `speed` parameter via `GenericRateAdd`/`GenericRateMultiply` in `kokoro.conf`. Voices are per-language (`en` → `af_heart`, `fr` → `ff_siwis`, …): `spd-say -l fr "bonjour"` speaks French; `kokoro-speak` also works standalone on a pipe. `install-speech-dispatcher.sh` installs the packages and stows the config. `kokoro-speak` reads line breaks as sentence breaks (FastKoko returns empty audio for a single sentence over ~200 chars, i.e. any terminal output or list) and always exits 0 — speechd 0.12 treats a failing synth command as a dead module and falls back to its dummy voice until restarted — so if the inference box is down you get a notification and the message is dropped (3 s connect timeout) instead of a hang or a broken session.

The everyday entry point is a keybinding, not the CLI: **SUPER+ALT+R** reads the highlighted text in any app (`speak-selection` takes the primary selection, falls back to the clipboard, and picks the French or English voice by comparing stopword counts); **SUPER+ALT+SHIFT+R** stops. This replaces in-browser read-aloud entirely — Mullvad's resist-fingerprinting disables the Web Speech API, and Chromium's speech-dispatcher backend never shipped in a usable state — which is why the Read Aloud extension was dropped from `mullvad-policies/policies.json`.

`tts-ctl` is the control surface: `toggle` turns read-aloud on/off, `force` pins the picked voice over language auto-detect, `voice` opens a gum picker fed from `spd-say -L` (so it always matches `kokoro.conf`, which lists only the French and American-English voices — the server has more), `status` prints the current state. State is marker files under `~/.local/state/kokoro-tts/`, shared with `speak-selection`; when unforced, the picked voice is used whenever its language matches the detected one, otherwise the language default applies.

## Stow conflict handling

`bin/dotfiles-stow.sh` exposes `stow_pkg <pkg>`, which auto-backs-up any conflicting non-symlink files into `~/.local/state/dotfiles-stow-backups/<pkg>/<file>` before stowing. There is also a `backup_if_needed <path>` helper for ad-hoc symlinks outside any stow package (used by the Mullvad profile-chrome setup scripts).

## Conventions

- Tracked dotfiles are the source of truth — install scripts do **not** mutate any tracked file. Adding a new keybinding or env var means committing it to `hypr/.config/hypr/bindings.lua` (or wherever) directly.
- Prefer what Omarchy 4 ships over a custom module: the bar's battery, keyboard-layout, microphone, stay-awake, recording and update widgets replaced the old Waybar scripts, and the built-in lock screen replaced swaylock.
- The `*.before-stow` and older `*.pre-stow` files alongside live configs are backups created during the original migration; safe to delete once you trust the stowed versions.
