# System Monitor: Grafana + Prometheus metrics + Loki logs
# Runs ONLY while its window is open; logs come from journal, so nothing is missed
{
  lib,
  pkgs,
  user,
  ...
}:

let
  grafanaUrl = "http://127.0.0.1:3000";

  # Started ONLY by monitoring.target, stopped with it
  stack = [
    "grafana"
    "prometheus"
    "prometheus-node-exporter"
    "loki"
    "alloy"
  ];
  onDemand = {
    wantedBy = lib.mkForce [ ];
    partOf = [ "monitoring.target" ];
  };

  dashboards = pkgs.linkFarm "grafana-dashboards" [
    {
      # Node Exporter Full by rfmoz (Apache-2.0)
      name = "node-exporter-full.json";
      path = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/rfmoz/grafana-dashboards/379822b9c49a10a3d42c3eec5ed8e6b24271c7bc/prometheus/node-exporter-full.json";
        hash = "sha256-wueaXq0VU34OvidqKHjJXWKGyhq42yzX9p1LqMB53n4=";
      };
    }
    # Own: Overview (home), Journal, Audit; linked in top bar
    {
      name = "overview.json";
      path = ../../home/config/grafana/overview.json;
    }
    {
      name = "journal.json";
      path = ../../home/config/grafana/journal.json;
    }
    {
      name = "audit.json";
      path = ../../home/config/grafana/audit.json;
    }
  ];

  # Grafana in own Zen window (separate profile); closing it stops the stack
  systemMonitor = pkgs.writeShellApplication {
    name = "system-monitor";
    runtimeInputs = with pkgs; [
      systemd
      curl
      coreutils
    ];
    text = ''
      systemctl start monitoring.target
      trap 'systemctl stop monitoring.target' EXIT
      for _ in $(seq 60); do
        curl -sf ${grafanaUrl}/api/health >/dev/null && break
        sleep 0.5
      done
      mkdir -p "$HOME/.config/zen/monitor"
      zen-beta --no-remote --profile "$HOME/.config/zen/monitor" --name system-monitor ${grafanaUrl}
    '';
  };
in
{
  services.prometheus = {
    enable = true;
    listenAddress = "127.0.0.1";
    retentionTime = "30d";
    globalConfig.scrape_interval = "15s";
    scrapeConfigs = [
      {
        job_name = "node";
        static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
      }
    ];
    exporters.node = {
      enable = true;
      listenAddress = "127.0.0.1";
      enabledCollectors = [
        "systemd"
        "processes"
      ];
    };
  };

  services.loki = {
    enable = true;
    configuration = {
      auth_enabled = false;
      analytics.reporting_enabled = false;
      server = {
        http_listen_address = "127.0.0.1";
        http_listen_port = 3100;
        grpc_listen_address = "127.0.0.1";
        grpc_listen_port = 9096;
      };
      common = {
        path_prefix = "/var/lib/loki";
        replication_factor = 1;
        instance_addr = "127.0.0.1";
        ring.kvstore.store = "inmemory";
        storage.filesystem = {
          chunks_directory = "/var/lib/loki/chunks";
          rules_directory = "/var/lib/loki/rules";
        };
      };
      schema_config.configs = [
        {
          from = "2026-01-01";
          store = "tsdb";
          object_store = "filesystem";
          schema = "v13";
          index = {
            prefix = "index_";
            period = "24h";
          };
        }
      ];
      limits_config = {
        reject_old_samples_max_age = "168h"; # Week of backlog accepted after long pause
        retention_period = "720h";
      };
      compactor = {
        working_directory = "/var/lib/loki/compactor";
        retention_enabled = true;
        delete_request_store = "filesystem";
      };
    };
  };

  # Journal -> Loki; remembers position, next start sends the gap
  services.alloy.enable = true;
  environment.etc."alloy/config.alloy".text = ''
    loki.source.journal "journal" {
      max_age       = "168h"
      relabel_rules = loki.relabel.journal.rules
      labels        = { job = "journal" }
      forward_to    = [loki.write.local.receiver]
    }

    loki.relabel "journal" {
      forward_to = []
      rule {
        source_labels = ["__journal__systemd_unit"]
        target_label  = "unit"
      }
      rule {
        source_labels = ["__journal_syslog_identifier"]
        target_label  = "app"
      }
      rule {
        source_labels = ["__journal_priority_keyword"]
        target_label  = "level"
      }
      rule {
        source_labels = ["__journal__transport"]
        target_label  = "transport"
      }
    }

    loki.write "local" {
      endpoint {
        url = "http://127.0.0.1:3100/loki/api/v1/push"
      }
    }
  '';

  services.grafana = {
    enable = true;
    settings = {
      server = {
        http_addr = "127.0.0.1";
        http_port = 3000;
      };
      # Local only, one user: no login
      "auth.anonymous" = {
        enabled = true;
        org_role = "Admin";
      };
      auth.disable_login_form = true;
      # Random per machine (made on first start), NEVER in repo
      security.secret_key = "$__file{/var/lib/grafana/secret_key}";
      analytics = {
        reporting_enabled = false;
        check_for_updates = false;
        check_for_plugin_updates = false;
        feedback_links_enabled = false;
      };
      news.news_feed_enabled = false;
      users.default_theme = "dark";
      dashboards.default_home_dashboard_path = "${dashboards}/overview.json";
      # Unused menu sections
      unified_alerting.enabled = false;
      public_dashboards.enabled = false;
      snapshots.enabled = false;
      help.enabled = false;
      profile.enabled = false;
    };
    provision = {
      enable = true;
      datasources.settings.datasources = [
        {
          name = "Prometheus";
          uid = "prometheus";
          type = "prometheus";
          url = "http://127.0.0.1:9090";
          isDefault = true;
        }
        {
          name = "Loki";
          uid = "loki";
          type = "loki";
          url = "http://127.0.0.1:3100";
        }
      ];
      dashboards.settings.providers = [
        {
          name = "system";
          options.path = dashboards;
        }
      ];
    };
  };
  systemd.targets.monitoring = {
    description = "System Monitor stack";
    wants = map (s: "${s}.service") stack;
  };
  systemd.services = lib.genAttrs stack (_: onDemand) // {
    grafana = onDemand // {
      preStart = ''
        [ -s /var/lib/grafana/secret_key ] || (umask 077; head -c 32 /dev/urandom | base64 > /var/lib/grafana/secret_key)
      '';
    };
  };

  # Start/stop stack without password
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" &&
          action.lookup("unit") == "monitoring.target" &&
          subject.user == "${user}") {
        return polkit.Result.YES;
      }
    });
  '';

  environment.systemPackages = [
    systemMonitor
    (pkgs.makeDesktopItem {
      name = "system-monitor";
      desktopName = "System Monitor";
      comment = "Metrics and logs of this machine in Grafana";
      exec = "system-monitor";
      icon = "utilities-system-monitor";
      categories = [
        "System"
        "Monitor"
      ];
    })
  ];

  # Monitor's Zen profile: straight to Grafana, no first-run pages
  home-manager.users.${user}.xdg.configFile."zen/monitor/user.js".text = ''
    user_pref("zen.welcome-screen.seen", true);
    user_pref("browser.aboutwelcome.enabled", false);
    user_pref("browser.shell.checkDefaultBrowser", false);
    user_pref("browser.startup.homepage_override.mstone", "ignore");
    user_pref("browser.sessionstore.resume_from_crash", false);
  '';
}
