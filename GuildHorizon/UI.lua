-- Ingame-Oberflaeche (Lua 5.1), Design "modern dunkel": abgerundete Flaechen (Media/round.tga als 9-Teile-Textur,
-- per Vertexfarbe eingefaerbt), Schrift Noto Sans (Media/font*.ttf, OFL; Rueckfall Fonts\\ARIALN.TTF), Schalter,
-- Kategorie-Baum wie bei Blizzard. BEWUSST ohne Blizzard-Vorlagen (Template-Namen im Forever-Client unverified):
-- nur CreateFrame/CreateTexture/CreateFontString. Lazy erzeugt und pcall-geschuetzt: ein UI-Fehler darf die
-- Datenerfassung nie beeintraechtigen.
local _, ns = ...

local UI = {}
ns.UI = UI

local C = {
  bg = { 0.043, 0.050, 0.070, 0.97 }, panel = { 0.082, 0.094, 0.128, 1 }, panel2 = { 0.118, 0.133, 0.178, 1 },
  hover = { 0.155, 0.175, 0.230, 1 }, line = { 0.165, 0.185, 0.245, 1 }, text = { 0.93, 0.94, 0.97 }, muted = { 0.58, 0.62, 0.71 },
  gold = { 0.96, 0.74, 0.30 }, goldHi = { 1.0, 0.83, 0.48 }, dark = { 0.09, 0.07, 0.02 }, doneBg = { 0.075, 0.150, 0.130, 1 },
  ok = { 0.30, 0.84, 0.62 }, warn = { 0.96, 0.66, 0.30 }, err = { 1.0, 0.42, 0.42 }, idle = { 0.50, 0.54, 0.63 },
}
UI.COLORS = C
UI.WIDTH, UI.HEIGHT = 880, 620
UI.BODY_W, UI.BODY_H = 840, 524
UI.SCALES = { { "Klein", 0.85 }, { "Normal", 1.0 }, { "Groß", 1.15 } }

local function create(kind, name, parent)
  local fn = ns.api("CreateFrame")
  if type(fn) ~= "function" then error("CreateFrame fehlt") end
  return fn(kind, name, parent)
end

local function media(file) return "Interface\\AddOns\\" .. (ns.ADDON_NAME or "GuildHorizon") .. "\\Media\\" .. file end
UI.media = media

-- ---------------------------------------------------------------- Schrift
-- Reihenfolge: eigene Schrift -> ARIALN -> Schrift der Vorlage (nur Groesse). SetFont meldet Erfolg als Rueckgabewert.
local function setFont(fs, size, weight)
  local mine = media(weight == "medium" and "font_medium.ttf" or "font.ttf")
  local ok, res = pcall(fs.SetFont, fs, mine, size, "")
  if ok and res then return "own" end
  ok, res = pcall(fs.SetFont, fs, "Fonts\\ARIALN.TTF", size, "")
  if ok and res then return "arial" end
  pcall(function()
    local font, _, flags = fs:GetFont()
    if font then fs:SetFont(font, size, flags) end
  end)
  return "template"
end

local function text(parent, size, color, justify, weight)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  UI.fontMode = setFont(fs, size or 12, weight)
  local col = color or C.text
  fs:SetTextColor(col[1], col[2], col[3])
  fs:SetJustifyH(justify or "LEFT")
  if fs.SetJustifyV then fs:SetJustifyV("TOP") end
  if fs.SetWordWrap then fs:SetWordWrap(false) end
  return fs
end
UI.text = text

local function wrap(fs, w, h)
  fs:SetWidth(w); fs:SetHeight(h)
  if fs.SetWordWrap then fs:SetWordWrap(true) end
  return fs
end

-- ---------------------------------------------------------------- Flaechen
local function rect(parent, layer, c, alpha)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND")
  local a = alpha or c[4] or 1
  if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], a) else t:SetTexture(c[1], c[2], c[3], a) end
  return t
end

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

-- Abgerundete Flaeche aus 9 Texturen (Ecken fest, Kanten/Mitte gedehnt). Radius <= halbe kleinste Seite.
local TC = 0.375   -- Eckanteil in round.tga (24 von 64 px)
local function nine(frame, layer, c, R, inset)
  local o = { parts = {} }
  local i = inset or 0
  local c0, c1 = TC, 1 - TC
  local function piece(tc, w, h, p1, x1, y1, p2, x2, y2)
    local t = frame:CreateTexture(nil, layer)
    t:SetTexture(media("round"))
    t:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
    if w then t:SetWidth(w) end
    if h then t:SetHeight(h) end
    t:SetPoint(p1, frame, p1, x1, y1)
    if p2 then t:SetPoint(p2, frame, p2, x2, y2) end
    o.parts[#o.parts + 1] = t
  end
  piece({ 0, c0, 0, c0 }, R, R, "TOPLEFT", i, -i)
  piece({ c1, 1, 0, c0 }, R, R, "TOPRIGHT", -i, -i)
  piece({ 0, c0, c1, 1 }, R, R, "BOTTOMLEFT", i, i)
  piece({ c1, 1, c1, 1 }, R, R, "BOTTOMRIGHT", -i, i)
  piece({ c0, c1, 0, c0 }, nil, R, "TOPLEFT", R + i, -i, "TOPRIGHT", -R - i, -i)
  piece({ c0, c1, c1, 1 }, nil, R, "BOTTOMLEFT", R + i, i, "BOTTOMRIGHT", -R - i, i)
  piece({ 0, c0, c0, c1 }, R, nil, "TOPLEFT", i, -R - i, "BOTTOMLEFT", i, R + i)
  piece({ c1, 1, c0, c1 }, R, nil, "TOPRIGHT", -i, -R - i, "BOTTOMRIGHT", -i, R + i)
  piece({ c0, c1, c0, c1 }, nil, nil, "TOPLEFT", R + i, -R - i, "BOTTOMRIGHT", -R - i, R + i)
  function o.SetColor(_, col, a)
    for _, t in ipairs(o.parts) do t:SetVertexColor(col[1], col[2], col[3], a or col[4] or 1) end
    o.color = col
  end
  function o.SetShown(_, on) for _, t in ipairs(o.parts) do if on then t:Show() else t:Hide() end end end
  o:SetColor(c)
  return o
end
UI.nine = nine

-- Flaeche mit optionalem 1-px-Rand: Rand im BACKGROUND, Fuellung im BORDER (feste Zeichenreihenfolge).
local function surface(frame, color, R, edge)
  local s = {}
  if edge then
    s.edge = nine(frame, "BACKGROUND", edge, R, 0)
    s.fill = nine(frame, "BORDER", color, math.max(R - 1, 2), 1)
  else
    s.fill = nine(frame, "BACKGROUND", color, R, 0)
  end
  function s.SetColor(_, col, a) s.fill:SetColor(col, a) end
  return s
end

local function card(parent, x, y, w, h, color, R)
  local f = create("Frame", nil, parent)
  f:SetSize(w, h)
  f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  f.surf = surface(f, color or C.panel, R or 10, C.line)
  return f
end

-- Fortschrittsbalken als Pille; Wert 0..1
local function pill(parent, w, h, fillColor)
  local f = create("Frame", nil, parent)
  f:SetSize(w, h)
  nine(f, "BACKGROUND", C.line, h / 2, 0)
  local fill = create("Frame", nil, f)
  fill:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  fill:SetSize(h, h)
  fill.nine = nine(fill, "BORDER", fillColor or C.gold, h / 2, 0)
  f.fill, f.W, f.H = fill, w, h
  function f.SetValue(_, v, col)
    v = math.max(0, math.min(1, v or 0))
    if v <= 0 then fill:Hide() else
      fill:Show()
      fill:SetWidth(math.max(h, math.floor(w * v)))
    end
    if col then fill.nine:SetColor(col) end
  end
  f:SetValue(0)
  return f
end
UI.pill = pill

-- ---------------------------------------------------------------- Bedienelemente
function UI.Button(parent, label, w, h, primary, onclick)
  local b = create("Button", nil, parent)
  b:SetSize(w, h)
  local base, hover = primary and C.gold or C.panel2, primary and C.goldHi or C.hover
  b.surf = surface(b, base, 8, not primary and C.line or nil)
  local fs = text(b, 12, primary and C.dark or C.text, "CENTER", "medium")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetText(label)
  b.label = fs
  b:SetScript("OnEnter", function() b.surf:SetColor(hover) end)
  b:SetScript("OnLeave", function() b.surf:SetColor(b.activeColor or base) end)
  b:SetScript("OnClick", function(self, button) onclick(self, button) end)
  function b.SetActive(_, on)
    b.activeColor = on and C.gold or nil
    b.surf:SetColor(on and C.gold or base)
    local tc = on and C.dark or (primary and C.dark or C.text)
    fs:SetTextColor(tc[1], tc[2], tc[3])
  end
  return b
end

-- Schalter (Pille mit Knopf). get() liefert den Zustand, set(v) speichert ihn.
function UI.Switch(parent, get, set)
  local b = create("Button", nil, parent)
  b:SetSize(42, 22)
  b.track = surface(b, C.line, 11)
  local knob = create("Frame", nil, b)
  knob:SetSize(16, 16)
  knob.nine = nine(knob, "ARTWORK", C.text, 8, 0)
  b.knob = knob
  function b.Refresh()
    local on = get() and true or false
    b.on = on
    b.track:SetColor(on and C.gold or C.line)
    knob:ClearAllPoints()
    knob:SetPoint(on and "RIGHT" or "LEFT", b, on and "RIGHT" or "LEFT", on and -3 or 3, 0)
    knob.nine:SetColor(on and C.dark or C.muted)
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

-- ---------------------------------------------------------------- Daten fuer die Anzeige
local TABS = { "Übersicht", "Gildenruhm", "Einstellungen", "Info" }
UI.TABS = TABS
UI.ROWS_PER_PAGE = 5
UI.ROW_H = 74
local CLASS_ATLAS = "Interface\\WorldStateFrame\\ICONS-CLASSES"

local function iconPath(name) return "Interface\\Icons\\" .. tostring(name or ns.ACH_FALLBACK_ICON) end
UI.iconPath = iconPath

local catOrder = {}
do
  local n = 0
  for _, m in ipairs(ns.CATEGORIES) do for _, c in ipairs(m.children) do n = n + 1; catOrder[c.id] = n end end
end

local function sorted_achievements()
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

-- Auswahl im Baum: nil = alle, Haupt- oder Unterkategorie-ID
local function inSelection(a, sel)
  if sel == nil then return true end
  if sel == a.cat then return true end
  return ns.MAIN_OF[a.cat] == sel
end

function UI.Filtered(sel)
  local out = {}
  for _, a in ipairs(sorted_achievements()) do if inSelection(a, sel) then out[#out + 1] = a end end
  return out
end

function UI.Stats(sel)
  local done = (GuildHorizonDB and GuildHorizonDB.ach_local) or {}
  local total, got, pts, ptsAll = 0, 0, 0, 0
  for _, a in ipairs(ns.ACHIEVEMENTS) do
    if inSelection(a, sel) then
      total = total + 1; ptsAll = ptsAll + a.points
      if done[a.id] then got = got + 1; pts = pts + a.points end
    end
  end
  return total, got, pts, ptsAll
end

local function selName(sel)
  if sel == nil then return "Alle Erfolge" end
  local c = ns.CAT_BY_ID[sel]
  if not c then return "Erfolge" end
  local main = ns.MAIN_OF[sel]
  return main and (ns.CAT_BY_ID[main].name .. "  ›  " .. c.name) or c.name
end

-- Knoten des Kategorie-Baums (flach): { id, label, level }
local function treeNodes()
  local nodes = { { id = nil, label = "Alle Erfolge", level = 0 } }
  for _, m in ipairs(ns.CATEGORIES) do
    nodes[#nodes + 1] = { id = m.id, label = m.name, level = 0, main = true }
    for _, c in ipairs(m.children) do nodes[#nodes + 1] = { id = c.id, label = c.name, level = 1 } end
  end
  return nodes
end

-- ---------------------------------------------------------------- Aktualisieren
function UI.Refresh()
  local w = UI.w
  if not (UI.frame and w) then return end
  local tab = UI.tab or 1
  if tab == 1 then UI.RefreshOverview()
  elseif tab == 2 then UI.RefreshFame()
  elseif tab == 3 then for _, c in ipairs(w.checks) do c.Refresh() end; UI.RefreshScaleButtons()
  elseif tab == 4 then UI.RefreshInfo() end
end

function UI.RefreshOverview()
  local w = UI.w
  local db = GuildHorizonDB or {}
  local s, set = db.snapshot, db.settings or {}
  local lvl, head, detail = UI.ComputeStatus()
  local col = C[lvl] or C.idle
  w.dot:SetColor(col)
  w.headline:SetText(head); w.headline:SetTextColor(col[1], col[2], col[3])
  w.detail:SetText(detail)
  local ch = s and s.character or {}
  w.rChar:SetText(ch.name and (ch.name .. (ch.level and ("  ·  Level " .. ch.level) or "")) or "–")
  w.rGuild:SetText((s and s.source and s.source.guild_name) or "keine / nicht gelesen")
  w.rRoster:SetText(s and s.guild_roster and (#s.guild_roster .. " Mitglieder") or "nicht enthalten")
  local p = s and s.position
  w.rPos:SetText(p and ("Karte " .. tostring(p.map_id) .. (p.zone and ("  ·  " .. p.zone) or "")) or (set.position == false and "aus (Datenschutz)" or "keine"))
  w.rSnap:SetText(s and ("#" .. tostring(s.revision) .. "  ·  " .. ago(ns.now() - (s.captured_at or 0))) or "–")
  local m = ns.Progress.Metrics()
  w.cKills:SetText(tostring(m.kills))
  w.cGold:SetText(math.floor(m.gold_earned / 10000) .. " Gold")
  w.cMax:SetText(math.floor(m.gold_max / 10000) .. " Gold")
  w.cBank:SetText(math.floor(m.bank_deposit / 10000) .. " Gold")
  w.cInv:SetText(tostring(m.invites))
  w.cGuild:SetText(m.guild_size > 0 and tostring(m.guild_size) or "–")
  local total, got, pts = UI.Stats(nil)
  w.fameBig:SetText(tostring(pts))
  w.fameLine:SetText(got .. " von " .. total .. " Erfolgen")
  for i, mc in ipairs(ns.CATEGORIES) do
    local t, g = UI.Stats(mc.id)
    w.mainBars[i].txt:SetText(g .. " / " .. t)
    w.mainBars[i].bar:SetValue(t > 0 and g / t or 0)
  end
end

-- ---------------------------------------------------------------- Gildenruhm
function UI.FillRow(row, a, m, done)
  local tier = ns.TIERS[a.tier]
  local tc = tier.color
  row.icon:SetTexture(iconPath(a.icon))
  if done then row.icon:SetVertexColor(1, 1, 1) else row.icon:SetVertexColor(0.5, 0.5, 0.55) end
  row.ring:SetColor(tc, done and 1 or 0.55)
  row.surf:SetColor(done and C.doneBg or C.panel)
  row.title:SetText(a.title)
  row.desc:SetText(a.desc)
  row.pts:SetText(a.points .. " P.")
  row.pts:SetTextColor((done and C.gold or C.muted)[1], (done and C.gold or C.muted)[2], (done and C.gold or C.muted)[3])
  row.tier:SetText(tier.name); row.tier:SetTextColor(tc[1], tc[2], tc[3])
  row.state:SetText(done and "Erreicht" or "")
  local v = m[a.metric] or 0
  local frac = math.min(1, v / a.goal)
  local shown = math.min(v, a.goal)
  local label = ns.Progress.FormatValue(a, shown) .. " / " .. ns.Progress.FormatValue(a, a.goal) .. (a.unit == "gold" and " Gold" or "")
  if a.classes then
    row.bar:Hide(); row.strip:Show()
    for i, c in ipairs(ns.CLASSES) do
      local t = row.classIcons[i]
      if m.class_set[c.token] then t:SetVertexColor(1, 1, 1) else t:SetVertexColor(0.28, 0.28, 0.30) end
    end
    row.count:ClearAllPoints(); row.count:SetPoint("TOPLEFT", row.frame, "TOPLEFT", 72 + 9 * 24 + 8, -49)
  else
    row.strip:Hide(); row.bar:Show()
    row.bar:SetValue(frac, done and C.ok or C.gold)
    row.count:ClearAllPoints(); row.count:SetPoint("TOPLEFT", row.frame, "TOPLEFT", 72 + 300 + 12, -48)
  end
  row.count:SetText(label)
  local cc = done and C.ok or C.muted
  row.count:SetTextColor(cc[1], cc[2], cc[3])
end

function UI.RefreshFame()
  local w = UI.w
  local sel = UI.sel
  local list = UI.Filtered(sel)
  local pages = math.max(1, math.ceil(#list / UI.ROWS_PER_PAGE))
  if (UI.page or 1) > pages then UI.page = pages end
  if (UI.page or 1) < 1 then UI.page = 1 end
  local page = UI.page or 1
  local total, got, pts, ptsAll = UI.Stats(sel)
  -- Baum
  for i, nd in ipairs(UI.nodes) do
    local b = w.tree[i]
    local t, g = UI.Stats(nd.id)
    b.count:SetText(g .. "/" .. t)
    local on = nd.id == sel
    b.surf:SetColor(on and C.panel2 or C.panel)
    b.bar:SetShown(on)
    local tc = on and C.text or (nd.main and C.text or C.muted)
    b.label:SetTextColor(tc[1], tc[2], tc[3])
  end
  -- Kopf
  w.fameTitle:SetText(selName(sel))
  w.fameSub:SetText(got .. " von " .. total .. " Erfolgen  ·  " .. pts .. " von " .. ptsAll .. " Punkten (vorläufig)")
  w.fameBar:SetValue(total > 0 and got / total or 0, C.gold)
  local note
  local c = sel and ns.CAT_BY_ID[sel]
  if not ns.Active() then note = "Keine Gilde erkannt – der Fortschritt ruht, bis du in einer Gilde bist."
  elseif c and c.note then note = c.note
  else note = "Gezählt ab Level " .. ns.ACH_MIN_LEVEL .. ". Gemeinsame Erfolge wertet später die Website für die ganze Gilde aus." end
  w.fameHint:SetText(note)
  -- Zeilen
  local m = ns.Progress.Metrics()
  local done = (GuildHorizonDB and GuildHorizonDB.ach_local) or {}
  for i = 1, UI.ROWS_PER_PAGE do
    local a = list[(page - 1) * UI.ROWS_PER_PAGE + i]
    local row = w.rows[i]
    if a then row.frame:Show(); UI.FillRow(row, a, m, done[a.id] ~= nil) else row.frame:Hide() end
  end
  if #list == 0 then
    local soon = c and c.soon
    w.empty.text:SetText(soon or "Hier gibt es noch keine Erfolge.")
    w.empty:Show()
  else
    w.empty:Hide()
  end
  w.pageText:SetText(pages > 1 and ("Seite " .. page .. " / " .. pages) or "")
  if pages > 1 then w.prev:Show(); w.next:Show() else w.prev:Hide(); w.next:Hide() end
end

function UI.SetPage(p)
  UI.page = p
  UI.RefreshFame()
end

function UI.Select(id)
  UI.sel = id
  UI.page = 1
  UI.RefreshFame()
end

-- ---------------------------------------------------------------- Einstellungen / Info
function UI.ApplyScale()
  local v = (GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings.scale) or 1
  if type(v) ~= "number" or v < 0.5 or v > 2 then v = 1 end
  if UI.frame then UI.frame:SetScale(v) end
end

function UI.SetScaleValue(v)
  if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings.scale = v end
  UI.ApplyScale()
  UI.RefreshScaleButtons()
end

function UI.RefreshScaleButtons()
  local cur = (GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings.scale) or 1
  for i, b in ipairs(UI.w.scaleBtns or {}) do b:SetActive(math.abs(UI.SCALES[i][2] - cur) < 0.001) end
end

function UI.RefreshInfo()
  local w = UI.w
  local a, st = ns.api, ns.state
  local function has(p) return type(a(p)) == "function" end
  local hs = has("hooksecurefunc")
  local rows = {
    { "Kampflog (Gegner zählen)", st.events and st.events.COMBAT_LOG_EVENT_UNFILTERED, has("CombatLogGetCurrentEventInfo") and "per Funktion" or "per Event-Argumente" },
    { "Ruf-/Ehre-Meldungen", not st.rewardFallback, st.rewardFallback and "fehlt: alle Kills zählen" or nil },
    { "Gildenbank-Einzahlung", st.hooks and st.hooks.deposit, (hs and has("DepositGuildBankMoney")) and nil or "Funktion fehlt" },
    { "Einladungen erkennen", st.hooks and st.hooks.invite, (hs and (has("GuildInvite") or has("C_GuildInfo.Invite"))) and nil or "Funktion fehlt" },
    { "Addon-Nachrichten (Sync)", has("C_ChatInfo.SendAddonMessage") or has("SendAddonMessage"), nil },
  }
  for i, r in ipairs(rows) do
    local row = w.apiRows[i]
    row.label:SetText(r[1])
    row.dot:SetColor(r[2] and C.ok or C.err)
    row.value:SetText(r[2] and (r[3] or "vorhanden") or (r[3] or "fehlt"))
    row.value:SetTextColor((r[2] and C.ok or C.err)[1], (r[2] and C.ok or C.err)[2], (r[2] and C.ok or C.err)[3])
  end
  local d = st.diag or { combat = 0, kills = 0, rewards = 0, counted = 0 }
  w.diagText:SetText("Kampf-Diagnose:  Ereignisse " .. d.combat .. "  ·  eigene Kills " .. d.kills .. "  ·  Ruf/Ehre-Meldungen " .. d.rewards
                     .. "  ·  gezählt " .. d.counted .. "\nSchrift: " .. (UI.fontMode == "own" and "GuildHorizon (Noto Sans)" or tostring(UI.fontMode)))
end

function UI.SelectTab(i)
  if not UI.Ensure() then return false end
  UI.tab = i
  for k, pg in ipairs(UI.w.pages) do
    if k == i then pg:Show() else pg:Hide() end
    UI.w.tabs[k]:SetActive(k == i)
  end
  UI.Refresh()
  return true
end

-- ---------------------------------------------------------------- Aufbau
local function buildOverview(p, w)
  local colW = 410
  local st = card(p, 0, 0, colW, 246)
  local dotF = create("Frame", nil, st); dotF:SetSize(14, 14); dotF:SetPoint("TOPLEFT", st, "TOPLEFT", 18, -20)
  w.dot = nine(dotF, "ARTWORK", C.idle, 7, 0)
  w.headline = text(st, 16, C.text, "LEFT", "medium"); w.headline:SetPoint("TOPLEFT", st, "TOPLEFT", 42, -17); w.headline:SetWidth(colW - 60)
  w.detail = wrap(text(st, 11, C.muted, "LEFT"), colW - 60, 34); w.detail:SetPoint("TOPLEFT", st, "TOPLEFT", 42, -42)
  local function row(i, caption)
    local y = -92 - (i - 1) * 24
    local c = text(st, 12, C.muted, "LEFT"); c:SetPoint("TOPLEFT", st, "TOPLEFT", 18, y); c:SetText(caption)
    local v = text(st, 12, C.text, "LEFT"); v:SetPoint("TOPLEFT", st, "TOPLEFT", 110, y); v:SetWidth(colW - 130)
    return v
  end
  w.rChar, w.rGuild, w.rRoster, w.rPos, w.rSnap = row(1, "Charakter"), row(2, "Gilde"), row(3, "Roster"), row(4, "Position"), row(5, "Snapshot")
  w.btnScan = UI.Button(st, "Jetzt scannen", 140, 30, true, function() UI.DoScan() end)
  w.btnScan:SetPoint("BOTTOMLEFT", st, "BOTTOMLEFT", 18, 16)
  w.btnChat = UI.Button(st, "Status im Chat", 140, 30, false, function() ns.HandleSlash("status") end)
  w.btnChat:SetPoint("LEFT", w.btnScan, "RIGHT", 10, 0)

  local ct = card(p, 0, -258, colW, 130)
  local ctt = text(ct, 13, C.gold, "LEFT", "medium"); ctt:SetPoint("TOPLEFT", ct, "TOPLEFT", 18, -14); ctt:SetText("Zähler dieses Accounts (lokal)")
  local function stat(col, rowi, caption)
    local x = 18 + (col - 1) * 196
    local y = -42 - (rowi - 1) * 26
    local c = text(ct, 11, C.muted, "LEFT"); c:SetPoint("TOPLEFT", ct, "TOPLEFT", x, y); c:SetText(caption)
    local v = text(ct, 12, C.text, "LEFT", "medium"); v:SetPoint("TOPLEFT", ct, "TOPLEFT", x + 92, y - 1); v:SetWidth(96)
    return v
  end
  w.cKills, w.cGold, w.cBank = stat(1, 1, "Gegner"), stat(1, 2, "Gold gesammelt"), stat(1, 3, "Eingezahlt")
  w.cMax, w.cInv, w.cGuild = stat(2, 1, "Gold max."), stat(2, 2, "Aufnahmen"), stat(2, 3, "Gildengröße")

  local x2 = colW + 20
  local fc = card(p, x2, 0, colW, 246)
  local ft = text(fc, 13, C.gold, "LEFT", "medium"); ft:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, -14); ft:SetText("Gildenruhm")
  w.fameBig = text(fc, 38, C.goldHi, "LEFT", "medium"); w.fameBig:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, -38)
  w.fameLine = text(fc, 12, C.text, "LEFT"); w.fameLine:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, -92)
  local fl2 = text(fc, 10, C.muted, "LEFT"); fl2:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, -110); fl2:SetText("Punkte sind vorläufig")
  w.mainBars = {}
  for i, mc in ipairs(ns.CATEGORIES) do
    local y = -134 - (i - 1) * 30
    local lab = text(fc, 11, C.muted, "LEFT"); lab:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, y); lab:SetText(mc.name)
    local bar = pill(fc, 200, 8, C.gold); bar:SetPoint("TOPLEFT", fc, "TOPLEFT", 110, y - 3)
    local txt = text(fc, 11, C.text, "LEFT"); txt:SetPoint("TOPLEFT", fc, "TOPLEFT", 322, y); txt:SetWidth(70)
    w.mainBars[i] = { bar = bar, txt = txt }
  end
  w.btnFame = UI.Button(fc, "Gildenruhm öffnen", 170, 30, false, function() UI.SelectTab(2) end)
  w.btnFame:SetPoint("BOTTOMLEFT", fc, "BOTTOMLEFT", 18, 16)

  local gd = card(p, x2, -258, colW, 130)
  local gt = text(gd, 13, C.gold, "LEFT", "medium"); gt:SetPoint("TOPLEFT", gd, "TOPLEFT", 18, -14); gt:SetText("Kurzanleitung")
  local gx = wrap(text(gd, 11, C.muted, "LEFT"), colW - 36, 84); gx:SetPoint("TOPLEFT", gd, "TOPLEFT", 18, -38)
  gx:SetText("1. Companion-App installieren und einrichten.\n2. Einfach spielen – das Addon erfasst automatisch, aber nur in einer Gilde.\n"
             .. "3. /reload oder Abmelden: WoW schreibt die Datei, der Companion lädt sie hoch.")
end

local function buildFame(p, w)
  -- Baum links
  local nodes = treeNodes()
  UI.nodes = nodes
  local TW = 232
  local tr = card(p, 0, 0, TW, UI.BODY_H)
  local tt = text(tr, 11, C.muted, "LEFT", "medium"); tt:SetPoint("TOPLEFT", tr, "TOPLEFT", 16, -14); tt:SetText("KATEGORIEN")
  w.tree = {}
  for i, nd in ipairs(nodes) do
    local b = create("Button", nil, tr)
    b:SetSize(TW - 16, 30)
    b:SetPoint("TOPLEFT", tr, "TOPLEFT", 8, -34 - (i - 1) * 32 - (nd.main and 4 or 0))
    b.surf = surface(b, C.panel, 7)
    b.bar = create("Frame", nil, b); b.bar:SetSize(3, 16); b.bar:SetPoint("LEFT", b, "LEFT", 4, 0)
    b.barN = nine(b.bar, "ARTWORK", C.gold, 1.5, 0)
    function b.bar.SetShown(_, on) if on then b.bar:Show() else b.bar:Hide() end end
    b.label = text(b, nd.main and 13 or 12, nd.main and C.text or C.muted, "LEFT", nd.main and "medium" or nil)
    b.label:SetPoint("LEFT", b, "LEFT", 16 + nd.level * 14, 0); b.label:SetWidth(130)
    b.label:SetText(nd.label)
    b.count = text(b, 11, C.muted, "RIGHT"); b.count:SetPoint("RIGHT", b, "RIGHT", -10, 0); b.count:SetWidth(46)
    b:SetScript("OnEnter", function() if UI.sel ~= nd.id then b.surf:SetColor(C.hover) end end)
    b:SetScript("OnLeave", function() b.surf:SetColor(UI.sel == nd.id and C.panel2 or C.panel) end)
    b:SetScript("OnClick", function() UI.Select(nd.id) end)
    w.tree[i] = b
  end

  -- Rechte Seite
  local x0, PW = TW + 12, UI.BODY_W - TW - 12
  local pane = create("Frame", nil, p)
  pane:SetSize(PW, UI.BODY_H); pane:SetPoint("TOPLEFT", p, "TOPLEFT", x0, 0)
  if pane.EnableMouseWheel then pane:EnableMouseWheel(true) end
  pane:SetScript("OnMouseWheel", function(_, delta) UI.SetPage((UI.page or 1) + (delta > 0 and -1 or 1)) end)
  w.pane = pane
  local hd = card(pane, 0, 0, PW, 92)
  w.fameTitle = text(hd, 17, C.text, "LEFT", "medium"); w.fameTitle:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -14); w.fameTitle:SetWidth(PW - 36)
  w.fameSub = text(hd, 12, C.gold, "LEFT"); w.fameSub:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -40); w.fameSub:SetWidth(PW - 36)
  w.fameBar = pill(hd, PW - 36, 8, C.gold); w.fameBar:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -62)
  w.fameHint = text(hd, 10, C.muted, "LEFT"); w.fameHint:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -75); w.fameHint:SetWidth(PW - 36)

  w.rows = {}
  local RW = PW
  for i = 1, UI.ROWS_PER_PAGE do
    local fr = create("Frame", nil, pane)
    fr:SetSize(RW, UI.ROW_H - 6)
    fr:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -100 - (i - 1) * UI.ROW_H)
    local r = { frame = fr }
    r.surf = surface(fr, C.panel, 10, C.line)
    local ringF = create("Frame", nil, fr); ringF:SetSize(48, 48); ringF:SetPoint("TOPLEFT", fr, "TOPLEFT", 14, -10)
    r.ring = nine(ringF, "BACKGROUND", C.gold, 9, 0)
    nine(ringF, "BORDER", C.bg, 7, 2)
    r.icon = ringF:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(36, 36); r.icon:SetPoint("CENTER", ringF, "CENTER", 0, 0)
    r.title = text(fr, 14, C.text, "LEFT", "medium"); r.title:SetPoint("TOPLEFT", fr, "TOPLEFT", 72, -10); r.title:SetWidth(RW - 72 - 120)
    r.desc = text(fr, 11, C.muted, "LEFT"); r.desc:SetPoint("TOPLEFT", fr, "TOPLEFT", 72, -29); r.desc:SetWidth(RW - 72 - 120)
    r.bar = pill(fr, 300, 8, C.gold); r.bar:SetPoint("TOPLEFT", fr, "TOPLEFT", 72, -51)
    r.count = text(fr, 11, C.muted, "LEFT"); r.count:SetWidth(RW - 72 - 300 - 12 - 120)
    r.pts = text(fr, 16, C.gold, "RIGHT", "medium"); r.pts:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -16, -9); r.pts:SetWidth(100)
    r.tier = text(fr, 11, C.muted, "RIGHT", "medium"); r.tier:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -16, -32); r.tier:SetWidth(100)
    r.state = text(fr, 11, C.ok, "RIGHT"); r.state:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -16, -48); r.state:SetWidth(100)
    r.strip = create("Frame", nil, fr); r.strip:SetSize(9 * 24, 20); r.strip:SetPoint("TOPLEFT", fr, "TOPLEFT", 72, -47)
    r.classIcons = {}
    for k, c in ipairs(ns.CLASSES) do
      local t = r.strip:CreateTexture(nil, "ARTWORK")
      t:SetSize(20, 20); t:SetPoint("TOPLEFT", r.strip, "TOPLEFT", (k - 1) * 24, 0)
      t:SetTexture(CLASS_ATLAS); if t.SetTexCoord then t:SetTexCoord(c.tc[1], c.tc[2], c.tc[3], c.tc[4]) end
      r.classIcons[k] = t
    end
    w.rows[i] = r
  end
  w.empty = card(pane, 0, -100, PW, 120)
  w.empty.text = text(w.empty, 13, C.muted, "CENTER"); w.empty.text:SetPoint("CENTER", w.empty, "CENTER", 0, 0); w.empty.text:SetWidth(PW - 60)

  local py = -100 - UI.ROWS_PER_PAGE * UI.ROW_H + 2
  w.prev = UI.Button(pane, "‹  Zurück", 100, 28, false, function() UI.SetPage((UI.page or 1) - 1) end)
  w.prev:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, py)
  w.next = UI.Button(pane, "Weiter  ›", 100, 28, false, function() UI.SetPage((UI.page or 1) + 1) end)
  w.next:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, py)
  w.pageText = text(pane, 11, C.muted, "CENTER"); w.pageText:SetPoint("TOP", pane, "TOP", 0, py - 8); w.pageText:SetWidth(160)
end

local function buildSettings(p, w)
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
    end
  end
  local colW = 410
  local function option(c, y, label, key, default)
    local lab = text(c, 13, C.text, "LEFT", "medium"); lab:SetPoint("TOPLEFT", c, "TOPLEFT", 18, y); lab:SetText(label); lab:SetWidth(colW - 100)
    local t = UI.Switch(c, setting(key, default), setter(key))
    t:SetPoint("TOPRIGHT", c, "TOPRIGHT", -18, y + 1)
    w.checks[#w.checks + 1] = t
    w.byKey[key] = t
  end
  local function hint(c, y, str) local h = wrap(text(c, 10, C.muted, "LEFT"), colW - 100, 28); h:SetPoint("TOPLEFT", c, "TOPLEFT", 18, y - 18); h:SetText(str) end

  local c1 = card(p, 0, 0, colW, 300)
  local t1 = text(c1, 13, C.gold, "LEFT", "medium"); t1:SetPoint("TOPLEFT", c1, "TOPLEFT", 18, -14); t1:SetText("Anzeige")
  option(c1, -48, "Minimap-Symbol", "minimap", true)
  hint(c1, -48, "Symbol an der Minimap zum Öffnen des Fensters.")
  option(c1, -108, "Erfolge im Chat melden", "notify", true)
  hint(c1, -108, "Eine Zeile im Chat, sobald du einen Erfolg freischaltest.")
  local sl = text(c1, 13, C.text, "LEFT", "medium"); sl:SetPoint("TOPLEFT", c1, "TOPLEFT", 18, -168); sl:SetText("Fenstergröße")
  w.scaleBtns = {}
  for i, sc in ipairs(UI.SCALES) do
    local b = UI.Button(c1, sc[1], 100, 28, false, function() UI.SetScaleValue(sc[2]) end)
    b:SetPoint("TOPLEFT", c1, "TOPLEFT", 18 + (i - 1) * 108, -194)
    w.scaleBtns[i] = b
  end
  w.btnReset = UI.Button(c1, "Fensterposition zurücksetzen", 230, 30, false, function() UI.ResetPosition() end)
  w.btnReset:SetPoint("BOTTOMLEFT", c1, "BOTTOMLEFT", 18, 18)

  local c2 = card(p, colW + 20, 0, colW, 360)
  local t2 = text(c2, 13, C.gold, "LEFT", "medium"); t2:SetPoint("TOPLEFT", c2, "TOPLEFT", 18, -14); t2:SetText("Daten & Datenschutz")
  option(c2, -48, "Meine Position sammeln", "position", true)
  hint(c2, -48, "Karte, Zone und Koordinaten – nur lokal gespeichert. Gesendet wird erst durch den Companion.")
  option(c2, -118, "Öffentliche Gildennotizen", "notes", true)
  hint(c2, -118, "Offiziersnotizen werden nie gelesen.")
  option(c2, -178, "Position mit Gilden-Addons teilen", "share_position", false)
  hint(c2, -178, "Freiwillig, standardmäßig aus. Wirkt mit dem Gilden-Sync (kommende Version); auf der Website sehen es nur Administratoren.")
  option(c2, -248, "Gilden-Sync", "sync", true)
  hint(c2, -248, "Austausch mit anderen GuildHorizon-Addons deiner Gilde (kommende Version).")
  local nt = wrap(text(c2, 10, C.muted, "LEFT"), colW - 36, 30); nt:SetPoint("TOPLEFT", c2, "TOPLEFT", 18, -314)
  nt:SetText("Ohne Gilde ruht das Addon vollständig. Es sendet selbst nichts ins Internet.")
  w.chkPos, w.chkNotes, w.chkMini = w.byKey.position, w.byKey.notes, w.byKey.minimap
end

local function buildInfo(p, w)
  local colW = 410
  local i1 = card(p, 0, 0, colW, 330)
  local it = text(i1, 16, C.gold, "LEFT", "medium"); it:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -16); it:SetText("GuildHorizon  v" .. ns.VERSION)
  local ix = wrap(text(i1, 11, C.muted, "LEFT"), colW - 36, 64); ix:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -46)
  ix:SetText("Your Guild. Connected. – erfasst Charakter, Gildenroster und Fortschritt für die GuildHorizon-Website. Das Addon speichert nur lokal; die Companion-App lädt hoch.")
  local ct = text(i1, 13, C.gold, "LEFT", "medium"); ct:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -122); ct:SetText("Befehle")
  local cx = wrap(text(i1, 11, C.text, "LEFT"), colW - 36, 170); cx:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -146)
  cx:SetText("/gh  –  Fenster\n/gh ruhm  –  Gildenruhm\n/gh status  –  Zustand im Chat\n/gh scan  –  jetzt erfassen\n"
             .. "/gh probe  –  API-Prüfung im Chat\n/gh privacy [position|notes] [on|off]\n/gh minimap [on|off]")

  local i2 = card(p, colW + 20, 0, colW, 330)
  local at = text(i2, 13, C.gold, "LEFT", "medium"); at:SetPoint("TOPLEFT", i2, "TOPLEFT", 18, -16); at:SetText("Verfügbarkeit im Spiel")
  w.apiRows = {}
  for i = 1, 5 do
    local y = -48 - (i - 1) * 30
    local dotF = create("Frame", nil, i2); dotF:SetSize(10, 10); dotF:SetPoint("TOPLEFT", i2, "TOPLEFT", 18, y - 3)
    local r = { dot = nine(dotF, "ARTWORK", C.idle, 5, 0) }
    r.label = text(i2, 12, C.text, "LEFT"); r.label:SetPoint("TOPLEFT", i2, "TOPLEFT", 38, y); r.label:SetWidth(190)
    r.value = text(i2, 11, C.muted, "LEFT"); r.value:SetPoint("TOPLEFT", i2, "TOPLEFT", 232, y); r.value:SetWidth(160)
    w.apiRows[i] = r
  end
  w.diagText = wrap(text(i2, 10, C.muted, "LEFT"), colW - 36, 64); w.diagText:SetPoint("TOPLEFT", i2, "TOPLEFT", 18, -212)
  w.btnProbe = UI.Button(i2, "API prüfen (Chat)", 170, 30, false, function() ns.HandleSlash("probe"); UI.Refresh() end)
  w.btnProbe:SetPoint("BOTTOMLEFT", i2, "BOTTOMLEFT", 18, 18)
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
  f.surf = surface(f, C.bg, 14, C.line)
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local ok, point, _, rel, x, y = pcall(self.GetPoint, self)
    if ok and GuildHorizonDB then GuildHorizonDB.ui = { point = point, rel = rel, x = x, y = y } end
  end)
  local specials = ns.api("UISpecialFrames")
  if type(specials) == "table" then table.insert(specials, "GuildHorizonFrame") end   -- ESC schliesst

  local w = { pages = {}, tabs = {}, checks = {}, byKey = {}, rows = {} }
  UI.w = w

  -- Kopf
  local logo = f:CreateTexture(nil, "ARTWORK")
  logo:SetSize(44, 44); logo:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -12)
  logo:SetTexture(media("logo"))
  local title = text(f, 18, C.text, "LEFT", "medium"); title:SetPoint("TOPLEFT", f, "TOPLEFT", 72, -14); title:SetText("GuildHorizon")
  local slogan = text(f, 10, C.muted, "LEFT"); slogan:SetPoint("TOPLEFT", f, "TOPLEFT", 73, -37); slogan:SetText("Your Guild. Connected.")
  local tabW = 124
  for i, name in ipairs(TABS) do
    local b = UI.Button(f, name, tabW, 32, false, function() UI.SelectTab(i) end)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 250 + (i - 1) * (tabW + 6), -16)
    w.tabs[i] = b
  end
  local ver = text(f, 10, C.muted, "RIGHT"); ver:SetPoint("TOPRIGHT", f, "TOPRIGHT", -62, -26); ver:SetWidth(60); ver:SetText("v" .. ns.VERSION)
  local close = UI.Button(f, "×", 30, 30, false, function() UI.Hide() end)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -16)

  for i = 1, #TABS do
    local pg = create("Frame", nil, f)
    pg:SetSize(UI.BODY_W, UI.BODY_H)
    pg:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -76)
    w.pages[i] = pg
  end
  buildOverview(w.pages[1], w)
  buildFame(w.pages[2], w)
  buildSettings(w.pages[3], w)
  buildInfo(w.pages[4], w)

  -- Aktualisierung nur solange sichtbar
  local acc = 0
  f:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + (elapsed or 0)
    if acc >= 1 then acc = 0; pcall(UI.Refresh) end
  end)
  f:SetScript("OnShow", function() pcall(UI.Refresh) end)
  UI.tab = 1
  for k, pg in ipairs(w.pages) do if k ~= 1 then pg:Hide() end end
  for k, t in ipairs(w.tabs) do t:SetActive(k == 1) end
  UI.ApplyScale()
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
