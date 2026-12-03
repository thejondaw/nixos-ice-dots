-- fork of pmason314/rss-feeds (MIT, Peter Mason): look settings and a cut-corner frame
local MAX_FEEDS = 5
local RETRY_MIN_MS = 15000
local RETRY_MAX_MS = 300000
local HANG_GUARD_MS = 60000      -- if a request never answers

noctalia.setUpdateInterval(15000) -- for retry timing only

local feeds = nil
local nextCycleAt = 0
local hoveredKey = nil

local function cfgInt(key, default, lo, hi)
  local v = tonumber(noctalia.getConfig(key)) or default
  return math.max(lo, math.min(hi, math.floor(v)))
end

local function cfgStr(key)
  return noctalia.string.trim(noctalia.getConfig(key) or "")
end

-- ---------- Text / XML helpers ----------

local ENTITIES = { lt = "<", gt = ">", quot = '"', apos = "'", nbsp = " ", amp = "&" }

local function codepoint(cp)
  local ok, ch = pcall(utf8.char, cp)
  return ok and ch or ""
end

local function decodeText(s)
  if not s then return "" end
  if s:find("[<&]") then                      -- fast path for plain text
    s = s:gsub("<!%[CDATA%[(.-)%]%]>", "%1")
    s = s:gsub("<[^>]*>", "")
    if s:find("&#", 1, true) then
      s = s:gsub("&#[xX](%x+);", function(h) return codepoint(tonumber(h, 16)) end)
      s = s:gsub("&#(%d+);", function(d) return codepoint(tonumber(d)) end)
    end
    s = s:gsub("&(%a+);", ENTITIES)
  end
  s = s:gsub("%s+", " ")
  return (s:match("^ ?(.-) ?$"))
end

local function parseFeed(body, limit, out)
  local tag = "item"
  if not body:find("<item[%s>]") and body:find("<entry[%s>]") then tag = "entry" end -- Atom

  local openPat = "<" .. tag .. "[%s>]"
  local closeStr = "</" .. tag .. ">"

  local firstEntry = body:find(openPat)
  local head = firstEntry and body:sub(1, firstEntry - 1) or body
  local title = decodeText(head:match("<title[^>]*>(.-)</title>"))

  local items = out.items
  local pos = 1
  while #items < limit do
    local s = body:find(openPat, pos)
    if not s then break end
    local _, e = body:find(closeStr, s, true)
    if not e then break end
    local chunk = body:sub(s, e)
    pos = e + 1

    local t = decodeText(chunk:match("<title[^>]*>(.-)</title>"))

    local link = chunk:match("<link>(.-)</link>")            -- RSS
    if not link then                                          -- Atom
      local lp = 1
      while true do
        local ls, le, attrs = chunk:find("<link%s([^>]*)>", lp)
        if not ls then break end
        lp = le + 1
        local rel  = attrs:match("rel=[\"']([^\"']*)[\"']")
        local href = attrs:match("href=[\"']([^\"']*)[\"']")
        if href and (not rel or rel == "alternate") then
          link = href
          break
        end
      end
    end
    if not link then link = chunk:match("<guid[^>]*>(.-)</guid>") end
    link = decodeText(link)

    if t ~= "" and link:find("^https?://") then
      items[#items + 1] = { title = t, link = link }
    end
  end
  return title
end

local function openLink(url)
  noctalia.runAsync({ "xdg-open", url })
end

-- ---------- Feed state ----------

local function buildFeeds()
  feeds = {}
  for i = 1, MAX_FEEDS do
    local url = cfgStr("feed_" .. i)
    if url ~= "" then
      table.insert(feeds, {
        url = url,
        custom = cfgStr("title_" .. i),   -- user-chosen title
        title = url,                      -- title from the feed itself
        items = {},
        status = "loading",
        err = nil,
        retryMs = 0,                      -- current backoff; 0 = healthy
        retryAt = nil,
        token = 0,
      })
    end
  end
end

local function displayTitle(feed)
  if feed.custom ~= "" then return feed.custom end
  return feed.title
end

-- ---------- Look (fork) ----------
-- A frame with the top-left and bottom-right corners cut, like the hyprcyber window plugin.
-- Built from boxes laid out edge to edge, so the translucent fill never overlaps itself:
--   top band:    [corner][top strip    ][right edge]
--   middle:      [left  ][content      ][right edge]
--   bottom band: [left  ][bottom strip ][corner]
-- Each corner is a staircase of 1px rows: no rotation, so it draws the same at any scale.

local SQRT2 = math.sqrt(2)
local SEGMENT = 12 -- px per gradient step along the border

local function cfgNum(key, default, lo, hi)
  local v = tonumber(noctalia.getConfig(key)) or default
  return math.max(lo, math.min(hi, v))
end

-- color setting -> "#rrggbb" (a palette role name is resolved too)
local function hexOf(value, fallback)
  value = noctalia.string.trim(value or "")
  if value:match("^#%x%x%x%x%x%x") then return value:sub(1, 7) end
  return noctalia.getColor(value) or fallback
end

local function rgb(hex)
  return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
end

local function mix(a, b, t)
  local r1, g1, b1 = rgb(a)
  local r2, g2, b2 = rgb(b)
  local function m(x, y) return math.floor(x + (y - x) * t + 0.5) end
  return string.format("#%02x%02x%02x", m(r1, r2), m(g1, g2), m(b1, b2))
end

local function look()
  local L = {
    w = math.floor(cfgNum("width", 380, 200, 1200)),
    h = math.floor(cfgNum("height", 460, 150, 1600)),
    c = math.floor(cfgNum("corner_size", 24, 0, 80)),
    b = math.floor(cfgNum("border_width", 2, 0, 8)),
    font = cfgStr("font_family"),
    titleSize = cfgInt("title_font_size", 15, 8, 40),
    newsSize = cfgInt("news_font_size", 13, 8, 40),
    title = hexOf(noctalia.getConfig("title_color"), "#C4A82E"),
    news = hexOf(noctalia.getConfig("news_color"), "#B6B1B1"),
    border1 = hexOf(noctalia.getConfig("border_color_1"), "#C4A82E"),
    border2 = hexOf(noctalia.getConfig("border_color_2"), "#D14358"),
  }
  local alpha = math.floor(cfgNum("background_opacity", 0.75, 0, 1) * 255 + 0.5)
  L.bg = hexOf(noctalia.getConfig("background_color"), "#0C1017") .. string.format("%02x", alpha)
  L.c = math.min(L.c, math.floor(math.min(L.w, L.h) / 2))
  return L
end

-- border color at a point: two-color gradient from the top-left to the bottom-right
local function borderAt(L, x, y)
  return mix(L.border1, L.border2, (x + y) / (L.w + L.h))
end

-- a border line split into gradient steps; horizontal from (x, y) or vertical
local function edge(L, x, y, length, horizontal)
  local n = math.max(1, math.ceil(length / SEGMENT))
  local segs = {}
  for i = 0, n - 1 do
    local p = (i + 0.5) * length / n
    local cx, cy = x, y
    if horizontal then cx = x + p else cy = y + p end
    table.insert(segs, ui.box({ flexGrow = 1, fill = borderAt(L, cx, cy) }))
  end
  if horizontal then
    return ui.row({ width = length, height = L.b, gap = 0 }, segs)
  end
  return ui.column({ width = L.b, height = length, gap = 0 }, segs)
end

-- cut corner: 1px rows, each [empty][border][fill] ("tl") or [fill][border][empty] ("br")
local function corner(L, which)
  local c = L.c
  local d = L.b > 0 and math.max(1, math.floor(L.b * SQRT2 + 0.5)) or 0 -- diagonal line as thick as the edges
  local rows = {}
  for i = 0, c - 1 do
    local empty = which == "tl" and (c - 1 - i) or i
    local line = math.min(d, c - empty)
    local fill = c - empty - line
    local y = which == "tl" and i or L.h - c + i
    local x = which == "tl" and empty or L.w - c + fill
    local parts = {
      { empty, nil },
      { line, borderAt(L, x, y) },
      { fill, L.bg },
    }
    if which == "br" then parts = { parts[3], parts[2], parts[1] } end
    local kids = {}
    for _, part in ipairs(parts) do
      if part[1] > 0 then
        table.insert(kids, ui.box({ width = part[1], height = 1, fill = part[2] or "#00000000" }))
      end
    end
    table.insert(rows, ui.row({ width = c, height = 1, gap = 0 }, kids))
  end
  return ui.column({ width = c, height = c, gap = 0 }, rows)
end

local function frame(L, content)
  local w, h, c, b = L.w, L.h, L.c, L.b
  local midH = h - 2 * c
  local function add(list, node) if node then table.insert(list, node) end end
  local function line(...) return b > 0 and edge(L, ...) or nil end

  local top = { corner(L, "tl") }
  add(top, ui.column({ flexGrow = 1, height = c, gap = 0, fill = L.bg }, { line(c, 0, w - c - b, true) }))
  add(top, line(w - b, 0, c, false))

  local middle = {}
  add(middle, line(0, c, midH, false))
  add(middle, ui.column({ flexGrow = 1, height = midH, gap = 0, fill = L.bg, clip = true, paddingH = 10 }, { content }))
  add(middle, line(w - b, c, midH, false))

  local bottom = {}
  add(bottom, line(0, h - c, c, false))
  add(bottom, ui.column({ flexGrow = 1, height = c, gap = 0, fill = L.bg, justify = "end" }, { line(b, h - b, w - c - b, true) }))
  add(bottom, corner(L, "br"))

  return ui.column({ width = w, height = h, gap = 0 }, {
    ui.row({ height = c, gap = 0 }, top),
    ui.row({ height = midH, gap = 0 }, middle),
    ui.row({ height = c, gap = 0 }, bottom),
  })
end

-- ---------- Rendering ----------

local render

local function renderSoon()
  -- render on the next frame: the http callback alone stays within its CPU budget
  desktopWidget.setNeedsFrameTick(true)
end

function onFrameTick(_)
  desktopWidget.setNeedsFrameTick(false)
  render()
end

render = function()
  local L = look()
  local textWidth = L.w - 2 * L.b - 20 - 12 -- frame, content padding, row padding
  local font = L.font ~= "" and L.font or nil
  local sections = {}

  if feeds == nil or #feeds == 0 then
    table.insert(sections, ui.label({ text = "No feeds configured", fontWeight = "bold", fontFamily = font, color = L.title }))
    table.insert(sections, ui.button({
      text = "Open settings", variant = "primary", controlSize = "sm",
      onClick = function() noctalia.openSettings() end,
    }))
  end

  for fi, feed in ipairs(feeds or {}) do
    local rows = {
      ui.row({ key = "hr" .. fi, paddingH = 6, paddingV = 4 }, {
        ui.label({
          text = displayTitle(feed), fontSize = L.titleSize, fontWeight = "bold", fontFamily = font,
          color = L.title, maxWidth = textWidth, maxLines = 1,
        }),
      }),
    }

    if feed.status == "error" and #feed.items == 0 then
      table.insert(rows, ui.row({ key = "er" .. fi, paddingH = 6 }, {
        ui.label({
          text = "Couldn't load feed (" .. (feed.err or "error") .. ") — retrying",
          color = "error", fontSize = 12, fontFamily = font, maxWidth = textWidth, maxLines = 5,
        }),
      }))
    elseif feed.status == "loading" and #feed.items == 0 then
      table.insert(rows, ui.row({ key = "lr" .. fi, paddingH = 6 }, {
        ui.label({ text = "Loading…", color = L.news, fontSize = 12, fontFamily = font }),
      }))
    end

    for ii, item in ipairs(feed.items) do
      local key = "i" .. fi .. "-" .. ii
      local hovered = (hoveredKey == key)

      if ii > 1 then
        table.insert(rows, ui.separator({
          key = "sep" .. key, thickness = 1, spacing = 0, color = L.news .. "1f",
        }))
      end

      table.insert(rows, ui.row({
        key = key, paddingH = 6, paddingV = 5, radius = 0,
        fill = hovered and (L.title .. "2e") or "#00000000",
        onClick = function() openLink(item.link) end,
        onHover = function(state)
          local newKey = hoveredKey
          if state == "true" then
            newKey = key
          elseif hoveredKey == key then
            newKey = nil
          end
          if newKey ~= hoveredKey then
            hoveredKey = newKey
            render()
          end
        end,
      }, {
        ui.label({
          text = item.title, fontSize = L.newsSize, fontFamily = font, maxWidth = textWidth, maxLines = 2,
          color = hovered and L.title or L.news,
        }),
      }))
    end

    table.insert(sections, ui.column({ key = "f" .. fi, gap = 0 }, rows))
    if fi < #feeds then
      table.insert(sections, ui.separator({ key = "fs" .. fi, spacing = 4, color = L.news .. "33" }))
    end
  end

  desktopWidget.render(frame(L, ui.column({ gap = 10, paddingV = 4 }, sections)))
end

-- ---------- Feed fetching ----------

local function fetchFeed(feed)
  feed.token = feed.token + 1
  local myToken = feed.token
  local limit = cfgInt("items_per_feed", 5, 1, 15)

  feed.status = "loading"
  feed.err = nil
  feed.retryAt = noctalia.nowMs() + HANG_GUARD_MS

  noctalia.http({
    url = feed.url,
    follow_redirects = true,
    headers = {
      "User-Agent: noctalia-rss-feeds/1.0",
      "Accept: application/rss+xml, application/atom+xml, application/xml, text/xml, */*",
    },
  }, function(res)
    if myToken ~= feed.token then return end

    local failed = true
    if res and res.ok and res.status >= 200 and res.status < 300 then
      local out = { items = {} }
      local ok, title = pcall(parseFeed, res.body or "", limit, out)
      if #out.items > 0 then
        -- Keep whatever was parsed, even if parsing errored out
        if ok and title ~= "" then feed.title = title end
        feed.items = out.items
        feed.status = "ok"
        failed = false
      elseif not ok then
        feed.status = "error"
        feed.err = "parse error: " .. tostring(title)
      else
        feed.status = "error"
        feed.err = "no entries found, limit " .. limit .. ", body " .. #(res.body or "") .. " bytes"
      end
    else
      feed.status = "error"
      feed.err = (res and res.status and res.status > 0) and ("HTTP " .. res.status) or "network error"
    end

    if failed then
      feed.retryMs = math.min(math.max(feed.retryMs * 2, RETRY_MIN_MS), RETRY_MAX_MS)
      feed.retryAt = noctalia.nowMs() + feed.retryMs
    else
      feed.retryMs = 0
      feed.retryAt = nil
    end
    renderSoon()
  end)
end

local function refreshAll()
  local interval = cfgInt("refresh_minutes", 30, 5, 1440) * 60 * 1000
  nextCycleAt = noctalia.nowMs() + interval
  for _, feed in ipairs(feeds) do fetchFeed(feed) end
end

function update()
  if feeds == nil then
    buildFeeds()
    render()
  end
  local now = noctalia.nowMs()
  if now >= nextCycleAt then
    refreshAll()
  else
    for _, feed in ipairs(feeds) do
      if feed.retryAt and now >= feed.retryAt then fetchFeed(feed) end
    end
  end
end

function onIpc(event, payload)
  if event == "refresh" then
    if feeds == nil then buildFeeds() end
    refreshAll()
    render()
  end
end
