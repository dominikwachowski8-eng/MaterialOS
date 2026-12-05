# MaterialOS
An Arch-based Wayland desktop that follows Material You (Hyprland, Quickshell and matugen).

    iso/            archiso profile overlay + build.sh
    packages/       package lists (repo + AUR)
    airootfs/       files copied into the live/installed system
      etc/skel/.config/   default user config (hypr, quickshell, matugen, foot, gtk)
      usr/local/bin/      materialos-* helper scripts
    scripts/        dev helpers (run in QEMU)

Build (on an Arch host): `sudo ./iso/build.sh`, then `./scripts/run-qemu.sh`.

## Keybindings
| Keys | Action |
|---|---|
| Super (tap) / Super+Space | App drawer |
| Super+N | Quick Settings |
| Super+Shift+N | Notification center |
| Super+I | Settings |
| Super+L | Lock |
| Super+Shift+D | Toggle light/dark |
| Super+Return / E / B | Terminal / Files / Browser |
| Super+1..5, Super+Shift+1..5 | Workspaces |

## Theme pipeline
`materialos-theme [wallpaper] [light|dark]` → hyprpaper → `matugen` renders every template in
`~/.config/matugen/config.toml` (Hyprland, hyprlock, Quickshell, greeter, GTK3/4, Qt5/6, foot, kitty, Chromium)
→ gsettings (color-scheme, accent, icons, fonts) → reloads. darkman calls it at sunset/sunrise.
