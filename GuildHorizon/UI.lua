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
UI.WIDTH, UI.HEIGHT = 480, 640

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

function UI.Refresh()
  local w = UI.w
  if not (UI.frame and w) then return end
  local db = GuildHorizonDB or {}
  local s, set = db.snapshot, db.settings or {}
  local lvl, head, detail = UI.ComputeStatus()
  local col = C[lvl] or C.idle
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
  w.chkPos.Refresh(); w.chkNotes.Refresh(); w.chkMini.Refresh()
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

  local w = {}
  UI.w = w

  -- Kopf: Logo, Name, Slogan, Version, Schliessen
  local logo = f:CreateTexture(nil, "ARTWORK")
  logo:SetSize(84, 84); logo:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
  logo:SetTexture(media("logo"))
  local title = text(f, 24, C.gold, "LEFT"); title:SetPoint("TOPLEFT", f, "TOPLEFT", 108, -26); title:SetText("GuildHorizon")
  local slogan = text(f, 12, C.muted, "LEFT"); slogan:SetPoint("TOPLEFT", f, "TOPLEFT", 110, -58); slogan:SetText("Your Guild. Connected.")
  local ver = text(f, 11, C.muted, "RIGHT"); ver:SetPoint("TOPRIGHT", f, "TOPRIGHT", -44, -18); ver:SetText("v" .. ns.VERSION)
  local close = UI.Button(f, "X", 24, 24, false, function() UI.Hide() end)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -10)
  local sep = rect(f, "ARTWORK", C.line); sep:SetHeight(1)
  sep:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -104); sep:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -104)

  -- Status-Karte
  local st = card(f, 14, -116, UI.WIDTH - 28, 196)
  w.dot = rect(st, "OVERLAY", { 1, 1, 1 }); w.dot:SetSize(12, 12); w.dot:SetPoint("TOPLEFT", st, "TOPLEFT", 16, -18)
  w.headline = text(st, 15, C.text, "LEFT"); w.headline:SetPoint("TOPLEFT", st, "TOPLEFT", 36, -15)
  w.detail = text(st, 11, C.muted, "LEFT"); w.detail:SetPoint("TOPLEFT", st, "TOPLEFT", 36, -38)
  w.detail:SetWidth(UI.WIDTH - 28 - 56); w.detail:SetHeight(32)
  if w.detail.SetWordWrap then w.detail:SetWordWrap(true) end
  local function row(idx, caption)
    local y = -84 - (idx - 1) * 21
    local c = text(st, 12, C.muted, "LEFT"); c:SetPoint("TOPLEFT", st, "TOPLEFT", 16, y); c:SetText(caption)
    local v = text(st, 12, C.text, "LEFT"); v:SetPoint("TOPLEFT", st, "TOPLEFT", 110, y)
    return v
  end
  w.rChar, w.rGuild, w.rRoster, w.rPos, w.rSnap = row(1, "Charakter"), row(2, "Gilde"), row(3, "Roster"), row(4, "Position"), row(5, "Snapshot")

  -- Aktionen
  w.btnScan = UI.Button(f, "Jetzt scannen", 150, 30, true, function() UI.DoScan() end)
  w.btnScan:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -326)
  w.btnChat = UI.Button(f, "Status im Chat", 130, 30, false, function() ns.HandleSlash("status") end)
  w.btnChat:SetPoint("LEFT", w.btnScan, "RIGHT", 10, 0)
  w.btnHelp = UI.Button(f, "Hilfe", 90, 30, false, function() ns.HandleSlash("help") end)
  w.btnHelp:SetPoint("LEFT", w.btnChat, "RIGHT", 10, 0)

  -- Datenschutz
  local pr = card(f, 14, -372, UI.WIDTH - 28, 150)
  local pt = text(pr, 13, C.gold, "LEFT"); pt:SetPoint("TOPLEFT", pr, "TOPLEFT", 16, -12); pt:SetText("Datenschutz")
  local function setting(key) return function() return not (GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings[key] == false) end end
  local function setter(key)
    return function(v)
      if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings[key] = v and true or false end
      if key == "minimap" then UI.UpdateMinimapVisibility() else pcall(ns.Commit, "privacy") end
      UI.Refresh()
    end
  end
  w.chkPos = UI.Check(pr, "Meine Position sammeln (Karte, Zone, Koordinaten)", setting("position"), setter("position"))
  w.chkPos:SetPoint("TOPLEFT", pr, "TOPLEFT", 16, -38)
  w.chkNotes = UI.Check(pr, "Öffentliche Gildennotizen sammeln", setting("notes"), setter("notes"))
  w.chkNotes:SetPoint("TOPLEFT", pr, "TOPLEFT", 16, -64)
  w.chkMini = UI.Check(pr, "Minimap-Symbol anzeigen", setting("minimap"), setter("minimap"))
  w.chkMini:SetPoint("TOPLEFT", pr, "TOPLEFT", 16, -90)
  local note = text(pr, 10, C.muted, "LEFT"); note:SetPoint("TOPLEFT", pr, "TOPLEFT", 16, -118)
  note:SetWidth(UI.WIDTH - 28 - 32); note:SetHeight(28)
  if note.SetWordWrap then note:SetWordWrap(true) end
  note:SetText("Offiziersnotizen werden nie gelesen. Gesendet wird erst durch den Companion – dort ist die Position standardmäßig aus.")

  -- Kurzanleitung
  local gd = card(f, 14, -532, UI.WIDTH - 28, 96)
  local gt = text(gd, 13, C.gold, "LEFT"); gt:SetPoint("TOPLEFT", gd, "TOPLEFT", 16, -10); gt:SetText("Kurzanleitung")
  local gx = text(gd, 11, C.muted, "LEFT"); gx:SetPoint("TOPLEFT", gd, "TOPLEFT", 16, -30)
  gx:SetWidth(UI.WIDTH - 28 - 32); gx:SetHeight(60)
  if gx.SetWordWrap then gx:SetWordWrap(true) end
  gx:SetText("1. Companion-App installieren und einrichten.\n2. Hier „Jetzt scannen“ – oder einfach spielen, das Addon erfasst automatisch.\n"
             .. "3. /reload oder Abmelden: WoW schreibt die Datei, der Companion lädt sie hoch.")

  -- Aktualisierung nur solange sichtbar
  local acc = 0
  f:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + (elapsed or 0)
    if acc >= 1 then acc = 0; pcall(UI.Refresh) end
  end)
  f:SetScript("OnShow", function() pcall(UI.Refresh) end)
  f:Hide()
  return f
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

function UI.Show()
  if not UI.Ensure() then return false end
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
