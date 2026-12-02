{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.tuning;
in
{
  options.tuning = {
    ananicy.enable = lib.mkEnableOption "ananicy-cpp process priority rules" // {
      default = true;
    };
    scx.enable = lib.mkEnableOption "the scx_lavd scheduler in autopower mode";
  };

  config = lib.mkMerge [
    {
      # High swappiness suits zram
      boot.kernel.sysctl = {
        "vm.swappiness" = 150;
        "vm.vfs_cache_pressure" = 50;
        "vm.dirty_ratio" = 10;
        "vm.dirty_background_ratio" = 3;
        "vm.page-cluster" = 0;
        "kernel.nmi_watchdog" = 0;
        "kernel.printk" = "3 3 3 3";
        "kernel.kptr_restrict" = 2;
        "kernel.sysrq" = 176; # sync, remount-ro, reboot only
        "net.core.netdev_max_backlog" = 4096;
      };

      # modprobe.d/blacklist.conf
      boot.blacklistedKernelModules = [ "iTCO_wdt" ];

      # zram-generator.conf
      zramSwap = {
        enable = true;
        memoryPercent = 50;
        priority = 100;
      };

      # tmpfiles.d/thp*.conf
      systemd.tmpfiles.rules = [
        "w! /sys/kernel/mm/transparent_hugepage/defrag - - - - defer+madvise"
        "w! /sys/kernel/mm/transparent_hugepage/khugepaged/max_ptes_none - - - - 409"
      ];

      services.udev.extraRules = ''
        # 60-ioschedulers.rules
        ACTION=="add|change", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}="bfq"
        ACTION=="add|change", KERNEL=="sd[a-z]*|mmcblk[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
        ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="none"

        # 61-writeback-limits.rules
        ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ATTR{removable}=="1", ATTR{bdi/strict_limit}="1", ATTR{bdi/max_bytes}="268435456"
        ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="mmcblk[0-9]*", ATTR{bdi/strict_limit}="1", ATTR{bdi/max_bytes}="268435456"
        ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ENV{ID_BUS}=="usb", ATTR{bdi/strict_limit}="1", ATTR{bdi/max_bytes}="16777216"

      '';

      # journald, systemd timeouts and oomd
      services.journald.extraConfig = "SystemMaxUse=1G";

      systemd.settings.Manager = {
        DefaultTimeoutStartSec = "15s";
        DefaultTimeoutStopSec = "10s";
      };

      systemd.oomd.enableUserSlices = true;

      services.bpftune.enable = true;
    }

    (lib.mkIf cfg.ananicy.enable {
      services.ananicy = {
        enable = true;
        package = pkgs.ananicy-cpp;
        rulesProvider = pkgs.ananicy-rules-cachyos;
      };
    })

    # --autopower follows the power-profiles-daemon profile
    (lib.mkIf cfg.scx.enable {
      services.scx = {
        enable = true;
        scheduler = "scx_lavd";
        extraArgs = [ "--autopower" ];
      };
    })
  ];
}
