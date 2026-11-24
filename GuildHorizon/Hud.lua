-- Einblendungen ausserhalb des Hauptfensters: Erfolgs-Banner und Live-Wuerfel-Feed. Beide sind frei verschiebbar
-- (Einstellungen > Banner & Feed > "Anzeigen verschieben", oder /gh hud), einzeln abschaltbar, der Sound ebenfalls.
-- Positionen liegen in GuildHorizonDB.hud (nicht im Snapshot). UNVERIFIED im Client: Darstellung, PlaySound-Kennung.
local _, ns = ...

local Hud = {}
ns.Hud = Hud

-- { Ankerpunkt, Bezugspunkt, x, y }
Hud.DEFAULTS = { banner = { "TOP", "TOP", 0, -150 }, feed = { "RIGHT", "RIGHT", -30, 40 } }
Hud.BANNER_SECONDS = 5
Hud.FEED_SECONDS = 25
Hud.MAX_QUEUE = 4
Hud.unlocked = false
local frames = {}
local queue = {}
local feedItems = {}      -- zuletzt aktive Gegenstaende (Eintraege aus Rolls)

local function set() return (GuildHorizonDB and GuildHorizonDB.settings) or {} end
local function enabled(key, default)
  local v = set()[key]
  if v == nil then return default end
  return v and true or false
end
function Hud.BannerOn() return enabled("banner", true) end
function Hud.SoundOn() return enabled("banner_sound", true) end
function Hud.FeedOn() return enabled("roll_feed", true) end

-- ---------------------------------------------------------------- Position
function Hud.Place(f, key)
  local pos = GuildHorizonDB and GuildHorizonDB.hud and GuildHorizonDB.hud[key]
  if type(pos) ~= "table" or type(pos[1]) ~= "string" then pos = Hud.DEFAULTS[key] end
  local parent = ns.api("UIParent")
  f:ClearAllPoints()
  f:SetPoint(pos[1], parent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
end

function Hud.ResetPositions()
  if GuildHorizonDB then GuildHorizonDB.hud = nil end
  for key, f in pairs(frames) do Hud.Place(f, key) end
end

local function makeMovable(f, key)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) if Hud.unlocked then self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local ok, point, _, rel, x, y = pcall(self.GetPoint, self)
    if ok and point and GuildHorizonDB then
      GuildHorizonDB.hud = GuildHorizonDB.hud or {}
      GuildHorizonDB.hud[key] = { point, rel or point, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
    end
  end)
end

-- ---------------------------------------------------------------- Frames (beim ersten Gebrauch, fehlergeschuetzt)
local function build(key, w, h)
  local UI = ns.UI
  if not (UI and UI.create and UI.surface and UI.text) then return nil end
  local parent = ns.api("UIParent")
  local f = UI.create("Frame", nil, parent)
  f:SetSize(w, h)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:EnableMouse(false)
  f.surf = UI.surface(f, "bg", 10, "accent")
  makeMovable(f, key)
  Hud.Place(f, key)
  f:Hide()
  frames[key] = f
  return f
end

local function banner()
  if frames.banner then return frames.banner end
  local UI = ns.UI
  local f = build("banner", 360, 70)
  if not f then return nil end
  local ringF = UI.create("Frame", nil, f); ringF:SetSize(50, 50); ringF:SetPoint("LEFT", f, "LEFT", 12, 0)
  f.ring = UI.nine(ringF, "BACKGROUND", UI.COLORS.accent, 9, 0)
  UI.nine(ringF, "BORDER", UI.COLORS.bg, 7, 2)
  f.icon = ringF:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(38, 38); f.icon:SetPoint("CENTER", ringF, "CENTER", 0, 0)
  f.head = UI.text(f, 11, "accentHi", "LEFT", "display"); f.head:SetPoint("TOPLEFT", f, "TOPLEFT", 74, -11); f.head:SetWidth(200)
  f.title = UI.text(f, 15, "bone", "LEFT", "medium"); f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 74, -27); f.title:SetWidth(210)
  f.sub = UI.text(f, 12, "muted", "LEFT"); f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 74, -47); f.sub:SetWidth(210)
  f.pts = UI.text(f, 22, "accentHi", "RIGHT", "display"); f.pts:SetPoint("RIGHT", f, "RIGHT", -16, 0); f.pts:SetWidth(70)
  f.hint = UI.text(f, 11, "muted", "CENTER"); f.hint:SetPoint("BOTTOM", f, "TOP", 0, 4); f.hint:SetWidth(360)
  f.timer = 0
  f:SetScript("OnUpdate", function(self, elapsed)
    if Hud.unlocked then self:SetAlpha(1); return end
    self.timer = self.timer - (elapsed or 0)
    if self.timer <= 0 then
      self:Hide()
      if #queue > 0 then Hud.ShowNext() end
    elseif self.timer < 0.7 then
      self:SetAlpha(math.max(0, self.timer / 0.7))
    end
  end)
  return f
end

local function fill(f, a)
  local UI = ns.UI
  local tier = ns.TIERS[a.tier] or ns.TIERS.easy
  f.icon:SetTexture(UI.iconPath(a.icon))
  f.ring:SetColor(tier.color, 1)
  f.head:SetText("Erfolg freigeschaltet")
  f.title:SetText(a.title)
  f.sub:SetText(tier.name .. "  ·  " .. (UI.FormatDate and UI.FormatDate(ns.now()) or ""))
  f.sub:SetTextColor(tier.color[1], tier.color[2], tier.color[3])
  f.pts:SetText(a.points .. " P.")
end

-- ---------------------------------------------------------------- Erfolgs-Banner
function Hud.Sound()
  if not Hud.SoundOn() then return false end
  local fn = ns.api("PlaySound")
  if type(fn) ~= "function" then return false end
  -- Kennungen unverified (je nach Client Zahl oder Name); die erste, die ohne Fehler laeuft, gilt
  for _, id in ipairs({ 888, "LEVELUPSOUND", "UI_Alert_AchievementGained" }) do
    if pcall(fn, id) then Hud.lastSound = id; return true end
  end
  return false
end

function Hud.ShowNext()
  local a = table.remove(queue, 1)
  if not a then return end
  local f = banner()
  if not f then return end
  fill(f, a)
  f.hint:SetText("")
  f.timer = Hud.BANNER_SECONDS
  f:SetAlpha(1)
  f:Show()
  Hud.Sound()
end

-- Erfolg anzeigen (Warteschlange; laeuft ein Banner, kommt der naechste danach)
function Hud.Banner(a)
  if not Hud.BannerOn() or type(a) ~= "table" or Hud.unlocked then return false end
  if #queue >= Hud.MAX_QUEUE then table.remove(queue, 1) end
  queue[#queue + 1] = a
  local f = frames.banner
  if not (f and f:IsShown()) then Hud.ShowNext() end
  return true
end

-- Test-Banner (Einstellungen)
function Hud.TestBanner()
  local a = ns.ACHIEVEMENTS and ns.ACHIEVEMENTS[1]
  if not a then return end
  local was = Hud.unlocked
  Hud.unlocked = false
  local on = set().banner
  Hud.testing = true
  queue[#queue + 1] = a
  Hud.ShowNext()
  Hud.testing = false
  Hud.unlocked = was
  if on == false then ns.say("Hinweis: Das Banner ist ausgeschaltet; so würde es aussehen.") end
end

-- ---------------------------------------------------------------- Wuerfel-Feed
local QMARK = "Interface\\Icons\\INV_Misc_QuestionMark"
local BLOCK_H = 94

local function itemIdOf(it)
  if it.id then return it.id end
  local id = type(it.link) == "string" and string.match(it.link, "|Hitem:(%d+)")
  return id and tonumber(id) or nil
end

-- Symbol des Gegenstands (GetItemIcon / GetItemInfo, beides unverified); Ergebnis wird am Eintrag gemerkt
function Hud.IconFor(it)
  if it.icon then return it.icon end
  local id = itemIdOf(it)
  local tex
  if id then
    local ok, t = ns.call("GetItemIcon", id)
    if ok and t then tex = t end
    if not tex then
      local ok2, _, _, _, _, _, _, _, _, _, t2 = ns.call("GetItemInfo", id)
      if ok2 and t2 then tex = t2 end
    end
  end
  if tex then it.icon = tex end
  return tex or QMARK
end

local function feed()
  if frames.feed then return frames.feed end
  local UI = ns.UI
  local f = build("feed", 350, 40 + 2 * BLOCK_H + 8)
  if not f then return nil end
  f.head = UI.text(f, 12, "accentHi", "LEFT", "display"); f.head:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -11); f.head:SetText("Würfel-Feed")
  f.close = UI.Button(f, "×", 22, 22, false, function() Hud.HideFeed() end)
  f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -8)
  f.blocks = {}
  for i = 1, 2 do
    local y = -36 - (i - 1) * BLOCK_H
    local bl = {}
    local ringF = UI.create("Button", nil, f); ringF:SetSize(40, 40); ringF:SetPoint("TOPLEFT", f, "TOPLEFT", 14, y)
    bl.ring = UI.nine(ringF, "BACKGROUND", UI.COLORS.line, 8, 0)
    UI.nine(ringF, "BORDER", UI.COLORS.bg, 6, 2)
    bl.icon = ringF:CreateTexture(nil, "ARTWORK"); bl.icon:SetSize(32, 32); bl.icon:SetPoint("CENTER", ringF, "CENTER", 0, 0)
    bl.btn = ringF
    bl.title = UI.text(f, 13, "bone", "LEFT", "medium"); bl.title:SetPoint("TOPLEFT", f, "TOPLEFT", 62, y - 1); bl.title:SetWidth(272)
    bl.body = UI.text(f, 12, "text", "LEFT"); bl.body:SetPoint("TOPLEFT", f, "TOPLEFT", 62, y - 20)
    bl.body:SetWidth(272); bl.body:SetHeight(BLOCK_H - 26)
    if bl.body.SetWordWrap then bl.body:SetWordWrap(true) end
    -- Maus ueber Symbol: Gegenstands-Tooltip (Hyperlink) plus die Wahlen
    ringF:SetScript("OnEnter", function(self)
      local it = bl.it
      local tip = ns.api("GameTooltip")
      if not (it and type(tip) == "table") then return end
      pcall(function()
        tip:SetOwner(self, "ANCHOR_LEFT")
        local hyper = it.link or (itemIdOf(it) and ("item:" .. itemIdOf(it)))
        local shown = false
        if hyper and type(tip.SetHyperlink) == "function" then shown = pcall(tip.SetHyperlink, tip, hyper) end
        if not shown then tip:AddLine(it.key or "?", 1, 0.82, 0.3) end
        tip:AddLine(" ")
        tip:AddLine("GuildHorizon · Wer hat gewählt?", 1, 0.82, 0.3)
        for _, l in ipairs(ns.Rolls.LinesOf(it)) do tip:AddLine(l, 1, 1, 1, true) end
        tip:Show()
      end)
    end)
    ringF:SetScript("OnLeave", function()
      local tip = ns.api("GameTooltip")
      if type(tip) == "table" then pcall(function() tip:Hide() end) end
    end)
    f.blocks[i] = bl
  end
  f.hint = UI.text(f, 11, "muted", "CENTER"); f.hint:SetPoint("BOTTOM", f, "TOP", 0, 4); f.hint:SetWidth(350)
  f.timer = 0
  f:SetScript("OnUpdate", function(self, elapsed)
    if Hud.unlocked then return end
    Hud.StepSim(elapsed or 0)
    self.timer = self.timer - (elapsed or 0)
    if self.timer <= 0 then self:Hide() end
  end)
  return f
end

-- Feed neu zeichnen: die letzten zwei Gegenstaende (aeltester oben)
function Hud.RenderFeed()
  local f = frames.feed
  if not f then return end
  local n = #feedItems
  local first = math.max(1, n - 1)
  for i = 1, 2 do
    local it = feedItems[first + i - 1]
    local bl = f.blocks[i]
    bl.it = it
    if it then
      bl.btn:Show(); bl.icon:Show()
      bl.icon:SetTexture(Hud.IconFor(it))
      bl.title:SetText(it.link or it.key or "?")
      bl.body:SetText(table.concat(ns.Rolls.LinesOf(it), "\n"))
    else
      bl.btn:Hide(); bl.icon:Hide()
      bl.title:SetText(""); bl.body:SetText("")
    end
  end
end

-- Textzeilen des Feeds (rein, testbar): die letzten zwei Gegenstaende mit Wahlen
function Hud.FeedText()
  local out = {}
  local n = #feedItems
  for i = math.max(1, n - 1), n do
    local it = feedItems[i]
    out[#out + 1] = "|cffffd24a" .. tostring(it.key) .. "|r"
    local lines = ns.Rolls.LinesOf(it)
    for _, l in ipairs(lines) do out[#out + 1] = l end
  end
  return table.concat(out, "\n")
end

function Hud.RollUpdate(it)
  if type(it) ~= "table" then return end
  local known = false
  for i, x in ipairs(feedItems) do if x == it then known = true end end
  if not known then
    feedItems[#feedItems + 1] = it
    while #feedItems > 6 do table.remove(feedItems, 1) end
  end
  if not Hud.FeedOn() or Hud.unlocked then return end
  local f = feed()
  if not f then return end
  Hud.RenderFeed()
  f.timer = Hud.FEED_SECONDS
  f:Show()
end

-- ---------------------------------------------------------------- Test-Wuerfel (Simulation, ohne Verlauf/Chat)
-- Spielt einen kleinen Wurf fuer einen Gegenstand durch (Standard 2291): Wahlen, Wuerfe, Gewinner nacheinander.
Hud.TEST_ITEM = 2291
function Hud.TestFeed(itemID)
  itemID = tonumber(itemID) or Hud.TEST_ITEM
  local name, link
  local ok, n, l, _, _, _, _, _, _, _, tex = ns.call("GetItemInfo", itemID)
  if ok and type(n) == "string" then name = n end
  if ok and type(l) == "string" then link = l end
  name = name or ("Gegenstand " .. itemID)
  local okn, me = ns.call("UnitName", "player")
  me = (okn and type(me) == "string") and me or "Du"
  local it = { key = name, link = link, id = itemID, icon = (ok and type(tex) == "string" or ok and type(tex) == "number") and tex or nil, players = {}, order = {}, test = true }
  local function pick(n2, choice, roll)
    if not it.players[n2] then it.order[#it.order + 1] = n2 end
    it.players[n2] = { choice = choice, roll = roll }
  end
  local steps = {
    { 0.0, function() pick("Arthas", "need") end },
    { 1.2, function() pick("Jaina", "greed") end },
    { 2.2, function() pick(me, "need") end },
    { 3.2, function() pick("Thrall", "pass") end },
    { 4.4, function() it.players.Arthas.roll = 87 end },
    { 5.2, function() it.players[me].roll = 94 end },
    { 6.4, function() it.winner = me; it.done = true end },
  }
  Hud.sim = { it = it, steps = steps, t = 0, i = 1 }
  feedItems[#feedItems + 1] = it
  Hud.StepSim(0)
  return it
end

function Hud.StepSim(dt)
  local sim = Hud.sim
  if not sim then return end
  sim.t = sim.t + dt
  local changed = false
  while sim.steps[sim.i] and sim.t >= sim.steps[sim.i][1] do
    sim.steps[sim.i][2](); sim.i = sim.i + 1; changed = true
  end
  if changed then
    local was = Hud.unlocked
    Hud.unlocked = false
    Hud.RollUpdate(sim.it)
    Hud.unlocked = was
  end
  if not sim.steps[sim.i] then
    for i, x in ipairs(feedItems) do if x == sim.it then table.remove(feedItems, i); break end end
    Hud.sim = nil
  end
end

function Hud.HideFeed()
  local sim = Hud.sim
  if sim then   -- Test abbrechen
    for i, x in ipairs(feedItems) do if x == sim.it then table.remove(feedItems, i); break end end
    Hud.sim = nil
  end
  if frames.feed then frames.feed:Hide() end
end

function Hud.Test()
  Hud.TestBanner()
end

-- ---------------------------------------------------------------- Verschieben
function Hud.SetUnlocked(on)
  Hud.unlocked = on and true or false
  local b, f = banner(), feed()
  for key, fr in pairs({ banner = b, feed = f }) do
    if fr then
      fr:EnableMouse(Hud.unlocked)
      if Hud.unlocked then
        fr:SetAlpha(1)
        fr.hint:SetText("Ziehen zum Verschieben")
        fr:Show()
      else
        fr.hint:SetText("")
        fr:Hide()
      end
    end
  end
  if Hud.unlocked then
    if b then fill(b, ns.ACHIEVEMENTS[1] or { title = "Beispiel", points = 10, tier = "easy" }) end
    if f then
      local bl = f.blocks[1]
      bl.it = nil
      bl.btn:Show(); bl.icon:Show(); bl.icon:SetTexture(QMARK)
      bl.title:SetText("[Beispiel-Gegenstand]")
      bl.body:SetText("|cff5fd06aBedarf (2)|r: Anna (87), Bob (45)\n|cffffd24aGier (1)|r: Cara (63)\n|cff9a9a9aGepasst (1)|r: Dirk")
      f.blocks[2].btn:Hide(); f.blocks[2].icon:Hide(); f.blocks[2].title:SetText(""); f.blocks[2].body:SetText("")
    end
  end
  if ns.UI and ns.UI.RefreshHudButtons then pcall(ns.UI.RefreshHudButtons) end
  return Hud.unlocked
end

function Hud.ToggleUnlock() return Hud.SetUnlocked(not Hud.unlocked) end

function Hud.Frames() return frames end
