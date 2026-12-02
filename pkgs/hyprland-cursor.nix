# Hyprland logo cursor (https://github.com/hyprcow/hyprland_theme), traced to svg with a thicker line:
# vector hyprcursor for Hyprland, xcursor rendered from the same svg for GTK/Qt/Electron
{ pkgs }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "hyprland-logo-cursor";
  version = "2.0";

  src = ./hyprland-cursor.svg;
  dontUnpack = true;

  nativeBuildInputs = with pkgs; [
    librsvg
    xcursorgen
    hyprcursor
  ];

  buildPhase = ''
    runHook preBuild

    # click point: the tip, at 1/8 x 1/24 of the image
    for size in 24 32 48 64 96; do
      rsvg-convert -w $size -h $size $src -o drop$size.png
      echo "$size $(( (size + 4) / 8 )) $(( (size + 12) / 24 )) drop$size.png" >> drop.conf
    done
    xcursorgen drop.conf left_ptr

    mkdir -p hc/hyprcursor/left_ptr built
    cp $src hc/hyprcursor/left_ptr/drop.svg
    printf '%s\n' "name = hyprcursor_logo" "description = Hyprland logo cursor" \
      "version = 2.0" "cursors_directory = hyprcursor" > hc/manifest.hl
    printf '%s\n' "hotspot_x = 0.125" "hotspot_y = 0.042" "define_override = arrow" \
      "define_override = default" "define_size = 0, drop.svg" > hc/hyprcursor/left_ptr/meta.hl
    hyprcursor-util --create hc --output built

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    # XCursor format: ~/.local/share/icons/hyprland_theme
    mkdir -p $out/share/icons/hyprland_theme/cursors
    printf '%s\n' "[Icon Theme]" "Name=Hyprland Theme" "Comment=Hyprland Logo Cursor Theme" \
      > $out/share/icons/hyprland_theme/index.theme
    for name in left_ptr default arrow pointer hyprland_theme; do
      install -m644 left_ptr $out/share/icons/hyprland_theme/cursors/$name
    done

    # Hyprcursor (native, vector) format: ~/.local/share/icons/hyprcursor_logo
    install -Dm644 built/theme_hyprcursor_logo/manifest.hl -t $out/share/icons/hyprcursor_logo
    install -Dm644 built/theme_hyprcursor_logo/hyprcursor/* -t $out/share/icons/hyprcursor_logo/hyprcursor

    runHook postInstall
  '';

  meta = {
    description = "Hyprland logo cursor, vector hyprcursor + xcursor";
    license = pkgs.lib.licenses.mit;
  };
}
