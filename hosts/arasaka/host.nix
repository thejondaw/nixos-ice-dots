# this machine: who uses it and which features are on (hostname = folder name)
{
  user = "jondaw";
  git = {
    name = "thejondaw";
    email = "142529123+thejondaw@users.noreply.github.com";
  };
  repo = "Documents/projects/nixos-ice-dots"; # path of this repo inside the home dir (rebuild, nh)
  timeZone = "America/Chicago"; # timedatectl list-timezones
  locale = "en_US.UTF-8"; # system language
  extraLocales = [ "ru_RU.UTF-8/UTF-8" ]; # other languages available to apps
  # keyboard layouts, xkb codes (us, ru, es, latam, de, fr...); Alt+Shift switches between them
  keyboard = [
    "us"
    "ru"
  ];

  secureBoot = true; # lanzaboote with own keys: create and enroll them first (README)
  usbguard = true; # blocks every USB device not in usbguard.nix
  fingerprint = true; # Goodix reader of the ThinkPad T14 Gen 4
  hibernate = true; # suspend-then-hibernate on lid close, needs swap >= RAM
  # ThinkPad charge thresholds in %, null = charge to 100
  battery = {
    start = 75;
    stop = 80;
  };
  audit = true; # auditd rules with desktop alerts
  # graphics drivers: turn on what the machine has, both for a laptop with two GPUs
  gpu = {
    intel = true;
    amd = false;
    nvidia = false;
    # laptop with two GPUs: NVIDIA sleeps until `nvidia-offload <app>`, bus ids from lspci (README)
    prime = null; # { igpu = "PCI:0:2:0"; nvidia = "PCI:1:0:0"; }
  };
}
