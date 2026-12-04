<div align="center">

# NixOS ICE

Hardened NixOS + Hyprland + Noctalia workstation: declarative, secure, ready for development.

[![check](https://github.com/thejondaw/nixos-ice-dots/actions/workflows/check.yml/badge.svg)](https://github.com/thejondaw/nixos-ice-dots/actions/workflows/check.yml)
![NixOS](https://img.shields.io/badge/NixOS-26.05-5277C3?logo=nixos&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland-0.57-58E1FF?logo=hyprland&logoColor=white)
![Home Manager](https://img.shields.io/badge/Home_Manager-26.05-7EBAE4?logo=nixos&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

![desktop](demo/demo-1.png)

</div>

Built and used on a ThinkPad T14 Gen 4 (host `arasaka`); any other machine gets its own folder in `hosts/`.
The whole system, from kernel to terminal colors, is described in code and rebuilt with one command.

## What's inside

- **NixOS**: Linux distro where the system is declared in `.nix` files instead of being configured by hand.
  Every rebuild is an atomic, reproducible generation; a bad one is rolled back from the boot menu.
- **Flakes**: entry point of the repo (`flake.nix`). Pins every input (nixpkgs, Hyprland, Home Manager, ...)
  to exact commits in `flake.lock`, so the same repo always builds the same system.
- **Home Manager**: same declarative approach for the user side: dotfiles, apps, shell, theme.
  Runs as a NixOS module, so system and home are built together.
- **Hyprland**: tiling Wayland compositor. Config is written in Lua (`home/config/hypr`).
- **Noctalia**: desktop shell (bar, launcher, notifications, lock screen) that also themes
  kitty, GTK, Qt, btop, browser and others from the wallpaper palette.
- **Boot splash**: `nixos-chase-glitch` Plymouth theme from [DanielTallon/nix-packages](https://github.com/DanielTallon/nix-packages#plymouth-nixos-chase),
  NixOS logo with a chasing light and glitch bursts; patched to show systemd's own unlock prompt (PIN or password).

  <p align="center"><img src="demo/nixos-chase-glitch.gif" width="376" alt="boot splash"></p>

## Security

- **Boot**: Secure Boot with own keys (lanzaboote), LUKS-encrypted root and swap unlocked by TPM + PIN.
- **Sandboxing**: browser, messengers and torrent client in firejail, confined by AppArmor.
- **Apps**: hardened settings shipped with their configs: KeePassXC clipboard wipe and no browser bridge,
  qBittorrent bound to the VPN tunnel, browser telemetry off, HTTPS-only, strict tracking protection.
- **Devices**: USBGuard blocks every USB device not on the allow list.
- **Network**: firewall, randomized Wi-Fi MAC, DNS only through Mullvad (tunnel or DNS-over-TLS), never the network's.
- **Audit**: auditd logs what usually shows a compromise: root commands, kernel modules, process injection,
  account changes, boot and persistence locations.
- **Other**: sudo-rs, locked root, ClamAV for manual scans, checks on every commit (gitleaks, nix linters).

Also: hibernation, rootless docker, libvirt, DevOps/security tooling.

## Install

**1. Install NixOS** any way you like: the official installer with your own partitions (disk encryption recommended),
or [disko](https://github.com/nix-community/disko). `hosts/arasaka/disko.nix` is my layout: EFI, encrypted swap, encrypted XFS root.

**2. Add your machine**: one folder in `hosts/` per machine, the folder name is the hostname.
`nix develop` opens a shell with everything needed here and later: git, gh, nh, disko, sbctl, linters.

```sh
nix --extra-experimental-features "nix-command flakes" develop github:thejondaw/nixos-ice-dots
git clone https://github.com/thejondaw/nixos-ice-dots && cd nixos-ice-dots
cp -r hosts/arasaka hosts/<hostname>
cp /etc/nixos/hardware-configuration.nix hosts/<hostname>/
```

**3. Edit `hosts/<hostname>/`**:

- `host.nix`: user name, git identity, path of this repo inside your home dir, time zone and locales, features below;
  commits are signed with `~/.ssh/id_ed25519.pub`: create it (`ssh-keygen -t ed25519`) or `git commit` fails;
- `default.nix`: your [nixos-hardware](https://github.com/NixOS/nixos-hardware) model instead of the T14,
  `system.stateVersion` from `/etc/nixos/configuration.nix`, remove `./disko.nix` (and the file) if not using disko;
- `usbguard.nix`: your devices (`lsusb`), or turn `usbguard` off.

**4. Apply** (flakes only see files known to git):

```sh
git add -A
sudo nixos-rebuild switch --flake .#<hostname> --option accept-flake-config true
sudo passwd <user>   # new user: no password yet
reboot
```

### Features

Switched in `hosts/<hostname>/host.nix`:

| Option        | What it does                                      | Before turning it on                                |
| ------------- | ------------------------------------------------- | --------------------------------------------------- |
| `secureBoot`  | Boot files signed with your own keys (lanzaboote) | Create and enroll keys, see below                   |
| `usbguard`    | Blocks every USB device not in `usbguard.nix`     | List your devices, or the keyboard may stop working |
| `fingerprint` | Goodix reader of the T14 Gen 4                    | Other readers may need another driver               |
| `hibernate`   | Suspend, then hibernate after 2 h on lid close    | Swap partition at least the size of RAM             |
| `battery`     | ThinkPad charge thresholds, `null` = off          | ThinkPad only                                       |
| `audit`       | auditd rules with desktop alerts                  | Nothing                                             |
| `gpu`         | Graphics drivers: `intel`, `amd`, `nvidia`        | NVIDIA: RTX 20xx or newer, see `gpu.nix`            |

### Secure Boot and TPM

```sh
sudo sbctl create-keys                       # or restore your backup to /var/lib/sbctl
# set secureBoot = true, rebuild; BIOS: Secure Boot → Reset to Setup Mode
sudo sbctl verify                            # every boot file signed
sudo sbctl enroll-keys --microsoft           # reboot, turn Secure Boot on in BIOS
```

Back up `/var/lib/sbctl` somewhere safe and encrypted: a reinstall needs the same keys.
With Secure Boot on, LUKS can unlock with a short PIN checked by the TPM (the password stays as a fallback).
Run it for every LUKS partition (root and swap), or the other one still asks for the password:

```sh
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/<luks partition>
```

### Laptop with NVIDIA and a built-in GPU

Turn on both GPUs in `gpu`, then set `gpu.prime` so NVIDIA stays off until an app asks for it (`nvidia-offload <app>`).
Bus ids come from `lspci -D | grep -E "VGA|3D"`: `0000:01:00.0` becomes `"PCI:1:0:0"` (hex to decimal, e.g. `0a` = `10`).

### Rolling back

Every rebuild is a new generation, the old ones stay. If something breaks, pick an older one in the boot menu,
or go back to the previous one from a running system:

```sh
sudo nixos-rebuild switch --rollback
```

### Working on the repo

```sh
nix develop                              # git, linters, gitleaks
git config core.hooksPath .githooks      # once: format, lint and secret checks before every commit
nix flake check                          # everything: linters and a full build of every host
```

## Layout

```
flake.nix          inputs, one system per hosts/ folder, checks
hosts/<name>/      one machine: host.nix (user, features), hardware, disk layout, usb allow list
modules/nixos/     system: boot, hardware, power, tuning, networking, dns, desktop, security, sandbox, zen, audit, dev, ...
modules/home/      Home Manager: hyprland, noctalia, theme, terminal, zed, git, dev, privacy, apps
pkgs/              own packages: hyprland cursor, google fonts (exo 2, rajdhani)
home/config/       app configs, folders named as in ~/.config (lutris: ~/.local/share)
home/wallpapers/   default wallpaper
home/stickers/     animated HUD panels for Noctalia desktop stickers
home/noctalia-plugins/  own Noctalia plugins (RSS feeds with a cut-corner frame)
```

## App configs

Files in `home/config/` are a backup of settings made once in each app's GUI.
On a fresh system they are copied in place once (only if missing), then the app owns them.
Hyprland, kitty, fastfetch and Noctalia's palette are linked read-only instead: they are edited in the repo.
Noctalia is the exception that flows back: `rebuild` first copies its GUI settings into the repo.

## Acknowledgements

Built on the work of these projects:

- [NixOS / nixpkgs](https://github.com/NixOS/nixpkgs) and [Home Manager](https://github.com/nix-community/home-manager)
- [Hyprland](https://github.com/hyprwm/Hyprland): compositor
- [Noctalia](https://github.com/noctalia-dev/noctalia) and [luciole](https://github.com/noctalia-dev/luciole): desktop shell, theming, file picker
- [nixos-hardware](https://github.com/NixOS/nixos-hardware): hardware profiles
- [lanzaboote](https://github.com/nix-community/lanzaboote): Secure Boot
- [disko](https://github.com/nix-community/disko): declarative disk layout
- [zen-browser-flake](https://github.com/0xc000022070/zen-browser-flake): Zen Browser package
- [cdmorozov/kiroshi-shell](https://github.com/cdmorozov/kiroshi-shell): Arasaka logo in fastfetch, HUD panels for stickers
- [pmason314/rss-feeds](https://github.com/noctalia-dev/community-plugins): RSS widget, forked in `home/noctalia-plugins`
- [DanielTallon/nix-packages](https://github.com/DanielTallon/nix-packages): `nixos-chase-glitch` boot splash
