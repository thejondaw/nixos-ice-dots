{
  config,
  inputs,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  # Sync-Settings: Copy Noctalia settings changed in its GUI back into the repo (runs before every Rebuild)
  syncSettings =
    pkgs.writers.writePython3Bin "sync-settings"
      {
        libraries = with pkgs.python3Packages; [
          tomli-w
        ];
        flakeIgnore = [
          "E501"
          "E731"
        ];
      }
      ''
        import tomllib
        from pathlib import Path

        import tomli_w

        repo = Path("${osConfig.programs.nh.flake}")
        home = "${config.home.homeDirectory}"
        cfg = Path("${config.xdg.configHome}")
        state = Path("${config.xdg.stateHome}")
        out = repo / "home/config"


        def secret(k):
            return any(w in k.lower() for w in ("token", "secret", "password", "api_key", "apikey"))


        def public(o):
            # Drop strings pointing into home (Avatar, Wallpapers, own Images) or under secret-looking keys
            if isinstance(o, dict):
                kept = {k: public(v) for k, v in o.items() if not (isinstance(v, str) and (secret(k) or home in v))}
                return {k: v for k, v in kept.items() if v != {}}
            if isinstance(o, list):
                return [public(v) for v in o if not (isinstance(v, str) and home in v)]
            if isinstance(o, float):
                return round(o, 3)
            return o


        def merge(a, b):
            for k, v in b.items():
                if isinstance(v, dict) and isinstance(a.get(k), dict):
                    merge(a[k], v)
                else:
                    a[k] = v


        changed = []


        def write(path, text):
            if not path.exists() or path.read_text() != text:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text)
                changed.append(str(path.relative_to(repo)))


        # Noctalia: GUI changes live in state, on top of the repo config
        src = state / "noctalia/settings.toml"
        if src.exists():
            dst = out / "noctalia/config.toml"
            base = tomllib.loads(dst.read_text())
            merge(base, tomllib.loads(src.read_text()))
            for key in ("location", "wallpaper", "config_version"):
                base.pop(key, None)
            base.setdefault("shell", {})["telemetry_enabled"] = False
            write(dst, tomli_w.dumps(public(base), indent=4))

        if changed:
            print("app settings changed, copied into the repo (review: git diff home/config):")
            print("\n".join("  " + p for p in changed))
      '';
in
{
  imports = [ inputs.noctalia.homeModules.default ];

  programs.noctalia = {
    enable = true;
    systemd.enable = true;
    settings =
      lib.recursiveUpdate (fromTOML (builtins.readFile ../../home/config/noctalia/config.toml))
        {
          wallpaper.default.path = "${../../home/wallpapers/cable-chamber-red-core.png}";
          theme.templates.user.kitty = {
            input_path = "${config.programs.noctalia.package}/share/noctalia/assets/templates/kitty/kitty.conf";
            output_path = "$XDG_CONFIG_HOME/kitty/themes/noctalia.conf";
            post_hook = "pkill -USR1 kitty || true";
          };
        };
  };

  xdg.configFile."noctalia/palettes/2077.json".source = ../../home/config/noctalia/palettes/2077.json;
  # animated HUD panels for desktop stickers: ~/.local/share/stickers/*.gif
  xdg.dataFile."stickers".source = ../../home/stickers;
  # own noctalia plugins, a "path" source in config.toml: ~/.local/share/noctalia-plugins
  xdg.dataFile."noctalia-plugins".source = ../../home/noctalia-plugins;

  home.packages = [ syncSettings ];
}
