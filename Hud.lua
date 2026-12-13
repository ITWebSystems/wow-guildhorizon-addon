-- Einblendungen ausserhalb des Hauptfensters: Erfolgs-Banner und Live-Wuerfel-Feed. Beide sind frei verschiebbar
-- (Einstellungen > Banner & Feed > "Anzeigen verschieben", oder /gh hud), einzeln abschaltbar, der Sound ebenfalls.
-- Positionen liegen in GuildHorizonDB.hud (nicht im Snapshot). UNVERIFIED im Client: Darstellung, PlaySound-Kennung.
local _, ns = ...

local Hud = {}
ns.Hud = Hud

-- { Ankerpunkt, Bezugspunkt, x, y }
Hud.DEFAULTS = { banner = { "TOP", "TOP", 0, -150 }, feed = { "BOTTOMRIGHT", "BOTTOMRIGHT", -40, 260 }, alert = { "BOTTOM", "BOTTOM", 0, 150 } }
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
-- Namen je Wahl unter dem Titel? Standard aus: nur der Gewinner; die Namen stehen im Tooltip der Knoepfe
function Hud.NamesOn() return set().roll_names == true end

-- Groesse des Wuerfel-Feeds (Einstellung feed_scale, Standard 1.0)
Hud.FEED_SCALE_MIN, Hud.FEED_SCALE_MAX, Hud.FEED_SCALE_STEP = 0.8, 1.8, 0.1
function Hud.FeedScale()
  local v = tonumber(set().feed_scale)
  if not v then return 1.0 end
  return math.max(Hud.FEED_SCALE_MIN, math.min(Hud.FEED_SCALE_MAX, v))
end
function Hud.SetFeedScale(v)
  v = math.floor(math.max(Hud.FEED_SCALE_MIN, math.min(Hud.FEED_SCALE_MAX, v)) * 10 + 0.5) / 10
  if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings.feed_scale = v end
  if frames.feed then frames.feed.fitScale = nil; frames.feed:SetScale(v); Hud.RenderFeed() end
  if ns.UI and ns.UI.w and ns.UI.w.feedScaleText then ns.UI.w.feedScaleText:SetText(math.floor(v * 100 + 0.5) .. " %") end
  return v
end

-- ---------------------------------------------------------------- Position
function Hud.Place(f, key)
  local pos = GuildHorizonDB and GuildHorizonDB.hud and GuildHorizonDB.hud[key]
  if type(pos) ~= "table" or type(pos[1]) ~= "string" then pos = Hud.DEFAULTS[key] end
  -- Der Wuerfel-Feed waechst seit 0.33.0 von unten nach oben (Anker unten rechts); alte Positionen mit anderem Anker gelten nicht mehr
  if key == "feed" and pos[1] ~= "BOTTOMRIGHT" then pos = Hud.DEFAULTS.feed end
  local parent = ns.api("UIParent")
  f:ClearAllPoints()
  f:SetPoint(pos[1], parent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
end

function Hud.ResetPositions()
  if GuildHorizonDB then GuildHorizonDB.hud = nil end
  for key, f in pairs(frames) do Hud.Place(f, key) end
  if ns.Alerts then pcall(ns.Alerts.ReanchorAll) end
end

local dragFns = {}   -- key -> { start, stop }: auch Kinder (Karten) koennen den Container ziehen
local function makeMovable(f, key)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  local function stop(self)
    self:StopMovingOrSizing()
    local ok, point, _, rel, x, y = pcall(self.GetPoint, self)
    if key == "feed" then
      -- Der Feed waechst von seinem Anker nach oben und braucht BOTTOMRIGHT. Nach dem Ziehen meldet der Client oft einen anderen Anker
      -- (z. B. RIGHT/CENTER); der wurde frueher beim Laden verworfen = Position "nicht gespeichert". Daher auf unten rechts umrechnen.
      local okr, r = pcall(self.GetRight, self)
      local okb, b = pcall(self.GetBottom, self)
      local parent = ns.api("UIParent")
      local okp, pr = pcall(function() return parent:GetRight() end)
      local oks, es = pcall(self.GetEffectiveScale, self)
      local okq, pes = pcall(function() return parent:GetEffectiveScale() end)
      if okr and okb and okp and type(r) == "number" and type(b) == "number" and type(pr) == "number" then
        local k = (oks and okq and tonumber(es) and tonumber(pes) and es ~= 0) and (pes / es) or 1
        point, rel, x, y = "BOTTOMRIGHT", "BOTTOMRIGHT", r - pr * k, b
        ok = true
        self:ClearAllPoints(); self:SetPoint(point, parent, rel, x, y)
      end
    end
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

-- Anker des Beute-Hinweises (Alerts.lua): unsichtbar, ausser beim Verschieben (zeigt dann eine Vorschau)
function Hud.AlertAnchor()
  if frames.alert then return frames.alert end
  local UI = ns.UI
  local w = (ns.Alerts and ns.Alerts.SAMPLE_W) or 276
  local f = build("alert", w, (ns.Alerts and ns.Alerts.SAMPLE_H) or 76)
  if not f then return nil end
  f.hint = UI.text(f, 11, "muted", "CENTER"); f.hint:SetPoint("BOTTOM", f, "TOP", 0, 4); f.hint:SetWidth(w)
  if ns.Alerts and ns.Alerts.FillSample then pcall(ns.Alerts.FillSample, f) end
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

-- ---------------------------------------------------------------- Sounds (FileDataIDs, Kanal "Master"; UNVERIFIED im Forever-Client)
Hud.SOUND_ACHIEVEMENT = 558132
Hud.SOUND_ROLL_1 = { 568873, 560229, 568302 }   -- bei einer 1 wird eine davon zufaellig gespielt
Hud.SOUND_ROLL_100 = { 569593 }
function Hud.Roll1SoundOn() return enabled("sound_roll1", true) end
function Hud.Roll100SoundOn() return enabled("sound_roll100", true) end

function Hud.PlayFile(id)
  local fn = ns.api("PlaySoundFile")
  if type(fn) ~= "function" or type(id) ~= "number" then return false end
  local ok = pcall(fn, id, "Master")
  if ok then Hud.lastSound = id end
  return ok
end

-- eigener Wurf: 1 oder 100 -> passender Sound (je Spieler und Gegenstand nur einmal)
function Hud.RollSound(it, roll)
  if type(it) ~= "table" or roll ~= 1 and roll ~= 100 then return false end
  it.sounded = it.sounded or {}
  if it.sounded[roll] then return false end
  it.sounded[roll] = true
  if roll == 1 then
    if not Hud.Roll1SoundOn() then return false end
    local list = Hud.SOUND_ROLL_1
    return Hud.PlayFile(list[math.random(#list)])
  end
  if not Hud.Roll100SoundOn() then return false end
  return Hud.PlayFile(Hud.SOUND_ROLL_100[1])
end

-- ---------------------------------------------------------------- Erfolgs-Banner
function Hud.Sound()
  if not Hud.SoundOn() then return false end
  -- Gildenerfolg: Sounddatei 558132 (FileDataID, Kanal "Master"); UNVERIFIED im Forever-Client
  if Hud.PlayFile(Hud.SOUND_ACHIEVEMENT) then return true end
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
local CARD_W, CARD_H, GAP = 272, 78, 4
-- Kartenpool: Jeder laufende Wurf bekommt eine Karte (frueher feste 4 -> der 5. Drop war nicht bedienbar, Blizzards Fenster aber unterdrueckt).
-- Ab COMPACT_FROM Karten entfallen die Namenslisten (stehen im Tooltip der Knoepfe); zu hohe Stapel werden verkleinert (FitFeed).
local CARDS, PREVIEW_CARDS, COMPACT_FROM = 10, 3, 4
Hud.MAX_CARDS = CARDS
Hud.MIN_FIT_SCALE, Hud.FIT_SCREEN = 0.5, 0.92
local SLICE_W = 36                 -- Breite der Rahmen-Enden in Einheiten, die Mitte wird gedehnt
local SMOKE = { 0.07, 0.07, 0.085, 0.82 }   -- Kartenflaeche: dunkles Rauchgrau, leicht durchscheinend
local CONTENT_X = 80               -- Textbeginn rechts vom Symbol (die Zierkrallen links liegen davor)
local BAR_W = 124
local PILL_W = 46
local CHOICE_TEX = {
  need = "Interface\\Buttons\\UI-GroupLoot-Dice-Up",
  pass = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
  greed = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
}
local COUNTERS = { "need", "pass", "greed" }
local PILLS = { "need", "greed", "pass" }

-- Zaehler eines Eintrags: Bedarf / Gepasst / Gier
function Hud.Counts(it)
  local c = { need = 0, pass = 0, greed = 0 }
  for _, n in ipairs(it.order or {}) do
    local p = it.players[n]
    local k = p and p.choice
    if k and c[k] then c[k] = c[k] + 1 end
  end
  return c
end

function Hud.StatusText(it)
  if it.needRoll and not it.done then
    return (it.needWin and "|cff5fd06a" or "|cffff5a4a") .. "Dein Wurf: " .. it.needRoll .. "|r"
  end
  if it.winner then return "|cffffd24aGewonnen:|r " .. ns.Rolls.ClassName(it.winner, (it.players[it.winner] or {}).class) end
  if it.allpassed then return "|cff9a9a9aAlle haben gepasst|r" end
  if #(it.order or {}) == 0 then return "|cff9a9a9aWarte auf Wahlen …|r" end
  return nil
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
function Hud.RosterText(it, compact)
  local lines = {}
  if Hud.NamesOn() and not (compact and not it.done) then
    lines = ns.Rolls.LinesOf(it, true)
    if #it.order == 0 then lines = {}
    elseif it.winner or it.allpassed then table.remove(lines) end
    local st = Hud.StatusText(it)
    if st then table.insert(lines, 1, st) end
  else   -- nur Ergebnis: eigener Wurf, Gewinner, "alle gepasst"
    local st = Hud.StatusText(it)
    if st and (it.winner or it.allpassed or (it.needRoll and not it.done)) then lines[1] = st end
  end
  return table.concat(lines, "\n"), #lines
end

local function titleOf(it)
  local name = (type(it.link) == "string" and string.match(it.link, "|h%[(.-)%]|h")) or it.key or "?"
  local c = ns.Rolls.QualityColor and ns.Rolls.QualityColor(ns.Rolls.Quality(it))
  if c then return string.format("|cff%02x%02x%02x%s|r", c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5, name) end
  return name
end

local function frac(it)
  if it.done then return 1 end
  local tl, total = ns.Rolls.TimeLeft(it)
  if tl then return math.max(0, math.min(1, tl / math.max(total, 1))) end
  local total2 = (it.duration and it.duration > 0) and it.duration / 1000 or (ns.Rolls.ROLL_SECONDS or 60)
  local age = (ns.now() or 0) - (it.at or ns.now() or 0)
  return math.max(0, math.min(1, 1 - age / total2))
end

local function feed()
  if frames.feed then return frames.feed end
  local UI = ns.UI
  local f = build("feed", CARD_W, CARD_H, true)   -- feste Groesse = Ankerpunkt (erste Karte); weitere Karten ragen nach oben ueber den Rahmen hinaus
  if not f then return nil end
  f:SetScale(Hud.FeedScale())
  f.blocks = {}
  local frameTex = {}   -- Rahmenstreifen (farbige Atlas-Textur je Fraktion bzw. neutral), unveraendert, nicht eingefaerbt
  local function frameFile() return "roll_frame_" .. (UI.art or "neutral") end
  if UI.reg then
    UI.reg(function()
      for _, t in ipairs(frameTex) do t:SetTexture(UI.media(frameFile())) end
    end)
  end
  for i = 1, CARDS do
    local bl = {}
    local c = UI.create("Frame", nil, f)
    c:SetSize(CARD_W, CARD_H)
    c:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, (i - 1) * (CARD_H + GAP))
    bl.frame = c
    -- dunkle Flaeche + schmaler Rand als Texturen der Karte selbst (nicht als Kind-Frame: ein Kind-Frame wuerde ueber den
    -- Rahmen-Texturen der Karte liegen und die Ornamente verdecken)
    -- Flaeche in allen Schemata gleich: dunkles, leicht transparentes "Rauchgrau" (kein Schwarz), damit Wuerfe und Namen lesbar sind
    local fillN = UI.nine(c, "BORDER", SMOKE, 8, 5)
    local edgeN = UI.nine(c, "BACKGROUND", SMOKE, 9, 4, true)
    bl.fillN, bl.edgeN = fillN, edgeN
    -- p: Rahmen (Texturen) + alle Inhalte; liegt ueber der Flaeche
    local p = UI.create("Frame", nil, c)
    p:SetAllPoints(c)
    local function slice(file, p1, x1, p2, x2, w, coords)
      local t = p:CreateTexture(nil, "BACKGROUND")
      t:SetTexture(UI.media(frameFile()))
      t:SetTexCoord(coords[1], coords[2], 0, 1)
      t:SetPoint(p1, p, p1, x1, 0)
      t:SetPoint(p2, p, p2, x2, 0)
      if w then t:SetWidth(w) end
      frameTex[#frameTex + 1] = t
      return t
    end
    -- eine Atlas-Textur (Media/roll_frame_<art>): links 0-192, rechts 256-448, Mittelstreifen 496-512 von 512
    slice("roll_frame", "TOPLEFT", 0, "BOTTOMLEFT", 0, SLICE_W, { 0, 192 / 512 })
    slice("roll_frame", "TOPLEFT", SLICE_W, "BOTTOMRIGHT", -SLICE_W, nil, { 497 / 512, 511 / 512 })
    slice("roll_frame", "TOPRIGHT", 0, "BOTTOMRIGHT", 0, SLICE_W, { 256 / 512, 448 / 512 })
    local ringF = UI.create("Button", nil, p); ringF:SetSize(40, 40); ringF:SetPoint("TOPLEFT", p, "TOPLEFT", 32, -16); bl.btn = ringF
    bl.ring = UI.nine(ringF, "BACKGROUND", UI.COLORS.line, 9, 0)
    UI.nine(ringF, "BORDER", UI.COLORS.bg, 7, 2)
    bl.icon = ringF:CreateTexture(nil, "ARTWORK"); bl.icon:SetSize(32, 32); bl.icon:SetPoint("CENTER", ringF, "CENTER", 0, 0)
    bl.title = UI.text(p, 13, "bone", "LEFT", "medium"); bl.title:SetPoint("TOPLEFT", p, "TOPLEFT", CONTENT_X, -10); bl.title:SetWidth(CARD_W - CONTENT_X - 40)
    bl.time = UI.text(p, 12, "muted", "RIGHT", "game"); bl.time:SetPoint("TOPLEFT", p, "TOPLEFT", CONTENT_X + BAR_W + 4, -28); bl.time:SetWidth(36)
    local track = UI.create("Frame", nil, p); track:SetSize(BAR_W, 5); track:SetPoint("TOPLEFT", p, "TOPLEFT", CONTENT_X, -32)
    UI.nine(track, "BACKGROUND", UI.COLORS.line, 2, 0)
    bl.fillF = UI.create("Frame", nil, p); bl.fillF:SetSize(BAR_W, 5); bl.fillF:SetPoint("TOPLEFT", p, "TOPLEFT", CONTENT_X, -32)
    bl.fill = UI.nine(bl.fillF, "ARTWORK", UI.COLORS.accentHi, 2, 0)
    bl.roster = UI.text(p, 12, "text", "LEFT", "game"); bl.roster:SetPoint("TOPLEFT", p, "TOPLEFT", CONTENT_X, -66); bl.roster:SetWidth(CARD_W - CONTENT_X - 30); bl.roster:SetHeight(14)
    if bl.roster.SetWordWrap then bl.roster:SetWordWrap(true) end
    if bl.roster.SetJustifyV then bl.roster:SetJustifyV("TOP") end
    -- nur das Symbol: Tooltip, Shift+Klick = Link in den Chat, Ziehen verschiebt den Feed (der Rest der Karte bleibt fuer die Maus frei)
    local hover = ringF
    hover:SetScript("OnEnter", function(self)
      local it = bl.it
      local tip = ns.api("GameTooltip")
      if not (it and type(tip) == "table") then return end
      local okTip, errTip = pcall(function()
        tip:SetOwner(self, "ANCHOR_LEFT")
        local hyper = it.link or (itemIdOf(it) and ("item:" .. itemIdOf(it)))
        local shown = false
        if it.rollID and type(tip.SetLootRollItem) == "function" then shown = pcall(tip.SetLootRollItem, tip, it.rollID) end
        if not shown and hyper and type(tip.SetHyperlink) == "function" then shown = pcall(tip.SetHyperlink, tip, hyper) end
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
    hover:RegisterForDrag("LeftButton")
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
    -- Wuerfel-Knoepfe wie im Blizzard-Fenster: Bedarf (Wuerfel), Gier/Transmog (Muenze), Passen (rotes X).
    -- Die Zahl im Knopf zeigt, wie viele diese Wahl getroffen haben; Maus darueber listet die Namen.
    bl.pills = {}
    for _, kind in ipairs(PILLS) do
      local b = UI.create("Button", nil, p); b:SetSize(PILL_W, 22)
      local surf = UI.surface(b, "panel2", UI.R.small, "line")
      local t = b:CreateTexture(nil, "ARTWORK"); t:SetSize(16, 16); t:SetPoint("LEFT", b, "LEFT", 5, 0)
      t:SetTexture(CHOICE_TEX[kind])
      local n = UI.text(b, 13, { 1, 1, 1 }, "LEFT", "medium"); n:SetPoint("LEFT", b, "LEFT", 25, 0); n:SetWidth(18)
      local pill = { btn = b, surf = surf, icon = t, count = n, kind = kind }
      bl.pills[kind] = pill
      b:RegisterForClicks("LeftButtonUp")
      b:RegisterForDrag("LeftButton")
      b:SetScript("OnDragStart", function() if dragFns.feed then dragFns.feed.start() end end)
      b:SetScript("OnDragStop", function() if dragFns.feed then dragFns.feed.stop() end end)
      b:SetScript("OnClick", function() Hud.PillClick(bl, kind) end)
      b:SetScript("OnEnter", function(self) Hud.PillTooltip(self, bl, kind) end)
      b:SetScript("OnLeave", function()
        local tip = ns.api("GameTooltip")
        if type(tip) == "table" then pcall(function() tip:Hide() end) end
      end)
    end
    -- X: diese Karte wegklicken (28 px, wird beim Darueberfahren hervorgehoben)
    local x = UI.create("Button", nil, p); x:SetSize(22, 22); x:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, -8)
    local xs = UI.surface(x, "panel2", UI.R.small, "line")
    local xl = UI.text(x, 16, "text", "CENTER", "game"); xl:SetPoint("CENTER", x, "CENTER", 0, 1); xl:SetText("×")
    x:RegisterForClicks("LeftButtonUp")
    x:RegisterForDrag("LeftButton")
    x:SetScript("OnDragStart", function() if dragFns.feed then dragFns.feed.start() end end)
    x:SetScript("OnDragStop", function() if dragFns.feed then dragFns.feed.stop() end end)
    x:SetScript("OnEnter", function() xs:SetRole("accent") end)
    x:SetScript("OnLeave", function() xs:SetRole("panel2") end)
    x:SetScript("OnClick", function() if bl.it then Hud.Dismiss(bl.it) end end)
    pcall(function() x:SetFrameLevel(p:GetFrameLevel() + 10) end)
    bl.close = x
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
      if it and Hud.IsActive(it) and (it.rollID or frac(it) > 0) then self.timer = math.max(self.timer, 3) end
    end
    Hud.UpdateBars()
    Hud.FadeCards()
    self.retry = (self.retry or 0) - (elapsed or 0)
    if self.retry <= 0 then
      self.retry = 1
      Hud.Prune()
      Hud.RenderFeed()   -- abgelaufene Karten ausblenden
      Hud.ResolveItems()
      for _, bl in ipairs(self.blocks) do   -- offene Wuerfe gegen C_LootHistory abgleichen (Ereignisse kommen nicht fuer jede Aenderung)
        if bl.it and not bl.it.done and not bl.it.test then pcall(ns.Rolls.RefreshHistory); break end
      end
    end
    self.timer = self.timer - (elapsed or 0)
    if self.timer <= 0 then Hud.PurgeTests(); self:Hide() end
  end)
  return f
end

-- Ist der Feed einsatzbereit? (Blizzards Wuerfelfenster wird nur ersetzt, wenn ja)
function Hud.Ready() return Hud.FeedOn() and feed() ~= nil end

-- Laeuft der Wurf noch (und kann man antworten)?
function Hud.IsActive(it)
  return type(it) == "table" and not it.done and (it.rollID ~= nil or it.test == true)
end

-- Welche Knoepfe: { sichtbar, erlaubt, Wurfart, Grund } je Wahl
function Hud.PillState(it, kind)
  local info = it.rollItem
  local active = Hud.IsActive(it)
  if kind == "need" then
    return true, not active or not info or info.canNeed, "need", info and info.reasonNeed
  elseif kind == "greed" then
    if info and info.canTransmog then return true, true, "transmog", nil end
    return true, not active or not info or info.canGreed, "greed", info and info.reasonGreed
  end
  return true, true, "pass", nil
end

-- Klick auf einen Knopf: antworten wie im Blizzard-Fenster (nur bei laufendem Wurf und erlaubter Wahl)
function Hud.PillClick(bl, kind)
  local it = bl.it
  if not it or not Hud.IsActive(it) then return false end
  local _, allowed, rollKind = Hud.PillState(it, kind)
  if not allowed then return false end
  local ok = ns.Rolls.Roll(it, rollKind)
  if ok then Hud.RenderFeed() end
  return ok
end

local CHOICE_LABEL = { need = "Bedarf", greed = "Gier", pass = "Passen", transmog = "Transmog" }
local TIP_KINDS = { need = { "need" }, greed = { "greed" }, pass = { "pass" } }

function Hud.PillTooltip(owner, bl, kind)
  local it = bl.it
  local tip = ns.api("GameTooltip")
  if not (it and type(tip) == "table") then return end
  pcall(function()
    local _, allowed, rollKind, reason = Hud.PillState(it, kind)
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    tip:SetText(CHOICE_LABEL[rollKind] or kind, 1, 1, 1)
    if Hud.IsActive(it) and not allowed and reason then tip:AddLine(reason, 1, 0.2, 0.2, true) end
    local n = 0
    for _, name in ipairs(it.order or {}) do
      local pl = it.players[name]
      for _, k in ipairs(TIP_KINDS[kind]) do
        if pl and pl.choice == k then
          n = n + 1
          if n == 1 then tip:AddLine(" ") end
          tip:AddDoubleLine(ns.Rolls.ClassName(name, pl.class or ns.Rolls.ClassFor(name)), pl.roll and tostring(pl.roll) or "", 1, 1, 1, 1, 0.82, 0.3)
        end
      end
    end
    if n == 0 then tip:AddLine("Noch niemand.", 0.6, 0.6, 0.6) end
    tip:Show()
  end)
end

-- Karte wegklicken: bleibt weg, auch wenn der Wurf noch Updates bekommt
function Hud.CanDismiss(it)
  return type(it) == "table" and not (Hud.IsActive(it) and not it.myChoice)
end
function Hud.Dismiss(it)
  if type(it) ~= "table" or not Hud.CanDismiss(it) then return false end   -- ein laufender, noch offener Wurf bleibt: sonst waere er nicht mehr bedienbar
  it.dismissed = true
  if Hud.sim then
    for k = #Hud.sim, 1, -1 do if Hud.sim[k].it == it then table.remove(Hud.sim, k) end end
    if #Hud.sim == 0 then Hud.sim = nil end
  end
  Hud.RenderFeed()
  return true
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

-- Weiches Ein-/Ausblenden: kurz einblenden, in den letzten FADE_SECONDS vor Ablauf der Anzeigedauer ausblenden
function Hud.FadeCards()
  local f = frames.feed
  if not f then return end
  local now = Hud.clock()
  for _, bl in ipairs(f.blocks) do
    local it = bl.it
    if it and bl.frame:IsShown() then
      local a = 1
      if it.shownAt then a = math.min(a, math.max(0.15, (now - it.shownAt) / 0.25)) end
      if it.done and it.doneAt then
        local remain = Hud.DoneSeconds() - (now - it.doneAt)
        a = math.min(a, math.max(0, remain / Hud.FADE_SECONDS))
      end
      bl.frame:SetAlpha(a)
    end
  end
end

-- Balken: laufender Wurf = abnehmend (Zeit), abgeschlossen = voll (gruen bzw. grau bei "alle gepasst"); Restzeit daneben
function Hud.UpdateBars()
  local f = frames.feed
  if not f then return end
  for _, bl in ipairs(f.blocks) do
    local it = bl.it
    if it then
      local fr = frac(it)
      bl.fillF:SetWidth(math.max(4, BAR_W * fr))
      if fr <= 0 then bl.fillF:Hide() else bl.fillF:Show() end
      local col = ns.UI.COLORS.accentHi
      if it.allpassed then col = ns.UI.COLORS.muted
      elseif it.done then col = { 0.37, 0.82, 0.42 } end
      bl.fill:SetColor(col)
      if it.done or fr <= 0 then bl.time:SetText("")
      else
        local tl, total = ns.Rolls.TimeLeft(it)
        local sec = tl or (fr * (((it.duration and it.duration > 0) and it.duration / 1000) or ns.Rolls.ROLL_SECONDS or 60))
        bl.time:SetText(math.ceil(sec) .. " s")
      end
    end
  end
end

-- Geschaetzte Zeilenzahl (Umbruch ab ca. 27 sichtbaren Zeichen)
local function visualLines(text)
  local n = 0
  for line in string.gmatch(text .. "\n", "(.-)\n") do
    line = string.gsub(line, "|T.-|t", "xx")
    line = string.gsub(line, "|c%x%x%x%x%x%x%x%x", "")
    line = string.gsub(line, "|r", "")
    n = n + math.max(1, math.ceil(#line / 27))
  end
  return n
end

-- Veraltete Drops nicht mehr zeigen: abgeschlossene (= alle haben gewaehlt, Ergebnis steht) nach der Anzeigedauer, nicht mehr
-- laufende, aber nie abgeschlossene nach STALE_SECONDS. Das Ausblenden ist weich (Ueberblenden in den letzten FADE_SECONDS).
Hud.DONE_MIN, Hud.DONE_MAX, Hud.DONE_DEFAULT = 3, 30, 10
Hud.STALE_SECONDS, Hud.FADE_SECONDS = 120, 0.8
function Hud.DoneSeconds()
  local v = tonumber(set().roll_show_secs)
  if not v then return Hud.DONE_DEFAULT end
  return math.max(Hud.DONE_MIN, math.min(Hud.DONE_MAX, v))
end
function Hud.SetDoneSeconds(v)
  v = math.floor(math.max(Hud.DONE_MIN, math.min(Hud.DONE_MAX, v)) + 0.5)
  if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings.roll_show_secs = v end
  if ns.UI and ns.UI.w and ns.UI.w.doneText then ns.UI.w.doneText:SetText(v .. " s") end
  return v
end
-- feine Uhr (GetTime), sonst Sekunden
function Hud.clock()
  local f = ns.api("GetTime")
  if type(f) == "function" then
    local ok, t = pcall(f)
    if ok and tonumber(t) then return t end
  end
  return ns.now() or 0
end
local function expired(it)
  if it.done then return it.doneAt ~= nil and Hud.clock() - it.doneAt > Hud.DoneSeconds() end
  local now = ns.now() or 0
  if Hud.IsActive(it) then return false end
  return now - (it.at or now) > Hud.STALE_SECONDS
end
function Hud.Prune()
  for i = #feedItems, 1, -1 do if expired(feedItems[i]) then table.remove(feedItems, i) end end
end

-- Welche Karten zeigen? Laufende Wuerfe immer zuerst gesichert, Rest mit den neuesten Eintraegen auffuellen. Anzeige in Ankunftsreihenfolge
-- (aelteste oben, neue unten): ein neuer Drop schiebt keine Knoepfe weg, waehrend man klickt.
local function pickCards(src)
  local chosen, taken = {}, {}
  for i = 1, #src do   -- laufende Wuerfe: die aeltesten zuerst (sie laufen am ehesten ab); ueberzaehlige neue behalten Blizzards Fenster
    local it = src[i]
    if not it.dismissed and not expired(it) and Hud.IsActive(it) and it.rollID and #chosen < CARDS then chosen[#chosen + 1] = i; taken[i] = true end
  end
  for i = #src, 1, -1 do
    local it = src[i]
    if not it.dismissed and not taken[i] and not expired(it) and #chosen < CARDS then chosen[#chosen + 1] = i; taken[i] = true end
  end
  table.sort(chosen, function(a, b) return a < b end)
  local out = {}
  for _, i in ipairs(chosen) do out[#out + 1] = src[i] end
  return out
end

-- Zu hohen Stapel verkleinern, damit alle Knoepfe auf dem Bildschirm bleiben (Hoehe in Feed-Einheiten; Groesse aus den Einstellungen = Obergrenze)
function Hud.FitFeed(height)
  local f = frames.feed
  if not f then return end
  local base = Hud.FeedScale()
  local scale = base
  local okp, screen = pcall(function() return ns.api("UIParent"):GetHeight() end)
  screen = okp and tonumber(screen) or nil
  -- Der Stapel waechst vom Anker (unten) nach oben: der Abstand des Ankers zum Bildschirmrand unten zaehlt mit (Offset in Feed-Einheiten),
  -- sonst ragen die obersten Karten oben aus dem Bildschirm und sind nicht bedienbar (Blizzards Fenster ist dann schon weg).
  local yOff = 0
  local okg, point, _, relPoint, _, y = pcall(f.GetPoint, f)
  if okg and type(point) == "string" and string.find(relPoint or point, "BOTTOM", 1, true) and tonumber(y) then yOff = math.max(0, tonumber(y)) end
  local need = height + yOff + 24   -- 24: Hinweiszeile ueber der obersten Karte
  if screen and screen > 0 and need * base > screen * Hud.FIT_SCREEN then
    scale = math.max(Hud.MIN_FIT_SCALE, screen * Hud.FIT_SCREEN / need)
  end
  scale = math.floor(scale * 100 + 0.5) / 100
  if f.fitScale ~= scale then f.fitScale = scale; f:SetScale(scale) end
  return scale
end

-- Hat der Wurf gerade eine sichtbare Karte? (Nur dann darf Blizzards Wuerfelfenster verschwinden.)
function Hud.Shows(it)
  local f = frames.feed
  if not (f and it and f:IsShown()) then return false end
  for _, bl in ipairs(f.blocks) do
    if bl.it == it and bl.frame:IsShown() then return true end
  end
  return false
end

-- Feed neu zeichnen: bis zu zehn Karten, Hoehe je nach Zeilenzahl. `list` ersetzt die echten Eintraege (Beispielansicht).
function Hud.RenderFeed(list)
  local f = frames.feed
  if not f then return end
  if not list and Hud.unlocked and Hud.sample then list = { Hud.sample } end   -- Verschiebe-Vorschau bleibt bei jedem Neuzeichnen stehen
  local vis = pickCards(list or feedItems)
  local compact = #vis >= COMPACT_FROM
  local y = 0
  for i = 1, CARDS do
    local it = vis[i]
    local bl = f.blocks[i]
    bl.it = it
    if it then
      it.shownAt = it.shownAt or Hud.clock()
      -- kompakte Karte: standardmaessig nur eine Statuszeile (Gewinner/eigener Wurf); mit Option "Namen" zusaetzlich die Namenslisten
      local txt, lines
      if Hud.NamesOn() then txt = Hud.RosterText(it, compact) else txt = Hud.StatusText(it) or "" end
      lines = math.min(7, visualLines(txt))
      if txt == "" then lines = 0 end
      local h = CARD_H + 14 * lines
      bl.frame:SetHeight(h)
      bl.frame:ClearAllPoints(); bl.frame:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, y)   -- erster Eintrag unten, weitere darueber
      bl.roster:SetHeight(14 * lines)
      y = y + h + GAP
      bl.frame:Show()
      if Hud.unlocked then bl.frame:SetAlpha(1) end   -- Vorschau: Einblenden/Ausblenden laeuft beim Verschieben nicht (OnUpdate ruht)
      bl.icon:SetTexture(Hud.IconFor(it))
      local qc = ns.Rolls.QualityColor and ns.Rolls.QualityColor(ns.Rolls.Quality(it))
      bl.ring:SetColor(qc or ns.UI.COLORS.line)
      bl.title:SetText(titleOf(it))
      bl.roster:SetText(txt)
      if bl.close then if Hud.CanDismiss(it) then bl.close:Show() else bl.close:Hide() end end
      local c = Hud.Counts(it)
      local active = Hud.IsActive(it)
      local x = CONTENT_X
      for _, kind in ipairs(PILLS) do
        local pill = bl.pills[kind]
        local show, allowed, rollKind = Hud.PillState(it, kind)
        if show then
          pill.btn:Show()
          pill.btn:ClearAllPoints(); pill.btn:SetPoint("TOPLEFT", bl.frame, "TOPLEFT", x, -40)
          x = x + PILL_W + 4
          local n = c[kind] or 0
          pill.count:SetText(tostring(n))
          local dim = active and not allowed
          local g = dim and 0.35 or 1
          pill.icon:SetVertexColor(g, g, g)
          local col = (n > 0 and not dim) and { 1, 1, 1 } or ns.UI.COLORS.muted
          pill.count:SetTextColor(col[1], col[2], col[3])
          pill.surf:SetRole((it.myChoice == rollKind) and "accentDim" or "panel2")   -- gewaehlt: Flaeche im Schematon (Kanten sind bei krummer Skalierung unsauber)
        else
          pill.btn:Hide()
        end
      end
    else
      bl.frame:Hide()
    end
  end
  -- Rahmen bleibt unveraendert (Anker unten rechts bewegt sich nie); Hinweistext ueber die oberste Karte
  local top
  for i = 1, CARDS do if vis[i] then top = f.blocks[i].frame end end
  if f.hint then f.hint:ClearAllPoints(); f.hint:SetPoint("BOTTOM", top or f, "TOP", 0, 4) end
  local sc = Hud.FitFeed(math.max(10, y - GAP))
  if f.lastN ~= #vis then
    f.lastN = #vis
    if ns.Rolls and ns.Rolls.Log then ns.Rolls.Log("Karten " .. #vis .. ", Hoehe " .. math.floor(y) .. ", Skala " .. tostring(sc)) end
  end
  if #vis == 0 and not Hud.unlocked and f:IsShown() then f:Hide() end
  Hud.UpdateBars()
  return #vis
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

-- Liste klein halten, aber nie einen laufenden Wurf entfernen (frueher: aeltester raus, auch wenn er noch lief)
local function trimFeed()
  while #feedItems > CARDS + 4 do
    local drop
    for i, x in ipairs(feedItems) do if not Hud.IsActive(x) then drop = i; break end end
    if not drop then return end
    table.remove(feedItems, drop)
  end
end

function Hud.RollUpdate(it)
  if type(it) ~= "table" then return end
  if not it.test then Hud.PurgeTests() end   -- ein echter Wurf verdraengt alle Test-Karten
  if it.done and not it.doneAt then it.doneAt = Hud.clock() end
  if expired(it) then return end   -- veralteter Drop (z. B. spaetes Update aus dem Beuteverlauf): nicht wieder zeigen
  Hud.Prune()
  if not (it.test or it.rollID or ns.Rolls.Tracked(it)) then return end
  local known = false
  for i, x in ipairs(feedItems) do if x == it then known = true end end
  if not known then
    feedItems[#feedItems + 1] = it
    trimFeed()
  end
  if not Hud.FeedOn() or Hud.unlocked then return end
  local f = feed()
  if not f then return end
  if Hud.RenderFeed() == 0 then return end
  f.timer = math.max(Hud.FEED_SECONDS, Hud.DoneSeconds() + 5)
  f:Show()
end

-- ---------------------------------------------------------------- Test-Wuerfel (Simulation, ohne Verlauf/Chat)
-- Spielt Wuerfe mit 5 Spielern durch (du, zuerst "offen", + Arthas, Jaina, Thrall, Sylvanas). Ohne Nummer laufen DREI Gegenstaende gleichzeitig
-- (2291, 19019, 21839); mit Nummer(n) genau diese. Bedarf/Gier/Passen kannst du selbst klicken; nach 12 s endet jeder Wurf.
Hud.TEST_ITEMS = { 2291, 19019, 21839 }
Hud.TEST_ITEM = Hud.TEST_ITEMS[1]
local TEST_PLAYERS = { { "Arthas", "WARRIOR" }, { "Jaina", "MAGE" }, { "Thrall", "SHAMAN" }, { "Sylvanas", "HUNTER" } }
-- je Gegenstand: Wahl und Wurf der vier Mitspieler (Wuerfe werden erst am Ende sichtbar)
local TEST_SCRIPTS = {
  { choices = { "need", "greed", "pass", "greed" }, rolls = { 87, 64, nil, 72 } },
  { choices = { "greed", "need", "need", "pass" }, rolls = { 55, 91, 48, nil } },
  { choices = { "pass", "pass", "greed", "need" }, rolls = { nil, nil, 66, 83 } },
}

-- Test-Wuerfe aus dem Feed nehmen (beim Schliessen, nach Ablauf des Feeds und sobald ein echter Wurf kommt)
function Hud.PurgeTests()
  for i = #feedItems, 1, -1 do if feedItems[i].test then table.remove(feedItems, i) end end
  Hud.sim = nil
end
local function purgeTests() Hud.PurgeTests() end

local function newTestRoll(itemID, idx, me, myClass)
  local info = ns.Rolls.ItemInfo(itemID)
  local name = info and info.name
  if not name then   -- unbekannt: Client zum Laden anstossen (Tooltip-Abfrage), Symbol/Name folgen per ResolveItems
    local tip = ns.api("GameTooltip")
    if type(tip) == "table" then pcall(function() tip:SetOwner(ns.api("UIParent"), "ANCHOR_NONE"); tip:SetHyperlink("item:" .. itemID); tip:Hide() end) end
  end
  local it = { key = name or ("Gegenstand " .. itemID), link = info and info.link, id = itemID, icon = info and info.icon, players = {}, order = {},
               test = true, at = ns.now(), quality = info and info.quality, duration = 12000,
               rollItem = { canNeed = true, canGreed = true, canTransmog = false } }
  local function pick(n2, choice, class)
    if not it.players[n2] then it.order[#it.order + 1] = n2 end
    local old = it.players[n2]
    it.players[n2] = { choice = choice, roll = old and old.roll or nil, class = class }
  end
  it.onRoll = function(kind)
    pick(me, (kind == "transmog") and "greed" or kind, myClass)
    Hud.RollUpdate(it)
  end
  local sc = TEST_SCRIPTS[(idx - 1) % #TEST_SCRIPTS + 1]
  local o = (idx - 1) * 0.7
  local steps = { { 0.0, function() pick(me, "open", myClass) end } }   -- du stehst zuerst als "offen" in der Liste
  for k, pl in ipairs(TEST_PLAYERS) do
    steps[#steps + 1] = { o + (k - 1) * 1.4, function() pick(pl[1], sc.choices[k], pl[2]) end }
  end
  steps[#steps + 1] = { 9.5, function() local m = it.players[me]; if m and m.choice == "open" then m.choice = "pass" end end }
  steps[#steps + 1] = { 10.0, function()
    for k, pl in ipairs(TEST_PLAYERS) do
      local p = it.players[pl[1]]
      if p and sc.rolls[k] and p.choice ~= "pass" then p.roll = sc.rolls[k] end
    end
    local m = it.players[me]
    if m and m.choice ~= "pass" then m.roll = (m.choice == "need") and 77 or 52 end
  end }
  steps[#steps + 1] = { 12.0, function()
    local best, bestRoll, tier
    for _, kind in ipairs({ "need", "greed" }) do
      for _, n2 in ipairs(it.order) do
        local p = it.players[n2]
        if p.choice == kind and p.roll and (not bestRoll or p.roll > bestRoll) then best, bestRoll = n2, p.roll end
      end
      if best then break end
    end
    it.winner, it.allpassed = best, (best == nil) or nil
    it.done = true
  end }
  return it, steps
end

function Hud.TestFeed(...)
  local ids = {}
  for _, v in ipairs({ ... }) do local n = tonumber(v); if n then ids[#ids + 1] = n end end
  if #ids == 0 then ids = Hud.TEST_ITEMS end
  local me = ns.MyName() or "Du"
  local okc, _, myClass = ns.call("UnitClass", "player")
  purgeTests()
  Hud.sim = {}
  local first
  for idx, id in ipairs(ids) do
    local it, steps = newTestRoll(id, idx, me, okc and myClass or nil)
    Hud.sim[#Hud.sim + 1] = { it = it, steps = steps, t = 0, i = 1 }
    feedItems[#feedItems + 1] = it
    first = first or it
  end
  Hud.StepSim(0)
  return first
end

function Hud.StepSim(dt)
  local list = Hud.sim
  if not list then return end
  local changed
  for k = #list, 1, -1 do
    local sim = list[k]
    sim.t = sim.t + dt
    while sim.steps[sim.i] and sim.t >= sim.steps[sim.i][1] do
      sim.steps[sim.i][2](); sim.i = sim.i + 1; changed = true
    end
    if not sim.steps[sim.i] then table.remove(list, k) end   -- fertig; die Karte bleibt stehen
  end
  if changed then
    local was = Hud.unlocked
    Hud.unlocked = false
    for _, it in ipairs(feedItems) do if it.test then Hud.RollUpdate(it) end end
    Hud.unlocked = was
  end
  if #list == 0 then Hud.sim = nil end
end

function Hud.HideFeed()
  Hud.sim = nil
  purgeTests()
  if frames.feed then frames.feed:Hide() end
end

function Hud.Test()
  Hud.TestBanner()
end

-- ---------------------------------------------------------------- Verschieben
function Hud.SetUnlocked(on)
  Hud.unlocked = on and true or false
  if not Hud.unlocked then Hud.sample = nil end
  local b, f, al = banner(), feed(), Hud.AlertAnchor()
  for key, fr in pairs({ banner = b, feed = f, alert = al }) do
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
      local sample = { key = "Beispiel-Gegenstand", quality = 4, id = nil, icon = QMARK, test = true, duration = 60000, rollItem = { canNeed = true, canGreed = true }, order = { "Anna", "Bob", "Cara", "Dirk" }, at = ns.now(),
        players = { Anna = { choice = "need", roll = 87, class = "PRIEST" }, Bob = { choice = "need", roll = 45, class = "ROGUE" }, Cara = { choice = "greed", roll = 63, class = "DRUID" }, Dirk = { choice = "pass", class = "HUNTER" } } }
      Hud.sample = sample
      Hud.RenderFeed({ sample })
    end
  end
  if ns.UI and ns.UI.RefreshHudButtons then pcall(ns.UI.RefreshHudButtons) end
  return Hud.unlocked
end

function Hud.ToggleUnlock() return Hud.SetUnlocked(not Hud.unlocked) end

function Hud.Frames() return frames end
