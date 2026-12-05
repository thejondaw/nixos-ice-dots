hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")

    -- Apps in background on their workspaces (windowrules keep them there)
    hl.exec_cmd("[workspace 2 silent] kitty -e btop")
    hl.exec_cmd("[workspace 1 silent] zen-beta")
    hl.exec_cmd("[workspace 3 silent] zeditor")
    -- Exec rule, NOT windowrule: Luciole file dialogs share the class
    hl.exec_cmd("[workspace 4 silent] luciole")
    hl.exec_cmd("[workspace 7 silent] obsidian")
    hl.exec_cmd("[workspace 8 silent] mullvad-vpn")
    hl.exec_cmd("[workspace 10 silent] keepassxc")
    -- Firejail fails without document portal: wait for it (call starts it)
    hl.exec_cmd(
        "[workspace 9 silent] sh -c 'busctl --user call org.freedesktop.portal.Documents /org/freedesktop/portal/documents org.freedesktop.portal.Documents GetMountPoint >/dev/null; exec Telegram'")
end)
