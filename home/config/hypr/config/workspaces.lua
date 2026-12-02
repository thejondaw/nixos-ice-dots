-- Persistent workspaces on the built-in screen
for i = 1, NUM_WPM do
    hl.workspace_rule({ workspace = tostring(i), monitor = MONITOR1, default = (i == 2), persistent = true })
end
