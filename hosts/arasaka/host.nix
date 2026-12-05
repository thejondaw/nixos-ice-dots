# This machine: user and features (hostname = folder name)
{
  user = "jondaw";
  git = {
    name = "thejondaw";
    email = "142529123+thejondaw@users.noreply.github.com";
  };
  repo = "Documents/projects/nixos-ice-dots"; # Repo path inside home (rebuild, nh)
  timeZone = "America/Chicago"; # timedatectl list-timezones
  locale = "en_US.UTF-8"; # System language
  extraLocales = [ "ru_RU.UTF-8/UTF-8" ]; # More languages for apps
  # Keyboard layouts, xkb codes (us, ru, de...); Alt+Shift switches
  keyboard = [
    "us"
    "ru"
  ];

  secureBoot = true; # Lanzaboote, own keys: create + enroll FIRST (README)
  usbguard = true; # Blocks EVERY USB device not in usbguard.nix
  fingerprint = true; # Goodix reader (T14 Gen 4)
  hibernate = true; # Suspend-then-hibernate on lid close; swap >= RAM
  # ThinkPad charge thresholds %, null = 100
  battery = {
    start = 75;
    stop = 80;
  };
  audit = true; # auditd rules + desktop alerts
  # GPU drivers: enable what the machine has (both on hybrid laptops)
  gpu = {
    intel = true;
    amd = false;
    nvidia = false;
    # Hybrid: NVIDIA sleeps until `nvidia-offload <app>`, bus ids from lspci (README)
    prime = null; # { igpu = "PCI:0:2:0"; nvidia = "PCI:1:0:0"; }
  };
}
