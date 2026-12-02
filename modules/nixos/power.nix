{
  config,
  host,
  lib,
  ...
}:

let
  cfg = host.battery;
in
lib.mkMerge [
  {
    services.power-profiles-daemon.enable = true; # keeps nixos-hardware from enabling TLP
    services.thermald.enable = host.gpu.intel; # Intel only; built-in Intel graphics means an Intel CPU
    services.upower.enable = true;
  }

  (lib.mkIf host.hibernate {
    assertions = [
      {
        assertion = config.swapDevices != [ ];
        message = "hibernate needs a swap partition (hardware-configuration.nix or disko)";
      }
    ];

    boot.resumeDevice =
      lib.optionalString (config.swapDevices != [ ])
        (lib.head config.swapDevices).device;

    services.logind.settings.Login = {
      HandleLidSwitch = "suspend-then-hibernate";
      HandleLidSwitchExternalPower = "suspend";
      HandleLidSwitchDocked = "ignore";
    };

    systemd.sleep.settings.Sleep = {
      HibernateDelaySec = "2h";
      HibernateOnACPower = false;
    };
  })

  (lib.mkIf (cfg != null) {
    assertions = [
      {
        assertion = cfg.start < cfg.stop;
        message = "battery.start must be lower than stop";
      }
    ];

    systemd.services.thinkpad-battery-thresholds = {
      description = "Set ThinkPad battery charge thresholds";
      wantedBy = [ "multi-user.target" ];
      after = [ "multi-user.target" ];
      unitConfig.ConditionPathExists = "/sys/class/power_supply/BAT0/charge_control_end_threshold";
      serviceConfig.Type = "oneshot";
      script = ''
        echo ${toString cfg.stop}  > /sys/class/power_supply/BAT0/charge_control_end_threshold
        echo ${toString cfg.start} > /sys/class/power_supply/BAT0/charge_control_start_threshold
      '';
    };
  })
]
