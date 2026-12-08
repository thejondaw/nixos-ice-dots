hl.config({
    input = {
        kb_options = "grp:alt_shift_toggle,caps:none",
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            tap_to_click = true,
            clickfinger_behavior = true,
        },
    },
    gestures = {
        workspace_swipe_invert = true, -- Swipe left = workspace on the left
    },
})

-- Three-finger horizontal swipe switches workspaces
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Four-finger swipe: kitty tab on that side, ONLY when kitty is focused
local function kittyTab(key)
    return function()
        local w = hl.get_active_window()
        if w and w.class == "kitty" then
            hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = key, window = "address:" .. w.address }))
        end
    end
end
hl.gesture({ fingers = 4, direction = "left", action = kittyTab("Left") })
hl.gesture({ fingers = 4, direction = "right", action = kittyTab("Right") })

