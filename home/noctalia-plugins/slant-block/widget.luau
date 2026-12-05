-- A filled bar block with slanted ("/") edges and optional // stripes.
-- The slanted parts are columns 1px wide, each made of a few stacked boxes:
-- the bar has no polygon primitive, and boxes need no rotation.

local TRANSPARENT = "#00000000"

local function num(key, default, lo, hi)
  local v = tonumber(noctalia.getConfig(key)) or default
  return math.floor(math.max(lo, math.min(hi, v)))
end

local function str(key, default)
  local v = noctalia.getConfig(key)
  if type(v) ~= "string" or v == "" then return default end
  return v
end

-- color setting: "#rrggbb[aa]" as is, a palette role name resolved
local function color(key, default)
  local v = str(key, default)
  if v:match("^#%x%x%x%x%x%x") then return v end
  return noctalia.getColor(v) or default
end

-- one 1px column: walk its rows, stack a box for each run of the same color
local function column(h, colorAt)
  local boxes, runColor, runLen = {}, nil, 0
  local function flush()
    if runLen > 0 then
      table.insert(boxes, ui.box({ width = 1, height = runLen, fill = runColor or TRANSPARENT }))
    end
  end
  for y = 0, h - 1 do
    local c = colorAt(y + 0.5)
    if c ~= runColor then
      flush()
      runColor, runLen = c, 0
    end
    runLen = runLen + 1
  end
  flush()
  return ui.column({ width = 1, height = h, gap = 0 }, boxes)
end

-- a strip of `width` columns; colorAt(x, y) gives a color or nil for empty
local function strip(width, h, colorAt)
  local cols = {}
  for x = 0, width - 1 do
    table.insert(cols, column(h, function(y) return colorAt(x + 0.5, y) end))
  end
  return ui.row({ width = width, height = h, gap = 0 }, cols)
end

local function render()
  local h = num("height", 22, 8, 80)
  local s = num("slant_width", 10, 0, 60)
  local pad = num("padding", 10, 0, 60)
  local n = num("stripes", 2, 0, 6)
  local w = num("stripe_width", 4, 1, 20)
  local gap = w -- space between stripes, as wide as a stripe
  local slant = str("slant", "right")
  local fill = color("fill", "#D14358")
  local stripeColor = color("stripe_color", "#D14358")

  -- the "/" line at row y: x = c - s * y / h
  local function line(c, y) return c - s * y / h end

  local stripesRight = (slant == "right" or slant == "both") and n or 0
  local stripesLeft = slant == "left" and n or 0
  local parts = {}

  if (slant == "left" or slant == "both") and s > 0 then
    local W = s + stripesLeft * (gap + w)
    table.insert(parts, strip(W, h, function(x, y)
      local edge = line(W, y)
      if x >= edge then return fill end
      for k = 0, stripesLeft - 1 do
        local right = edge - gap - k * (w + gap)
        if x < right and x >= right - w then return stripeColor end
      end
      return nil
    end))
  end

  table.insert(parts, ui.row({ height = h, paddingH = pad, gap = 0, fill = fill, align = "center", justify = "center" }, {
    ui.label({
      text = str("text", "\u{F313}"),
      fontFamily = str("font_family", "GeistMono Nerd Font"),
      fontSize = num("font_size", 16, 6, 40),
      color = color("foreground", "#0C1017"),
    }),
  }))

  if (slant == "right" or slant == "both") and s > 0 then
    local W = s + stripesRight * (gap + w)
    table.insert(parts, strip(W, h, function(x, y)
      local edge = line(s, y)
      if x < edge then return fill end
      for k = 0, stripesRight - 1 do
        local left = edge + gap + k * (w + gap)
        if x >= left and x < left + w then return stripeColor end
      end
      return nil
    end))
  end

  -- translateX only moves the drawing, the bar keeps its own layout and gaps
  local shift = num("offset_x", 0, -100, 100)
  barWidget.render(ui.row({ height = h, gap = 0, align = "center", translateX = shift }, parts))
end

function onConfigChanged()
  render()
end

render()
