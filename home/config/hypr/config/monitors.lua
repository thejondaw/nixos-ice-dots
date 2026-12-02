hl.monitor({
    output   = MONITOR1,
    mode     = "preferred",
    position = "0x0",
    scale    = "1.25",
})

-- Any external monitor goes to the right
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto-right",
    scale    = "auto",
})
