-- ICE.MONITOR: CPU, RAM, disk, fan, battery
local hud = require("./hud.luau")

local BAT = "/sys/class/power_supply/BAT0/"
local FAN = "/proc/acpi/ibm/fan" -- ThinkPad ONLY

local host = (noctalia.readFile("/proc/sys/kernel/hostname") or "ice"):gsub("%s", ""):upper()
local files = {} -- latest sysfs reads, nil = unreadable

noctalia.setUpdateInterval(2000)

-- Sequential: the runtime allows ONLY 4 reads in flight
local function readAll(paths, done, i)
  i = i or 1
  if i > #paths then return done() end
  noctalia.readFileAsync(paths[i], function(text)
    files[paths[i]] = text
    readAll(paths, done, i + 1)
  end)
end

local function num(path)
  return tonumber((files[path] or ""):match("[%d%.]+"))
end

local function rows()
  local s = noctalia.systemStats() or {}
  local cpu, ram, swap = s.cpu or {}, s.ram or {}, s.swap or {}
  local out = {}
  local function add(name, value, status, extra, tone)
    table.insert(out, { hud.addr(), name, value, status, extra, tone = tone })
  end

  local st, tone = hud.level(cpu.usagePercent, 70, 90)
  add("CPU.LOAD", cpu.usagePercent and string.format("%.0f%%", cpu.usagePercent), st,
    cpu.freqMhz and string.format("%.1f GHz", cpu.freqMhz / 1000) or "", tone)

  st, tone = hud.level(cpu.tempC, 80, 95)
  add("CPU.TEMP", cpu.tempC and string.format("%.0fC", cpu.tempC), st,
    s.loadAvg and string.format("LA %.2f", s.loadAvg[1]) or "", tone)

  st, tone = hud.level(ram.usagePercent, 80, 92)
  add("RAM", ram.usedMb and hud.bytes(ram.usedMb * 1048576), st,
    ram.totalMb and ("of " .. hud.bytes(ram.totalMb * 1048576)) or "", tone)

  local swapPct = (swap.totalMb or 0) > 0 and swap.usedMb / swap.totalMb * 100 or nil
  st, tone = hud.level(swapPct, 50, 80)
  add("SWAP", swap.usedMb and hud.bytes(swap.usedMb * 1048576), swap.totalMb == 0 and "OFF" or st,
    (swap.totalMb or 0) > 0 and ("of " .. hud.bytes(swap.totalMb * 1048576)) or "", tone)

  local disk = noctalia.diskStats("/")
  st, tone = hud.level(disk and disk.usagePercent, 85, 95)
  add("DISK.ROOT", disk and string.format("%.0f%%", disk.usagePercent), st,
    disk and (hud.bytes(disk.availableBytes) .. " free") or "", tone)

  local fan = files[FAN] and tonumber(files[FAN]:match("speed:%s*(%d+)"))
  st, tone = hud.level(fan, 5000, 6500)
  add("FAN", fan and tostring(fan), fan == 0 and "IDLE" or st,
    files[FAN] and ("level " .. (files[FAN]:match("level:%s*(%S+)") or "?")) or "", tone)

  local cap = num(BAT .. "capacity")
  local state = (files[BAT .. "status"] or ""):gsub("\n", "")
  local watts = num(BAT .. "power_now")
  local words = { Charging = "CHRG", Discharging = "DRAIN", Full = "FULL", ["Not charging"] = "IDLE" }
  tone = nil
  if state == "Discharging" and cap then
    tone = cap <= 10 and "crit" or cap <= 20 and "warn" or nil
  end
  add("BATTERY", cap and string.format("%d%%", cap) or "N/A", words[state] or "N/A",
    watts and watts > 0 and string.format("%.1f W", watts / 1e6) or "AC", tone)

  return hud.markActive(out)
end

local function render()
  local L = hud.look()
  desktopWidget.render(hud.frame(L, {
    hud.header(L, "ICE.MONITOR", "VITALS", host),
    hud.rows(L, rows()),
  }))
end

-- Render AFTER reads: a fresh widget shows NO "N/A" flash
function update()
  readAll({ FAN, BAT .. "capacity", BAT .. "status", BAT .. "power_now" }, render)
end
