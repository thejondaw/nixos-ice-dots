-- Traffic history for NET.TRACE graph: desktop widgets are rebuilt on EVERY empty workspace
local HISTORY = 60 -- samples, 2 s each = 2 min

local rx, tx = {}, {}

noctalia.setUpdateInterval(2000)

local function push(list, v)
  table.insert(list, v)
  if #list > HISTORY then table.remove(list, 1) end
end

function update()
  local net = (noctalia.systemStats() or {}).net or {}
  push(rx, net.rxBytesPerSec or 0)
  push(tx, net.txBytesPerSec or 0)
  noctalia.state.set("net", { rx = rx, tx = tx })
end
