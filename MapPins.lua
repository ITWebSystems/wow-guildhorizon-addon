-- Markierungen der Gildenmitglieder auf der Weltkarte. Zeigt nur Mitglieder, die ihre Position selbst geteilt haben
-- (Members.seen, nur Arbeitsspeicher, hoechstens 15 Minuten alt). Eigene Position zeichnet der Client selbst.
-- UNVERIFIED im Forever-Client: Probe 2026-11-29 hat WorldMapFrame, GetMapID, GetCanvas, ScrollContainer.GetCanvasScale und
-- C_Map.GetWorldPosFromMapPos/GetMapPosFromWorldPos als vorhanden gemeldet, ihr Verhalten ist ungeprueft.
-- Die Markierungen haengen als Kindrahmen an der Kartenflaeche (WorldMapFrame:GetCanvas()); ein 0,5-s-Takt am Rahmen laeuft nur,
-- solange die Karte sichtbar ist. Ohne WorldMapFrame passiert nichts (kein Fehler).
local _, ns = ...
local P = {}
ns.MapPins = P

P.MAX_AGE = 900          -- s: aeltere Positionen werden nicht gezeichnet
P.POOL = 60
P.SIZE = 13

local function xyOf(obj)
  if type(obj) ~= "table" then return nil end
  local x, y
  if type(obj.GetXY) == "function" then
    local ok, gx, gy = pcall(obj.GetXY, obj)
    if ok then x, y = gx, gy end
  end
  if x == nil then x, y = obj.x, obj.y end
  if type(x) == "number" and type(y) == "number" and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
  return nil
end

-- Karte `from` (x,y) -> Karte `to`; nil, wenn die Umrechnung nicht moeglich ist oder ausserhalb der Karte liegt
function P.Convert(from, x, y, to)
  local mk = ns.api("CreateVector2D")
  local vec
  if type(mk) == "function" then
    local ok, v = pcall(mk, x, y)
    vec = ok and v or nil
  end
  vec = vec or { x = x, y = y }
  local ok, cont, wpos = ns.call("C_Map.GetWorldPosFromMapPos", from, vec)
  if not ok or cont == nil or wpos == nil then return nil end
  local ok2, m, pos = ns.call("C_Map.GetMapPosFromWorldPos", cont, wpos, to)
  if not ok2 then return nil end
  if m ~= nil and m ~= to and type(m) == "number" then return nil end
  return xyOf(pos)
end

-- Liste { name, x, y, class, level, at, map } fuer die angezeigte Karte
function P.PinsFor(mapID)
  local out = {}
  local M = ns.Members
  if not (M and type(mapID) == "number" and ns.Active()) then return out end
  local now = ns.now()
  local classOf = {}
  local roster = ns.state and ns.state.roster and ns.state.roster.entries
  for _, r in ipairs(roster or {}) do if r.name then classOf[r.name] = r end end
  for name, e in pairs(M.seen) do
    if e.map and e.x and e.y and (now - (e.at or 0)) <= P.MAX_AGE then
      local x, y = e.x, e.y
      if e.map ~= mapID then x, y = P.Convert(e.map, e.x, e.y, mapID) end
      if x then
        local r = classOf[name]
        out[#out + 1] = { name = name, x = x, y = y, class = r and r.class_token, level = e.level or (r and r.level), at = e.at, map = e.map, zone = M.MapName(e.map) }
      end
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

function P.Enabled()
  local s = GuildHorizonDB and GuildHorizonDB.settings
  return not (s and s.map_pins == false) and ns.Active() and ns.Members ~= nil and ns.Members.SyncOn()
end

local st = { pins = {}, tries = 0, nextTry = 0 }
P.state = st

local function hideAll()
  for _, f in ipairs(st.pins) do f:Hide() end
  st.shown = 0
end

local function tipShow(f, e)
  local tip = ns.api("GameTooltip")
  if type(tip) ~= "table" then return end
  pcall(function()
    tip:SetOwner(f, "ANCHOR_RIGHT")
    local cc = ns.UI and ns.UI.CLASS_COLORS and e.class and ns.UI.CLASS_COLORS[e.class]
    if cc then tip:AddLine(e.name, cc[1], cc[2], cc[3]) else tip:AddLine(e.name, 1, 0.82, 0.3) end
    if e.level then tip:AddLine("Stufe " .. e.level, 0.9, 0.9, 0.9) end
    local xy = ns.Members.FormatXY(e.x, e.y)
    if xy then tip:AddLine(xy, 0.9, 0.9, 0.9) end
    if ns.UI and ns.UI.ago then tip:AddLine("GuildHorizon · " .. ns.UI.ago(math.max(0, ns.now() - (e.at or 0))), 0.6, 0.6, 0.6) end
    tip:Show()
  end)
end
local function tipHide()
  local tip = ns.api("GameTooltip")
  if type(tip) == "table" then pcall(function() tip:Hide() end) end
end

local function newPin(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(P.SIZE, P.SIZE)
  f.bg = f:CreateTexture(nil, "OVERLAY"); f.bg:SetAllPoints(f)
  if f.bg.SetColorTexture then f.bg:SetColorTexture(0, 0, 0, 0.85) end
  f.dot = f:CreateTexture(nil, "OVERLAY"); f.dot:SetSize(P.SIZE - 4, P.SIZE - 4); f.dot:SetPoint("CENTER", f, "CENTER", 0, 0)
  f:EnableMouse(true)
  f:SetScript("OnEnter", function(self) if self.entry then tipShow(self, self.entry) end end)
  f:SetScript("OnLeave", tipHide)
  return f
end

-- Zeichnet die Markierungen fuer die gerade angezeigte Karte neu
function P.Refresh()
  local wm = st.wm
  if not (wm and st.container) then return end
  if not P.Enabled() then hideAll(); return end
  local ok, mapID = pcall(wm.GetMapID, wm)
  if not ok or type(mapID) ~= "number" then hideAll(); return end
  local canvas = st.canvas
  local okw, cw = pcall(canvas.GetWidth, canvas)
  local okh, ch = pcall(canvas.GetHeight, canvas)
  if not (okw and okh and type(cw) == "number" and type(ch) == "number" and cw > 0 and ch > 0) then hideAll(); return end
  local scale = 1
  local sc = st.scroll
  if sc and type(sc.GetCanvasScale) == "function" then
    local oks, v = pcall(sc.GetCanvasScale, sc)
    if oks and type(v) == "number" and v > 0 then scale = v end
  end
  local pinScale = 1 / scale
  local list = P.PinsFor(mapID)
  local n = math.min(#list, P.POOL)
  for i = 1, n do
    local f = st.pins[i]
    if not f then f = newPin(st.container); st.pins[i] = f end
    local e = list[i]
    f.entry = e
    f:SetScale(pinScale)
    f:ClearAllPoints()
    f:SetPoint("CENTER", canvas, "TOPLEFT", e.x * cw / pinScale, -e.y * ch / pinScale)
    local cc = ns.UI and ns.UI.CLASS_COLORS and e.class and ns.UI.CLASS_COLORS[e.class] or { 1, 0.82, 0.3 }
    if f.dot.SetColorTexture then f.dot:SetColorTexture(cc[1], cc[2], cc[3], 1) end
    f:Show()
  end
  for i = n + 1, #st.pins do st.pins[i]:Hide() end
  st.shown = n
end

-- Rahmen an die Kartenflaeche haengen; false, wenn die Weltkarte (noch) nicht bereitsteht
function P.Setup()
  if st.container then return true end
  local wm = ns.api("WorldMapFrame")
  if type(wm) ~= "table" or type(wm.GetCanvas) ~= "function" or type(wm.GetMapID) ~= "function" then return false end
  local ok, canvas = pcall(wm.GetCanvas, wm)
  if not ok or type(canvas) ~= "table" then return false end
  local c = CreateFrame("Frame", nil, canvas)
  c:SetAllPoints(canvas)
  pcall(c.SetFrameLevel, c, (canvas.GetFrameLevel and canvas:GetFrameLevel() or 1) + 40)
  st.wm, st.canvas, st.container = wm, canvas, c
  st.scroll = wm.ScrollContainer
  local acc = 0
  c:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + (elapsed or 0)
    if acc < 0.5 then return end
    acc = 0
    local okr, err = pcall(P.Refresh)
    if not okr then st.lastError = tostring(err) end
  end)
  c:SetScript("OnShow", function() pcall(P.Refresh) end)
  return true
end

-- vom Ticker (1 s) aufgerufen: bis zu 5 Versuche, die Weltkarte zu finden
function P.Tick(now)
  if st.container or st.tries >= 5 or now < st.nextTry then return end
  st.tries = st.tries + 1
  st.nextTry = now + 10
  P.Setup()
end
