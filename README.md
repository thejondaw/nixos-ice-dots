<div align="center">

# NixOS ICE

Hardened NixOS + Hyprland + Noctalia workstation, declared in one flake.

[![check](https://github.com/thejondaw/nixos-ice-dots/actions/workflows/check.yml/badge.svg)](https://github.com/thejondaw/nixos-ice-dots/actions/workflows/check.yml)
![NixOS](https://img.shields.io/badge/NixOS-26.05-5277C3?logo=nixos&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland-0.57-58E1FF?logo=hyprland&logoColor=white)
![Home Manager](https://img.shields.io/badge/Home_Manager-26.05-7EBAE4?logo=nixos&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

![desktop](demo/demo-1.png)

</div>

Host `arasaka` = ThinkPad T14 Gen 4. Other machines: own folder in `hosts/`.

## Start

**1. Install NixOS**: official installer (encrypt the disk) or [disko](https://github.com/nix-community/disko) with `hosts/arasaka/disko.nix` (EFI, encrypted swap, encrypted XFS root).

**2. Add your machine** (folder name = hostname):

```sh
nix --extra-experimental-features "nix-command flakes" develop github:thejondaw/nixos-ice-dots
git clone https://github.com/thejondaw/nixos-ice-dots && cd nixos-ice-dots
cp -r hosts/arasaka hosts/<hostname>
cp /etc/nixos/hardware-configuration.nix hosts/<hostname>/
ssh-keygen -t ed25519   # commits are signed with it
```

**3. Edit `hosts/<hostname>/`**:

| File | Set |
| --- | --- |
| `host.nix` | User, git identity, repo path, time zone, locales, features |
| `default.nix` | Your [nixos-hardware](https://github.com/NixOS/nixos-hardware) model, `system.stateVersion` from `/etc/nixos/configuration.nix`; drop `./disko.nix` if unused |
| `usbguard.nix` | Your devices (`lsusb`), or `usbguard = false` |

Features in `host.nix`:

| Option | Does | Before enabling |
| --- | --- | --- |
| `secureBoot` | Boot files signed with own keys | Create + enroll keys (below) |
| `usbguard` | Blocks USB devices not in `usbguard.nix` | List devices, else keyboard may die |
| `fingerprint` | Goodix reader (T14 Gen 4) | Other readers: other driver |
| `hibernate` | Lid close: suspend, hibernate after 2 h | Swap >= RAM |
| `battery` | ThinkPad charge thresholds, `null` = off | ThinkPad only |
| `audit` | auditd rules + desktop alerts | - |
| `gpu` | `intel`, `amd`, `nvidia`, `prime` | NVIDIA: RTX 20xx+ |

**4. Apply** (flakes see ONLY git-tracked files):

```sh
git add -A
sudo nixos-rebuild switch --flake .#<hostname> --option accept-flake-config true
sudo passwd <user>
reboot
```

**Secure Boot + TPM PIN** (optional):

```sh
sudo sbctl create-keys                     # or restore backup to /var/lib/sbctl
# secureBoot = true, rebuild; BIOS: Secure Boot -> Reset to Setup Mode
sudo sbctl verify
sudo sbctl enroll-keys --microsoft         # reboot, Secure Boot on in BIOS
# EVERY LUKS partition (root + swap):
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/<luks partition>
```

Back up `/var/lib/sbctl` (encrypted): reinstall needs the same keys.

**NVIDIA + built-in GPU**: enable both in `gpu`, set `gpu.prime`. Bus ids: `lspci -D | grep -E "VGA|3D"`, `0000:01:00.0` -> `"PCI:1:0:0"` (hex to decimal).

## Commands

| Command | Does |
| --- | --- |
| `rebuild` | Noctalia GUI settings -> repo, switch, reload Hyprland |
| `update` | Same + update flake inputs |
| `cleanup` | Remove old generations |
| `sudo nixos-rebuild switch --rollback` | Back to previous generation (or pick one in boot menu) |
| `system-monitor` | Grafana with metrics and logs; stops on close (also in launcher) |
| `sudo audit-report [today\|yesterday\|this-week]` | Audit summary |
| `sudo dns-portal on\|off` | Network DNS for wifi login pages |
| `wifi5` / `wifi24` / `wifiauto` | Pin wifi band |
| `lock` / `unlock <file>` | Immutable flag |
| `nometa <files>` | Strip EXIF before sending |

## URLs

| URL | What |
| --- | --- |
| `http://127.0.0.1:3000` | Grafana: Overview, Journal, Audit, Details (ONLY while System Monitor is open) |

## Map

```
flake.nix               inputs, hosts, checks, dev shell
hosts/<name>/           machine: features, hardware, disks, USB list
modules/nixos/          system services and hardening
modules/home/           Home Manager: desktop, shell, apps
pkgs/                   own packages: cursor, fonts
home/config/            app configs (as in ~/.config)
home/config/grafana/    System Monitor dashboards
home/noctalia-plugins/  RSS feeds, slant bar block, live HUD panels
home/stickers/          animated HUD panels
home/wallpapers/        default wallpaper
.githooks/              pre-commit checks
.github/                CI, weekly flake.lock PR, Dependabot
```

## Tools

| Tool | Role | Driven by |
| --- | --- | --- |
| NixOS + flakes | Whole system, pinned inputs | `flake.nix`, `flake.lock` |
| Home Manager | User side: dotfiles, apps, theme | `modules/home/` |
| Hyprland | Tiling Wayland compositor | `home/config/hypr/` (Lua) |
| Noctalia | Bar, launcher, lock screen, theming | `home/config/noctalia/` |
| lanzaboote + TPM | Secure Boot, LUKS unlock by PIN | `boot.nix`, `secureBoot` |
| firejail + AppArmor | Sandbox browser, messengers, torrents | `sandbox.nix`, `zen.nix` |
| USBGuard | USB allow list | `hosts/<name>/usbguard.nix` |
| Mullvad + resolved | VPN, DNS ONLY via Mullvad | `networking.nix`, `dns.nix` |
| auditd | Root commands, modules, injection, persistence | `audit.nix` |
| Grafana, Prometheus, Loki | On-demand System Monitor | `monitoring.nix`, `home/config/grafana/` |
| Docker (rootless), libvirt | Containers, VMs | `modules/nixos/dev.nix` |
| Steam + GE-Proton, Wine, Lutris | Games; GameMode, Gamescope, MangoHud | `modules/nixos/gaming.nix` |
| ClamAV | Manual scans | `antivirus.nix` |
| Plymouth | Boot splash, LUKS prompt | `boot.nix` |
| GitHub Actions | Lint, secret scan, eval of EVERY host; weekly `flake.lock` PR | `.github/`, `checks` in `flake.nix` |

<p align="center"><img src="demo/nixos-chase-glitch.gif" width="376" alt="boot splash"></p>

## Workflow

```sh
nix develop                           # git, linters, gitleaks
git config core.hooksPath .githooks   # ONCE: format, lint, secrets before commit
nix flake check                       # linters + full build of EVERY host
nix eval --json .#checks.x86_64-linux --apply 'builtins.mapAttrs (_: c: c.drvPath)'   # as CI: eval EVERY host
```

App configs in `home/config/`:

| Kind | Behavior |
| --- | --- |
| Most apps | Copied ONCE if missing, then app owns it |
| Hyprland, kitty, fastfetch, Noctalia palette | Linked read-only, edit in repo |
| Noctalia settings | `rebuild` copies GUI changes back to repo |

## Credits

- [NixOS / nixpkgs](https://github.com/NixOS/nixpkgs), [Home Manager](https://github.com/nix-community/home-manager)
- [Hyprland](https://github.com/hyprwm/Hyprland)
- [Noctalia](https://github.com/noctalia-dev/noctalia), [luciole](https://github.com/noctalia-dev/luciole)
- [nixos-hardware](https://github.com/NixOS/nixos-hardware), [lanzaboote](https://github.com/nix-community/lanzaboote), [disko](https://github.com/nix-community/disko)
- [zen-browser-flake](https://github.com/0xc000022070/zen-browser-flake)
- [cdmorozov/kiroshi-shell](https://github.com/cdmorozov/kiroshi-shell): Arasaka logo, HUD panels
- [pmason314/rss-feeds](https://github.com/noctalia-dev/community-plugins): RSS widget (forked)
- [rfmoz/grafana-dashboards](https://github.com/rfmoz/grafana-dashboards): Node Exporter Full
- [DanielTallon/nix-packages](https://github.com/DanielTallon/nix-packages): `nixos-chase-glitch` boot splash
