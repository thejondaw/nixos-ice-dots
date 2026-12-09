# Cyberpunk 2077 cursor set: Windows pack "Cyberpunk2077" (32px .cur/.ani) redrawn as SVG
# Vector hyprcursor for Hyprland, xcursor from same SVGs for GTK/Qt/Electron; spinners animated
# Shapes, hotspots, X names: cyber-cursor/cursors.txt
{ pkgs }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "cyber-cursor";
  version = "2.0";

  src = ./cyber-cursor;

  nativeBuildInputs = with pkgs; [
    librsvg
    xcursorgen
    hyprcursor
  ];

  buildPhase = ''
    runHook preBuild

    # Spinners: 12 frames, 15 deg each (180 deg shape), 33 ms like the original
    for s in wait busy; do
      for i in $(seq 0 11); do
        sed "s/ANGLE/$(( i * 15 ))/" $s.svg > $s-$(printf %02d $i).svg
      done
    done

    mkdir -p x hc/hyprcursor built
    printf '%s\n' "name = cyber_2077_hc" "description = Cyberpunk 2077 cursors" \
      "version = 2.0" "cursors_directory = hyprcursor" > hc/manifest.hl

    grep -v "^#" cursors.txt | while read -r name hx hy aliases; do
      frames=( $name-??.svg ) # stdenv has nullglob: empty when NOT animated
      [ ''${#frames[@]} -gt 0 ] || frames=( $name.svg )
      dir=hc/hyprcursor/$name; mkdir -p $dir
      { echo "hotspot_x = $(awk "BEGIN { print $hx / 32 }")"
        echo "hotspot_y = $(awk "BEGIN { print $hy / 32 }")"
        for a in $aliases; do [ "$a" = "$name" ] || echo "define_override = $a"; done
      } > $dir/meta.hl
      : > $name.conf
      for f in "''${frames[@]}"; do
        cp $f $dir/
        if [ "$f" = "$name.svg" ]; then delay=""; else delay=", 33"; fi
        echo "define_size = 0, $f$delay" >> $dir/meta.hl
        for size in 24 32 40 48 64 80 96; do
          rsvg-convert -w $size -h $size $f -o ''${f%.svg}-$size.png
          echo "$size $(( hx * size / 32 )) $(( hy * size / 32 )) ''${f%.svg}-$size.png 33" >> $name.conf
        done
      done
      # File = first X name (shape names clash: busy is "wait"), rest link to it
      main=''${aliases%% *}
      xcursorgen $name.conf x/$main
      for a in $aliases; do [ "$a" = "$main" ] || ln -s $main x/$a; done
    done

    hyprcursor-util --create hc --output built

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    # XCursor: cyber_2077
    mkdir -p $out/share/icons/cyber_2077
    cp -a x $out/share/icons/cyber_2077/cursors
    printf '%s\n' "[Icon Theme]" "Name=Cyber 2077" "Comment=Cyberpunk 2077 cursors" \
      > $out/share/icons/cyber_2077/index.theme

    # Hyprcursor (native, vector): cyber_2077_hc
    install -Dm644 built/theme_cyber_2077_hc/manifest.hl -t $out/share/icons/cyber_2077_hc
    install -Dm644 built/theme_cyber_2077_hc/hyprcursor/* -t $out/share/icons/cyber_2077_hc/hyprcursor

    runHook postInstall
  '';

  meta.description = "Cyberpunk 2077 cursor set, vector hyprcursor + animated xcursor";
}
