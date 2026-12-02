hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")

    -- Apps, in the background on their workspaces (windowrules keep them there when started by hand)
    hl.exec_cmd("[workspace 2 silent] kitty -e btop")
    hl.exec_cmd("[workspace 1 silent] zen-beta")
    hl.exec_cmd("[workspace 3 silent] zeditor")
    -- exec rule, not windowrule: luciole file dialogs share the class
    hl.exec_cmd("[workspace 4 silent] luciole")
    hl.exec_cmd("[workspace 7 silent] obsidian")
    hl.exec_cmd("[workspace 8 silent] mullvad-vpn")
    hl.exec_cmd("[workspace 10 silent] keepassxc")
    -- firejail fails if the document portal is not mounted yet: wait for it (the call starts it)
    hl.exec_cmd(
        "[workspace 9 silent] sh -c 'busctl --user call org.freedesktop.portal.Documents /org/freedesktop/portal/documents org.freedesktop.portal.Documents GetMountPoint >/dev/null; exec Telegram'")
end)
