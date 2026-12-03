-- Noctalia desktop widgets only on an empty workspace: any window there, floating too, hides them
local shown = nil

local function windowsHere()
    local ws = hl.get_active_workspace()
    local special = hl.get_active_special_workspace()
    return (ws and ws.windows or 0) + (special and special.windows or 0)
end

local function update()
    local show = windowsHere() == 0
    if show ~= shown then
        shown = show
        hl.exec_cmd(show and "noctalia msg desktop-widgets-show" or "noctalia msg desktop-widgets-hide")
    end
end

-- a closing window is still counted when its event fires: check a moment later
local function updateSoon()
    hl.timer(update, { timeout = 50, type = "oneshot" })
end

for _, event in ipairs({
    "window.open",
    "window.close",
    "window.move_to_workspace",
    "workspace.active",
    "workspace.special_active",
    "monitor.focused",
}) do
    hl.on(event, updateSoon)
end
updateSoon()
