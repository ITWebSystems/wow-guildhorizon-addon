-- Ingame-Oberflaeche (Lua 5.1). Layout nach Vorbild "Forever Guide": Seitenleiste mit Symbolen | Inhalt, im Gildenruhm
-- zusaetzlich ein Kategorie-Baum. Stil: Warcraft-Fantasy (dunkles Metall, Gold, Zierecken, feine Trennlinien, eckige Flaechen mit
-- 3-6 Einheiten Radius), Cinzel-Ueberschriften, Barlow-Text. Zwei Fraktions-Themes (Theme.lua: Allianz, Horde, dazu Auto) mit
-- identischer Komponentenstruktur; nur Farben und Zierecken unterscheiden sich. Das Hintergrundbild (Media/bg_<art>) bleibt unveraendert.
-- Technik: abgerundete Flaechen aus Media/r2-r15.tga (tools/make_round.py) (9 Teile, per Vertexfarbe eingefaerbt), Zierecken/Trennlinie/Haken
-- aus Media/orn_*.tga, divider.tga, check.tga (tools/make_ornament.py), Farben nur ueber Rollen
-- (C[rolle]) und eine Registry, damit ein Schemawechsel alles neu einfaerbt. BEWUSST ohne Blizzard-Vorlagen
-- (Template-Namen im Forever-Client unverified); lazy erzeugt und pcall-geschuetzt.
local _, ns = ...

local UI = {}
ns.UI = UI

local C = {}                       -- aktuelle Farben (Tokens des gewaehlten Schemas + Statusfarben)
UI.COLORS = C
UI.WIDTH, UI.HEIGHT = 1020, 660
UI.NAV_W = 210
UI.BODY_X, UI.BODY_Y = 244, -88
UI.BODY_W, UI.BODY_H = 760, 556
UI.SCALE_MIN, UI.SCALE_MAX, UI.SCALE_STEP = 0.6, 1.6, 0.05   -- stufenloser Regler (keine festen Groessen)
UI.R = { window = 6, panel = 5, tab = 4, button = 3, small = 3 }   -- Eckenradien (Einheiten): eher eckig als rund

local themed = {}                  -- Registry: Funktionen, die ihre Farben aus C neu setzen
local function reg(fn) themed[#themed + 1] = fn; fn() end
UI.reg = reg                       -- fuer Hud: Farben folgen dem Farbschema

function UI.BgOn()
  return not (GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings.bg_image == false)
end

function UI.ApplyTokens(id)
  local th = ns.THEME_BY_ID[ns.ResolveTheme(id)]
  for k, v in pairs(th.tokens) do C[k] = v end
  for k, v in pairs(ns.STATUS_COLORS) do C[k] = v end
  -- Mit Hintergrundbild sind die Flaechen halbtransparent (Kopien, die Theme-Tabellen bleiben unveraendert)
  if UI.BgOn() then
    for k, a in pairs({ panel = 0.74, panel2 = 0.80, hover = 0.90, doneBg = 0.80 }) do
      local c = C[k]; C[k] = { c[1], c[2], c[3], a }
    end
  end
  local ac, bg = C.accent, C.bg
  C.accentDim = { ac[1] * 0.55 + bg[1] * 0.45, ac[2] * 0.55 + bg[2] * 0.45, ac[3] * 0.55 + bg[3] * 0.45, 1 }
  local gd = C.gold   -- abgetoentes Gold fuer den Fensterrahmen
  C.goldDim = { gd[1] * 0.72 + bg[1] * 0.28, gd[2] * 0.72 + bg[2] * 0.28, gd[3] * 0.72 + bg[3] * 0.28, 1 }
  UI.themeId = th.id
  UI.art = th.art                -- nil = graue Bilder, per Farbe eingefaerbt; sonst Name der farbigen Fraktions-Bilder
end
UI.ApplyTokens(ns.DEFAULT_THEME)

local function create(kind, name, parent)
  local fn = ns.api("CreateFrame")
  if type(fn) ~= "function" then error("CreateFrame fehlt") end
  return fn(kind, name, parent)
end

UI.create = create

local function media(file) return "Interface\\AddOns\\" .. (ns.ADDON_NAME or "GuildHorizon") .. "\\Media\\" .. file end
UI.media = media

-- ---------------------------------------------------------------- Schrift
-- body: Barlow -> ARIALN -> Vorlage; display (Ueberschriften, GROSSBUCHSTABEN wie auf der Website): Cinzel -> FRIZQT -> Vorlage.
local function setFont(fs, size, weight)
  if weight == "game" then   -- Spielernamen: Blizzard-Schrift (ARIALN) wegen kyrillischer/anderer Zeichen, die unsere Schrift nicht hat
    local okg, resg = pcall(fs.SetFont, fs, "Fonts\\ARIALN.TTF", size, "")
    if okg and resg then return "game" end
  end
  local mine = media(weight == "display" and "font_display.ttf" or (weight == "medium" and "font_medium.ttf" or "font.ttf"))
  local ok, res = pcall(fs.SetFont, fs, mine, size, "")
  if ok and res then return "own" end
  ok, res = pcall(fs.SetFont, fs, weight == "display" and "Fonts\\FRIZQT__.TTF" or "Fonts\\ARIALN.TTF", size, "")
  if ok and res then return "fallback" end
  pcall(function()
    local font, _, flags = fs:GetFont()
    if font then fs:SetFont(font, size, flags) end
  end)
  return "template"
end

UI.setFont = setFont

local UMLAUT = { ["ä"] = "Ä", ["ö"] = "Ö", ["ü"] = "Ü" }
local function upperDE(s)
  s = tostring(s)
  s = string.gsub(s, "[\195][\164\182\188]", function(c) return UMLAUT[c] or c end)
  return string.upper(s)
end
UI.upper = upperDE

UI.texts = {}                      -- alle Textobjekte (fuer Neu-Setzen beim Anzeigen)
UI.buildPage = nil
UI.fontMode = nil

-- role: Rollenname (gethemt) oder Farbtabelle. weight: nil | "medium" | "display" (setzt GROSSBUCHSTABEN).
local function text(parent, size, role, justify, weight)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local mode = setFont(fs, size or 12, weight)
  if weight ~= "display" and weight ~= "game" then UI.fontMode = mode elseif weight == "display" then UI.displayMode = mode end
  fs:SetJustifyH(justify or "LEFT")
  if fs.SetJustifyV then fs:SetJustifyV("TOP") end
  if fs.SetWordWrap then fs:SetWordWrap(false) end
  local raw = fs.SetText
  local display = weight == "display"
  local stored                       -- Zustand in der Closure (keine eigenen Felder an Widgets lesen)
  fs.SetText = function(self, str)
    stored = str
    raw(self, (display and str ~= nil) and upperDE(str) or str)
  end
  UI.texts[#UI.texts + 1] = { page = UI.buildPage, apply = function()
    if stored ~= nil then
      raw(fs, "")   -- erst leeren: ein identischer Text wird sonst uebersprungen und das Layout nicht neu berechnet
      raw(fs, display and upperDE(stored) or stored)
    end
  end }
  if type(role) == "table" then fs:SetTextColor(role[1], role[2], role[3])
  else reg(function() local c = C[role or "text"]; fs:SetTextColor(c[1], c[2], c[3]) end) end
  return fs
end
UI.text = text

-- Texte erneut setzen: Texte mit fester Breite, die beim Erzeugen (Seite noch versteckt) gesetzt wurden, erschienen
-- im Praxistest erst nach einem Groessenwechsel. Darum beim Anzeigen jeder Seite neu setzen.
function UI.Reflow(page)
  for _, t in ipairs(UI.texts) do
    if t.page == nil or t.page == page then t.apply() end
  end
end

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

-- Abgerundete Flaeche aus 9 Texturen (Ecken fest, Kanten/Mitte gedehnt). Radius <= halbe kleinste Seite.
-- Je Radius eine eigene Textur Media/r<R>.tga (64x64, Eckanteil 2R Texel = 2 Texel je Einheit): saubere 2:1-Verkleinerung.
local function nine(frame, layer, c, R, inset, ring)
  local o = { parts = {} }
  local i = inset or 0
  R = math.max(2, math.min(15, math.floor(R + 0.0001)))
  local tex = media((ring and "e" or "r") .. R)
  local c0 = 2 * R / 64
  local c1 = 1 - c0
  local function piece(tc, w, h, p1, x1, y1, p2, x2, y2)
    local t = frame:CreateTexture(nil, layer)
    t:SetTexture(tex)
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
  o:SetColor(c)
  return o
end
UI.nine = nine

-- Flaeche mit optionalem 1-px-Rand (Rand im BACKGROUND, Fuellung im BORDER = feste Zeichenreihenfolge).
-- Farben ueber Rollen (gethemt); SetRole/SetEdge wechseln die Rolle (Zustaende), SetColor setzt eine Tabelle direkt.
local function surface(frame, fillRole, R, edgeRole)
  local s = { fillRole = fillRole, edgeRole = edgeRole }
  if edgeRole then
    s.edge = nine(frame, "BACKGROUND", C[edgeRole], R, 0, true)
    s.fill = nine(frame, "BORDER", C[fillRole], math.max(R - 1, 2), 1)
  else
    s.fill = nine(frame, "BACKGROUND", C[fillRole], R, 0)
  end
  function s.SetRole(_, role) s.fillRole = role; s.direct = nil; s.fill:SetColor(C[role]) end
  function s.SetEdge(_, role) s.edgeRole = role; if s.edge then s.edge:SetColor(C[role]) end end
  function s.SetColor(_, col, a) s.direct = col; s.fill:SetColor(col, a) end
  reg(function()
    s.fill:SetColor(s.direct or C[s.fillRole])
    if s.edge then s.edge:SetColor(C[s.edgeRole]) end
  end)
  return s
end
UI.surface = surface

-- Leuchtende Kante (Verlauf, Media/glow.tga) wie die rote Glow-Linie der Website-Panels
local function glow(frame, point, x, y, alpha)
  local t = frame:CreateTexture(nil, "ARTWORK")
  t:SetTexture(media("glow"))
  t:SetHeight(8)
  local top = point == "TOP"
  t:SetPoint(top and "TOPLEFT" or "BOTTOMLEFT", frame, top and "TOPLEFT" or "BOTTOMLEFT", x, y)
  t:SetPoint(top and "TOPRIGHT" or "BOTTOMRIGHT", frame, top and "TOPRIGHT" or "BOTTOMRIGHT", -x, y)
  reg(function() local c = C.accentHi; t:SetVertexColor(c[1], c[2], c[3], alpha or 0.85) end)
  return t
end

local function card(parent, x, y, w, h, fillRole, R, noGlow)
  local f = create("Frame", nil, parent)
  f:SetSize(w, h)
  f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  f.surf = surface(f, fillRole or "panel", R or UI.R.panel, "line")
  if not noGlow then f.glow = glow(f, "BOTTOM", 18, -4, 0.40) end
  return f
end

UI.card, UI.rect, UI.wrap, UI.glow = card, rect, wrap, glow

-- Feine Trennlinie (Media/divider.tga: Haarlinie mit Raute, an den Enden ausblendend), in Gold
function UI.divider(parent, x, y, alpha)
  local t = parent:CreateTexture(nil, "OVERLAY")
  t:SetTexture(media("divider"))
  t:SetHeight(8)
  t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  t:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -x, y)
  reg(function() local c = C.gold; t:SetVertexColor(c[1], c[2], c[3], alpha or 0.85) end)
  return t
end

-- Zierecken (je Fraktion eine Form, Media/orn_<art>.tga, in Gold) in einem eigenen Rahmen ueber dem Fenster; Maus geht hindurch
local ORN = 68
function UI.Ornaments(f)
  local o = create("Frame", nil, f)
  o:SetAllPoints(f)
  o:EnableMouse(false)
  o:SetFrameLevel((f:GetFrameLevel() or 1) + 40)
  local list = {}
  for _, e in ipairs({ { "TOPLEFT", 1, -1, 0, 1, 0, 1 }, { "TOPRIGHT", -1, -1, 1, 0, 0, 1 },
                       { "BOTTOMLEFT", 1, 1, 0, 1, 1, 0 }, { "BOTTOMRIGHT", -1, 1, 1, 0, 1, 0 } }) do
    local t = o:CreateTexture(nil, "OVERLAY")
    t:SetSize(ORN, ORN)
    t:SetPoint(e[1], o, e[1], e[2], e[3])
    t:SetTexCoord(e[4], e[5], e[6], e[7])
    list[#list + 1] = t
  end
  reg(function()
    local c = C.gold
    for _, t in ipairs(list) do
      t:SetTexture(media("orn_" .. (UI.art or "horde")))
      t:SetVertexColor(c[1], c[2], c[3], 0.95)
    end
  end)
  o.corners = list
  return o
end

-- Fortschrittsbalken als Pille; Wert 0..1
local function pill(parent, w, h)
  local f = create("Frame", nil, parent)
  f:SetSize(w, h)
  f.track = surface(f, "line", h / 2)
  local fill = create("Frame", nil, f)
  fill:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  fill:SetSize(h, h)
  fill.surf = surface(fill, "accent", h / 2)
  f.fill, f.W, f.H = fill, w, h
  function f.SetValue(_, v, col)
    v = math.max(0, math.min(1, v or 0))
    if v <= 0 then fill:Hide() else
      fill:Show()
      fill:SetWidth(math.max(h, math.floor(w * v)))
    end
    if col then fill.surf:SetColor(col) else fill.surf:SetRole("accent") end
  end
  f:SetValue(0)
  return f
end
UI.pill = pill

-- ---------------------------------------------------------------- Bedienelemente
-- Metall-Schaltflaeche. style: nil (dunkles Metall), true/"primary" (Fraktionsfarbe mit Goldrand), "danger" (wie primary, zum Schliessen).
-- Zustaende: normal | hover (Rand heller, leichter Schimmer) | pressed (dunkler, Schrift 1 px nach unten) | active (SetActive: Gold, Unterstrich)
-- | disabled (SetDisabled: gedaempft, ohne Schimmer, Klick ignoriert).
function UI.Button(parent, label, w, h, style, onclick)
  local b = create("Button", nil, parent)
  b:SetSize(w, h)
  local primary = style == true or style == "primary" or style == "danger"
  b.surf = surface(b, primary and "accent" or "panel2", UI.R.button, primary and "gold" or "line")
  local hi = rect(b, "ARTWORK", { 1, 1, 1 }, 0.10)      -- Praegekante: heller Streifen oben, dunkler unten
  hi:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -2); hi:SetPoint("TOPRIGHT", b, "TOPRIGHT", -3, -2); hi:SetHeight(1)
  local lo = rect(b, "ARTWORK", { 0, 0, 0 }, 0.30)
  lo:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 3, 2); lo:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 2); lo:SetHeight(1)
  local shine = rect(b, "ARTWORK", C.accentLight, 0)   -- Schimmer beim Darueberfahren
  shine:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2); shine:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  local under = rect(b, "OVERLAY", C.gold, 1)           -- goldener Unterstrich der aktiven Schaltflaeche
  under:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 5, 3); under:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -5, 3); under:SetHeight(2)
  local fs = text(b, 13, primary and "onAccent" or "text", "CENTER", "medium")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetText(label)
  b.label = fs
  b.st = { hover = false, active = false, down = false, disabled = false }
  local function apply()
    local st = b.st
    local fill, edge, tc, shineA, line = primary and "accent" or "panel2", primary and "gold" or "line", primary and C.onAccent or C.text, 0, false
    if st.disabled then
      fill, edge, tc = "panel", "line", C.dim
    elseif st.down then
      fill, edge = primary and "accentDark" or "bg", primary and "gold" or "line"
    elseif st.active then
      fill, edge, tc, line = primary and "accent" or "accentDark", "goldHi", primary and C.onAccent or C.goldHi, true
    elseif st.hover then
      fill, edge, shineA = primary and "accentLight" or "hover", primary and "goldHi" or "accentLight", primary and 0.10 or 0.14
    end
    b.surf:SetRole(fill); b.surf:SetEdge(edge)
    local sc = C.accentLight
    shine:SetColorTexture(sc[1], sc[2], sc[3], shineA)
    local gc = C.gold
    under:SetColorTexture(gc[1], gc[2], gc[3], line and 1 or 0)
    if line then under:Show() else under:Hide() end
    fs:SetTextColor(tc[1], tc[2], tc[3])
    fs:ClearAllPoints(); fs:SetPoint("CENTER", b, "CENTER", 0, st.down and -1 or 0)
  end
  reg(apply)
  b:SetScript("OnEnter", function() b.st.hover = true; apply() end)
  b:SetScript("OnLeave", function() b.st.hover = false; b.st.down = false; apply() end)
  b:SetScript("OnMouseDown", function() b.st.down = true; apply() end)
  b:SetScript("OnMouseUp", function() b.st.down = false; apply() end)
  b:SetScript("OnClick", function(self, button) if not b.st.disabled then onclick(self, button) end end)
  function b.SetActive(_, on) b.st.active = on and true or false; apply() end
  function b.SetDisabled(_, on) b.st.disabled = on and true or false; apply() end
  return b
end

-- Kompakter Fantasy-Schalter (dunkle Mulde, Metallknopf; an = Fraktionsfarbe mit Goldrand und Goldknopf).
-- get() liefert den Zustand, set(v) speichert ihn.
function UI.Switch(parent, get, set)
  local b = create("Button", nil, parent)
  b:SetSize(40, 20)
  b.track = surface(b, "bg", UI.R.small, "line")
  local knob = create("Frame", nil, b)
  knob:SetSize(14, 14)
  knob.surf = surface(knob, "hover", 2, "line")
  b.knob = knob
  b.st = { hover = false }
  function b.Refresh()
    local on = get() and true or false
    b.on = on
    b.track:SetRole(on and "accentDark" or "bg")
    b.track:SetEdge(on and "gold" or (b.st.hover and "accentLight" or "line"))
    knob:ClearAllPoints()
    knob:SetPoint(on and "RIGHT" or "LEFT", b, on and "RIGHT" or "LEFT", on and -3 or 3, 0)
    knob.surf:SetRole(on and "goldHi" or "hover")
    knob.surf:SetEdge(on and "gold" or "line")
  end
  reg(function() b.Refresh() end)
  b:SetScript("OnEnter", function() b.st.hover = true; b.Refresh() end)
  b:SetScript("OnLeave", function() b.st.hover = false; b.Refresh() end)
  b:SetScript("OnClick", function() set(not get()); b.Refresh() end)
  return b
end

-- Kontrollkaestchen: Metallrahmen, dunkle Innenflaeche, goldener Haken (Media/check.tga). Gleiche Schnittstelle wie Switch.
function UI.Checkbox(parent, get, set)
  local b = create("Button", nil, parent)
  b:SetSize(18, 18)
  b.box = surface(b, "bg", UI.R.small, "line")
  local mark = b:CreateTexture(nil, "OVERLAY")
  mark:SetSize(14, 14); mark:SetPoint("CENTER", b, "CENTER", 0, 0)
  mark:SetTexture(media("check"))
  b.mark = mark
  b.st = { hover = false }
  function b.Refresh()
    local on = get() and true or false
    b.on = on
    local c = C.goldHi
    mark:SetVertexColor(c[1], c[2], c[3], 1)
    if on then mark:Show() else mark:Hide() end
    b.box:SetEdge(on and "gold" or (b.st.hover and "accentLight" or "line"))
  end
  reg(function() b.Refresh() end)
  b:SetScript("OnEnter", function() b.st.hover = true; b.Refresh() end)
  b:SetScript("OnLeave", function() b.st.hover = false; b.Refresh() end)
  b:SetScript("OnClick", function() set(not get()); b.Refresh() end)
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
  if type(db) ~= "table" then return "err", "Nicht geladen", "Das Addon hat noch keine Daten angelegt." end
  if ns.state.lastError then return "err", "Fehler im Addon", tostring(ns.state.lastError) end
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
local NAV = {
  { title = "Übersicht",     icon = "INV_Scroll_03" },
  { title = "Gildenruhm",    icon = "INV_Jewelry_Trinketpvp_01" },
  { title = "Würfel",        icon = "INV_Misc_Dice_02" },
  { title = "Einstellungen", icon = "INV_Misc_Gear_01" },
  { title = "Spiele",        icon = "INV_Misc_Dice_01" },
  { title = "Makros",        icon = "INV_Scroll_06" },
  { title = "Mitglieder",    icon = "INV_Misc_GroupNeedMore" },
  { title = "Bank",          icon = "INV_Misc_Bag_10" },
  { title = "Berufe",        icon = "Trade_BlackSmithing" },
  { title = "Info",          icon = "INV_Misc_Book_09" },
}
UI.NAV = NAV
UI.TABS = {}
for i, n in ipairs(NAV) do UI.TABS[i] = n.title end
UI.TAB_GAMES, UI.TAB_MACROS, UI.TAB_MEMBERS, UI.TAB_BANK, UI.TAB_PROFS, UI.TAB_INFO = 5, 6, 7, 8, 9, 10
UI.ROWS_PER_PAGE = 5
UI.ROLL_ROWS, UI.ROLL_ROW_H = 6, 60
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

-- Datum/Zeit eines Zeitstempels ("24.11.2026" bzw. mit Uhrzeit); date() ist im Client vorhanden
function UI.FormatDate(t, withTime)
  if type(t) ~= "number" then return nil end
  local fn = type(date) == "function" and date or nil   -- WoW-Global date()
  if not fn then return nil end
  local ok, s = pcall(fn, withTime and "%d.%m.%Y um %H:%M Uhr" or "%d.%m.%Y", t)
  return ok and s or nil
end

-- Filter der Liste: "all" | "done" | "open" (wirkt nur auf die Anzeige, nicht auf die Zaehlung)
UI.filter = "all"
function UI.View(sel)
  local list = UI.Filtered(sel)
  if UI.filter == "all" then return list end
  local done = (GuildHorizonDB and GuildHorizonDB.ach_local) or {}
  local out = {}
  for _, a in ipairs(list) do
    local d = done[a.id] ~= nil
    if (UI.filter == "done") == d then out[#out + 1] = a end
  end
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
  local nodes = { { id = nil, label = "Alle Erfolge", level = 0, main = true } }
  for _, m in ipairs(ns.CATEGORIES) do
    nodes[#nodes + 1] = { id = m.id, label = m.name, level = 0, main = true }
    for _, c in ipairs(m.children) do nodes[#nodes + 1] = { id = c.id, label = c.name, level = 1 } end
  end
  return nodes
end

-- Ohne Gilde ruhen alle Funktionen: Seiten, die Gildendaten zeigen oder erzeugen, werden von einer Hinweiskarte verdeckt.
UI.GUILD_PAGES = { 1, 2, 3, 5, 7, 9 }   -- Bank (8) laeuft auch ohne Gilde: eigene Bank von Zweitcharakteren
function UI.BuildNoGuild(page, w)
  local ov = card(page, 0, 0, UI.BODY_W, UI.BODY_H, "bg", UI.R.panel)
  ov:SetFrameLevel((page:GetFrameLevel() or 1) + 50)
  ov:EnableMouse(true)
  local t = text(ov, 20, "accentHi", "CENTER", "display"); t:SetPoint("TOP", ov, "TOP", 0, -150); t:SetWidth(UI.BODY_W - 80); t:SetText("Keine Gilde")
  local b = wrap(text(ov, 14, "text", "CENTER"), UI.BODY_W - 160, 120); b:SetPoint("TOP", ov, "TOP", 0, -194)
  b:SetText("GuildHorizon ist ein Gilden-Addon. Solange dieser Charakter in keiner Gilde ist, ruht es: Es wird nichts erfasst, gezählt, gespeichert oder gesendet – auch Gildenruhm, Würfel und Spiele sind außer Kraft.\n\nSobald du einer Gilde beitrittst, startet alles von selbst.")
  ov:Hide()
  return ov
end

function UI.RefreshNoGuild()
  local w = UI.w
  if not (w and w.noGuild) then return end
  local idle = not ns.Active()
  for _, ov in pairs(w.noGuild) do if idle then ov:Show() else ov:Hide() end end
  if idle and UI.GamePause then UI.GamePause() end
end

-- ---------------------------------------------------------------- Aktualisieren
function UI.RefreshModuleButton()
  local w = UI.w
  if not (w and ns.Modules) then return end
  for id, key in pairs({ raidcoverage = "btnRC", raidguide = "btnRG" }) do
    local b = w[key]
    if b then
      b.label:SetText(ns.Modules.ButtonLabel(id))
      b:SetActive(ns.Modules.Status(id) == "loaded")
    end
  end
end

function UI.Refresh()
  local w = UI.w
  if not (UI.frame and w) then return end
  UI.RefreshModuleButton()
  UI.RefreshNav()
  UI.RefreshNoGuild()
  local tab = UI.tab or 1
  if tab == 1 then UI.RefreshOverview()
  elseif tab == 2 then UI.RefreshFame()
  elseif tab == 3 then UI.RefreshRolls()
  elseif tab == 4 then for _, c in ipairs(w.checks) do c.Refresh() end; UI.RefreshSlider(); UI.RefreshSwatches(); UI.RefreshHudButtons(); UI.RefreshMacroLang()
  elseif tab == 5 then if UI.RefreshGames then UI.RefreshGames() end
  elseif tab == 6 then if UI.RefreshMacros then UI.RefreshMacros() end
  elseif tab == 7 then if UI.RefreshMembers then UI.RefreshMembers() end
  elseif tab == 8 then if UI.RefreshBank then UI.RefreshBank() end
  elseif tab == 9 then if UI.RefreshProfessions then UI.RefreshProfessions() end
  elseif tab == 10 then
    UI.RefreshInfo()
    if UI.infoSub == "C" then w.creditsText:SetText(UI.CreditsText()) end
  end
end

function UI.RefreshNav()
  local w = UI.w
  local lvl, head = UI.ComputeStatus()
  local _, got, pts = UI.Stats(nil)
  local total = UI.Stats(nil)
  local th = ns.THEME_BY_ID[UI.themeId]
  local nr = #ns.Rolls.History()
  local idle = not ns.Active()
  local subs = { head, pts .. " Punkte  ·  " .. got .. "/" .. total, nr == 1 and "1 Wurf gespeichert" or (nr .. " Würfe gespeichert"), th and th.name or "", UI.GamesSub and UI.GamesSub() or "", UI.MacrosSub and UI.MacrosSub() or "", UI.MembersSub and UI.MembersSub() or "", UI.BankSub and UI.BankSub() or "", UI.ProfsSub and UI.ProfsSub() or "", "v" .. ns.VERSION }
  if idle then   -- ohne Gilde ruhen Gildenruhm, Wuerfel und Spiele
    for _, i in ipairs({ 2, 3, 5, 7, 8, 9 }) do subs[i] = "ruht – keine Gilde" end
  end
  for i, n in ipairs(w.nav) do n.sub:SetText(subs[i]) end
  local c = C[lvl] or C.idle
  w.nav[1].sub:SetTextColor(c[1], c[2], c[3])
  local snap = GuildHorizonDB and GuildHorizonDB.snapshot
  local g = snap and snap.source and snap.source.guild_name
  w.guildName:SetText(ns.Active() and (g or "–") or "keine Gilde")
  local gs = ns.Progress.Metrics().guild_size
  w.guildSub:SetText((ns.Active() and gs > 0) and (gs .. " Mitglieder") or "")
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
  w.cLevel:SetText(tostring(m.max_level))
  w.cDays:SetText(tostring(m.days_active))
  w.cZones:SetText(tostring(m.zones))
  UI.RefreshNear(m)
  local total, got, pts = UI.Stats(nil)
  w.fameBig:SetText(tostring(pts))
  w.fameLine:SetText(got .. " von " .. total .. " Erfolgen  ·  Punkte vorläufig")
  for i, mc in ipairs(ns.CATEGORIES) do
    local t, g = UI.Stats(mc.id)
    w.mainBars[i].txt:SetText(g .. " / " .. t)
    w.mainBars[i].bar:SetValue(t > 0 and g / t or 0)
  end
end

-- ---------------------------------------------------------------- Gildenruhm
function UI.FillRow(row, a, m, done)
  row.ach, row.done = a, done and true or false
  local tier = ns.TIERS[a.tier]
  local tc = tier.color
  row.icon:SetTexture(iconPath(a.icon))
  if done then row.icon:SetVertexColor(1, 1, 1) else row.icon:SetVertexColor(0.5, 0.5, 0.55) end
  row.ring:SetColor(tc, done and 1 or 0.55)
  row.surf:SetRole(done and "doneBg" or "panel")
  row.title:SetText(a.title)
  row.desc:SetText(a.desc)
  row.pts:SetText(a.points .. " P.")
  local pc = done and C.accentHi or C.muted
  row.pts:SetTextColor(pc[1], pc[2], pc[3])
  row.tier:SetText(tier.name); row.tier:SetTextColor(tc[1], tc[2], tc[3])
  row.state:SetText(done and (UI.FormatDate(type(done) == "number" and done or nil) or "Erreicht") or "")
  local v = m[a.metric] or 0
  local frac = math.min(1, v / a.goal)
  local shown = math.min(v, a.goal)
  local label = ns.Progress.FormatValue(a, shown) .. " / " .. ns.Progress.FormatValue(a, a.goal) .. (a.unit == "gold" and " Gold" or "")
  if a.classes then
    row.bar:Hide(); row.strip:Show()
    for i, c in ipairs(ns.CLASSES) do
      local t = row.classIcons[i]
      if (m.class_lv[c.token] or 0) >= (a.level or ns.CLASS_LEVEL_GOAL) then t:SetVertexColor(1, 1, 1) else t:SetVertexColor(0.28, 0.28, 0.30) end
    end
    row.count:ClearAllPoints(); row.count:SetPoint("TOPLEFT", row.frame, "TOPLEFT", 72 + 9 * 24 + 8, -50)
  else
    row.strip:Hide(); row.bar:Show()
    row.bar:SetValue(frac, done and C.ok or nil)
    row.count:ClearAllPoints(); row.count:SetPoint("TOPLEFT", row.frame, "TOPLEFT", 72 + 250 + 10, -48)
  end
  row.count:SetText(label)
  local cc = done and C.ok or C.muted
  row.count:SetTextColor(cc[1], cc[2], cc[3])
end

function UI.RefreshFame()
  local w = UI.w
  local sel = UI.sel
  local list = UI.View(sel)
  UI.viewList = list
  local pages = math.max(1, math.ceil(#list / UI.ROWS_PER_PAGE))
  if (UI.page or 1) > pages then UI.page = pages end
  if (UI.page or 1) < 1 then UI.page = 1 end
  local page = UI.page or 1
  local total, got, pts, ptsAll = UI.Stats(sel)
  -- Baum (Beschriftung jedes Mal neu setzen)
  for i, nd in ipairs(UI.nodes) do
    local b = w.tree[i]
    local t, g = UI.Stats(nd.id)
    b.label:SetText(nd.label)
    b.count:SetText(g .. "/" .. t)
    local on = nd.id == sel
    b.on = on
    b.surf:SetRole(on and "panel2" or "panel")
    if on then b.bar:Show() else b.bar:Hide() end
    local tc = on and C.bone or (nd.main and C.text or C.muted)
    b.label:SetTextColor(tc[1], tc[2], tc[3])
    local cc = on and C.accentHi or C.muted
    b.count:SetTextColor(cc[1], cc[2], cc[3])
  end
  -- Kopf
  w.fameTitle:SetText(selName(sel))
  w.fameSub:SetText(got .. " von " .. total .. " Erfolgen  ·  " .. pts .. " von " .. ptsAll .. " Punkten (vorläufig)")
  w.fameBar:SetValue(total > 0 and got / total or 0)
  local note
  local c = sel and ns.CAT_BY_ID[sel]
  if not ns.Active() then note = "Keine Gilde erkannt – der Fortschritt ruht, bis du in einer Gilde bist."
  elseif c and c.note then note = c.note
  else note = "Gezählt ab Level " .. ns.ACH_MIN_LEVEL .. ". Gemeinsame Erfolge wertet später die Website für die ganze Gilde aus." end
  w.fameHint:SetText(note)
  -- Zeilen
  local m = ns.Progress.Metrics()
  local done = (GuildHorizonDB and GuildHorizonDB.ach_local) or {}
  for k, fb in pairs(w.filterBtns) do fb:SetActive(k == UI.filter) end
  local detail = UI.detail and ns.ACH_BY_ID[UI.detail]
  if not detail then UI.detail = nil end
  for i = 1, UI.ROWS_PER_PAGE do
    local a = list[(page - 1) * UI.ROWS_PER_PAGE + i]
    local row = w.rows[i]
    if a and not detail then row.frame:Show(); UI.FillRow(row, a, m, done[a.id]) else row.frame:Hide() end
  end
  if detail then
    w.empty:Hide(); w.prev:Hide(); w.next:Hide(); w.pageText:SetText("")
    w.detailPane:Show()
    UI.FillDetail(detail, m, done[detail.id])
    return
  end
  w.detailPane:Hide()
  if #list == 0 then
    local soon = c and c.soon
    local msg = "Hier gibt es noch keine Erfolge."
    if UI.filter == "done" then msg = "In dieser Auswahl hast du noch nichts errungen."
    elseif UI.filter == "open" then msg = "Alles errungen – in dieser Auswahl ist nichts mehr offen." end
    w.empty.text:SetText(soon or msg)
    w.empty:Show()
  else
    w.empty:Hide()
  end
  w.pageText:SetText(pages > 1 and ("Seite " .. page .. " / " .. pages) or "")
  if pages > 1 then w.prev:Show(); w.next:Show() else w.prev:Hide(); w.next:Hide() end
end

-- Detailansicht eines Erfolgs
function UI.FillDetail(a, m, doneTs)
  local d = UI.w.detailPane
  local done = doneTs ~= nil
  local tier = ns.TIERS[a.tier]
  local tc = tier.color
  d.icon:SetTexture(iconPath(a.icon))
  if done then d.icon:SetVertexColor(1, 1, 1) else d.icon:SetVertexColor(0.5, 0.5, 0.55) end
  d.ring:SetColor(tc, done and 1 or 0.55)
  d.title:SetText(a.title)
  local cat = ns.CAT_BY_ID[a.cat]
  local main = ns.MAIN_OF[a.cat] and ns.CAT_BY_ID[ns.MAIN_OF[a.cat]]
  d.tier:SetText(tier.name .. "  ·  " .. (main and (main.name .. " › ") or "") .. (cat and cat.name or ""))
  d.tier:SetTextColor(tc[1], tc[2], tc[3])
  d.pts:SetText(a.points .. " P.")
  local pc = done and C.accentHi or C.muted
  d.pts:SetTextColor(pc[1], pc[2], pc[3])
  d.desc:SetText(a.desc)
  d.box.surf:SetRole(done and "doneBg" or "panel2")
  local v = m[a.metric] or 0
  if done then
    local when = UI.FormatDate(type(doneTs) == "number" and doneTs or nil, true)
    d.status:SetText(when and ("Errungen am " .. when) or "Errungen")
    d.status:SetTextColor(C.ok[1], C.ok[2], C.ok[3])
    d.sub:SetText("Gutschrift: " .. a.points .. " Punkte (vorläufig)")
  else
    d.status:SetText("Noch nicht errungen")
    d.status:SetTextColor(C.text[1], C.text[2], C.text[3])
    local left = math.max(0, a.goal - v)
    d.sub:SetText(a.classes and "Es fehlen noch Klassen – siehe unten." or ("Noch " .. ns.Progress.FormatValue(a, left) .. (a.unit == "gold" and " Gold" or "") .. " bis zum Ziel."))
  end
  d.missing:SetText("")
  if a.classes then
    d.bar:Hide(); d.strip:Show()
    local lvl = a.level or ns.CLASS_LEVEL_GOAL
    local miss = {}
    for i, c in ipairs(ns.CLASSES) do
      if (m.class_lv[c.token] or 0) >= lvl then d.classIcons[i]:SetVertexColor(1, 1, 1)
      else d.classIcons[i]:SetVertexColor(0.28, 0.28, 0.30); miss[#miss + 1] = c.name end
    end
    d.count:SetText(#miss == 0 and ("Alle 9 Klassen auf Level " .. lvl) or (9 - #miss .. " von 9 Klassen auf Level " .. lvl))
    d.missing:SetText(#miss > 0 and ("Fehlt noch: " .. table.concat(miss, ", ")) or "")
  else
    d.strip:Hide(); d.bar:Show()
    d.bar:SetValue(math.min(1, v / a.goal), done and C.ok or nil)
    d.count:SetText(ns.Progress.FormatValue(a, math.min(v, a.goal)) .. " / " .. ns.Progress.FormatValue(a, a.goal) .. (a.unit == "gold" and " Gold" or ""))
  end
  local list, idx = UI.viewList or {}, nil
  for i, x in ipairs(list) do if x.id == a.id then idx = i end end
  d.nav:SetText(idx and (idx .. " von " .. #list) or "")
end

function UI.OpenDetail(a)
  if not a then return end
  UI.detail = a.id
  UI.RefreshFame()
end

function UI.CloseDetail()
  UI.detail = nil
  UI.RefreshFame()
end

-- Schritt im Detail zum vorherigen/naechsten Erfolg der aktuellen Liste
function UI.StepDetail(dir)
  local list = UI.viewList or {}
  for i, x in ipairs(list) do
    if x.id == UI.detail then
      local n = list[i + dir]
      if n then UI.detail = n.id; UI.page = math.ceil((i + dir) / UI.ROWS_PER_PAGE); UI.RefreshFame() end
      return
    end
  end
end

function UI.SetFilter(f)
  UI.filter = f
  UI.page = 1
  UI.detail = nil
  UI.RefreshFame()
end

function UI.SetPage(p)
  UI.page = p
  UI.RefreshFame()
end

function UI.Select(id)
  UI.sel = id
  UI.page = 1
  UI.detail = nil
  UI.RefreshFame()
end

-- ---------------------------------------------------------------- Einstellungen / Info
function UI.CurrentScale()
  local v = GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings.scale
  if type(v) ~= "number" or v < UI.SCALE_MIN or v > UI.SCALE_MAX then return 1 end
  return v
end

function UI.ApplyScale()
  if UI.frame then UI.frame:SetScale(UI.CurrentScale()) end
end

local function roundStep(v)
  v = math.max(UI.SCALE_MIN, math.min(UI.SCALE_MAX, v))
  return math.floor(math.floor(v / UI.SCALE_STEP + 0.5) * UI.SCALE_STEP * 100 + 0.5) / 100   -- 2 Nachkommastellen (keine 0.6000000001)
end

function UI.SetScaleValue(v)
  v = roundStep(v)
  if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings.scale = v end
  UI.ApplyScale()
  UI.RestorePosition()
  UI.RefreshSlider()
end

-- Stufenloser Regler (ohne Blizzard-Vorlagen). Waehrend des Ziehens wird nur die Vorschau gezeigt; die Groesse wird beim
-- Loslassen gesetzt (sonst wuerde sich das Fenster unter dem Mauszeiger verschieben).
function UI.Slider(parent, width, getv, commit, preview)
  local s = create("Frame", nil, parent)
  s:SetSize(width, 28)
  -- Schiene: dunkle Mulde mit Metallrand, Fuellung in Fraktionsfarbe; Regler: Goldrand, dunkle Mitte, goldener Strich
  local rail = create("Frame", nil, s); rail:SetSize(width, 8); rail:SetPoint("LEFT", s, "LEFT", 0, 0)
  rail.surf = surface(rail, "bg", UI.R.small, "line")
  local fillF = create("Frame", nil, rail); fillF:SetSize(4, 4); fillF:SetPoint("LEFT", rail, "LEFT", 2, 0)
  fillF.surf = surface(fillF, "accent", 2)
  s.rail, s.fillF = rail, fillF
  local knob = create("Frame", nil, s); knob:SetSize(12, 22)
  local kring = nine(knob, "BACKGROUND", C.gold, 3, 0)
  local kfill = nine(knob, "BORDER", C.hover, 2, 1)
  local kline = rect(knob, "ARTWORK", C.gold, 1); kline:SetSize(2, 10); kline:SetPoint("CENTER", knob, "CENTER", 0, 0)
  s.knob = knob
  s.st = { hover = false }
  s.dragging = false
  local function look()
    local on = s.dragging or s.st.hover
    local ring = on and C.accentLight or C.gold
    kring:SetColor(ring); kfill:SetColor(C.hover)
    kline:SetColorTexture(C.goldHi[1], C.goldHi[2], C.goldHi[3], 1)
    fillF.surf:SetRole(on and "accentLight" or "accent")
  end
  reg(look)
  s.Look = look
  local hit = create("Button", nil, s); hit:SetSize(width + 20, 28); hit:SetPoint("LEFT", s, "LEFT", -10, 0)
  s.hit = hit
  local function frac(v) return (v - UI.SCALE_MIN) / (UI.SCALE_MAX - UI.SCALE_MIN) end
  function s.Display(v)
    local f = frac(v)
    local fw = math.floor((width - 4) * math.max(0, math.min(1, f)))
    if fw <= 0 then fillF:Hide() else fillF:Show(); fillF:SetWidth(math.max(4, fw)) end
    knob:ClearAllPoints(); knob:SetPoint("CENTER", s, "LEFT", f * width, 0)
    if preview then preview(v) end
  end
  function s.ValueAt(x)       -- x: Pixel ab linkem Rand der Spur
    return roundStep(UI.SCALE_MIN + math.max(0, math.min(1, x / width)) * (UI.SCALE_MAX - UI.SCALE_MIN))
  end
  local function finish()
    hit:SetScript("OnUpdate", nil)
    if s.dragging then s.dragging = false; commit(s.value) end
    look()
  end
  s.Finish = finish
  hit:SetScript("OnEnter", function() s.st.hover = true; look() end)
  hit:SetScript("OnLeave", function() s.st.hover = false; look() end)
  hit:SetScript("OnMouseDown", function()
    s.dragging = true
    s.value = getv()
    look()
    hit:SetScript("OnUpdate", function()
      local okp, cx = ns.call("GetCursorPosition")
      local scale, left = hit:GetEffectiveScale(), hit:GetLeft()
      if okp and type(cx) == "number" and scale and scale > 0 and left then
        s.value = s.ValueAt(cx / scale - (left + 10))
        s.Display(s.value)
      end
      local okd, down = ns.call("IsMouseButtonDown", "LeftButton")
      if okd and not down then finish() end
    end)
  end)
  hit:SetScript("OnMouseUp", finish)
  function s.Refresh() if not s.dragging then s.Display(getv()) end end
  s.Refresh()
  return s
end

function UI.RefreshSlider()
  local sl = UI.w and UI.w.scaleSlider
  if sl then sl.Refresh() end
end

-- Farbschema: "auto" (Fraktion) oder eine Schema-ID; wirkt sofort auf alles (Registry).
function UI.SetTheme(id)
  if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings.theme = id end
  UI.ApplyTokens(id)
  for _, fn in ipairs(themed) do fn() end
  UI.Refresh()
end

function UI.CurrentThemeSetting()
  local v = GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings.theme
  v = ns.THEME_ALIAS[v] or v
  if v == "auto" or ns.THEME_BY_ID[v] then return v end
  return ns.DEFAULT_THEME
end

function UI.RefreshSwatches()
  local w = UI.w
  local cur = UI.CurrentThemeSetting()
  local curName
  for _, sw in ipairs(w.swatches or {}) do
    sw.st.sel = sw.id == cur
    sw.apply()
    if sw.st.sel then curName = sw.name end
  end
  -- Name: waehrend des Ueberfahrens der des Feldes unter der Maus (bleibt auch beim 1-s-Refresh), sonst der gewaehlte
  w.themeName:SetText(w.themeHover or curName or "")
end

function UI.RefreshInfo()
  local w = UI.w
  local a, st = ns.api, ns.state
  local function has(p) return type(a(p)) == "function" end
  local hs = has("hooksecurefunc")
  local d = st.diag
  local topEv = {}
  for ev, n in pairs(d.chat or {}) do topEv[#topEv + 1] = { string.gsub(ev, "^CHAT_MSG_", ""), n } end
  table.sort(topEv, function(x, y) return x[2] > y[2] end)
  local evText = {}
  for i = 1, math.min(4, #topEv) do evText[#evText + 1] = topEv[i][1] .. " " .. topEv[i][2] end
  -- true = ok (gruen), false = fehlt (rot), nil = noch nichts gesehen (grau)
  local rows = {
    { "Kill-Meldungen im Chat", d.killMsg > 0 or nil, d.killMsg > 0 and ("gesehen: " .. (string.gsub(d.killEvent or "?", "^CHAT_MSG_", ""))) or "noch keine gesehen" },
    { "Erfahrungs-/Ruf-/Ehre-Meldungen", (d.rewards > 0 and true or nil),
      (d.rewards > 0 and ("gesehen: " .. d.rewards) or "noch keine gesehen") },
    { "Kampflog-Ereignisse", d.combat > 0 or nil, d.combat > 0 and ("gesehen: " .. d.combat) or "keine (normal im Forever-Client)" },
    { "Gildenbank-Einzahlung", st.hooks and st.hooks.deposit and true or false, nil },
    { "Einladungen erkennen", st.hooks and st.hooks.invite and true or false, nil },
    { "Addon-Nachrichten (Sync)", (has("C_ChatInfo.SendAddonMessage") or has("SendAddonMessage")) and true or false, nil },
  }
  for i, r in ipairs(rows) do
    local row = w.apiRows[i]
    local c = (r[2] == true and C.ok) or (r[2] == false and C.err) or C.idle
    row.label:SetText(r[1])
    row.dot:SetColor(c)
    row.value:SetText(r[3] or (r[2] and "vorhanden" or "fehlt"))
    row.value:SetTextColor(c[1], c[2], c[3])
  end
  w.diagText:SetText("Kills gesehen " .. d.kills .. "  ·  gezählt " .. d.counted .. "  ·  Kill-Zeilen " .. d.killMsg
                     .. "  ·  Zeilen-Haken " .. ((st.hooks and st.hooks.lines) or 0) .. " (" .. (d.viaLine or 0) .. " Kills)"
                     .. "\nChat-Ereignisse: " .. (#evText > 0 and table.concat(evText, ", ") or "noch keine")
                     .. "\nWürfe: " .. (ns.Rolls and (ns.Rolls.Items() and #ns.Rolls.Items() or 0) or 0) .. " Gegenstände, Zeilen "
                     .. ((ns.state.rolls and ns.state.rolls.diag.lines) or 0) .. ", Haken " .. ((ns.state.rolls and ns.state.rolls.diag.hooks) or 0)
                     .. "\nSchrift: " .. (UI.fontMode == "own" and "GuildHorizon (Barlow/Cinzel)" or tostring(UI.fontMode)))
end

function UI.SelectTab(i)
  if not UI.Ensure() then return false end
  UI.tab = i
  if i ~= UI.TAB_GAMES and UI.GamesLeave then UI.GamesLeave() end   -- Spiel pausiert, Tastatur wird frei
  for k, pg in ipairs(UI.w.pages) do
    if k == i then pg:Show() else pg:Hide() end
    UI.w.nav[k]:SetSelected(k == i)
  end
  UI.Reflow(i)
  UI.Refresh()
  return true
end

-- ---------------------------------------------------------------- Aufbau
local function navItem(parent, i, nav)
  local b = create("Button", nil, parent)
  b:SetSize(UI.NAV_W, 44)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, -88 - (i - 1) * 47)
  b.surf = surface(b, "panel", UI.R.tab)   -- ohne 1-px-Rand: Auswahl zeigt Akzentleiste und goldenen Unterstrich (sauber bei jedem Maßstab)
  b.bar = create("Frame", nil, b); b.bar:SetSize(4, 28); b.bar:SetPoint("LEFT", b, "LEFT", 0, 0)
  b.bar.surf = surface(b.bar, "accentLight", 2)
  b.under = rect(b, "OVERLAY", C.gold, 1)
  b.under:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 10, 2); b.under:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -10, 2); b.under:SetHeight(1)
  b.bar:SetFrameLevel((b:GetFrameLevel() or 1) + 2)
  b.bar:Hide()
  local ring = create("Frame", nil, b); ring:SetSize(36, 36); ring:SetPoint("TOPLEFT", b, "TOPLEFT", 9, -4)
  ring.surf = surface(ring, "bg", UI.R.small, "line")
  local ic = ring:CreateTexture(nil, "ARTWORK"); ic:SetSize(30, 30); ic:SetPoint("CENTER", ring, "CENTER", 0, 0)
  ic:SetTexture(iconPath(nav.icon))
  b.ring = ring
  b.title = text(b, 13, "text", "LEFT", "display"); b.title:SetPoint("TOPLEFT", b, "TOPLEFT", 56, -8); b.title:SetWidth(UI.NAV_W - 66)
  b.title:SetText(nav.title)
  b.sub = text(b, 12, "muted", "LEFT"); b.sub:SetPoint("TOPLEFT", b, "TOPLEFT", 56, -26); b.sub:SetWidth(UI.NAV_W - 66)
  b.st = { sel = false, hover = false }
  local function apply()
    b.surf:SetRole((b.st.sel and "panel2") or (b.st.hover and "hover") or "panel")
    ring.surf:SetEdge(b.st.sel and "gold" or (b.st.hover and "accentLight" or "line"))
    if b.st.sel then b.bar:Show() else b.bar:Hide() end
    local uc = b.st.sel and C.gold or C.line   -- Trennlinie zwischen den Reitern; aktiv: Gold
    b.under:SetColorTexture(uc[1], uc[2], uc[3], b.st.sel and 0.9 or 0.55)
    local c = b.st.sel and C.goldHi or C.text
    b.title:SetTextColor(c[1], c[2], c[3])
  end
  reg(apply)
  b:SetScript("OnEnter", function() b.st.hover = true; apply() end)
  b:SetScript("OnLeave", function() b.st.hover = false; apply() end)
  b:SetScript("OnClick", function() UI.SelectTab(i) end)
  function b.SetSelected(_, on) b.st.sel = on and true or false; apply() end
  return b
end

local function buildOverview(p, w)
  local colW = 374
  local st = card(p, 0, 0, colW, 270)
  local dotF = create("Frame", nil, st); dotF:SetSize(14, 14); dotF:SetPoint("TOPLEFT", st, "TOPLEFT", 18, -22)
  w.dot = nine(dotF, "ARTWORK", C.idle, 7, 0)
  w.headline = text(st, 17, "text", "LEFT", "medium"); w.headline:SetPoint("TOPLEFT", st, "TOPLEFT", 42, -17); w.headline:SetWidth(colW - 60)
  w.detail = wrap(text(st, 12, "muted", "LEFT"), colW - 60, 48); w.detail:SetPoint("TOPLEFT", st, "TOPLEFT", 42, -44)
  local function row(i, caption)
    local y = -104 - (i - 1) * 25
    local c = text(st, 13, "muted", "LEFT"); c:SetPoint("TOPLEFT", st, "TOPLEFT", 18, y); c:SetText(caption)
    local v = text(st, 13, "text", "LEFT"); v:SetPoint("TOPLEFT", st, "TOPLEFT", 112, y); v:SetWidth(colW - 130)
    return v
  end
  w.rChar, w.rGuild, w.rRoster, w.rPos, w.rSnap = row(1, "Charakter"), row(2, "Gilde"), row(3, "Roster"), row(4, "Position"), row(5, "Snapshot")
  w.btnScan = UI.Button(st, "Jetzt scannen", 150, 32, true, function() UI.DoScan() end)
  w.btnScan:SetPoint("BOTTOMLEFT", st, "BOTTOMLEFT", 18, 16)
  w.btnChat = UI.Button(st, "Status im Chat", 150, 32, false, function() ns.HandleSlash("status") end)
  w.btnChat:SetPoint("LEFT", w.btnScan, "RIGHT", 10, 0)

  local x2 = colW + 12
  local fc = card(p, x2, 0, colW, 270)
  local ft = text(fc, 14, "accentHi", "LEFT", "display"); ft:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, -16); ft:SetText("Gildenruhm")
  w.fameBig = text(fc, 38, "bone", "LEFT", "display"); w.fameBig:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, -42)
  w.fameLine = text(fc, 13, "text", "LEFT"); w.fameLine:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, -94); w.fameLine:SetWidth(colW - 36)
  w.mainBars = {}
  for i, mc in ipairs(ns.CATEGORIES) do
    local y = -130 - (i - 1) * 32
    local lab = text(fc, 13, "muted", "LEFT"); lab:SetPoint("TOPLEFT", fc, "TOPLEFT", 18, y); lab:SetText(mc.name)
    local bar = pill(fc, 170, 8); bar:SetPoint("TOPLEFT", fc, "TOPLEFT", 120, y - 3)
    local txt = text(fc, 13, "text", "LEFT"); txt:SetPoint("TOPLEFT", fc, "TOPLEFT", 300, y); txt:SetWidth(64)
    w.mainBars[i] = { bar = bar, txt = txt }
  end
  w.btnFame = UI.Button(fc, "Gildenruhm öffnen", 190, 32, false, function() UI.SelectTab(2) end)
  w.btnFame:SetPoint("BOTTOMLEFT", fc, "BOTTOMLEFT", 18, 16)

  local ct = card(p, 0, -282, UI.BODY_W, 150)
  local ctt = text(ct, 14, "accentHi", "LEFT", "display"); ctt:SetPoint("TOPLEFT", ct, "TOPLEFT", 18, -16); ctt:SetText("Zähler dieses Accounts")
  local function stat(col, rowi, caption)
    local x = 18 + (col - 1) * 246
    local y = -50 - (rowi - 1) * 32
    local c = text(ct, 13, "muted", "LEFT"); c:SetPoint("TOPLEFT", ct, "TOPLEFT", x, y); c:SetText(caption)
    local v = text(ct, 14, "text", "LEFT", "medium"); v:SetPoint("TOPLEFT", ct, "TOPLEFT", x + 112, y - 1); v:SetWidth(120)
    return v
  end
  w.cKills, w.cGold, w.cBank = stat(1, 1, "Gegner"), stat(1, 2, "Gesammelt"), stat(1, 3, "Eingezahlt")
  w.cMax, w.cInv, w.cGuild = stat(2, 1, "Gold max."), stat(2, 2, "Aufnahmen"), stat(2, 3, "Gildengröße")
  w.cLevel, w.cDays, w.cZones = stat(3, 1, "Höchste Stufe"), stat(3, 2, "Spieltage"), stat(3, 3, "Zonen")

  -- Fast geschafft: die drei Erfolge mit dem meisten Fortschritt (anklickbar)
  local nc = card(p, 0, -444, UI.BODY_W, 104)
  local nt = text(nc, 14, "accentHi", "LEFT", "display"); nt:SetPoint("TOPLEFT", nc, "TOPLEFT", 18, -14); nt:SetText("Fast geschafft")
  w.nearEmpty = text(nc, 13, "muted", "LEFT"); w.nearEmpty:SetPoint("TOPLEFT", nc, "TOPLEFT", 18, -52); w.nearEmpty:SetWidth(UI.BODY_W - 36)
  w.near = {}
  for i = 1, 3 do
    local b = create("Button", nil, nc)
    b:SetSize(236, 56); b:SetPoint("TOPLEFT", nc, "TOPLEFT", 10 + (i - 1) * 247, -38)
    b.surf = surface(b, "panel2", UI.R.tab)
    b:SetScript("OnEnter", function() b.surf:SetRole("hover") end)
    b:SetScript("OnLeave", function() b.surf:SetRole("panel2") end)
    b:SetScript("OnClick", function() if b.ach then UI.sel = nil; UI.filter = "all"; UI.SelectTab(2); UI.OpenDetail(b.ach) end end)
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(32, 32); b.icon:SetPoint("LEFT", b, "LEFT", 10, 0)
    b.title = text(b, 13, "bone", "LEFT", "medium"); b.title:SetPoint("TOPLEFT", b, "TOPLEFT", 52, -8); b.title:SetWidth(176)
    b.bar = pill(b, 130, 6); b.bar:SetPoint("TOPLEFT", b, "TOPLEFT", 52, -30)
    b.count = text(b, 12, "muted", "LEFT"); b.count:SetPoint("TOPLEFT", b, "TOPLEFT", 188, -26); b.count:SetWidth(44)
    w.near[i] = b
  end
end

-- Die n Erfolge mit dem groessten Teilfortschritt (nicht erreicht, Fortschritt > 0)
function UI.NearlyDone(n, m)
  local done = (GuildHorizonDB and GuildHorizonDB.ach_local) or {}
  local list = {}
  for _, a in ipairs(ns.ACHIEVEMENTS) do
    if not done[a.id] then
      local f = math.min(1, (m[a.metric] or 0) / a.goal)
      if f > 0 and f < 1 then list[#list + 1] = { a = a, f = f } end
    end
  end
  table.sort(list, function(x, y)
    if x.f ~= y.f then return x.f > y.f end
    return x.a.points > y.a.points
  end)
  local out = {}
  for i = 1, math.min(n, #list) do out[i] = list[i] end
  return out
end

function UI.RefreshNear(m)
  local w = UI.w
  local list = UI.NearlyDone(3, m)
  w.nearEmpty:SetText(#list == 0 and "Noch nichts begonnen – sammle Gegner, Gold oder Stufen, dann erscheinen hier deine nächsten Erfolge." or "")
  for i = 1, 3 do
    local b, e = w.near[i], list[i]
    if e then
      b.ach = e.a
      b:Show()
      b.icon:SetTexture(iconPath(e.a.icon))
      b.title:SetText(e.a.title)
      b.bar:SetValue(e.f)
      b.count:SetText(math.floor(e.f * 100) .. " %")
    else
      b.ach = nil
      b:Hide()
    end
  end
end

local function buildFame(p, w)
  local nodes = treeNodes()
  UI.nodes = nodes
  local TW = 210
  local tr = card(p, 0, 0, TW, UI.BODY_H)
  local tt = text(tr, 12, "muted", "LEFT", "display"); tt:SetPoint("TOPLEFT", tr, "TOPLEFT", 16, -14); tt:SetText("Kategorien")
  w.tree = {}
  for i, nd in ipairs(nodes) do
    local b = create("Button", nil, tr)
    b:SetSize(TW - 16, 30)
    b:SetPoint("TOPLEFT", tr, "TOPLEFT", 8, -34 - (i - 1) * 32 - ((nd.main and i > 1) and 6 or 0))
    b.surf = surface(b, "panel", 7)
    b.bar = create("Frame", nil, b); b.bar:SetSize(3, 16); b.bar:SetPoint("LEFT", b, "LEFT", 4, 0)
    b.bar.surf = surface(b.bar, "accentHi", 1.5)
    b.label = text(b, nd.main and 11 or 12, nd.main and "text" or "muted", "LEFT", nd.main and "display" or nil)
    b.label:SetPoint("LEFT", b, "LEFT", 16 + nd.level * 14, 0); b.label:SetWidth(TW - 16 - 16 - nd.level * 14 - 46)
    b.count = text(b, 12, "muted", "RIGHT"); b.count:SetPoint("RIGHT", b, "RIGHT", -10, 0); b.count:SetWidth(44)
    b:SetScript("OnEnter", function() if not b.on then b.surf:SetRole("hover") end end)
    b:SetScript("OnLeave", function() b.surf:SetRole(b.on and "panel2" or "panel") end)
    b:SetScript("OnClick", function() UI.Select(nd.id) end)
    w.tree[i] = b
  end

  -- Rechte Seite
  local x0, PW = TW + 10, UI.BODY_W - TW - 10
  local pane = create("Frame", nil, p)
  pane:SetSize(PW, UI.BODY_H); pane:SetPoint("TOPLEFT", p, "TOPLEFT", x0, 0)
  if pane.EnableMouseWheel then pane:EnableMouseWheel(true) end
  pane:SetScript("OnMouseWheel", function(_, delta)
    if UI.detail then UI.StepDetail(delta > 0 and -1 or 1) else UI.SetPage((UI.page or 1) + (delta > 0 and -1 or 1)) end
  end)
  w.pane = pane
  local hd = card(pane, 0, 0, PW, 92)
  w.fameTitle = text(hd, 16, "bone", "LEFT", "display"); w.fameTitle:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -14); w.fameTitle:SetWidth(PW - 36 - 240)
  w.filterBtns = {}
  for i, f in ipairs({ { "all", "Alle" }, { "done", "Errungen" }, { "open", "Offen" } }) do
    local b = UI.Button(hd, f[2], 74, 24, false, function() UI.SetFilter(f[1]) end)
    b:SetPoint("TOPRIGHT", hd, "TOPRIGHT", -18 - (3 - i) * 78, -12)
    w.filterBtns[f[1]] = b
  end
  w.fameSub = text(hd, 13, "accentHi", "LEFT"); w.fameSub:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -40); w.fameSub:SetWidth(PW - 36)
  w.fameBar = pill(hd, PW - 36, 8); w.fameBar:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -62)
  w.fameHint = text(hd, 12, "muted", "LEFT"); w.fameHint:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -75); w.fameHint:SetWidth(PW - 36)

  w.rows = {}
  local RW = PW
  for i = 1, UI.ROWS_PER_PAGE do
    local fr = create("Button", nil, pane)
    fr:SetSize(RW, UI.ROW_H - 6)
    fr:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -100 - (i - 1) * UI.ROW_H)
    local r = { frame = fr }
    r.surf = surface(fr, "panel", UI.R.tab, "line")
    fr:SetScript("OnEnter", function() r.surf:SetRole("hover"); r.surf:SetEdge("accent") end)
    fr:SetScript("OnLeave", function() r.surf:SetRole(r.done and "doneBg" or "panel"); r.surf:SetEdge("line") end)
    fr:SetScript("OnClick", function() UI.OpenDetail(r.ach) end)
    local ringF = create("Frame", nil, fr); ringF:SetSize(48, 48); ringF:SetPoint("TOPLEFT", fr, "TOPLEFT", 14, -10)
    r.ring = nine(ringF, "BACKGROUND", C.accent, 4, 0)
    nine(ringF, "BORDER", C.bg, 3, 2)
    r.icon = ringF:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(36, 36); r.icon:SetPoint("CENTER", ringF, "CENTER", 0, 0)
    r.title = text(fr, 15, "bone", "LEFT", "medium"); r.title:SetPoint("TOPLEFT", fr, "TOPLEFT", 72, -9); r.title:SetWidth(RW - 72 - 100)
    r.desc = text(fr, 12, "muted", "LEFT"); r.desc:SetPoint("TOPLEFT", fr, "TOPLEFT", 72, -29); r.desc:SetWidth(RW - 72 - 100)
    r.bar = pill(fr, 250, 8); r.bar:SetPoint("TOPLEFT", fr, "TOPLEFT", 72, -51)
    r.count = text(fr, 12, "muted", "LEFT"); r.count:SetWidth(100)
    r.pts = text(fr, 18, "accentHi", "RIGHT", "display"); r.pts:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -16, -9); r.pts:SetWidth(84)
    r.tier = text(fr, 12, "muted", "RIGHT", "medium"); r.tier:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -16, -32); r.tier:SetWidth(84)
    r.state = text(fr, 12, "ok", "RIGHT"); r.state:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -16, -48); r.state:SetWidth(84)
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
  -- Detailansicht (ersetzt die Liste, wenn ein Erfolg angeklickt wurde)
  local DH = UI.ROWS_PER_PAGE * UI.ROW_H - 6
  local dt = card(pane, 0, -100, PW, DH)
  w.detailPane = dt
  dt:Hide()
  local dring = create("Frame", nil, dt); dring:SetSize(72, 72); dring:SetPoint("TOPLEFT", dt, "TOPLEFT", 22, -22)
  dt.ring = nine(dring, "BACKGROUND", C.accent, 5, 0)
  nine(dring, "BORDER", C.bg, 3, 2)
  dt.icon = dring:CreateTexture(nil, "ARTWORK"); dt.icon:SetSize(56, 56); dt.icon:SetPoint("CENTER", dring, "CENTER", 0, 0)
  dt.title = text(dt, 18, "bone", "LEFT", "display"); dt.title:SetPoint("TOPLEFT", dt, "TOPLEFT", 110, -26); dt.title:SetWidth(PW - 110 - 130)
  dt.tier = text(dt, 13, "muted", "LEFT", "medium"); dt.tier:SetPoint("TOPLEFT", dt, "TOPLEFT", 110, -56); dt.tier:SetWidth(PW - 130)
  dt.pts = text(dt, 26, "accentHi", "RIGHT", "display"); dt.pts:SetPoint("TOPRIGHT", dt, "TOPRIGHT", -22, -24); dt.pts:SetWidth(110)
  dt.desc = wrap(text(dt, 14, "text", "LEFT"), PW - 44, 40); dt.desc:SetPoint("TOPLEFT", dt, "TOPLEFT", 22, -110)
  dt.box = create("Frame", nil, dt); dt.box:SetSize(PW - 44, 66); dt.box:SetPoint("TOPLEFT", dt, "TOPLEFT", 22, -156)
  dt.box.surf = surface(dt.box, "panel2", UI.R.tab, "line")
  dt.status = text(dt.box, 16, "text", "LEFT", "medium"); dt.status:SetPoint("TOPLEFT", dt.box, "TOPLEFT", 16, -13); dt.status:SetWidth(PW - 76)
  dt.sub = text(dt.box, 12, "muted", "LEFT"); dt.sub:SetPoint("TOPLEFT", dt.box, "TOPLEFT", 16, -38); dt.sub:SetWidth(PW - 76)
  dt.bar = pill(dt, PW - 44, 10); dt.bar:SetPoint("TOPLEFT", dt, "TOPLEFT", 22, -246)
  dt.strip = create("Frame", nil, dt); dt.strip:SetSize(9 * 34, 28); dt.strip:SetPoint("TOPLEFT", dt, "TOPLEFT", 22, -240)
  dt.classIcons = {}
  for k, c in ipairs(ns.CLASSES) do
    local t = dt.strip:CreateTexture(nil, "ARTWORK")
    t:SetSize(28, 28); t:SetPoint("TOPLEFT", dt.strip, "TOPLEFT", (k - 1) * 34, 0)
    t:SetTexture(CLASS_ATLAS); if t.SetTexCoord then t:SetTexCoord(c.tc[1], c.tc[2], c.tc[3], c.tc[4]) end
    dt.classIcons[k] = t
  end
  dt.count = text(dt, 13, "accentHi", "LEFT", "medium"); dt.count:SetPoint("TOPLEFT", dt, "TOPLEFT", 22, -274); dt.count:SetWidth(PW - 44)
  dt.missing = wrap(text(dt, 12, "muted", "LEFT"), PW - 44, 34); dt.missing:SetPoint("TOPLEFT", dt, "TOPLEFT", 22, -296)
  dt.back = UI.Button(dt, "‹  Zur Liste", 120, 28, false, function() UI.CloseDetail() end)
  dt.back:SetPoint("BOTTOMLEFT", dt, "BOTTOMLEFT", 22, 18)
  dt.nextB = UI.Button(dt, "Weiter  ›", 100, 28, false, function() UI.StepDetail(1) end)
  dt.nextB:SetPoint("BOTTOMRIGHT", dt, "BOTTOMRIGHT", -22, 18)
  dt.prevB = UI.Button(dt, "‹  Zurück", 100, 28, false, function() UI.StepDetail(-1) end)
  dt.prevB:SetPoint("RIGHT", dt.nextB, "LEFT", -8, 0)
  dt.nav = text(dt, 12, "muted", "RIGHT"); dt.nav:SetPoint("BOTTOMRIGHT", dt.prevB, "TOPRIGHT", 0, 10); dt.nav:SetWidth(120)

  w.empty = card(pane, 0, -100, PW, 120)
  w.empty.text = text(w.empty, 14, "muted", "CENTER"); w.empty.text:SetPoint("CENTER", w.empty, "CENTER", 0, 0); w.empty.text:SetWidth(PW - 60)

  local py = -100 - UI.ROWS_PER_PAGE * UI.ROW_H + 2
  w.prev = UI.Button(pane, "‹  Zurück", 100, 28, false, function() UI.SetPage((UI.page or 1) - 1) end)
  w.prev:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, py)
  w.next = UI.Button(pane, "Weiter  ›", 100, 28, false, function() UI.SetPage((UI.page or 1) + 1) end)
  w.next:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, py)
  w.pageText = text(pane, 12, "muted", "CENTER"); w.pageText:SetPoint("TOP", pane, "TOP", 0, py - 8); w.pageText:SetWidth(160)
end

local function buildRolls(p, w)
  local PW = UI.BODY_W
  local hd = card(p, 0, 0, PW, 92)
  local ht = text(hd, 16, "bone", "LEFT", "display"); ht:SetPoint("TOPLEFT", hd, "TOPLEFT", 18, -14); ht:SetText("Würfel-Verlauf")
  w.rollStats = {}
  for i, cap in ipairs({ "Würfe", "Von dir gewonnen", "Meiste Gewinne", "Zuletzt" }) do
    local x = 18 + (i - 1) * 168
    local c = text(hd, 12, "muted", "LEFT"); c:SetPoint("TOPLEFT", hd, "TOPLEFT", x, -46); c:SetText(cap)
    local v = text(hd, 14, "accentHi", "LEFT", "medium"); v:SetPoint("TOPLEFT", hd, "TOPLEFT", x, -64); v:SetWidth(160)
    w.rollStats[i] = v
  end
  w.btnClearRolls = UI.Button(hd, "Verlauf löschen", 140, 26, false, function()
    if UI.clearArmed then ns.Rolls.ClearHistory(); UI.clearArmed = nil; UI.rpage = 1; UI.RefreshRolls()
    else UI.clearArmed = ns.now(); UI.RefreshRolls() end
  end)
  w.btnClearRolls:SetPoint("TOPRIGHT", hd, "TOPRIGHT", -18, -14)
  w.rollRows = {}
  local RH = UI.ROLL_ROW_H
  local LW = 436                           -- Breite der Liste; rechts daneben die Detailkarte
  local R = ns.Rolls

  -- Gegenstands-Tooltip: zeigt den Gegenstand selbst (SetHyperlink), nicht die Wahl-Liste
  local function itemTip(owner, e)
    local tip = ns.api("GameTooltip")
    if not (e and type(tip) == "table") then return end
    pcall(function()
      tip:SetOwner(owner, "ANCHOR_RIGHT")
      local hyper = e.link or (e.id and ("item:" .. e.id)) or nil
      local shown = false
      if hyper and type(tip.SetHyperlink) == "function" then shown = pcall(tip.SetHyperlink, tip, hyper) end
      if not shown then tip:AddLine(e.key or "?", 1, 0.82, 0.3) end
      tip:Show()
    end)
  end
  local function hideTip()
    local tip = ns.api("GameTooltip")
    if type(tip) == "table" then pcall(function() tip:Hide() end) end
  end
  local function iconButton(parent, size, ringR)
    local b = create("Button", nil, parent)
    b:SetSize(size, size)
    b.ring = nine(b, "BACKGROUND", C.line, ringR, 0)
    nine(b, "BORDER", C.bg, ringR - 2, 2)
    b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetSize(size - 8, size - 8); b.tex:SetPoint("CENTER", b, "CENTER", 0, 0)
    return b
  end
  UI.rollIconButton, UI.rollItemTip, UI.rollHideTip = iconButton, itemTip, hideTip

  for i = 1, UI.ROLL_ROWS do
    local fr = create("Button", nil, p)
    fr:SetSize(LW, RH - 6); fr:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -100 - (i - 1) * RH)
    local r = { frame = fr }
    r.surf = surface(fr, "panel", UI.R.tab, "line")
    r.icon = iconButton(fr, 42, 9); r.icon:SetPoint("TOPLEFT", fr, "TOPLEFT", 8, -6)
    r.title = text(fr, 14, "bone", "LEFT", "medium"); r.title:SetPoint("TOPLEFT", fr, "TOPLEFT", 58, -6); r.title:SetWidth(LW - 58 - 120)
    r.win = text(fr, 12, "text", "LEFT", "game"); r.win:SetPoint("TOPLEFT", fr, "TOPLEFT", 58, -23); r.win:SetWidth(LW - 70)
    r.sum = text(fr, 12, "muted", "LEFT", "game"); r.sum:SetPoint("TOPLEFT", fr, "TOPLEFT", 58, -37); r.sum:SetWidth(LW - 70)
    r.date = text(fr, 11, "muted", "RIGHT"); r.date:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -12, -8); r.date:SetWidth(116)
    local function paintRow()
      local sel = r.entry ~= nil and r.entry == UI.rsel
      r.surf:SetRole((sel and "panel2") or (r.hover and "hover") or "panel")
      r.surf:SetEdge(sel and "accentHi" or (r.hover and "accent" or "line"))
    end
    r.paint = paintRow
    fr:SetScript("OnEnter", function() r.hover = true; paintRow() end)
    fr:SetScript("OnLeave", function() r.hover = false; paintRow() end)
    fr:SetScript("OnClick", function() if r.entry then UI.rsel = r.entry; UI.RefreshRolls() end end)
    -- Symbol: Mouseover zeigt den Gegenstand; Klick waehlt die Zeile, Shift+Klick Link in den Chat, Strg+Klick anprobieren
    r.icon:SetScript("OnEnter", function(self) r.hover = true; paintRow(); itemTip(self, r.entry) end)
    r.icon:SetScript("OnLeave", function() r.hover = false; paintRow(); hideTip() end)
    r.icon:SetScript("OnClick", function()
      if not r.entry then return end
      if ns.Hud and ns.Hud.ClickItem then pcall(ns.Hud.ClickItem, r.entry) end
      UI.rsel = r.entry; UI.RefreshRolls()
    end)
    w.rollRows[i] = r
  end

  -- Detailkarte (rechts): grosses Symbol, Name, Gewinner und wer was gewaehlt hat
  local DX, DW = LW + 12, PW - LW - 12
  local dc = card(p, DX, -100, DW, UI.ROLL_ROWS * RH - 6)
  w.rollDetail = dc
  dc.icon = iconButton(dc, 56, 11); dc.icon:SetPoint("TOPLEFT", dc, "TOPLEFT", 14, -14)
  dc.icon:SetScript("OnEnter", function(self) itemTip(self, UI.rsel) end)
  dc.icon:SetScript("OnLeave", hideTip)
  dc.icon:SetScript("OnClick", function() if UI.rsel and ns.Hud and ns.Hud.ClickItem then pcall(ns.Hud.ClickItem, UI.rsel) end end)
  dc.title = wrap(text(dc, 14, "bone", "LEFT", "medium"), DW - 94, 38); dc.title:SetPoint("TOPLEFT", dc, "TOPLEFT", 80, -14)
  dc.date = text(dc, 11, "muted", "LEFT"); dc.date:SetPoint("TOPLEFT", dc, "TOPLEFT", 80, -52); dc.date:SetWidth(DW - 94)
  dc.win = wrap(text(dc, 13, "text", "LEFT", "game"), DW - 28, 34); dc.win:SetPoint("TOPLEFT", dc, "TOPLEFT", 14, -86)
  dc.list = wrap(text(dc, 12, "text", "LEFT", "game"), DW - 28, 190); dc.list:SetPoint("TOPLEFT", dc, "TOPLEFT", 14, -124)
  dc.hint = wrap(text(dc, 11, "muted", "LEFT"), DW - 28, 30); dc.hint:SetPoint("BOTTOMLEFT", dc, "BOTTOMLEFT", 14, 10)
  dc.hint:SetText("Symbol: Mouseover zeigt den Gegenstand · Shift+Klick Link in den Chat · Strg+Klick anprobieren")
  w.rollEmpty = card(p, 0, -100, PW, 120)
  w.rollEmpty.text = text(w.rollEmpty, 14, "muted", "CENTER"); w.rollEmpty.text:SetPoint("CENTER", w.rollEmpty, "CENTER", 0, 14); w.rollEmpty.text:SetWidth(PW - 60)
  -- Veralteter Verlauf: nur auf Klick (oder ueber die Aufklappliste der Sitzungen)
  w.rollOld = UI.Button(w.rollEmpty, "Veralteten Verlauf anzeigen", 240, 28, false, function()
    UI.rsess = ns.Rolls.LatestSessionId(); UI.rpage = 1; UI.RefreshRolls()
  end)
  w.rollOld:SetPoint("BOTTOM", w.rollEmpty, "BOTTOM", 0, 14)
  -- Sitzung waehlen: Aufklappliste (aktive Sitzung, letzte Sitzungen, aelterer Verlauf)
  w.rollMenu = card(p, PW - 428, -44, 260, 8, "panel2", UI.R.small, true)
  pcall(function() w.rollMenu:SetFrameStrata("DIALOG"); w.rollMenu:SetFrameLevel(300) end)
  w.rollMenu:Hide()
  w.rollMenuBtns = {}
  w.rollSess = UI.Button(hd, "", 260, 26, false, function()
    if w.rollMenu:IsShown() then w.rollMenu:Hide() else w.rollMenu:Show() end
    UI.RefreshRolls()
  end)
  w.rollSess:SetPoint("TOPRIGHT", hd, "TOPRIGHT", -168, -14)
  local py = -100 - UI.ROLL_ROWS * RH + 2
  w.rollPrev = UI.Button(p, "‹  Zurück", 100, 28, false, function() UI.rpage = (UI.rpage or 1) - 1; UI.RefreshRolls() end)
  w.rollPrev:SetPoint("TOPLEFT", p, "TOPLEFT", 0, py)
  w.rollNext = UI.Button(p, "Weiter  ›", 100, 28, false, function() UI.rpage = (UI.rpage or 1) + 1; UI.RefreshRolls() end)
  w.rollNext:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, py)
  w.rollPage = text(p, 12, "muted", "CENTER"); w.rollPage:SetPoint("TOP", p, "TOP", 0, py - 8); w.rollPage:SetWidth(160)
  p:EnableMouseWheel(true)
  p:SetScript("OnMouseWheel", function(_, delta) UI.rpage = (UI.rpage or 1) + (delta > 0 and -1 or 1); UI.RefreshRolls() end)
end

-- Symbol eines Verlaufseintrags: gespeichert, sonst aus dem Link nachgeladen (und gemerkt)
function UI.RollIcon(e)
  if e.icon then return e.icon end
  local info = ns.Rolls.ItemInfo(e.link or e.id)
  if info and info.icon then e.icon = info.icon; return e.icon end
  return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Zeile der Liste: Symbol (Qualitaetsring), Name, Gewinner (Klassenfarbe), Zaehler mit Symbolen, Datum
function UI.FillRollEntry(r, e)
  local R = ns.Rolls
  r.icon.tex:SetTexture(UI.RollIcon(e))
  r.icon.ring:SetColor(R.QualityColor(R.Quality(e)) or C.line)
  r.title:SetText(e.link or e.key or "?")
  if e.allpassed then r.win:SetText("Alle haben gepasst.")
  elseif e.winner then
    local roll = e.players and e.players[e.winner] and e.players[e.winner].roll
    r.win:SetText("Gewonnen von " .. R.ClassName(e.winner) .. (roll and (" (Wurf " .. roll .. ")") or ""))
  else r.win:SetText("Gewinner nicht gesehen.") end
  local cnt = { need = 0, greed = 0, pass = 0 }
  for _, pl in pairs(e.players or {}) do if cnt[pl.choice] then cnt[pl.choice] = cnt[pl.choice] + 1 end end
  local parts = {}
  for _, k in ipairs(R.CHOICE_ORDER) do
    if cnt[k] > 0 then parts[#parts + 1] = (R.CHOICE_ICON[k] and ("|T" .. R.CHOICE_ICON[k] .. ":14:14|t ") or (R.CHOICE_LABEL[k] .. " ")) .. cnt[k] end
  end
  r.sum:SetText(#parts > 0 and table.concat(parts, "    ") or "")
  local mine = e.winner and (e.winner == e.me or e.winner == R.Me())
  r.date:SetText((mine and "|cffffd24dVon dir gewonnen|r\n" or "") .. (UI.FormatDate(e.done) or ""))
end

-- Welcher Verlauf wird gezeigt? Gewaehlte Sitzung, sonst die aktive (Instanz/Gruppe); ohne beides: nichts (hidden = true)
function UI.RollView()
  local R = ns.Rolls
  local sel = UI.rsess
  if sel ~= nil and not R.SessionExists(sel) then sel = nil; UI.rsess = nil end
  if sel == nil then
    local cur = R.CurrentSession()
    if cur then return R.SessionEntries(cur.id), cur, false end
    return {}, nil, true
  end
  return R.SessionEntries(sel), R.SessionById(sel), false
end

function UI.SessionLabel(x)
  if not x then return "Älterer Verlauf" end
  return (x.label or "Gruppe") .. (x.at and ("  " .. (UI.FormatDate(x.at) or "")) or "")
end

function UI.RefreshRolls()
  local w = UI.w
  local R = ns.Rolls
  local h, sess, hidden = UI.RollView()
  local n = #h
  local st = R.Stats(h)
  -- Aufklappliste der Sitzungen
  do
    local cur = R.CurrentSession()
    local entries = { { id = nil, name = cur and "Aktive Sitzung" or "Kein Verlauf anzeigen" } }
    local list = R.Sessions()
    for i = #list, 1, -1 do entries[#entries + 1] = { id = list[i].id, name = UI.SessionLabel(list[i]) .. (cur and cur.id == list[i].id and " (aktiv)" or "") } end
    if R.LegacyCount() > 0 then entries[#entries + 1] = { id = 0, name = "Älterer Verlauf" } end
    local cap = hidden and "Kein aktiver Verlauf" or (sess and UI.SessionLabel(sess) or UI.SessionLabel(nil))
    w.rollSess.label:SetText(ns.trunc(cap, 30) .. "  v")
    local cnt = math.min(#entries, 8)
    w.rollMenu:SetHeight(cnt * 28 + 8)
    for i = 1, 8 do
      local e = entries[i]
      local mb = w.rollMenuBtns[i]
      if e and not mb then
        mb = UI.Button(w.rollMenu, "", 252, 26, false, function(self)
          UI.rsess = self.entry.id; UI.rpage = 1; UI.rsel = nil
          w.rollMenu:Hide()
          UI.RefreshRolls()
        end)
        mb:SetPoint("TOPLEFT", w.rollMenu, "TOPLEFT", 4, -4 - (i - 1) * 28)
        pcall(function() mb:SetFrameStrata("DIALOG"); mb:SetFrameLevel(310) end)
        w.rollMenuBtns[i] = mb
      end
      if mb then
        if e then
          mb.entry = e; mb.label:SetText(ns.trunc(e.name, 34)); mb:SetActive(e.id == UI.rsess); mb:Show()
        else mb:Hide() end
      end
    end
  end
  local pages = math.max(1, math.ceil(n / UI.ROLL_ROWS))
  UI.rpage = math.max(1, math.min(UI.rpage or 1, pages))
  w.rollStats[1]:SetText(tostring(st.total))
  w.rollStats[2]:SetText(st.total > 0 and (st.mine .. " von " .. st.total) or "–")
  w.rollStats[3]:SetText(st.top and (st.top .. " (" .. st.topCount .. ")") or "–")
  w.rollStats[4]:SetText(st.last and (UI.FormatDate(st.last) or "–") or "–")
  if UI.clearArmed and ns.now() - UI.clearArmed > 5 then UI.clearArmed = nil end
  w.btnClearRolls.label:SetText(UI.clearArmed and "Wirklich löschen?" or "Verlauf löschen")
  w.btnClearRolls:SetActive(UI.clearArmed ~= nil)
  -- Auswahl: gemerkter Eintrag, sonst der neueste; verschwundene Eintraege (Verlauf geloescht) werden abgewaehlt
  local found = false
  for _, e in ipairs(h) do if e == UI.rsel then found = true; break end end
  if not found then UI.rsel = h[n] end
  for i = 1, UI.ROLL_ROWS do
    local r = w.rollRows[i]
    local e = h[n - ((UI.rpage - 1) * UI.ROLL_ROWS + i) + 1]
    if e then
      r.entry = e
      r.frame:Show()
      UI.FillRollEntry(r, e)
      r.paint()
    else
      r.entry = nil
      r.frame:Hide()
    end
  end
  local dc = w.rollDetail
  local sel = UI.rsel
  if sel and n > 0 then
    dc:Show()
    local q = R.QualityColor(R.Quality(sel))
    dc.icon.tex:SetTexture(UI.RollIcon(sel)); dc.icon.ring:SetColor(q or C.line)
    dc.title:SetText(sel.link or sel.key or "?")
    dc.date:SetText(UI.FormatDate(sel.done, true) or "")
    if sel.allpassed then dc.win:SetText("Alle haben gepasst.")
    elseif sel.winner then
      local roll = sel.players and sel.players[sel.winner] and sel.players[sel.winner].roll
      dc.win:SetText("Gewonnen von " .. R.ClassName(sel.winner) .. (roll and (" (Wurf " .. roll .. ")") or ""))
    else dc.win:SetText("Gewinner nicht gesehen.") end
    local lines = {}
    for _, l in ipairs(R.LinesOf(sel, true)) do
      if not string.find(l, "Gewonnen:", 1, true) and l ~= "Alle haben gepasst." then lines[#lines + 1] = l end
    end
    dc.list:SetText(table.concat(lines, "\n"))
  else
    dc:Hide()
  end
  if n == 0 then
    local txt
    if not R.HistoryOn() then txt = "Der Verlauf ist ausgeschaltet (Einstellungen › Banner & Würfel)."
    elseif hidden then txt = "Kein aktiver Verlauf. Ein neuer Verlauf beginnt, sobald du eine Instanz betrittst oder einer Gruppe beitrittst."
    else txt = "In dieser Sitzung wurde noch nicht gewürfelt. Sobald um Beute gewürfelt wird, erscheint der Verlauf hier." end
    w.rollEmpty.text:SetText(txt)
    w.rollEmpty:Show()
    if R.HistoryOn() and R.LatestSessionId() ~= nil and UI.rsess == nil then w.rollOld:Show() else w.rollOld:Hide() end
  else
    w.rollEmpty:Hide()
  end
  w.rollPage:SetText(pages > 1 and ("Seite " .. UI.rpage .. " / " .. pages) or "")
  if pages > 1 then w.rollPrev:Show(); w.rollNext:Show() else w.rollPrev:Hide(); w.rollNext:Hide() end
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
      if key == "minimap" then UI.UpdateMinimapVisibility() elseif key == "bg_image" then UI.ApplyBackground(true); UI.Refresh()
      elseif key == "position" or key == "notes" then pcall(ns.Commit, "privacy") end
    end
  end
  local colW = 374
  local A = create("Frame", nil, p); A:SetSize(UI.BODY_W, UI.BODY_H); A:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
  local B = create("Frame", nil, p); B:SetSize(UI.BODY_W, UI.BODY_H); B:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
  w.setA, w.setB = A, B
  UI.setSub = UI.setSub or "A"
  w.setBtns = {}
  for i, e in ipairs({ { "A", "Allgemein" }, { "B", "Banner & Würfel" } }) do
    local b = UI.Button(p, e[2], 150, 28, false, function() UI.SetSettingsSub(e[1]) end)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", (i - 1) * 158, 0)
    w.setBtns[e[1]] = b
  end
  local function option(c, y, label, key, default, hint)
    local lab = text(c, 14, "text", "LEFT", "medium"); lab:SetPoint("TOPLEFT", c, "TOPLEFT", 18, y); lab:SetText(label); lab:SetWidth(colW - 100)
    local t = UI.Switch(c, setting(key, default), setter(key))
    t:SetPoint("TOPRIGHT", c, "TOPRIGHT", -18, y + 1)
    w.checks[#w.checks + 1] = t
    w.byKey[key] = t
    if hint then
      local h = wrap(text(c, 12, "muted", "LEFT"), colW - 100, 48); h:SetPoint("TOPLEFT", c, "TOPLEFT", 18, y - 22); h:SetText(hint)
    end
  end

  local c1 = card(A, 0, -40, colW, 516)
  local t1 = text(c1, 14, "accentHi", "LEFT", "display"); t1:SetPoint("TOPLEFT", c1, "TOPLEFT", 18, -16); t1:SetText("Anzeige")
  option(c1, -52, "Minimap-Symbol", "minimap", true, "Symbol an der Minimap zum Öffnen des Fensters.")
  option(c1, -130, "Erfolge im Chat melden", "notify", false, "Eine Zeile im Chat, sobald du einen Erfolg freischaltest. Standardmäßig aus.")
  local sl = text(c1, 14, "text", "LEFT", "medium"); sl:SetPoint("TOPLEFT", c1, "TOPLEFT", 18, -214); sl:SetText("Fenstergröße")
  w.scaleText = text(c1, 14, "accentHi", "RIGHT", "medium"); w.scaleText:SetPoint("TOPRIGHT", c1, "TOPRIGHT", -18, -214); w.scaleText:SetWidth(80)
  w.scaleSlider = UI.Slider(c1, 240, UI.CurrentScale, function(v) UI.SetScaleValue(v) end,
    function(v) w.scaleText:SetText(math.floor(v * 100 + 0.5) .. " %") end)
  w.scaleSlider:SetPoint("TOPLEFT", c1, "TOPLEFT", 28, -250)
  w.scaleMinus = UI.Button(c1, "-", 32, 30, false, function() UI.SetScaleValue(UI.CurrentScale() - UI.SCALE_STEP) end)
  w.scaleMinus:SetPoint("TOPLEFT", c1, "TOPLEFT", 290, -250)
  w.scalePlus = UI.Button(c1, "+", 32, 30, false, function() UI.SetScaleValue(UI.CurrentScale() + UI.SCALE_STEP) end)
  w.scalePlus:SetPoint("LEFT", w.scaleMinus, "RIGHT", 6, 0)
  local fl = text(c1, 14, "text", "LEFT", "medium"); fl:SetPoint("TOPLEFT", c1, "TOPLEFT", 18, -306); fl:SetText("Faction Theme")
  w.themeName = text(c1, 13, "accentHi", "RIGHT"); w.themeName:SetPoint("TOPRIGHT", c1, "TOPRIGHT", -18, -308); w.themeName:SetWidth(210)
  w.swatches = {}
  local entries = { { id = "allianz", name = "Allianz" }, { id = "horde", name = "Horde" }, { id = "auto", name = "Auto (Spielerfraktion)", short = "Auto" } }
  local BW, GAPX = 104, 9
  for i, e in ipairs(entries) do
    local sw = { id = e.id, name = e.name, st = { sel = false, hover = false } }
    local b = UI.Button(c1, "", BW, 40, false, function() UI.SetTheme(e.id) end)
    b:SetPoint("TOPLEFT", c1, "TOPLEFT", 18 + (i - 1) * (BW + GAPX), -334)
    b.label:ClearAllPoints(); b.label:SetPoint("LEFT", b, "LEFT", 34, 0); b.label:SetText(e.short or e.name)
    -- Farbmarke: Allianz blau, Horde rot, Auto beide (immer die Fraktionsfarben, unabhaengig vom aktiven Theme)
    local function pip(color, x, wd)
      local pf = create("Frame", nil, b); pf:SetSize(wd, 22); pf:SetPoint("LEFT", b, "LEFT", x, 0)
      nine(pf, "ARTWORK", color, 2, 0)
    end
    local blue, red = ns.THEME_BY_ID.allianz.tokens.accent, ns.THEME_BY_ID.horde.tokens.accent
    if e.id == "allianz" then pip(blue, 10, 14) elseif e.id == "horde" then pip(red, 10, 14) else pip(red, 10, 7); pip(blue, 17, 7) end
    sw.btn = b
    sw.apply = function() b:SetActive(sw.st.sel) end
    local enter, leave = b:GetScript("OnEnter"), b:GetScript("OnLeave")
    b:SetScript("OnEnter", function() if enter then enter() end; sw.st.hover = true; w.themeHover = e.name; UI.RefreshSwatches() end)
    b:SetScript("OnLeave", function() if leave then leave() end; sw.st.hover = false; w.themeHover = nil; UI.RefreshSwatches() end)
    w.swatches[i] = sw
  end
  option(c1, -410, "Chat-Meldung bei Gegnern", "kill_chat", false, "Eine Zeile pro gezähltem Gegner (Anzahl und Erfahrung). Standard: aus.")
  w.btnReset = UI.Button(c1, "Fensterposition zurücksetzen", 250, 32, false, function() UI.ResetPosition() end)
  w.btnReset:SetPoint("BOTTOMLEFT", c1, "BOTTOMLEFT", 18, 18)

  local c2 = card(A, colW + 12, -40, colW, 516)
  local t2 = text(c2, 14, "accentHi", "LEFT", "display"); t2:SetPoint("TOPLEFT", c2, "TOPLEFT", 18, -16); t2:SetText("Daten & Zählung")
  option(c2, -52, "Position sammeln", "position", true, "Karte, Zone und Koordinaten – nur lokal gespeichert. Gesendet wird erst durch den Companion.")
  option(c2, -136, "Öffentliche Gildennotizen", "notes", true, "Offiziersnotizen werden nie gelesen.")
  option(c2, -214, "Position mit Gilden-Addons teilen", "share_position", false,
         "Freiwillig, standardmäßig aus. Wirkt mit dem Gilden-Sync (kommende Version); auf der Website sehen es nur Administratoren.")
  option(c2, -298, "Gilden-Sync", "sync", true, "Austausch mit anderen GuildHorizon-Addons deiner Gilde: aktuell die Tetris-Bestenliste (Name, Punkte, Zeilen, Stufe).")
  option(c2, -430, "Berufe mit der Gilde teilen", "share_professions", true, "Gelernte Rezepte an GuildHorizon-Nutzer deiner Gilde senden (nur Rezept-IDs).")
  -- Sprache der Makros (gilt nur fuer den Reiter Makros; Uebersetzung des Addons folgt spaeter)
  local ml = text(c2, 14, "text", "LEFT", "medium"); ml:SetPoint("TOPLEFT", c2, "TOPLEFT", 18, -366); ml:SetText("Sprache der Makros")
  w.langBtns = {}
  for i, e in ipairs({ { "de", "Deutsch" }, { "en", "English" } }) do
    local b = UI.Button(c2, e[2], 120, 30, false, function() UI.SetMacroLang(e[1]) end)
    b:SetPoint("TOPLEFT", c2, "TOPLEFT", 18 + (i - 1) * 128, -392)
    w.langBtns[e[1]] = b
  end
  local mh = wrap(text(c2, 12, "muted", "LEFT"), colW - 36, 40); mh:SetPoint("TOPLEFT", c2, "TOPLEFT", 18, -428)
  mh:SetText("Deutsch blendet englische Makro-Fassungen aus, English zeigt die Makros nur auf Englisch.")
  local nt = wrap(text(c2, 12, "muted", "LEFT"), colW - 36, 40); nt:SetPoint("TOPLEFT", c2, "TOPLEFT", 18, -476)
  nt:SetText("Ohne Gilde ruht das Addon vollständig. Es sendet selbst nichts ins Internet.")
  w.chkPos, w.chkNotes, w.chkMini = w.byKey.position, w.byKey.notes, w.byKey.minimap

  -- Seite B: Banner, Hintergrund, Wuerfel
  local c3 = card(B, 0, -40, colW, 516)
  local t3 = text(c3, 14, "accentHi", "LEFT", "display"); t3:SetPoint("TOPLEFT", c3, "TOPLEFT", 18, -16); t3:SetText("Erfolgs-Banner & Fenster")
  option(c3, -52, "Erfolgs-Banner", "banner", true, "Einblendung mit Symbol und Punkten, sobald du einen Erfolg freischaltest.")
  option(c3, -114, "Erfolgs-Sound", "banner_sound", true, "Ton beim Erfolgs-Banner (Sounddatei im Client ungeprüft).")
  option(c3, -176, "Hintergrundbild", "bg_image", true, "Dunkle Landschaft hinter dem Fenster, passend zum Farbschema. Aus = einfarbig.")
  option(c3, -238, "Beute-Hinweis im Addon-Stil", "loot_alert", true, "„Ihr habt erhalten“-Fenster mit Farbe der Qualität, verschiebbar über „Anzeigen verschieben“. Aus = Blizzard-Optik.")
  w.btnMove = UI.Button(c3, "Anzeigen verschieben", 200, 32, false, function() ns.Hud.ToggleUnlock() end)
  w.btnMove:SetPoint("TOPLEFT", c3, "TOPLEFT", 18, -306)
  w.btnTest = UI.Button(c3, "Test-Banner", 130, 32, false, function() ns.Hud.TestBanner() end)
  w.btnTest:SetPoint("LEFT", w.btnMove, "RIGHT", 10, 0)
  w.btnHudReset = UI.Button(c3, "Positionen zurücksetzen", 200, 32, false, function() ns.Hud.ResetPositions() end)
  w.btnHudReset:SetPoint("TOPLEFT", c3, "TOPLEFT", 18, -350)
  w.btnTestLoot = UI.Button(c3, "Test-Beute", 130, 32, false, function()
    local ok, why = ns.Alerts.Test()
    if not ok then ns.say("Beute-Test nicht möglich: " .. tostring(why)) end
  end)
  w.btnTestLoot:SetPoint("LEFT", w.btnHudReset, "RIGHT", 10, 0)
  local n3 = wrap(text(c3, 12, "muted", "LEFT"), colW - 36, 70); n3:SetPoint("TOPLEFT", c3, "TOPLEFT", 18, -396)
  n3:SetText("„Anzeigen verschieben“ blendet Banner, Würfel-Feed und Beute-Hinweis ein: mit der linken Maustaste an die gewünschte Stelle ziehen, danach erneut klicken. Die Positionen werden gemerkt.")

  option(c3, -444, "Würfel-Sound bei einer 1", "sound_roll1", true)
  option(c3, -478, "Würfel-Sound bei einer 100", "sound_roll100", true)

  local c4 = card(B, colW + 12, -40, colW, 516)
  local t4 = text(c4, 14, "accentHi", "LEFT", "display"); t4:SetPoint("TOPLEFT", c4, "TOPLEFT", 18, -16); t4:SetText("Würfel")
  option(c4, -46, "Live-Würfel-Feed", "roll_feed", true, "Eigenes, verschiebbares Fenster mit allen laufenden Würfen.")
  option(c4, -108, "Würfel-Verlauf speichern", "roll_history", true, "Abgeschlossene Würfe im Reiter „Würfel“ (lokal gespeichert).")
  option(c4, -170, "Tooltip am Würfelfenster", "roll_overview", true, "Maus über Bedarf, Gier oder das Symbol im Blizzard-Fenster: wer hat was gewählt.")
  option(c4, -232, "Blizzard-Würfelfenster ersetzen", "roll_replace", true, "Würfeln direkt im GuildHorizon-Fenster. Aus = Standardfenster von Blizzard.")
  option(c4, -294, "Namen im Würfelfenster zeigen", "roll_names", false, "Namen während des Würfelns zeigen (aus: nur der Gewinner).")
  w.btnTestFeed = UI.Button(c4, "Test-Würfelfeed", 170, 32, false, function() ns.Hud.TestFeed() end)
  w.btnTestFeed:SetPoint("TOPLEFT", c4, "TOPLEFT", 18, -356)
  local function stepper(y, label, textKey, getv, setv, step)
    local l = text(c4, 13, "text", "LEFT"); l:SetPoint("TOPLEFT", c4, "TOPLEFT", 18, y); l:SetText(label)
    w[textKey] = text(c4, 14, "accentHi", "LEFT", "medium"); w[textKey]:SetPoint("TOPLEFT", c4, "TOPLEFT", 214, y); w[textKey]:SetWidth(70)
    local minus = UI.Button(c4, "-", 32, 30, false, function() setv(getv() - step) end)
    minus:SetPoint("TOPLEFT", c4, "TOPLEFT", 290, y + 8)
    local plus = UI.Button(c4, "+", 32, 30, false, function() setv(getv() + step) end)
    plus:SetPoint("LEFT", minus, "RIGHT", 6, 0)
    return minus, plus
  end
  w.feedMinus, w.feedPlus = stepper(-406, "Größe des Würfel-Feeds", "feedScaleText", ns.Hud.FeedScale, ns.Hud.SetFeedScale, ns.Hud.FEED_SCALE_STEP)
  w.feedScaleText:SetText(math.floor(ns.Hud.FeedScale() * 100 + 0.5) .. " %")
  w.doneMinus, w.donePlus = stepper(-444, "Anzeigedauer des Ergebnisses", "doneText", ns.Hud.DoneSeconds, ns.Hud.SetDoneSeconds, 1)
  w.doneText:SetText(ns.Hud.DoneSeconds() .. " s")
  local n4 = wrap(text(c4, 12, "muted", "LEFT"), colW - 36, 30); n4:SetPoint("TOPLEFT", c4, "TOPLEFT", 18, -480)
  n4:SetText("Test: 3 Würfe, 5 Spieler. Eigene: /gh wurftest <Nr.> <Nr.>. Das Fenster blendet nach der Anzeigedauer weich aus.")
  B:Hide()
  UI.SetSettingsSub(UI.setSub)
end

function UI.SetSettingsSub(which)
  local w = UI.w
  if not (w and w.setA) then return end
  UI.setSub = which
  if which == "B" then w.setA:Hide(); w.setB:Show() else w.setB:Hide(); w.setA:Show() end
  for k, b in pairs(w.setBtns) do b:SetActive(k == which) end
  if UI.Refresh then pcall(UI.Refresh) end
end

function UI.RefreshMacroLang()
  local w = UI.w
  if not (w and w.langBtns) then return end
  local l = UI.MacroLang and UI.MacroLang() or "de"
  for k, b in pairs(w.langBtns) do b:SetActive(k == l) end
end

function UI.RefreshHudButtons()
  local w = UI.w
  if not (w and w.btnMove) then return end
  w.btnMove.label:SetText(ns.Hud.unlocked and "Fertig – Position sichern" or "Anzeigen verschieben")
  w.btnMove:SetActive(ns.Hud.unlocked)
end

local function buildInfo(page, w)
  local colW = 374
  w.infoBtns = {}
  for i, e in ipairs({ { "I", "Info" }, { "C", "Credits" } }) do
    local bt = UI.Button(page, e[2], 150, 28, false, function() UI.SetInfoSub(e[1]) end)
    bt:SetPoint("TOPLEFT", page, "TOPLEFT", (i - 1) * 158, 0)
    w.infoBtns[e[1]] = bt
  end
  local p = create("Frame", nil, page); p:SetSize(UI.BODY_W, UI.BODY_H - 40); p:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -40)
  w.infoView = p
  -- Credits: ein Textfeld, gespeist aus Credits.lua
  local cv = create("Frame", nil, page); cv:SetSize(UI.BODY_W, UI.BODY_H - 40); cv:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -40)
  w.creditsView = cv
  local cc = card(cv, 0, 0, UI.BODY_W, 516)
  local ctt = text(cc, 16, "accentHi", "LEFT", "display"); ctt:SetPoint("TOPLEFT", cc, "TOPLEFT", 18, -16); ctt:SetText("Credits")
  local cts = text(cc, 12, "muted", "LEFT"); cts:SetPoint("TOPLEFT", cc, "TOPLEFT", 18, -42); cts:SetWidth(UI.BODY_W - 36)
  cts:SetText("Danke an alle, die an GuildHorizon mitgewirkt haben.")
  w.creditsText = wrap(text(cc, 14, "text", "LEFT", "game"), UI.BODY_W - 36, 420); w.creditsText:SetPoint("TOPLEFT", cc, "TOPLEFT", 18, -72)
  cv:Hide()
  local i1 = card(p, 0, 0, colW, 516)
  local it = text(i1, 15, "bone", "LEFT", "display"); it:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -16); it:SetText("GuildHorizon  v" .. ns.VERSION)
  local ix = wrap(text(i1, 13, "muted", "LEFT"), colW - 36, 70); ix:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -46)
  ix:SetText("Your Guild. Connected. – erfasst Charakter, Gildenroster und Fortschritt für die GuildHorizon-Website. Das Addon speichert nur lokal; die Companion-App lädt hoch.")
  local gt = text(i1, 14, "accentHi", "LEFT", "display"); gt:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -134); gt:SetText("So geht's")
  local gx = wrap(text(i1, 13, "text", "LEFT"), colW - 36, 90); gx:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -160)
  gx:SetText("1. Companion-App installieren und einrichten.\n2. Einfach spielen – das Addon erfasst automatisch, aber nur in einer Gilde.\n3. /reload oder Abmelden: WoW schreibt die Datei, der Companion lädt sie hoch.")
  local ct = text(i1, 14, "accentHi", "LEFT", "display"); ct:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -266); ct:SetText("Befehle")
  local cx = wrap(text(i1, 13, "text", "LEFT"), colW - 36, 200); cx:SetPoint("TOPLEFT", i1, "TOPLEFT", 18, -292)
  cx:SetText("/gh  –  Fenster\n/gh ruhm  –  Gildenruhm\n/gh status  –  Zustand im Chat\n/gh scan  –  jetzt erfassen\n"
             .. "/gh probe  –  API-Prüfung im Chat\n/gh log  –  Kill-Protokoll im Chat\n/gh privacy [position|notes] [on|off]\n/gh minimap [on|off]")

  local i2 = card(p, colW + 12, 0, colW, 516)
  local at = text(i2, 14, "accentHi", "LEFT", "display"); at:SetPoint("TOPLEFT", i2, "TOPLEFT", 18, -16); at:SetText("Verfügbarkeit im Spiel")
  w.apiRows = {}
  for i = 1, 6 do
    local y = -52 - (i - 1) * 38
    local dotF = create("Frame", nil, i2); dotF:SetSize(10, 10); dotF:SetPoint("TOPLEFT", i2, "TOPLEFT", 18, y - 3)
    local r = { dot = nine(dotF, "ARTWORK", C.idle, 5, 0) }
    r.label = text(i2, 13, "text", "LEFT"); r.label:SetPoint("TOPLEFT", i2, "TOPLEFT", 38, y); r.label:SetWidth(200)
    r.value = text(i2, 12, "muted", "LEFT"); r.value:SetPoint("TOPLEFT", i2, "TOPLEFT", 38, y - 18); r.value:SetWidth(colW - 56)
    w.apiRows[i] = r
  end
  w.diagText = wrap(text(i2, 12, "muted", "LEFT"), colW - 36, 90); w.diagText:SetPoint("TOPLEFT", i2, "TOPLEFT", 18, -290)
  w.btnProbe = UI.Button(i2, "API prüfen (Chat)", 190, 32, false, function() ns.HandleSlash("probe"); UI.Refresh() end)
  w.btnProbe:SetPoint("BOTTOMLEFT", i2, "BOTTOMLEFT", 18, 18)
end

function UI.CreditsText()
  local function hex(c) return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) end
  local head, out = hex(C.accentHi or { 1, 1, 1 }), {}
  for _, g in ipairs(ns.CREDITS or {}) do
    local names = {}
    for _, n in ipairs(g.names or {}) do if type(n) == "string" and n ~= "" then names[#names + 1] = n end end
    out[#out + 1] = head .. tostring(g.title or "") .. "|r"
    out[#out + 1] = #names > 0 and table.concat(names, "\n") or "|cff9a9a9aNamen folgen|r"
    out[#out + 1] = ""
  end
  return table.concat(out, "\n")
end

function UI.SetInfoSub(which)
  local w = UI.w
  if not (w and w.infoView) then return end
  UI.infoSub = which
  if which == "C" then w.infoView:Hide(); w.creditsView:Show(); w.creditsText:SetText(UI.CreditsText())
  else w.creditsView:Hide(); w.infoView:Show() end
  for k, b in pairs(w.infoBtns) do b:SetActive(k == which) end
end

-- Hintergrundbild einer Textur setzen/einfaerben (auch fuer Zusatz-Addons, die ein eigenes Fenster im selben Stil bauen)
function UI.StyleBgTexture(t)
  if not t then return end
  if UI.BgOn() then t:Show() else t:Hide() end
  local c = C.accentHi or { 1, 1, 1 }
  if UI.art then
    t:SetTexture(media("bg_" .. UI.art))
    t:SetVertexColor(1, 1, 1, 1)                                                      -- farbiges Fraktionsbild, unveraendert
  else
    t:SetTexture(media("bg"))
    t:SetVertexColor(c[1] * 0.88 + 0.12, c[2] * 0.88 + 0.12, c[3] * 0.88 + 0.12, 1)   -- graues Bild, je Farbschema eingefaerbt
  end
end

function UI.ApplyBackground(retheme)
  local t = UI.bgTex
  if not t then return end
  UI.StyleBgTexture(t)
  if retheme then
    UI.ApplyTokens(UI.CurrentThemeSetting())
    for _, fn in ipairs(themed) do fn() end
  end
end

function UI.Create()
  local parent = ns.api("UIParent")
  UI.ApplyTokens(UI.CurrentThemeSetting())
  local f = create("Frame", "GuildHorizonFrame", parent)
  UI.frame = f
  f:SetSize(UI.WIDTH, UI.HEIGHT)
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  UI.RestorePosition()
  -- Rahmen: 2 px abgetoentes Gold, darin die Fensterflaeche, eine feine Innenlinie und Zierecken (je Fraktion eine Form)
  local frameOuter = nine(f, "BACKGROUND", C.goldDim, UI.R.window, 0)
  local frameFill = nine(f, "BORDER", C.bg, UI.R.window - 2, 2)
  local frameInner = nine(f, "OVERLAY", C.line, 4, 5, true)
  reg(function() frameOuter:SetColor(C.goldDim); frameFill:SetColor(C.bg); frameInner:SetColor(C.line, 0.8) end)
  f.frameOuter, f.frameFill, f.frameInner = frameOuter, frameFill, frameInner
  -- Hintergrundbild (Media/bg.tga, Ecken bereits ausmaskiert); abschaltbar, liegt hinter allen Karten
  local bgt = f:CreateTexture(nil, "ARTWORK")
  bgt:SetTexture(media("bg"))
  bgt:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2); bgt:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
  UI.bgTex = bgt
  reg(function() UI.ApplyBackground() end)   -- Einfaerbung folgt dem Farbschema
  f:SetScript("OnDragStart", function(self) UI.dragging = true; self:StartMoving() end)
  f:SetScript("OnDragStop", function(self) UI.dragging = nil; self:StopMovingOrSizing(); UI.SavePosition("drag") end)
  f:SetScript("OnHide", function(self) self:StopMovingOrSizing(); UI.SavePosition("hide") end)   -- auch bei ESC/Schliessen sichern
  local specials = ns.api("UISpecialFrames")
  if type(specials) == "table" then table.insert(specials, "GuildHorizonFrame") end   -- ESC schliesst

  local w = { pages = {}, nav = {}, checks = {}, byKey = {}, rows = {} }
  UI.w = w

  -- Kopf mit leuchtender Linie darunter (wie die Kopfzeile der Website)
  local hdr = create("Frame", nil, f)
  hdr:SetSize(UI.WIDTH, 76); hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  UI.divider(hdr, 20, -72, 0.9)
  local logo = hdr:CreateTexture(nil, "ARTWORK")
  logo:SetSize(52, 52); logo:SetPoint("TOPLEFT", hdr, "TOPLEFT", 30, -10)
  logo:SetTexture(media("logo"))
  local title = text(hdr, 24, "bone", "LEFT", "display"); title:SetPoint("TOPLEFT", hdr, "TOPLEFT", 94, -14); title:SetText("GuildHorizon")
  local slogan = text(hdr, 12, "muted", "LEFT", "display"); slogan:SetPoint("TOPLEFT", hdr, "TOPLEFT", 96, -44); slogan:SetText("Your Guild. Connected.")
  local close = UI.Button(hdr, "×", 30, 30, "danger", function() UI.Hide() end)
  close:SetPoint("TOPRIGHT", hdr, "TOPRIGHT", -30, -16)
  -- Zusatz-Addons RaidCoverage und RaidGuide laden/oeffnen (Modules.lua)
  w.btnRC = UI.Button(hdr, "RaidCoverage laden", 168, 30, false, function()
    if ns.Modules then ns.Modules.Activate("raidcoverage") end
    UI.RefreshModuleButton()
  end)
  w.btnRC:SetPoint("RIGHT", close, "LEFT", -10, 0)
  w.btnRG = UI.Button(hdr, "RaidGuide laden", 150, 30, false, function()
    if ns.Modules then ns.Modules.Activate("raidguide") end
    UI.RefreshModuleButton()
  end)
  w.btnRG:SetPoint("RIGHT", w.btnRC, "LEFT", -8, 0)

  -- Seitenleiste (Symbol, Titel, Untertitel mit Status)
  for i, n in ipairs(NAV) do w.nav[i] = navItem(f, i, n) end
  local gc = card(f, 16, -(UI.HEIGHT - 16 - 72), UI.NAV_W, 72)
  local gl = text(gc, 12, "muted", "LEFT", "display"); gl:SetPoint("TOPLEFT", gc, "TOPLEFT", 14, -10); gl:SetText("Gilde")
  w.guildName = text(gc, 14, "bone", "LEFT", "medium"); w.guildName:SetPoint("TOPLEFT", gc, "TOPLEFT", 14, -26); w.guildName:SetWidth(UI.NAV_W - 28)
  w.guildSub = text(gc, 12, "muted", "LEFT"); w.guildSub:SetPoint("TOPLEFT", gc, "TOPLEFT", 14, -46); w.guildSub:SetWidth(UI.NAV_W - 28)

  for i = 1, #NAV do
    local pg = create("Frame", nil, f)
    pg:SetSize(UI.BODY_W, UI.BODY_H)
    pg:SetPoint("TOPLEFT", f, "TOPLEFT", UI.BODY_X, UI.BODY_Y)
    w.pages[i] = pg
  end
  UI.buildPage = 1; buildOverview(w.pages[1], w)
  UI.buildPage = 2; buildFame(w.pages[2], w)
  UI.buildPage = 3; buildRolls(w.pages[3], w)
  UI.buildPage = 4; buildSettings(w.pages[4], w)
  UI.buildPage = 5; if UI.BuildGames then UI.BuildGames(w.pages[5], w) end
  UI.buildPage = 6; if UI.BuildMacros then UI.BuildMacros(w.pages[6], w) end
  UI.buildPage = 7; if UI.BuildMembers then UI.BuildMembers(w.pages[7], w) end
  UI.buildPage = 8; if UI.BuildBank then UI.BuildBank(w.pages[8], w) end
  UI.buildPage = 9; if UI.BuildProfessions then UI.BuildProfessions(w.pages[9], w) end
  UI.buildPage = 10; buildInfo(w.pages[10], w); UI.SetInfoSub(UI.infoSub or "I")
  w.noGuild = {}
  for _, i in ipairs(UI.GUILD_PAGES) do UI.buildPage = i; w.noGuild[i] = UI.BuildNoGuild(w.pages[i], w) end
  UI.buildPage = nil
  UI.Ornaments(f)   -- zuletzt erzeugt: liegt ueber allen Karten

  -- Aktualisierung nur solange sichtbar
  local acc = 0
  f:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + (elapsed or 0)
    if UI.reapply then   -- Position kurz nach dem Oeffnen noch einmal setzen, falls der Client sie nach dem Zeigen verschoben hat
      UI.reapply = UI.reapply - (elapsed or 0)
      if UI.reapply <= 0 then UI.reapply = nil; if not UI.dragging then pcall(UI.RestorePosition) end end
    end
    if acc >= 1 then acc = 0; pcall(UI.Refresh) end
  end)
  f:SetScript("OnShow", function() UI.reapply = 0.4; pcall(UI.RestorePosition); pcall(UI.Reflow, UI.tab or 1); pcall(UI.Refresh) end)   -- Position bei jedem Oeffnen neu setzen (wie PaladinForever)
  UI.tab = 1
  for k, pg in ipairs(w.pages) do if k ~= 1 then pg:Hide() end end
  for k, n in ipairs(w.nav) do n:SetSelected(k == 1) end
  UI.ApplyScale()
  UI.RestorePosition()   -- nach der Skalierung: gespeicherte Abstaende gelten in Einheiten des skalierten Fensters
  f:Hide()
  return f
end

-- Fensterposition sichern (GuildHorizonDB.ui) bzw. wiederherstellen; bei Fehlern/ungueltigen Werten Mitte
-- Kleines Protokoll (GuildHorizonDB.ui_log, letzte 24 Zeilen) fuer die Fehlersuche; /gh posdebug zeigt es
function UI.PosLog(what)
  local db, f = GuildHorizonDB, UI.frame
  if not (db and f) then return end
  local ok, point, _, rel, x, y = pcall(f.GetPoint, f)
  local oks, sc = pcall(f.GetEffectiveScale, f)
  local line = string.format("%s: %s/%s %s/%s eff=%s", tostring(what), tostring(ok and point), tostring(ok and rel), tostring(ok and x and math.floor(x + 0.5)), tostring(ok and y and math.floor(y + 0.5)), tostring(oks and sc))
  if type(db.ui_log) ~= "table" then db.ui_log = {} end
  db.ui_log[#db.ui_log + 1] = line
  while #db.ui_log > 24 do table.remove(db.ui_log, 1) end
  return line
end

function UI.SavePosition(why)
  local f = UI.frame
  if not (f and GuildHorizonDB) then return end
  local ok, point, _, rel, x, y = pcall(f.GetPoint, f)
  if ok and type(point) == "string" and type(x) == "number" and type(y) == "number" then
    GuildHorizonDB.ui = { point = point, rel = rel or point, x = x, y = y }
  end
  pcall(UI.PosLog, "save " .. tostring(why or "?"))
end

function UI.RestorePosition()
  local f = UI.frame
  if not f then return end
  local pos = GuildHorizonDB and GuildHorizonDB.ui
  if type(pos) ~= "table" or type(pos.point) ~= "string" or type(pos.x) ~= "number" or type(pos.y) ~= "number" then pos = {} end
  f:ClearAllPoints()
  f:SetPoint(pos.point or "CENTER", ns.api("UIParent"), pos.rel or pos.point or "CENTER", pos.x or 0, pos.y or 0)
  pcall(UI.PosLog, "restore (db " .. tostring(pos.point) .. "/" .. tostring(pos.x and math.floor(pos.x + 0.5)) .. "/" .. tostring(pos.y and math.floor(pos.y + 0.5)) .. ")")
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
  UI.Reflow(UI.tab or 1)
  UI.Refresh()
  return true
end

function UI.Hide()
  if UI.GamesLeave then UI.GamesLeave() end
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
  UI.ApplyTokens(UI.CurrentThemeSetting())
  local b = create("Button", "GuildHorizonMinimapButton", mm)
  UI.mini = b
  b:SetSize(34, 34)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(10)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b.surf = surface(b, "bg", 9, "accent")
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3); icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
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
        local a = C.accentHi
        tip:AddLine("GuildHorizon", a[1], a[2], a[3])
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
