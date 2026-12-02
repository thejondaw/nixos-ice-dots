hl.config({
    input = {
        kb_options = "grp:alt_shift_toggle,caps:none",
        -- accel_profile = "flat",
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            tap_to_click = true,
            clickfinger_behavior = true,
        },
    },
    gestures = {
        workspace_swipe_invert = true, -- swipe left goes to the workspace on the left
    },
})

-- Three-finger horizontal swipe switches workspaces
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Up/down not decided yet
-- hl.gesture({ fingers = 3, direction = "down", action = "close" })
-- hl.gesture({ fingers = 3, direction = "up",   action = "fullscreen" })
