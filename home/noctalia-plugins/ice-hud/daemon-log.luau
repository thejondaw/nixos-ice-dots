-- DAEMON.LOG: last warnings and errors from the system journal, live
local hud = require("./hud.luau")

local MAX = 7
local PRIO = { [0] = "EMERG", "ALERT", "CRIT", "ERR", "WARN" }

local entries = {}
local started = false

local function render()
  local L = hud.look()
  local rows = {}
  for i, e in ipairs(entries) do rows[i] = e end
  if #rows == 0 then rows[1] = { "0x0000", "JOURNAL", "--:--", "IDLE", "no warnings" } end
  desktopWidget.render(hud.frame(L, {
    hud.header(L, "DAEMON.LOG", "JOURNAL", started and "LIVE" or "OFF"),
    hud.rows(L, hud.markActive(rows)),
  }))
end

local function onLine(line)
  local e = noctalia.json.decode(line)
  if type(e) ~= "table" then return end
  local prio = tonumber(e.PRIORITY) or 4
  local msg = type(e.MESSAGE) == "string" and e.MESSAGE:gsub("%s+", " ") or "<binary>"
  local ts = tonumber(e.__REALTIME_TIMESTAMP)
  table.insert(entries, {
    string.format("0x%04X", (tonumber(e._PID) or 0) % 0x10000),
    tostring(e.SYSLOG_IDENTIFIER or e._COMM or "kernel"):upper(),
    ts and os.date("%H:%M", math.floor(ts / 1e6)) or "--:--",
    PRIO[prio] or "WARN",
    msg,
    tone = prio <= 3 and "crit" or nil,
  })
  while #entries > MAX do table.remove(entries, 1) end
  -- Render next frame: keeps the stream callback cheap when lines burst
  desktopWidget.setNeedsFrameTick(true)
end

function onFrameTick(_)
  desktopWidget.setNeedsFrameTick(false)
  render()
end

-- Follows the journal: no polling, rows arrive as they are logged
started = noctalia.runStream(
  "journalctl -p 4 -n " .. MAX .. " -f -q -o json --no-pager"
    .. " --output-fields=SYSLOG_IDENTIFIER,_COMM,PRIORITY,MESSAGE,_PID",
  onLine
)
render()

-- Stream renders ONLY on new lines; this moves the white row
noctalia.setUpdateInterval(5000)
function update()
  render()
end
