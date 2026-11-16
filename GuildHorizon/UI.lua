-- Ingame-Oberflaeche (Lua 5.1). BEWUSST ohne Blizzard-Vorlagen (Template-Namen im Forever-Client unverified):
-- nur CreateFrame/CreateTexture/CreateFontString/Fonts-Objekte. Lazy erzeugt und pcall-geschuetzt: ein UI-Fehler
-- darf die Datenerfassung nie beeintraechtigen. Logo: Media/logo.tga (256x256, 32 Bit, aus assets/img/logo_v1.png).
local _, ns = ...

local UI = {}
ns.UI = UI

local C = {
  bg = { 0.055, 0.063, 0.086, 0.97 }, surface = { 0.09, 0.10, 0.135, 1 }, surface2 = { 0.12, 0.135, 0.18, 1 },
  line = { 0.17, 0.19, 0.25, 1 }, text = { 0.91, 0.92, 0.95 }, muted = { 0.56, 0.59, 0.68 },
  gold = { 0.95, 0.72, 0.29 }, goldHi = { 1.0, 0.83, 0.48 }, dark = { 0.10, 0.075, 0.02 },
  ok = { 0.25, 0.83, 0.61 }, warn = { 0.95, 0.64, 0.29 }, err = { 1.0, 0.42, 0.42 }, idle = { 0.49, 0.52, 0.60 },
}
UI.COLORS = C
UI.WIDTH, UI.HEIGHT = 520, 660

local function create(kind, name, parent)
  local fn = ns.api("CreateFrame")
  if type(fn) ~= "function" then error("CreateFrame fehlt") end
  return fn(kind, name, parent)
end

local function media(file) return "Interface\\AddOns\\" .. (ns.ADDON_NAME or "GuildHorizon") .. "\\Media\\" .. file end
UI.media = media

local function rect(parent, layer, c, alpha)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND")
  local a = alpha or c[4] or 1
  if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], a) else t:SetTexture(c[1], c[2], c[3], a) end
  return t
end

-- 1-Pixel-Rahmen aus vier Texturen
local function border(frame, c)
  local function edge(p1, p2, w, h)
    local t = rect(frame, "BORDER", c)
    t:SetPoint(p1, frame, p1, 0, 0); t:SetPoint(p2, frame, p2, 0, 0)
    if w then t:SetWidth(w) end
    if h then t:SetHeight(h) end
  end
  edge("TOPLEFT", "TOPRIGHT", nil, 1); edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
  edge("TOPLEFT", "BOTTOMLEFT", 1, nil); edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
end

local function text(parent, size, color, justify, template)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
  pcall(function()
    local font, _, flags = fs:GetFont()
    if font then fs:SetFont(font, size or 12, flags) end
  end)
  local col = color or C.text
  fs:SetTextColor(col[1], col[2], col[3])
  fs:SetJustifyH(justify or "LEFT")
  return fs
end

local function card(parent, x, y, w, h)
  local f = create("Frame", nil, parent)
  f:SetSize(w, h)
  f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  rect(f, "BACKGROUND", C.surface):SetAllPoints()
  border(f, C.line)
  return f
end

function UI.Button(parent, label, w, h, primary, onclick)
  local b = create("Button", nil, parent)
  b:SetSize(w, h)
  rect(b, "BACKGROUND", primary and C.gold or C.surface2):SetAllPoints()
  if not primary then border(b, C.line) end
  rect(b, "HIGHLIGHT", { 1, 1, 1 }, 0.12):SetAllPoints()
  local fs = text(b, 12, primary and C.dark or C.text, "CENTER")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetText(label)
  b.label = fs
  b:SetScript("OnClick", function(self, button) onclick(self, button) end)
  return b
end

function UI.Check(parent, label, get, set)
  local b = create("Button", nil, parent)
  b:SetSize(420, 22)
  local box = rect(b, "ARTWORK", C.line)
  box:SetSize(18, 18); box:SetPoint("LEFT", b, "LEFT", 0, 0)
  local inner = rect(b, "OVERLAY", C.gold)
  inner:SetSize(10, 10); inner:SetPoint("CENTER", box, "CENTER", 0, 0)
  local fs = text(b, 12, C.text, "LEFT")
  fs:SetPoint("LEFT", b, "LEFT", 28, 0)
  fs:SetText(label)
  function b.Refresh()
    if get() then inner:Show() else inner:Hide() end
  end
  b:SetScript("OnClick", function() set(not get()); b.Refresh() end)
  b.Refresh()
  return b
end

local function ago(seconds)
  if seconds < 45 then return "gerade eben" end
  if seconds < 3600 then return "vor " .. math.max(1, math.floor(seconds / 60)) .. " Min." end
  if seconds < 86400 then return "vor " .. math.floor(seconds / 3600) .. " Std." end
  return "vor " .. math.floor(seconds / 86400) .. " Tg."
end
UI.ago = ago

-- Status-Ampel: ok | warn | error | idle (Texte fuer Nicht-Techniker)
function UI.ComputeStatus()
  local db = GuildHorizonDB
  if type(db) ~= "table" then return "error", "Nicht geladen", "Das Addon hat noch keine Daten angelegt." end
  if ns.state.lastError then return "error", "Fehler im Addon", tostring(ns.state.lastError) end
  if not ns.Active() then return "idle", "Keine Gilde – Addon ruht", "Dieser Charakter ist in keiner Gilde. Es wird nichts erfasst, gezählt oder gespeichert." end
  local s = db.snapshot
  if ns.state.lastCommitError == "name-unvollstaendig" then
    return "warn", "Voller Name nicht lesbar", "Das Gilden-Roster liefert den Namen nicht – ohne ihn wird nichts gespeichert. „Jetzt scannen“ versucht es erneut."
  end
  if not s then return "warn", "Noch kein Snapshot", "Er entsteht ca. " .. ns.STARTUP_DELAY .. " s nach dem Login oder mit „Jetzt scannen“." end
  local age = ns.now() - (s.captured_at or 0)
  if not s.guild_roster then
    return "warn", "Snapshot ohne Gilden-Roster", "Gilde nicht gelesen oder noch nicht eingetroffen – „Jetzt scannen“ versucht es erneut."
  end
  return "ok", "Bereit", "Letzter Snapshot " .. ago(age) .. ". Mit /reload oder beim Abmelden schreibt WoW die Datei; der Companion lädt sie dann hoch."
end

local TABS = { "Übersicht", "Gildenruhm", "Einstellungen", "Info" }
UI.TABS = TABS
UI.ROWS_PER_PAGE = 6
UI.ROW_H = 62
local CLASS_ATLAS = "Interface\\WorldStateFrame\\ICONS-CLASSES"

local function iconPath(name) return "Interface\\Icons\\" .. tostring(name or ns.ACH_FALLBACK_ICON) end
UI.iconPath = iconPath

local function sorted_achievements()
  local catOrder = {}
  for i, c in ipairs(ns.CATEGORIES) do catOrder[c.id] = i end
  local list = {}
  for _, a in ipairs(ns.ACHIEVEMENTS) do list[#list + 1] = a end
  table.sort(list, function(x, y)
    local cx, cy = catOrder[x.cat] or 99, catOrder[y.cat] or 99
    if cx ~= cy then return cx < cy end
    local tx, ty = ns.TIERS[x.tier].order, ns.TIERS[y.tier].order
    if tx ~= ty then return tx < ty end
    return x.goal < y.goal
  end)
  return list
end
UI.sorted_achievements = sorted_achievements

local function catName(id)
  for _, c in ipairs(ns.CATEGORIES) do if c.id == id then return c.name end end
  return ""
end

function UI.Refresh()
  local w = UI.w
  if not (UI.frame and w) then return end
  local db = GuildHorizonDB or {}
  local s, set = db.snapshot, db.settings or {}
  local lvl, head, detail = UI.ComputeStatus()
  local col = C[lvl] or C.idle
  local tab = UI.tab or 1
  if tab == 1 then
    w.dot:SetVertexColor(col[1], col[2], col[3])
    w.headline:SetText(head); w.headline:SetTextColor(col[1], col[2], col[3])
    w.detail:SetText(detail)
    local ch = s and s.character or {}
    w.rChar:SetText(ch.name and (ch.name .. (ch.level and ("  (Level " .. ch.level .. ")") or "")) or "–")
    w.rGuild:SetText((s and s.source and s.source.guild_name) or "keine / nicht gelesen")
    w.rRoster:SetText(s and s.guild_roster and (#s.guild_roster .. " Mitglieder") or "nicht enthalten")
    local p = s and s.position
    w.rPos:SetText(p and ("Karte " .. tostring(p.map_id) .. (p.zone and ("  ·  " .. p.zone) or "")) or (set.position == false and "aus (Datenschutz)" or "keine"))
    w.rSnap:SetText(s and ("#" .. tostring(s.revision) .. "  ·  " .. ago(ns.now() - (s.captured_at or 0))) or "–")
    local pts, n = ns.Progress.Points()
    w.rFame:SetText(pts .. " Punkte  ·  " .. n .. " von " .. #ns.ACHIEVEMENTS .. " Erfolgen (lokal, vorläufig)")
  elseif tab == 2 then
    UI.RefreshFame()
  elseif tab == 3 then
    for _, c in ipairs(w.checks) do c.Refresh() end
  elseif tab == 4 then
    UI.RefreshInfo()
  end
end

-- ---------------------------------------------------------------- Reiter 2: Gildenruhm
function UI.FillRow(row, a, m, done)
  local tier = ns.TIERS[a.tier]
  local tc = tier.color
  row.icon:SetTexture(iconPath(a.icon))
  if done then row.icon:SetVertexColor(1, 1, 1) else row.icon:SetVertexColor(0.45, 0.45, 0.45) end
  row.edge:SetColorTexture(tc[1], tc[2], tc[3], 1)
  row.title:SetText(a.title); row.title:SetTextColor(tc[1], tc[2], tc[3])
  row.desc:SetText(a.desc)
  row.meta:SetText(tier.name .. "  ·  " .. a.points .. " P.")
  row.meta:SetTextColor(tc[1], tc[2], tc[3])
  row.cat:SetText(catName(a.cat))
  local v = m[a.metric] or 0
  local frac = math.min(1, v / a.goal)
  if a.classes then
    row.barBg:Hide(); row.bar:Hide()
    row.strip:Show()
    for i, c in ipairs(ns.CLASSES) do
      local t = row.classIcons[i]
      if m.class_set[c.token] then t:SetVertexColor(1, 1, 1) else t:SetVertexColor(0.3, 0.3, 0.3) end
    end
  else
    row.strip:Hide()
    row.barBg:Show(); row.bar:Show()
    row.bar:SetWidth(math.max(1, math.floor(300 * frac)))
    local fc = done and C.ok or C.gold
    row.bar:SetColorTexture(fc[1], fc[2], fc[3], 1)
  end
  local shown = math.min(v, a.goal)
  row.count:SetText((done and "✓ " or "") .. ns.Progress.FormatValue(a, shown) .. " / " .. ns.Progress.FormatValue(a, a.goal) .. (a.unit == "gold" and " Gold" or ""))
  row.count:SetTextColor(done and C.ok[1] or C.muted[1], done and C.ok[2] or C.muted[2], done and C.ok[3] or C.muted[3])
end

function UI.RefreshFame()
  local w = UI.w
  local list = UI.list or sorted_achievements()
  UI.list = list
  local pages = math.max(1, math.ceil(#list / UI.ROWS_PER_PAGE))
  if (UI.page or 1) > pages then UI.page = pages end
  local page = UI.page or 1
  local pts, n = ns.Progress.Points()
  w.fameNum:SetText(tostring(pts))
  w.fameSub:SetText(n .. " von " .. #list .. " Erfolgen  ·  vorläufige Punkte")
  if not ns.Active() then
    w.fameHint:SetText("Keine Gilde erkannt – der Fortschritt ruht, bis du in einer Gilde bist.")
  else
    w.fameHint:SetText("Gezählt ab Level " .. ns.ACH_MIN_LEVEL .. ". Gemeinsame Erfolge zeigen hier deinen Account; den Gildenstand wertet später die Website aus.")
  end
  local m = ns.Progress.Metrics()
  local done = (GuildHorizonDB and GuildHorizonDB.ach_local) or {}
  for i = 1, UI.ROWS_PER_PAGE do
    local a = list[(page - 1) * UI.ROWS_PER_PAGE + i]
    local row = w.rows[i]
    if a then row.frame:Show(); UI.FillRow(row, a, m, done[a.id] ~= nil) else row.frame:Hide() end
  end
  w.pageText:SetText("Seite " .. page .. " / " .. pages)
end

function UI.SetPage(p)
  UI.page = p
  UI.RefreshFame()
end

-- ---------------------------------------------------------------- Reiter 4: Info
function UI.RefreshInfo()
  local w = UI.w
  local function yes(v) return v and "|cff40d49bvorhanden|r" or "|cffff6b6bfehlt|r" end
  local a = ns.api
  local msg = type(a("C_ChatInfo.SendAddonMessage")) == "function" or type(a("SendAddonMessage")) == "function"
  local lines = {
    "Kampflog (Monster zählen): " .. yes(type(a("CombatLogGetCurrentEventInfo")) == "function"),
    "Gildenbank-Einzahlung erkennen: " .. yes(type(a("hooksecurefunc")) == "function" and type(a("DepositGuildBankMoney")) == "function"),
    "Einladungen erkennen: " .. yes(type(a("hooksecurefunc")) == "function" and (type(a("GuildInvite")) == "function" or type(a("C_GuildInfo.Invite")) == "function")),
    "Addon-Nachrichten (Sync folgt): " .. yes(msg),
  }
  w.apiText:SetText(table.concat(lines, "\n"))
  local st = ns.state
  w.hookText:SetText("Aktive Haken: Einzahlung " .. ((st.hooks and st.hooks.deposit) and "ja" or "nein") .. ", Einladung "
                     .. ((st.hooks and st.hooks.invite) and "ja" or "nein") .. ", Kampflog "
                     .. ((st.events and st.events.COMBAT_LOG_EVENT_UNFILTERED) and "ja" or "nein"))
end

function UI.SelectTab(i)
  if not UI.Ensure() then return false end
  UI.tab = i
  for k, pg in ipairs(UI.w.pages) do
    if k == i then pg:Show() else pg:Hide() end
    local t = UI.w.tabs[k]
    local on = k == i
    t.label:SetTextColor((on and C.gold or C.muted)[1], (on and C.gold or C.muted)[2], (on and C.gold or C.muted)[3])
    if on then t.bar:Show() else t.bar:Hide() end
  end
  UI.Refresh()
  return true
end

function UI.Create()
  local parent = ns.api("UIParent")
  local f = create("Frame", "GuildHorizonFrame", parent)
  UI.frame = f
  f:SetSize(UI.WIDTH, UI.HEIGHT)
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  local pos = (GuildHorizonDB and GuildHorizonDB.ui) or {}
  f:SetPoint(pos.point or "CENTER", parent, pos.rel or "CENTER", pos.x or 0, pos.y or 0)
  rect(f, "BACKGROUND", C.bg):SetAllPoints()
  border(f, C.gold)
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local ok, point, _, rel, x, y = pcall(self.GetPoint, self)
    if ok and GuildHorizonDB then GuildHorizonDB.ui = { point = point, rel = rel, x = x, y = y } end
  end)
  local specials = ns.api("UISpecialFrames")
  if type(specials) == "table" then table.insert(specials, "GuildHorizonFrame") end   -- ESC schliesst

  local w = { pages = {}, tabs = {}, checks = {}, rows = {} }
  UI.w = w
  local CW = UI.WIDTH - 28

  -- Kopf
  local logo = f:CreateTexture(nil, "ARTWORK")
  logo:SetSize(64, 64); logo:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -10)
  logo:SetTexture(media("logo"))
  local title = text(f, 22, C.gold, "LEFT"); title:SetPoint("TOPLEFT", f, "TOPLEFT", 88, -18); title:SetText("GuildHorizon")
  local slogan = text(f, 11, C.muted, "LEFT"); slogan:SetPoint("TOPLEFT", f, "TOPLEFT", 90, -46); slogan:SetText("Your Guild. Connected.")
  local ver = text(f, 11, C.muted, "RIGHT"); ver:SetPoint("TOPRIGHT", f, "TOPRIGHT", -44, -18); ver:SetText("v" .. ns.VERSION)
  local close = UI.Button(f, "X", 24, 24, false, function() UI.Hide() end)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -10)

  -- Reiter
  local tabW = math.floor((CW - 3 * 4) / 4)
  for i, name in ipairs(TABS) do
    local b = create("Button", nil, f)
    b:SetSize(tabW, 28)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 14 + (i - 1) * (tabW + 4), -86)
    rect(b, "BACKGROUND", C.surface):SetAllPoints()
    rect(b, "HIGHLIGHT", { 1, 1, 1 }, 0.10):SetAllPoints()
    local bar = rect(b, "OVERLAY", C.gold); bar:SetHeight(2)
    bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0); bar:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    local fs = text(b, 12, C.muted, "CENTER"); fs:SetPoint("CENTER", b, "CENTER", 0, 0); fs:SetText(name)
    b.label, b.bar = fs, bar
    b:SetScript("OnClick", function() UI.SelectTab(i) end)
    w.tabs[i] = b
  end
  local sep = rect(f, "ARTWORK", C.line); sep:SetHeight(1)
  sep:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -118); sep:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -118)

  for i = 1, #TABS do
    local pg = create("Frame", nil, f)
    pg:SetSize(UI.WIDTH, UI.HEIGHT - 124)
    pg:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -124)
    w.pages[i] = pg
  end

  -- ===== Reiter 1: Uebersicht
  local p1 = w.pages[1]
  local st = card(p1, 14, -4, CW, 222)
  w.dot = rect(st, "OVERLAY", { 1, 1, 1 }); w.dot:SetSize(12, 12); w.dot:SetPoint("TOPLEFT", st, "TOPLEFT", 16, -18)
  w.headline = text(st, 15, C.text, "LEFT"); w.headline:SetPoint("TOPLEFT", st, "TOPLEFT", 36, -15)
  w.detail = text(st, 11, C.muted, "LEFT"); w.detail:SetPoint("TOPLEFT", st, "TOPLEFT", 36, -38)
  w.detail:SetWidth(CW - 56); w.detail:SetHeight(32)
  if w.detail.SetWordWrap then w.detail:SetWordWrap(true) end
  local function row(idx, caption)
    local y = -84 - (idx - 1) * 21
    local c = text(st, 12, C.muted, "LEFT"); c:SetPoint("TOPLEFT", st, "TOPLEFT", 16, y); c:SetText(caption)
    local v = text(st, 12, C.text, "LEFT"); v:SetPoint("TOPLEFT", st, "TOPLEFT", 110, y)
    return v
  end
  w.rChar, w.rGuild, w.rRoster, w.rPos, w.rSnap, w.rFame =
    row(1, "Charakter"), row(2, "Gilde"), row(3, "Roster"), row(4, "Position"), row(5, "Snapshot"), row(6, "Gildenruhm")
  w.btnScan = UI.Button(p1, "Jetzt scannen", 150, 30, true, function() UI.DoScan() end)
  w.btnScan:SetPoint("TOPLEFT", p1, "TOPLEFT", 14, -238)
  w.btnFame = UI.Button(p1, "Gildenruhm ansehen", 170, 30, false, function() UI.SelectTab(2) end)
  w.btnFame:SetPoint("LEFT", w.btnScan, "RIGHT", 10, 0)
  w.btnChat = UI.Button(p1, "Status im Chat", 130, 30, false, function() ns.HandleSlash("status") end)
  w.btnChat:SetPoint("LEFT", w.btnFame, "RIGHT", 10, 0)
  local gd = card(p1, 14, -284, CW, 112)
  local gt = text(gd, 13, C.gold, "LEFT"); gt:SetPoint("TOPLEFT", gd, "TOPLEFT", 16, -10); gt:SetText("Kurzanleitung")
  local gx = text(gd, 11, C.muted, "LEFT"); gx:SetPoint("TOPLEFT", gd, "TOPLEFT", 16, -30)
  gx:SetWidth(CW - 32); gx:SetHeight(76)
  if gx.SetWordWrap then gx:SetWordWrap(true) end
  gx:SetText("1. Companion-App installieren und einrichten.\n2. Einfach spielen – das Addon erfasst automatisch, aber nur in einer Gilde.\n"
             .. "3. /reload oder Abmelden: WoW schreibt die Datei, der Companion lädt sie hoch.")

  -- ===== Reiter 2: Gildenruhm
  local p2 = w.pages[2]
  local hd = card(p2, 14, -4, CW, 70)
  w.fameNum = text(hd, 30, C.gold, "LEFT"); w.fameNum:SetPoint("TOPLEFT", hd, "TOPLEFT", 16, -10)
  local flab = text(hd, 11, C.muted, "LEFT"); flab:SetPoint("TOPLEFT", hd, "TOPLEFT", 16, -48); flab:SetText("Gildenruhm")
  w.fameSub = text(hd, 12, C.text, "LEFT"); w.fameSub:SetPoint("TOPLEFT", hd, "TOPLEFT", 130, -14)
  w.fameHint = text(hd, 10, C.muted, "LEFT"); w.fameHint:SetPoint("TOPLEFT", hd, "TOPLEFT", 130, -32)
  w.fameHint:SetWidth(CW - 146); w.fameHint:SetHeight(30)
  if w.fameHint.SetWordWrap then w.fameHint:SetWordWrap(true) end
  for i = 1, UI.ROWS_PER_PAGE do
    local fr = card(p2, 14, -82 - (i - 1) * UI.ROW_H, CW, UI.ROW_H - 4)
    local r = { frame = fr }
    r.edge = rect(fr, "ARTWORK", C.gold); r.edge:SetWidth(3)
    r.edge:SetPoint("TOPLEFT", fr, "TOPLEFT", 0, 0); r.edge:SetPoint("BOTTOMLEFT", fr, "BOTTOMLEFT", 0, 0)
    r.icon = fr:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(40, 40); r.icon:SetPoint("TOPLEFT", fr, "TOPLEFT", 12, -9)
    r.title = text(fr, 13, C.text, "LEFT"); r.title:SetPoint("TOPLEFT", fr, "TOPLEFT", 60, -6)
    r.meta = text(fr, 11, C.muted, "RIGHT"); r.meta:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -10, -7)
    r.desc = text(fr, 10, C.muted, "LEFT"); r.desc:SetPoint("TOPLEFT", fr, "TOPLEFT", 60, -23)
    r.desc:SetWidth(CW - 80); r.desc:SetHeight(14)
    r.barBg = rect(fr, "ARTWORK", C.line); r.barBg:SetSize(300, 6); r.barBg:SetPoint("TOPLEFT", fr, "TOPLEFT", 60, -43)
    r.bar = rect(fr, "OVERLAY", C.gold); r.bar:SetSize(1, 6); r.bar:SetPoint("TOPLEFT", fr, "TOPLEFT", 60, -43)
    r.count = text(fr, 10, C.muted, "LEFT"); r.count:SetPoint("TOPLEFT", fr, "TOPLEFT", 368, -41)
    r.cat = text(fr, 9, C.muted, "RIGHT"); r.cat:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -10, -41)
    r.strip = create("Frame", nil, fr); r.strip:SetSize(300, 16); r.strip:SetPoint("TOPLEFT", fr, "TOPLEFT", 60, -39)
    r.classIcons = {}
    for k, c in ipairs(ns.CLASSES) do
      local t = r.strip:CreateTexture(nil, "ARTWORK")
      t:SetSize(16, 16); t:SetPoint("TOPLEFT", r.strip, "TOPLEFT", (k - 1) * 20, 0)
      t:SetTexture(CLASS_ATLAS); if t.SetTexCoord then t:SetTexCoord(c.tc[1], c.tc[2], c.tc[3], c.tc[4]) end
      r.classIcons[k] = t
    end
    w.rows[i] = r
  end
  w.prev = UI.Button(p2, "‹ Zurück", 90, 26, false, function() UI.SetPage(math.max(1, (UI.page or 1) - 1)) end)
  w.prev:SetPoint("TOPLEFT", p2, "TOPLEFT", 14, -82 - UI.ROWS_PER_PAGE * UI.ROW_H - 2)
  w.next = UI.Button(p2, "Weiter ›", 90, 26, false, function() UI.SetPage((UI.page or 1) + 1) end)
  w.next:SetPoint("TOPRIGHT", p2, "TOPRIGHT", -14, -82 - UI.ROWS_PER_PAGE * UI.ROW_H - 2)
  w.pageText = text(p2, 11, C.muted, "CENTER"); w.pageText:SetPoint("TOP", p2, "TOP", 0, -82 - UI.ROWS_PER_PAGE * UI.ROW_H + 4)
  w.pageText:SetWidth(120)

  -- ===== Reiter 3: Einstellungen
  local p3 = w.pages[3]
  local function setting(key, default)
    return function()
      local v = GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings[key]
      if v == nil then return default end
      return v
    end
  end
  local function setter(key)
    return function(v)
      if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings[key] = v and true or false end
      if key == "minimap" then UI.UpdateMinimapVisibility() elseif key == "position" or key == "notes" then pcall(ns.Commit, "privacy") end
      UI.Refresh()
    end
  end
  local function option(card_, y, label, key, default, hint)
    local c = UI.Check(card_, label, setting(key, default), setter(key))
    c:SetPoint("TOPLEFT", card_, "TOPLEFT", 16, y)
    w.checks[#w.checks + 1] = c
    w.byKey = w.byKey or {}
    w.byKey[key] = c
    if hint then
      local h = text(card_, 10, C.muted, "LEFT"); h:SetPoint("TOPLEFT", card_, "TOPLEFT", 44, y - 22)
      h:SetWidth(CW - 64); h:SetHeight(26)
      if h.SetWordWrap then h:SetWordWrap(true) end
      h:SetText(hint)
    end
  end
  local c1 = card(p3, 14, -4, CW, 124)
  local t1 = text(c1, 13, C.gold, "LEFT"); t1:SetPoint("TOPLEFT", c1, "TOPLEFT", 16, -12); t1:SetText("Anzeige")
  option(c1, -38, "Minimap-Symbol anzeigen", "minimap", true)
  option(c1, -66, "Erfolge im Chat melden", "notify", true, "Eine Zeile im Chat, sobald du einen Erfolg freischaltest.")
  local c2 = card(p3, 14, -136, CW, 292)
  local t2 = text(c2, 13, C.gold, "LEFT"); t2:SetPoint("TOPLEFT", c2, "TOPLEFT", 16, -12); t2:SetText("Daten & Datenschutz")
  option(c2, -38, "Meine Position sammeln", "position", true, "Karte, Zone und Koordinaten deines Charakters, nur lokal gespeichert. Gesendet wird erst durch den Companion.")
  option(c2, -92, "Öffentliche Gildennotizen sammeln", "notes", true, "Offiziersnotizen werden nie gelesen.")
  option(c2, -146, "Meine Position mit Gilden-Addons teilen", "share_position", false,
         "Freiwillig, standardmäßig aus. Wird mit dem Gilden-Sync (kommende Version) wirksam; auf der Website sehen es nur Administratoren.")
  option(c2, -200, "Gilden-Sync aktivieren", "sync", true, "Austausch mit anderen GuildHorizon-Addons deiner Gilde (kommende Version).")
  local note = text(c2, 10, C.muted, "LEFT"); note:SetPoint("TOPLEFT", c2, "TOPLEFT", 16, -256)
  note:SetWidth(CW - 32); note:SetHeight(28)
  if note.SetWordWrap then note:SetWordWrap(true) end
  note:SetText("Ohne Gilde ruht das Addon vollständig. Es sendet selbst nichts ins Internet.")
  w.chkPos, w.chkNotes, w.chkMini = w.byKey.position, w.byKey.notes, w.byKey.minimap
  w.btnReset = UI.Button(p3, "Fensterposition zurücksetzen", 220, 28, false, function() UI.ResetPosition() end)
  w.btnReset:SetPoint("TOPLEFT", p3, "TOPLEFT", 14, -440)

  -- ===== Reiter 4: Info
  local p4 = w.pages[4]
  local i1 = card(p4, 14, -4, CW, 100)
  local it = text(i1, 13, C.gold, "LEFT"); it:SetPoint("TOPLEFT", i1, "TOPLEFT", 16, -12); it:SetText("GuildHorizon v" .. ns.VERSION)
  local ix = text(i1, 11, C.muted, "LEFT"); ix:SetPoint("TOPLEFT", i1, "TOPLEFT", 16, -34)
  ix:SetWidth(CW - 32); ix:SetHeight(60)
  if ix.SetWordWrap then ix:SetWordWrap(true) end
  ix:SetText("Your Guild. Connected. – erfasst Charakter, Gildenroster und Fortschritt für die GuildHorizon-Website. "
             .. "Das Addon speichert nur lokal (SavedVariables); die Companion-App lädt hoch.")
  local i2 = card(p4, 14, -112, CW, 150)
  local at = text(i2, 13, C.gold, "LEFT"); at:SetPoint("TOPLEFT", i2, "TOPLEFT", 16, -12); at:SetText("Verfügbarkeit im Spiel")
  w.apiText = text(i2, 11, C.text, "LEFT"); w.apiText:SetPoint("TOPLEFT", i2, "TOPLEFT", 16, -34)
  w.apiText:SetWidth(CW - 32); w.apiText:SetHeight(64)
  w.hookText = text(i2, 10, C.muted, "LEFT"); w.hookText:SetPoint("TOPLEFT", i2, "TOPLEFT", 16, -104)
  w.hookText:SetWidth(CW - 32); w.hookText:SetHeight(32)
  if w.hookText.SetWordWrap then w.hookText:SetWordWrap(true) end
  local i3 = card(p4, 14, -270, CW, 130)
  local ct = text(i3, 13, C.gold, "LEFT"); ct:SetPoint("TOPLEFT", i3, "TOPLEFT", 16, -12); ct:SetText("Befehle")
  local cx = text(i3, 11, C.muted, "LEFT"); cx:SetPoint("TOPLEFT", i3, "TOPLEFT", 16, -34)
  cx:SetWidth(CW - 32); cx:SetHeight(90)
  if cx.SetWordWrap then cx:SetWordWrap(true) end
  cx:SetText("/gh – Fenster   /gh ruhm – Gildenruhm   /gh status – Zustand im Chat\n/gh scan – jetzt erfassen   /gh probe – API-Prüfung\n"
             .. "/gh privacy [position|notes] [on|off]   /gh minimap [on|off]")
  w.btnProbe = UI.Button(p4, "API prüfen (Chat)", 170, 28, false, function() ns.HandleSlash("probe"); UI.Refresh() end)
  w.btnProbe:SetPoint("TOPLEFT", p4, "TOPLEFT", 14, -412)

  -- Aktualisierung nur solange sichtbar
  local acc = 0
  f:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + (elapsed or 0)
    if acc >= 1 then acc = 0; pcall(UI.Refresh) end
  end)
  f:SetScript("OnShow", function() pcall(UI.Refresh) end)
  UI.tab = 1
  for k, pg in ipairs(w.pages) do if k ~= 1 then pg:Hide() end end
  w.tabs[1].label:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
  for k = 2, #w.tabs do w.tabs[k].bar:Hide() end
  f:Hide()
  return f
end

function UI.ResetPosition()
  if GuildHorizonDB then GuildHorizonDB.ui = nil end
  if UI.frame then
    UI.frame:ClearAllPoints()
    UI.frame:SetPoint("CENTER", ns.api("UIParent"), "CENTER", 0, 0)
  end
  ns.say("Fensterposition zurückgesetzt.")
end

function UI.DoScan()
  ns.Scan()
  UI.Refresh()
end

function UI.Ensure()
  if UI.frame then return true end
  local ok, err = pcall(UI.Create)
  if not ok then
    UI.frame, UI.w = nil, nil
    ns.Fail("UI", err)
    return false
  end
  return true
end

function UI.Show(tab)
  if not UI.Ensure() then return false end
  if tab then UI.SelectTab(tab) end
  UI.frame:Show()
  UI.Refresh()
  return true
end

function UI.Hide()
  if UI.frame then UI.frame:Hide() end
end

function UI.Toggle()
  if not UI.Ensure() then return false end
  if UI.frame:IsShown() then UI.frame:Hide() else UI.Show() end
  return true
end

-- ---------------------------------------------------------------- Minimap-Symbol
local function atan2(y, x)
  if math.atan2 then return math.atan2(y, x) end
  return math.atan(y, x)
end

function UI.PlaceMinimapButton()
  local b, mm = UI.mini, ns.api("Minimap")
  if not (b and mm) then return end
  local angle = (GuildHorizonDB and GuildHorizonDB.minimap_angle) or 215
  local rad = math.rad(angle)
  local ok, width = pcall(mm.GetWidth, mm)
  local r = (ok and type(width) == "number" and width > 0) and (width / 2 + 6) or 76
  b:ClearAllPoints()
  b:SetPoint("CENTER", mm, "CENTER", math.cos(rad) * r, math.sin(rad) * r)
end

function UI.CreateMinimapButton()
  if UI.mini then return UI.mini end
  local mm = ns.api("Minimap")
  if not mm then return nil end
  local b = create("Button", "GuildHorizonMinimapButton", mm)
  UI.mini = b
  b:SetSize(34, 34)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(10)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  rect(b, "BACKGROUND", C.bg):SetAllPoints()
  border(b, C.gold)
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2); icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  icon:SetTexture(media("logo_small"))
  rect(b, "HIGHLIGHT", { 1, 1, 1 }, 0.15):SetAllPoints()
  b:SetScript("OnClick", function(_, button)
    if button == "RightButton" then ns.Scan() else UI.Toggle() end
  end)
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local okc, mx, my = pcall(mm.GetCenter, mm)
      local okp, cx, cy = ns.call("GetCursorPosition")
      if not okp then return end
      local oks, scale = pcall(mm.GetEffectiveScale, mm)
      if okc and mx and cx and oks and scale and scale > 0 then
        local deg = math.deg(atan2(cy / scale - my, cx / scale - mx))
        if GuildHorizonDB then GuildHorizonDB.minimap_angle = deg end
        UI.PlaceMinimapButton()
      end
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    local tip = ns.api("GameTooltip")
    if tip and tip.SetOwner then
      pcall(function()
        tip:SetOwner(self, "ANCHOR_LEFT")
        tip:AddLine("GuildHorizon", 0.95, 0.72, 0.29)
        tip:AddLine("Your Guild. Connected.", 0.56, 0.59, 0.68)
        tip:AddLine("Linksklick: Fenster", 1, 1, 1)
        tip:AddLine("Rechtsklick: Jetzt scannen", 1, 1, 1)
        tip:AddLine("Ziehen: Symbol verschieben", 1, 1, 1)
        tip:Show()
      end)
    end
  end)
  b:SetScript("OnLeave", function()
    local tip = ns.api("GameTooltip")
    if tip and tip.Hide then pcall(tip.Hide, tip) end
  end)
  UI.PlaceMinimapButton()
  return b
end

function UI.UpdateMinimapVisibility()
  local show = not (GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings.minimap == false)
  if show then
    local ok, err = pcall(UI.CreateMinimapButton)
    if not ok then ns.Fail("Minimap", err) return end
    if UI.mini then UI.mini:Show() end
  elseif UI.mini then
    UI.mini:Hide()
  end
end
