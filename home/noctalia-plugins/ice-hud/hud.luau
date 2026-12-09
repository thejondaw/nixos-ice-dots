-- Shared look of the three panels: home/stickers GIFs, but with live rows
local M = {}

local ARM, THICK = 14, 3 -- corner bracket: arm length, thickness
local COLS = { 6, 9, 7, 6 } -- column widths in chars; the 5th takes the rest
local BG = "#0E0A0E"

local function clamp(v, lo, hi)
  return math.max(lo, math.min(hi, math.floor(tonumber(v) or lo)))
end

local function rgb(h)
  return tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16)
end

local function mix(a, b, t)
  local r1, g1, b1 = rgb(a)
  local r2, g2, b2 = rgb(b)
  local function m(x, y) return math.floor(x + (y - x) * t + 0.5) end
  return string.format("#%02x%02x%02x", m(r1, r2), m(g1, g2), m(b1, b2))
end

function M.look()
  local red = noctalia.getColor("secondary") or "#D14358"
  return {
    w = clamp(noctalia.getConfig("width") or 340, 240, 900),
    size = clamp(noctalia.getConfig("font_size") or 11, 8, 24),
    font = "monospace",
    red = red,
    gold = noctalia.getColor("primary") or "#C4A82E",
    crit = "#FF6058",
    white = "#E8E8E8",
    dim = mix(red, BG, 0.4),
    line = mix(red, BG, 0.6),
    head = mix(red, BG, 0.82),
    bg = BG .. "e6",
  }
end

-- Thresholds: value -> status word + row tone
function M.level(v, warn, crit)
  if v == nil then return "N/A", nil end
  if v >= crit then return "CRIT", "crit" end
  if v >= warn then return "WARN", "warn" end
  return "OK", nil
end

function M.addr()
  return string.format("0x%04X", math.random(0, 0xFFFF))
end

function M.bytes(b)
  if b == nil then return "N/A" end
  local units = { "B", "K", "M", "G", "T" }
  local i = 1
  while b >= 1024 and i < #units do
    b = b / 1024
    i = i + 1
  end
  return string.format(i == 1 and "%.0f%s" or "%.1f%s", b, units[i])
end

local function bar(w, h, c)
  return ui.box({ width = w, height = h, fill = c })
end

local function hEdge(L, top)
  local line = ui.column({ flexGrow = 1, height = THICK, gap = 0, justify = top and "start" or "end" }, {
    ui.box({ height = 1, fill = L.line }),
  })
  return ui.row({ height = THICK, gap = 0 }, { bar(ARM, THICK, L.red), line, bar(ARM, THICK, L.red) })
end

local function vEdge(L, left)
  local line = ui.row({ flexGrow = 1, width = THICK, gap = 0, justify = left and "start" or "end" }, {
    ui.box({ width = 1, fill = L.line }),
  })
  return ui.column({ width = THICK, gap = 0 }, { bar(THICK, ARM - THICK, L.red), line, bar(THICK, ARM - THICK, L.red) })
end

function M.header(L, title, sub, right)
  local function label(text, size, color, bold)
    return ui.label({ text = text, fontSize = size, color = color, fontFamily = L.font, fontWeight = bold and "bold" or nil, maxLines = 1 })
  end
  return ui.row({ paddingH = 10, paddingV = 5, gap = 8, fill = L.head, align = "center" }, {
    label(title .. " //", L.size + 3, L.red, true),
    label(sub, L.size + 1, L.dim),
    ui.spacer({ flexGrow = 1 }),
    label(right, L.size + 1, L.gold),
  })
end

-- rows: { addr, name, value, status, extra, tone = nil|"warn"|"crit"|"live" }
function M.rows(L, rows)
  local cw = L.size * 0.62 -- monospace advance
  local gap = math.floor(cw * 0.8 + 0.5)
  local rest = M.inner(L) - 4 * gap
  local widths = {}
  for c, n in ipairs(COLS) do
    widths[c] = math.floor(n * cw + 0.5)
    rest = rest - widths[c]
  end
  local tones = { crit = L.crit, warn = L.gold, live = L.white }
  local list = {}
  for i, r in ipairs(rows) do
    local cells = {}
    for c = 1, 5 do
      local w = widths[c] or rest
      -- Fixed cell: label ignores width, a row does NOT
      cells[c] = ui.row({ width = w, gap = 0 }, {
        ui.label({
          text = tostring(r[c] or ""), fontSize = L.size, fontFamily = L.font, maxLines = 1,
          color = tones[r.tone] or L.dim, maxWidth = w,
        }),
      })
    end
    list[i] = ui.row({ key = "r" .. i, gap = gap }, cells)
  end
  return ui.column({ paddingH = 10, paddingV = 8, gap = math.floor(L.size * 0.55 + 0.5) }, list)
end

-- Decor: white row walks top to bottom, one step a minute; warnings keep their color
-- From the clock, NOT a counter: widgets are rebuilt on every empty workspace
local STEP_MS = 60000

function M.markActive(rows)
  if #rows == 0 then return rows end
  local active = math.floor(noctalia.nowMs() / STEP_MS) % #rows + 1
  local out = {}
  for i, r in ipairs(rows) do
    out[i] = r
    if i == active and r.tone == nil then
      out[i] = table.clone(r) -- Copy: callers keep their rows untouched
      out[i].tone = "live"
    end
  end
  return out
end

-- Width inside the frame and content padding
function M.inner(L)
  return L.w - 2 * THICK - 20
end

function M.frame(L, kids)
  return ui.column({ width = L.w, gap = 0, fill = L.bg }, {
    hEdge(L, true),
    ui.row({ gap = 0 }, { vEdge(L, true), ui.column({ flexGrow = 1, gap = 0 }, kids), vEdge(L, false) }),
    hEdge(L, false),
  })
end

return M
