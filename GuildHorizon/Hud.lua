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

-- Groesse des Wuerfel-Feeds (Einstellung feed_scale, Standard 1.2)
Hud.FEED_SCALE_MIN, Hud.FEED_SCALE_MAX, Hud.FEED_SCALE_STEP = 0.8, 1.8, 0.1
function Hud.FeedScale()
  local v = tonumber(set().feed_scale)
  if not v then return 1.2 end
  return math.max(Hud.FEED_SCALE_MIN, math.min(Hud.FEED_SCALE_MAX, v))
end
function Hud.SetFeedScale(v)
  v = math.floor(math.max(Hud.FEED_SCALE_MIN, math.min(Hud.FEED_SCALE_MAX, v)) * 10 + 0.5) / 10
  if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings.feed_scale = v end
  if frames.feed then frames.feed:SetScale(v) end
  if ns.UI and ns.UI.w and ns.UI.w.feedScaleText then ns.UI.w.feedScaleText:SetText(math.floor(v * 100 + 0.5) .. " %") end
  return v
end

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

local dragFns = {}   -- key -> { start, stop }: auch Kinder (Karten) koennen den Container ziehen
local function makeMovable(f, key)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  local function stop(self)
    self:StopMovingOrSizing()
    local ok, point, _, rel, x, y = pcall(self.GetPoint, self)
    if ok and point and GuildHorizonDB then
      GuildHorizonDB.hud = GuildHorizonDB.hud or {}
      GuildHorizonDB.hud[key] = { point, rel or point, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
    end
  end
  dragFns[key] = {
    start = function() if Hud.unlocked then f:StartMoving() end end,
    stop = function() stop(f) end,
  }
  f:SetScript("OnDragStart", function(self) if Hud.unlocked then self:StartMoving() end end)
  f:SetScript("OnDragStop", stop)
end

-- ---------------------------------------------------------------- Frames (beim ersten Gebrauch, fehlergeschuetzt)
local function build(key, w, h, nobg)
  local UI = ns.UI
  if not (UI and UI.create and UI.surface and UI.text) then return nil end
  local parent = ns.api("UIParent")
  local f = UI.create("Frame", nil, parent)
  f:SetSize(w, h)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:EnableMouse(false)
  if not nobg then f.surf = UI.surface(f, "bg", 10, "accent") end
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

local function itemIdOf(it)
  if it.id then return it.id end
  local id = type(it.link) == "string" and string.match(it.link, "|Hitem:(%d+)")
  return id and tonumber(id) or nil
end

-- Symbol des Gegenstands (GetItemIcon / GetItemInfo, beides unverified); Ergebnis wird am Eintrag gemerkt
function Hud.IconFor(it)
  if it.icon then return it.icon end
  local id = itemIdOf(it)
  local info = ns.Rolls.ItemInfo(it.link or id)
  local tex = info and info.icon
  if tex then it.icon = tex end
  return tex or QMARK
end

-- Karten wie im Spiel-Wurffenster: Symbol, Name in Qualitaetsfarbe, Fortschrittsbalken, Zaehler fuer Bedarf/Gepasst/Gier.
-- Texturpfade der Wuerfel-/X-/Muenz-Symbole sind die ueblichen Blizzard-Pfade (UNVERIFIED im Forever-Client).
local CARD_W, CARD_H, GAP, CARDS = 340, 114, 6, 3
local BAR_W = 158
local CHOICE_TEX = {
  need = "Interface\\Buttons\\UI-GroupLoot-Dice-Up",
  pass = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
  greed = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
}
local COUNTERS = { "need", "pass", "greed" }   -- Entzaubern zaehlt zu Gier

-- Zaehler eines Eintrags: Bedarf / Gepasst / Gier (inkl. Entzaubern)
function Hud.Counts(it)
  local c = { need = 0, pass = 0, greed = 0 }
  for _, n in ipairs(it.order or {}) do
    local p = it.players[n]
    local k = p and p.choice
    if k == "disenchant" then k = "greed" end
    if k and c[k] then c[k] = c[k] + 1 end
  end
  return c
end

function Hud.StatusText(it)
  if it.winner then return "|cffffd24aGewonnen:|r " .. it.winner end
  if it.allpassed then return "|cff9a9a9aAlle haben gepasst|r" end
  local best, bn
  for _, n in ipairs(it.order or {}) do
    local p = it.players[n]
    if p.roll and (not bn or p.roll > bn) then best, bn = n, p.roll end
  end
  if best then return "|cff5fd06aFührt:|r " .. best .. " (" .. bn .. ")" end
  return "|cff9a9a9aLaufender Wurf …|r"
end

-- Klick auf die Karte wie im Spiel: Shift+Linksklick fuegt den Link in die Chatzeile ein, Strg+Linksklick = Anprobe
function Hud.ClickItem(it)
  local link = it.link
  if not link then
    local info = ns.Rolls.ItemInfo(it.id)
    link = info and info.link
  end
  if not link then return false end
  local okS, shift = ns.call("IsShiftKeyDown")
  if okS and shift then
    for _, path in ipairs({ "ChatEdit_InsertLink", "ChatFrameUtil.InsertLink", "ChatFrame_InsertLink" }) do
      local ok, res = ns.call(path, link)
      if ok and res ~= false then Hud.lastClick = "chat"; return true end
    end
    return false
  end
  local okC, ctrl = ns.call("IsControlKeyDown")
  if okC and ctrl then
    local ok = ns.call("DressUpItemLink", link)
    if ok then Hud.lastClick = "dress"; return true end
  end
  return false
end

-- Uebersicht "wer hat was": Statuszeile plus Zeilen je Wahl (Bedarf/Gier/Gepasst) mit Namen und Wuerfen
function Hud.RosterText(it)
  local lines = ns.Rolls.LinesOf(it, true)
  if #it.order == 0 then lines = {}
  elseif it.winner or it.allpassed then table.remove(lines) end
  table.insert(lines, 1, Hud.StatusText(it))
  return table.concat(lines, "\n")
end

local function titleOf(it)
  local name = (type(it.link) == "string" and string.match(it.link, "|h%[(.-)%]|h")) or it.key or "?"
  local c = ns.Rolls.QualityColor and ns.Rolls.QualityColor(ns.Rolls.Quality(it))
  if c then return string.format("|cff%02x%02x%02x%s|r", c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5, name) end
  return name
end

local function frac(it)
  if it.done then return 1 end
  local age = (ns.now() or 0) - (it.at or ns.now() or 0)
  return math.max(0, math.min(1, 1 - age / (ns.Rolls.ROLL_SECONDS or 60)))
end

local function feed()
  if frames.feed then return frames.feed end
  local UI = ns.UI
  local f = build("feed", CARD_W, CARDS * (CARD_H + GAP) - GAP, true)
  if not f then return nil end
  f:SetScale(Hud.FeedScale())
  f.blocks = {}
  for i = 1, CARDS do
    local bl = {}
    local c = UI.create("Frame", nil, f)
    c:SetSize(CARD_W, CARD_H)
    c:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(i - 1) * (CARD_H + GAP))
    bl.frame = c
    bl.surf = UI.surface(c, "bg", 9, "accent")
    local ringF = UI.create("Button", nil, c); ringF:SetSize(44, 44); ringF:SetPoint("TOPLEFT", c, "TOPLEFT", 9, -9)
    bl.ring = UI.nine(ringF, "BACKGROUND", UI.COLORS.line, 9, 0)
    UI.nine(ringF, "BORDER", UI.COLORS.bg, 7, 2)
    bl.icon = ringF:CreateTexture(nil, "ARTWORK"); bl.icon:SetSize(36, 36); bl.icon:SetPoint("CENTER", ringF, "CENTER", 0, 0)
    bl.btn = ringF
    bl.title = UI.text(c, 13, "bone", "LEFT", "medium"); bl.title:SetPoint("TOPLEFT", c, "TOPLEFT", 62, -9); bl.title:SetWidth(266)
    local track = UI.create("Frame", nil, c); track:SetSize(BAR_W, 8); track:SetPoint("TOPLEFT", c, "TOPLEFT", 62, -29)
    UI.nine(track, "BACKGROUND", UI.COLORS.line, 3, 0)
    bl.fillF = UI.create("Frame", nil, c); bl.fillF:SetSize(BAR_W, 8); bl.fillF:SetPoint("TOPLEFT", c, "TOPLEFT", 62, -29)
    bl.fill = UI.nine(bl.fillF, "ARTWORK", UI.COLORS.accentHi, 3, 0)
    bl.roster = UI.text(c, 12, "text", "LEFT", "game"); bl.roster:SetPoint("TOPLEFT", c, "TOPLEFT", 62, -43); bl.roster:SetWidth(270); bl.roster:SetHeight(68)
    if bl.roster.SetWordWrap then bl.roster:SetWordWrap(true) end
    if bl.roster.SetJustifyV then bl.roster:SetJustifyV("TOP") end
    bl.count = {}
    for k, kind in ipairs(COUNTERS) do
      local x = 232 + (k - 1) * 34
      local t = c:CreateTexture(nil, "ARTWORK"); t:SetSize(16, 16); t:SetPoint("TOPLEFT", c, "TOPLEFT", x, -26)
      t:SetTexture(CHOICE_TEX[kind])
      local n = UI.text(c, 12, "bone", "LEFT", "medium"); n:SetPoint("TOPLEFT", c, "TOPLEFT", x + 18, -27); n:SetWidth(14)
      bl.count[kind] = n
    end
    -- Maus ueber Symbol: Gegenstands-Tooltip (Hyperlink) plus die Wahlen
    local hover = UI.create("Button", nil, c); hover:SetAllPoints(c); bl.btn = hover
    hover:SetScript("OnEnter", function(self)
      local it = bl.it
      local tip = ns.api("GameTooltip")
      if not (it and type(tip) == "table") then return end
      local okTip, errTip = pcall(function()
        tip:SetOwner(self, "ANCHOR_LEFT")
        local hyper = it.link or (itemIdOf(it) and ("item:" .. itemIdOf(it)))
        local shown = false
        if hyper and type(tip.SetHyperlink) == "function" then shown = pcall(tip.SetHyperlink, tip, hyper) end
        if not shown then tip:AddLine(it.key or "?", 1, 0.82, 0.3) end
        tip:AddLine(" ")
        tip:AddLine("GuildHorizon · Wer hat gewählt?", 1, 0.82, 0.3)
        for _, l in ipairs(ns.Rolls.LinesOf(it, true)) do tip:AddLine(l, 1, 1, 1, true) end
        tip:Show()
      end)
      if not okTip then
        if Hud.lastTipError == nil then ns.say("Tooltip-Fehler im Würfel-Feed (bitte melden): " .. tostring(errTip)) end
        Hud.lastTipError = tostring(errTip)
      end
    end)
    hover:RegisterForClicks("LeftButtonUp")
    hover:RegisterForDrag("LeftButton")   -- Karte zieht den ganzen Feed (beim Verschieben)
    hover:SetScript("OnDragStart", function() if dragFns.feed then dragFns.feed.start() end end)
    hover:SetScript("OnDragStop", function() if dragFns.feed then dragFns.feed.stop() end end)
    hover:SetScript("OnClick", function()
      local it = bl.it
      if it then Hud.ClickItem(it) end
    end)
    hover:SetScript("OnLeave", function()
      local tip = ns.api("GameTooltip")
      if type(tip) == "table" then pcall(function() tip:Hide() end) end
    end)
    c:Hide()
    f.blocks[i] = bl
  end
  f.hint = UI.text(f, 11, "muted", "CENTER"); f.hint:SetPoint("BOTTOM", f, "TOP", 0, 4); f.hint:SetWidth(CARD_W)
  f.timer = 0
  f.retry = 0
  f:SetScript("OnUpdate", function(self, elapsed)
    if Hud.unlocked then return end
    Hud.StepSim(elapsed or 0)
    -- laufende Wuerfe halten den Feed offen, solange der Balken laeuft
    for _, bl in ipairs(self.blocks) do
      local it = bl.it
      if it and not it.done and frac(it) > 0 then self.timer = math.max(self.timer, 3) end
    end
    Hud.UpdateBars()
    self.retry = (self.retry or 0) - (elapsed or 0)
    if self.retry <= 0 then
      self.retry = 1
      Hud.ResolveItems()
      for _, bl in ipairs(self.blocks) do   -- offene Wuerfe gegen C_LootHistory abgleichen (Ereignisse kommen nicht fuer jede Aenderung)
        if bl.it and not bl.it.done and not bl.it.test then pcall(ns.Rolls.RefreshHistory); break end
      end
    end
    self.timer = self.timer - (elapsed or 0)
    if self.timer <= 0 then self:Hide() end
  end)
  return f
end

-- Gegenstandsdaten nachladen (Client kennt den Gegenstand oft erst spaeter): Symbol, Name, Link, Qualitaet
function Hud.ResolveItems()
  local f = frames.feed
  if not f then return end
  local changed = false
  for _, bl in ipairs(f.blocks) do
    local it = bl.it
    if it and (not it.icon or not it.link) then
      local info = ns.Rolls.ItemInfo(it.link or itemIdOf(it))
      if info and info.name then
        it.key = info.name; it.link = info.link or it.link; it.named = true; it.quality = info.quality or it.quality
        if info.icon then it.icon = info.icon end
        changed = true
      end
    end
  end
  if changed then Hud.RenderFeed() end
end

-- Balken: laufender Wurf = abnehmend (Zeit), abgeschlossen = voll (gruen bzw. grau bei "alle gepasst")
function Hud.UpdateBars()
  local f = frames.feed
  if not f then return end
  for _, bl in ipairs(f.blocks) do
    local it = bl.it
    if it then
      local fr = frac(it)
      bl.fillF:SetWidth(math.max(6, BAR_W * fr))
      if fr <= 0 then bl.fillF:Hide() else bl.fillF:Show() end
      local col = ns.UI.COLORS.accentHi
      if it.allpassed then col = ns.UI.COLORS.muted
      elseif it.done then col = { 0.37, 0.82, 0.42 } end
      bl.fill:SetColor(col)
    end
  end
end

-- Feed neu zeichnen: bis zu vier Gegenstaende, neuester oben. `list` ersetzt die echten Eintraege (Beispielansicht).
function Hud.RenderFeed(list)
  local f = frames.feed
  if not f then return end
  list = list or feedItems
  local n = #list
  for i = 1, CARDS do
    local it = list[n - i + 1]
    local bl = f.blocks[i]
    bl.it = it
    if it then
      bl.frame:Show()
      bl.icon:SetTexture(Hud.IconFor(it))
      local qc = ns.Rolls.QualityColor and ns.Rolls.QualityColor(ns.Rolls.Quality(it))
      bl.ring:SetColor(qc or ns.UI.COLORS.line)
      bl.title:SetText(titleOf(it))
      bl.roster:SetText(Hud.RosterText(it))
      local c = Hud.Counts(it)
      for _, kind in ipairs(COUNTERS) do bl.count[kind]:SetText(tostring(c[kind])) end
    else
      bl.frame:Hide()
    end
  end
  Hud.UpdateBars()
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
  if not (it.test or ns.Rolls.Tracked(it)) then return end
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
  local info = ns.Rolls.ItemInfo(itemID)
  local name = info and info.name
  local link = info and info.link
  local q = info and info.quality
  local tex = info and info.icon
  if not name then   -- unbekannt: Client zum Laden anstossen (Tooltip-Abfrage), Symbol/Name folgen per ResolveItems
    local tip = ns.api("GameTooltip")
    if type(tip) == "table" then pcall(function() tip:SetOwner(ns.api("UIParent"), "ANCHOR_NONE"); tip:SetHyperlink("item:" .. itemID); tip:Hide() end) end
  end
  name = name or ("Gegenstand " .. itemID)
  local okn, me = ns.call("UnitName", "player")
  me = (okn and type(me) == "string") and me or "Du"
  local it = { key = name, link = link, id = itemID, icon = tex, players = {}, order = {}, test = true, at = ns.now(), quality = q }
  local okc, _, myClass = ns.call("UnitClass", "player")
  local CLASSES = { Arthas = "WARRIOR", Jaina = "MAGE", Thrall = "SHAMAN" }
  local function pick(n2, choice, roll)
    if not it.players[n2] then it.order[#it.order + 1] = n2 end
    it.players[n2] = { choice = choice, roll = roll, class = CLASSES[n2] or (n2 == me and okc and myClass) or nil }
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
      local sample = { key = "Beispiel-Gegenstand", quality = 4, id = nil, icon = QMARK, order = { "Anna", "Bob", "Cara", "Dirk" }, at = ns.now(),
        players = { Anna = { choice = "need", roll = 87, class = "PRIEST" }, Bob = { choice = "need", roll = 45, class = "ROGUE" }, Cara = { choice = "greed", roll = 63, class = "DRUID" }, Dirk = { choice = "pass", class = "HUNTER" } } }
      Hud.RenderFeed({ sample })
    end
  end
  if ns.UI and ns.UI.RefreshHudButtons then pcall(ns.UI.RefreshHudButtons) end
  return Hud.unlocked
end

function Hud.ToggleUnlock() return Hud.SetUnlocked(not Hud.unlocked) end

function Hud.Frames() return frames end
