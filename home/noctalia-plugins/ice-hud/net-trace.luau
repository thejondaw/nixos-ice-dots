-- NET.TRACE: Mullvad tunnel, link, per-interface traffic + RX/TX graph
local hud = require("./hud.luau")

local SLOW_EVERY = 5 -- mullvad + nmcli: every 5th update ONLY

noctalia.setUpdateInterval(2000)

-- Widget is rebuilt on every empty workspace: start from last known state, NOT "DOWN"
local vpn = noctalia.state.get("vpn") or {}
local wifi = noctalia.state.get("wifi") or ""
local tick = 0
local render

-- Plain fields ONLY: state rejects JSON null
local function parseVpn(r)
  local j = r.exitCode == 0 and noctalia.json.decode(r.stdout) or nil
  if type(j) ~= "table" then return { state = "n/a" } end
  local d = type(j.details) == "table" and j.details or {}
  local loc = type(d.location) == "table" and d.location or {}
  local ep = type(d.endpoint) == "table" and d.endpoint or {}
  local v = { state = tostring(j.state or "n/a") }
  for _, k in ipairs({ "hostname", "country", "city", "ipv4" }) do
    if type(loc[k]) == "string" then v[k] = loc[k] end
  end
  v.exitIp = loc.mullvad_exit_ip == true
  v.protocol = type(ep.protocol) == "string" and ep.protocol or nil
  for _, f in ipairs(type(d.feature_indicators) == "table" and d.feature_indicators or {}) do
    if type(f) == "string" then v[f] = true end
  end
  return v
end

local function slow()
  noctalia.runAsync({ "mullvad", "status", "--json" }, function(r)
    vpn = parseVpn(r)
    noctalia.state.set("vpn", vpn)
    render()
  end)
  noctalia.runAsync({ "nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device" }, function(r)
    wifi = ""
    for line in (r.stdout or ""):gmatch("[^\n]+") do
      local name = line:match("^wifi:connected:(.+)$")
      if name then wifi = name:gsub("\\:", ":") end
    end
    noctalia.state.set("wifi", wifi)
    render()
  end)
end

local function normalized(list, peak)
  local out = {}
  for i, v in ipairs(list) do out[i] = v / peak end
  return out
end

local function rows(net)
  local out = {}
  local function add(name, value, status, extra, tone)
    table.insert(out, { hud.addr(), name, value, status, extra, tone = tone })
  end

  local up = vpn.state == "connected"
  add("TUNNEL", up and "WG/" .. (vpn.protocol or "?"):upper() or (vpn.state or "n/a"):upper(),
    up and (vpn.LockdownMode and "LOCKED" or "OK") or "DOWN", vpn.hostname or "", not up and "crit" or nil)
  add("EXIT", up and (vpn.country or "?") or "--", up and "OK" or "N/A", up and vpn.city or "")
  add("IP.V4", up and "PUBLIC" or "--", up and vpn.exitIp and "PASS" or "N/A", up and vpn.ipv4 or "")
  add("QUANTUM", vpn.QuantumResistance and "ON" or "OFF", vpn.QuantumResistance and "OK" or "WARN",
    vpn.DnsContentBlockers and "DNS.BLOCK" or "", up and not vpn.QuantumResistance and "warn" or nil)
  add("LINK", wifi ~= "" and "WIFI" or "--", wifi ~= "" and "ACK" or "IDLE", wifi)

  -- Tunnel first, then physical links; loopback and p2p skipped
  local names = {}
  for name in pairs(net.interfaces or {}) do
    if name ~= "lo" and not name:match("^p2p") then table.insert(names, name) end
  end
  table.sort(names, function(a, b)
    local wa, wb = a:match("^wg") ~= nil, b:match("^wg") ~= nil
    if wa ~= wb then return wa end
    return a < b
  end)
  for _, name in ipairs(names) do
    local i = net.interfaces[name]
    local r, t = i.rxBytesPerSec or 0, i.txBytesPerSec or 0
    add(name:upper(), hud.bytes(r) .. "/s", (r + t) < 1024 and "IDLE" or "PKT", "TX " .. hud.bytes(t) .. "/s")
  end
  return hud.markActive(out)
end

render = function()
  local net = (noctalia.systemStats() or {}).net or {}
  local hist = noctalia.state.get("net") or { rx = {}, tx = {} } -- from net-history service
  local peak = 1024
  for i = 1, #hist.rx do peak = math.max(peak, hist.rx[i], hist.tx[i]) end

  local L = hud.look()
  local relay = vpn.state == "connected" and vpn.hostname and vpn.hostname:match("^%a+%-%a+")
  desktopWidget.render(hud.frame(L, {
    hud.header(L, "NET.TRACE", "ROUTE", (relay or "OFFLINE"):upper()),
    hud.rows(L, rows(net)),
    ui.column({ paddingH = 10, paddingV = 6, gap = 0 }, {
      -- Graph takes roles, NOT hex
      ui.graph({
        values = normalized(hist.rx, peak), values2 = normalized(hist.tx, peak),
        color = "secondary", color2 = "primary", lineWidth = 1.5, fillOpacity = 0.15,
        width = hud.inner(L), height = L.size * 4,
      }),
    }),
  }))
end

function update()
  if tick % SLOW_EVERY == 0 then slow() end
  tick = tick + 1
  render()
end
