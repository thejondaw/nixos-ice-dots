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

