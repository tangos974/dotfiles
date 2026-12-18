# TODO — Homelab WireGuard: restore, home-endpoint profile, auto-switch

Written 2026-11-05. Context: a `nmcli connection up Homelab` (mistake) tore down the
tunnel. The Homelab tunnel is a **vortix wg-quick profile**, NOT a NetworkManager
connection — `~/.config/vortix/profiles/Homelab.conf`, root:root 600, brought up with
`sudo wg-quick up`. NM only ever showed an *assumed* view of the wg-quick interface;
`nmcli con up/down/modify` on it destroys that and deconfigures the interface.
**Rule: never touch this tunnel with nmcli. Use wg-quick or the vortix panel.**

Why a home profile matters: the router's own management plane (Winbox/WebFig/REST API/
SSH to RouterOS) is firewalled to the mgmt subnet (192.168.88.0/24) and the WireGuard
subnet (10.255.255.0/24) ONLY (network/infra/firewall_v4.tf input chain). From home WiFi
(VLAN10) the router API is blocked — so managing the router / running tofu needs the
tunnel even at home. Homelab *services* on VLAN20 (inference, llama-swap, SSH to CTs) are
reachable over direct WiFi (the allow VLAN10->VLAN20 rule), tunnel or not.

The blackout bug: the stock profile's Endpoint is the WAN IP (86.252.104.5:51820). At home
that hairpins through NAT loopback and the tunnel blacks out ~15 s every ~47 s (WireGuard
re-handshake signature). The fix is a second profile whose Endpoint is the router LAN IP.

---

## 1. Restore the tunnel (do this first)

    sudo wg-quick up ~/.config/vortix/profiles/Homelab.conf
    sudo wg show Homelab            # expect a recent handshake

(If an old stale interface lingers: `sudo ip link del Homelab` then re-run.)

## 2. Create the home-endpoint profile (LAN endpoint, no hairpin)

Copy preserving perms, swap only the Endpoint, add a vortix meta so the panel lists it:

    sudo cp -a ~/.config/vortix/profiles/Homelab.conf ~/.config/vortix/profiles/Homelab-home.conf
    sudo sed -i 's|^Endpoint *=.*|Endpoint = 192.168.10.1:51820|' ~/.config/vortix/profiles/Homelab-home.conf

    sudo tee ~/.config/vortix/profiles/Homelab-home.meta.toml >/dev/null <<META
    schema_version = 1
    profile_id = "$(openssl rand -hex 32)"
    display_name = "Homelab-home"
    protocol = "WireGuard"
    source = "manual"

    [imported_at]
    secs_since_epoch = $(date +%s)
    nanos_since_epoch = 0
    META
    sudo chmod 644 ~/.config/vortix/profiles/Homelab-home.meta.toml

Test it at home:

    sudo wg-quick down ~/.config/vortix/profiles/Homelab.conf 2>/dev/null
    sudo wg-quick up   ~/.config/vortix/profiles/Homelab-home.conf
    # then: ping -c20 10.255.255.1  — should be ~0% loss, no 15 s gaps

## 3. Auto-switch by network (NetworkManager dispatcher — only calls wg-quick)

Install as root, mode 755:  /etc/NetworkManager/dispatcher.d/90-homelab-wg

    #!/usr/bin/env bash
    # Auto-switch the Homelab WireGuard endpoint by network:
    #   on the home LAN (192.168.10.1 reachable on-link) -> Homelab-home (LAN endpoint)
    #   anywhere else                                     -> Homelab (WAN endpoint)
    # Calls wg-quick only; never hands the interface to NetworkManager.
    set -eu
    IFACE="$1"; ACTION="$2"
    PROFILES=/home/tang/.config/vortix/profiles
    WAN_CONF="$PROFILES/Homelab.conf"
    HOME_CONF="$PROFILES/Homelab-home.conf"

    # Ignore events on the tunnel interfaces themselves (no recursion)
    case "$IFACE" in Homelab|Homelab-home) exit 0 ;; esac

    down_all() {
      for c in "$HOME_CONF" "$WAN_CONF"; do
        ifn=$(basename "$c" .conf)
        ip link show "$ifn" >/dev/null 2>&1 && { wg-quick down "$c" >/dev/null 2>&1 || ip link del "$ifn" 2>/dev/null || true; }
      done
    }

    case "$ACTION" in
      up|vpn-up)
        down_all
        if ip route get 192.168.10.1 2>/dev/null | grep -qE '192\.168\.10\.1 dev .* src 192\.168\.10\.'; then
          wg-quick up "$HOME_CONF"      # home LAN: LAN endpoint
        else
          wg-quick up "$WAN_CONF"       # elsewhere: WAN endpoint (always-on VPN)
        fi
        ;;
      down|pre-down|vpn-down) down_all ;;
    esac
    exit 0

Install:

    sudo install -m 755 -o root -g root /dev/stdin /etc/NetworkManager/dispatcher.d/90-homelab-wg <<'SH'
    ...paste the script above...
    SH
    # make sure the dispatcher service is enabled:
    sudo systemctl enable --now NetworkManager-dispatcher.service

Verify: toggle WiFi off/on at home -> `sudo wg show` shows interface **Homelab-home**;
on a phone hotspot / away -> interface **Homelab**. The vortix panel icon goes accent
on whichever is up.

Notes:
- Home detection is "is 192.168.10.1 directly on-link" so it works on home WiFi and a
  home-VLAN ethernet port; a VLAN20 wired port (192.168.20.x) can't reach the LAN
  endpoint (VLAN20->VLAN10 is dropped) and will fall back to the WAN profile.
- If you'd rather NOT auto-connect on untrusted networks, change the `else` branch to
  `down_all` (then bring up Homelab manually when you want it away).
- Consider committing Homelab-home.conf's non-secret shape to the homelab/dotfiles
  provisioning (install-vortix.sh) so a rebuild recreates it; keep the PrivateKey out of git.
