-- Reiter "Makros" (Makroviewer): fuer alle sichtbar, auch ohne Gilde. Klassenspezifische und allgemeine Makros als
-- markierbare Textfelder zum Kopieren (Strg+A, Strg+C) und Einfuegen unter /macro. Daten: Macros.lua.
local _, ns = ...
local UI = ns.UI
if not UI then return end

local SLOTS = 5                       -- Kartenplaetze; wie viele passen, haengt von der Textlaenge ab
local AVAIL = 400                     -- Hoehe fuer Karten (ohne Kopf und Blaettern), mit Skillungs-Reihe weniger
local GROUP_ROW = 40                  -- Zusatzhoehe der Skillungs-Reihe
local LINE_H, WRAP = 17, 92           -- Zeilenhoehe, geschaetzte Zeichen je Zeile im Textfeld
local ms = { mode = "class", class = nil, group = nil, page = 1 }
UI.macro = ms

-- Klassenfarben (wie im Spiel); Fallback: Akzent
local CLASS_COLORS = {
  DRUID = { 1.00, 0.49, 0.04 }, HUNTER = { 0.67, 0.83, 0.45 }, MAGE = { 0.41, 0.80, 0.94 }, PALADIN = { 0.96, 0.55, 0.73 },
  PRIEST = { 1.00, 1.00, 1.00 }, ROGUE = { 1.00, 0.96, 0.41 }, SHAMAN = { 0.00, 0.44, 0.87 }, WARLOCK = { 0.58, 0.51, 0.79 },
  WARRIOR = { 0.78, 0.61, 0.43 },
}
UI.CLASS_COLORS = CLASS_COLORS

-- Button in Klassenfarbe: getan wird nur die Faerbung (Fuellung, Rand, Schrift), nie dunkle Schrift auf hellem Grund.
-- getCol() liefert die Farbe, off() ob der Button deaktiviert ist. Normal: Theme-Flaeche mit Schrift in Klassenfarbe;
-- Mouseover: leicht getoent; gewaehlt: kraeftig getoent mit hellem Rand und heller Schrift.
local function tint(b, getCol, off)
  local C = UI.COLORS
  local rawText = b.label.SetTextColor
  b.label.SetTextColor = function() end            -- Button-eigene Schriftfarbe (dunkel auf Akzent) unterdruecken
  local function mix(a, c, k) return { a[1] * (1 - k) + c[1] * k, a[2] * (1 - k) + c[2] * k, a[3] * (1 - k) + c[3] * k } end
  function b.surf.SetRole()
    local col = getCol() or C.accentHi
    local base = C.panel2 or { 0.1, 0.1, 0.1 }
    if off() then
      b.surf.direct = base; b.surf.fill:SetColor(base)
      if b.surf.edge then b.surf.edge:SetColor(C.line or base) end
      rawText(b.label, 0.45, 0.45, 0.48)
    elseif b.st.active then
      b.surf.direct = mix(base, col, 0.42); b.surf.fill:SetColor(b.surf.direct)
      if b.surf.edge then b.surf.edge:SetColor(mix(col, { 1, 1, 1 }, 0.25)) end
      local t = mix(col, { 1, 1, 1 }, 0.55); rawText(b.label, t[1], t[2], t[3])
    else
      local k = b.st.hover and 0.22 or 0
      b.surf.direct = mix(base, col, k); b.surf.fill:SetColor(b.surf.direct)
      if b.surf.edge then b.surf.edge:SetColor(mix(C.line or base, col, b.st.hover and 0.8 or 0.45)) end
      rawText(b.label, col[1], col[2], col[3])
    end
  end
  b.surf.SetRole()
  b.Retint = b.surf.SetRole
end

local function classList() return (ns.MACROS and ns.MACROS.classes) or {} end

local function currentClass()
  for _, c in ipairs(classList()) do if c.id == ms.class then return c end end
end

local function defaultClass()
  local mine
  local f = ns.api("UnitClass")
  if type(f) == "function" then local ok, _, tok = pcall(f, "player"); if ok then mine = tok end end
  for _, c in ipairs(classList()) do if c.ready and c.id == mine then return c.id end end
  for _, c in ipairs(classList()) do if c.ready then return c.id end end
  return nil
end

-- Symbol: erst live ueber den Zauber (GetSpellInfo/GetSpellTexture, englischer oder deutscher Name), sonst Ersatzsymbol
function UI.MacroIcon(m)
  if type(m.spell) == "table" then
    for _, nm in ipairs(m.spell) do
      for _, fn in ipairs({ "GetSpellTexture", "GetSpellInfo" }) do
        local f = ns.api(fn)
        if type(f) == "function" then
          local ok, a, b, c = pcall(f, nm)
          local tex = fn == "GetSpellTexture" and a or c
          if ok and type(tex) == "string" and tex ~= "" then return tex end
          if ok and type(tex) == "number" then return tex end
        end
      end
    end
  end
  return UI.iconPath(m.icon)
end

-- geschaetzte Kartenhoehe eines Makros (Textfeld waechst mit den Zeilen)
local function boxH(m)
  local n = 0
  for line in string.gmatch((m.text or "") .. "\n", "([^\n]*)\n") do n = n + math.max(1, math.ceil(string.len(line) / WRAP)) end
  return n * LINE_H + 16
end
local function cardH(m) return 76 + boxH(m) + 14 end

-- Seiten: Makros der Reihe nach, bis die Hoehe voll ist
function UI.MacroPages(list, avail)
  avail = avail or AVAIL
  local pages, cur, used = {}, {}, 0
  for _, m in ipairs(list) do
    local h = cardH(m) + 8
    if #cur > 0 and (used + h > avail or #cur >= SLOTS) then pages[#pages + 1] = cur; cur, used = {}, 0 end
    cur[#cur + 1] = m; used = used + h
  end
  if #cur > 0 then pages[#pages + 1] = cur end
  return pages
end

-- Skillungen der gewaehlten Klasse (nil, wenn die Klasse keine Unterkategorien hat)
local function groupsOf()
  if ms.mode ~= "class" then return nil end
  local c = currentClass()
  return c and c.ready and type(c.groups) == "table" and #c.groups > 0 and c.groups or nil
end

local function currentGroup()
  local gs = groupsOf()
  if not gs then return nil end
  for _, g in ipairs(gs) do if g.id == ms.group and g.ready then return g end end
  for _, g in ipairs(gs) do if g.ready then ms.group = g.id; return g end end
end

-- Sprache der Makros (nur Reiter Makros): Einstellung "macro_lang" = "de" | "en", sonst nach Client-Sprache
function UI.MacroLang()
  local v = GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings.macro_lang
  if v == "de" or v == "en" then return v end
  local f = ns.api("GetLocale")
  if type(f) == "function" then
    local ok, loc = pcall(f)
    if ok and type(loc) == "string" then return string.sub(loc, 1, 2) == "de" and "de" or "en" end
  end
  return "de"
end

function UI.SetMacroLang(lang)
  if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings.macro_lang = (lang == "en") and "en" or "de" end
  ms.page = 1
  if UI.RefreshMacros then UI.RefreshMacros() end
  if UI.RefreshMacroLang then UI.RefreshMacroLang() end
  if UI.RefreshNav then UI.RefreshNav() end
end

-- Anzeigefassung eines Makros in der gewaehlten Sprache; nil = in dieser Sprache ausgeblendet
-- Deutsch: Fassungen "nur Englisch" fallen weg. Englisch: Fassungen "nur Deutsch" fallen weg, Titel/Info/Text englisch.
function UI.MacroView(m, lang)
  lang = lang or UI.MacroLang()
  if lang == "en" then
    if m.lang == "de" then return nil end
    return { title = m.title_en or m.title, info = m.info_en or m.info, text = m.text_en or m.text, spell = m.spell, icon = m.icon }
  end
  if m.lang == "en" then return nil end
  return m
end

local function viewList(list)
  local lang, out = UI.MacroLang(), {}
  for _, m in ipairs(list) do local v = UI.MacroView(m, lang); if v then out[#out + 1] = v end end
  return out
end

function UI.MacroList()
  if ms.mode == "general" then return viewList((ns.MACROS and ns.MACROS.general) or {}) end
  local c = currentClass()
  if not (c and c.ready) then return {} end
  local g = currentGroup()
  if g then return viewList(g.macros or {}) end
  return viewList(c.macros or {})
end

function UI.MacrosSub()
  if ms.mode == "general" then return "Allgemein" end
  local c = currentClass()
  local g = currentGroup()
  return c and (c.name .. (g and (" · " .. g.name) or "")) or "Makroviewer"
end

function UI.BuildMacros(p, w)
  local text, card, wrap = UI.text, UI.card, UI.wrap
  local M = { cards = {}, cls = {} }
  w.macros = M
  ms.class = ms.class or defaultClass()

  M.modeBtns = {}
  for i, e in ipairs({ { "class", "Klassenspezifisch" }, { "general", "Allgemein" } }) do
    local b = UI.Button(p, e[2], 170, 28, false, function() UI.SetMacroMode(e[1]) end)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", (i - 1) * 178, 0)
    tint(b, function() return CLASS_COLORS[ms.class] end, function() return false end)
    M.modeBtns[e[1]] = b
  end
  local help = text(p, 12, "muted", "RIGHT"); help:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -2); help:SetWidth(400); help:SetHeight(30); help:SetWordWrap(true)
  help:SetText("Feld anklicken, Strg+A, Strg+C\ndann unter /macro einfügen")

  -- Klassenwahl (alle Classic-Klassen; ohne Makros "deaktiviert (bald)")
  local row = UI.create("Frame", nil, p); row:SetSize(UI.BODY_W, 46); row:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -36)
  M.row = row
  local n = #classList()
  local bw, gap = 80, 5
  for i, c in ipairs(classList()) do
    local b = UI.Button(row, c.name, bw, 28, false, function()
      if not c.ready then return end
      ms.class, ms.group, ms.page = c.id, nil, 1   -- neue Klasse: wieder bei der ersten Unterkategorie
      UI.RefreshMacros(); if UI.RefreshNav then UI.RefreshNav() end
    end)
    b:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1) * (bw + gap), 0)
    tint(b, function() return CLASS_COLORS[c.id] end, function() return not c.ready end)
    local cap
    if not c.ready then
      cap = text(row, 10, "muted", "CENTER"); cap:SetPoint("TOP", b, "BOTTOM", 0, -3); cap:SetWidth(bw)
      cap:SetText("bald")
    end
    M.cls[c.id] = { btn = b, cls = c }
  end

  -- Skillungs-Reihe (nur bei Klassen mit Unterkategorien, z. B. Jaeger: Klassenweit, Tierherrschaft ...)
  local grow = UI.create("Frame", nil, p); grow:SetSize(UI.BODY_W, 46); grow:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -76)
  M.grow = grow; M.grp = {}
  for i = 1, 6 do
    local b = UI.Button(grow, "", 170, 28, false, function()
      local gs = groupsOf(); local g = gs and gs[i]
      if not (g and g.ready) then return end
      ms.group, ms.page = g.id, 1
      UI.RefreshMacros(); if UI.RefreshNav then UI.RefreshNav() end
    end)
    b:SetPoint("TOPLEFT", grow, "TOPLEFT", (i - 1) * 178, 0)
    local cap = text(grow, 10, "muted", "CENTER"); cap:SetPoint("TOP", b, "BOTTOM", 0, -3); cap:SetWidth(170)
    tint(b, function() return CLASS_COLORS[ms.class] end, function() local gs = groupsOf(); local g = gs and gs[i]; return not (g and g.ready) end)
    M.grp[i] = { btn = b, cap = cap }
  end
  grow:Hide()

  -- Karten mit Titel, Info, Textfeld und Zeichenzaehler
  for s = 1, SLOTS do
    local cd = card(p, 0, -86, UI.BODY_W, 200)
    local k = {}
    k.card = cd
    local ic = cd:CreateTexture(nil, "ARTWORK"); ic:SetSize(40, 40); ic:SetPoint("TOPLEFT", cd, "TOPLEFT", 18, -14)
    k.icon = ic
    k.title = text(cd, 15, "accentHi", "LEFT", "display"); k.title:SetPoint("TOPLEFT", cd, "TOPLEFT", 70, -14); k.title:SetWidth(UI.BODY_W - 240)
    k.count = text(cd, 12, "muted", "RIGHT"); k.count:SetPoint("TOPRIGHT", cd, "TOPRIGHT", -18, -16); k.count:SetWidth(160)
    k.info = wrap(text(cd, 12, "muted", "LEFT"), UI.BODY_W - 90, 34); k.info:SetPoint("TOPLEFT", cd, "TOPLEFT", 70, -36)
    local bgc = card(cd, 18, -76, UI.BODY_W - 36, 100, "bg", UI.R.small, true)   -- eingelassenes Textfeld
    k.bg = bgc
    local eb = UI.create("EditBox", nil, bgc)
    eb:SetSize(UI.BODY_W - 36 - 20, 84)
    eb:SetPoint("TOPLEFT", bgc, "TOPLEFT", 10, -8)
    pcall(eb.SetMultiLine, eb, true)
    pcall(eb.SetAutoFocus, eb, false)
    local okf = pcall(function() return eb:SetFont("Fonts\\ARIALN.TTF", 14, "") end)
    if not okf then pcall(eb.SetFontObject, eb, "ChatFontNormal") end
    pcall(eb.SetTextColor, eb, 0.92, 0.92, 0.92)
    k.edit = eb
    k.orig = ""
    -- schreibgeschuetzt: Eingaben werden sofort zurueckgesetzt, markieren/kopieren bleibt moeglich
    eb:SetScript("OnTextChanged", function(self, user)
      if user and k.orig and self:GetText() ~= k.orig then self:SetText(k.orig) end
    end)
    eb:SetScript("OnEditFocusGained", function(self) pcall(self.HighlightText, self); bgc.surf:SetEdge("accentLight") end)
    eb:SetScript("OnEditFocusLost", function() bgc.surf:SetEdge("line") end)
    eb:SetScript("OnEscapePressed", function(self) pcall(self.ClearFocus, self) end)
    M.cards[s] = k
  end
  M.emptyTxt = wrap(text(p, 14, "muted", "CENTER"), UI.BODY_W - 120, 80)
  M.emptyTxt:SetPoint("TOP", p, "TOP", 0, -150)

  -- Blaettern, falls mehr als zwei Makros
  M.prev = UI.Button(p, "‹ Zurück", 100, 26, false, function() ms.page = math.max(1, ms.page - 1); UI.RefreshMacros() end)
  M.prev:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 0, 0)
  M.next = UI.Button(p, "Weiter ›", 100, 26, false, function() ms.page = ms.page + 1; UI.RefreshMacros() end)
  M.next:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 0)
  M.pageTxt = text(p, 12, "muted", "CENTER"); M.pageTxt:SetPoint("BOTTOM", p, "BOTTOM", 0, 6); M.pageTxt:SetWidth(200)
  UI.SetMacroMode(ms.mode)
end

function UI.SetMacroMode(mode)
  ms.mode, ms.page = mode, 1
  UI.RefreshMacros()
  if UI.RefreshNav and UI.w then UI.RefreshNav() end
end

function UI.RefreshMacros()
  local w = UI.w
  local M = w and w.macros
  if not M then return end
  for k, b in pairs(M.modeBtns) do b:SetActive(k == ms.mode); b.Retint() end
  local isClass = ms.mode == "class"
  if isClass then M.row:Show() else M.row:Hide() end
  for id, e in pairs(M.cls) do e.btn:SetActive(isClass and id == ms.class and e.cls.ready) end   -- SetActive faerbt ueber Retint
  local list = UI.MacroList()
  local gs = groupsOf()
  local extra = gs and GROUP_ROW or 0
  if gs then
    M.grow:Show()
    for i, e in ipairs(M.grp) do
      local g = gs[i]
      if g then
        e.btn:Show(); e.btn.label:SetText(g.name); e.btn:SetActive(g.ready and g.id == ms.group)
        e.cap:SetText(g.ready and "" or "deaktiviert (bald)")
        e.btn.Retint()
        e.cap:Show()
      else e.btn:Hide(); e.cap:Hide() end
    end
  else
    M.grow:Hide()
  end
  local pg = UI.MacroPages(list, AVAIL - extra)
  local pages = math.max(1, #pg)
  ms.page = math.max(1, math.min(ms.page, pages))
  local shown = pg[ms.page] or {}
  local top = (isClass and 0 or -46) + extra   -- ohne Klassenwahl rutschen die Karten nach oben
  local y = 86 + top
  for s, k in ipairs(M.cards) do
    local m = shown[s]
    if m then
      local bh = boxH(m)
      k.card:SetHeight(cardH(m)); k.bg:SetHeight(bh); k.edit:SetHeight(bh - 12)
      k.card:ClearAllPoints()
      k.card:SetPoint("TOPLEFT", k.card:GetParent(), "TOPLEFT", 0, -y)
      y = y + cardH(m) + 8
      k.card:Show()
      k.title:SetText(m.title or "")
      k.info:SetText(m.info or "")
      k.icon:SetTexture(UI.MacroIcon(m))
      k.orig = m.text or ""
      k.edit:SetText(k.orig)
      local len = string.len(k.orig)
      k.count:SetText(len .. " / " .. ns.MACRO_MAX .. " Zeichen")
      local over = len > ns.MACRO_MAX
      k.count:SetTextColor(over and 0.95 or 0.65, over and 0.3 or 0.68, over and 0.3 or 0.7)
    else
      k.card:Hide()
    end
  end
  if #list == 0 then
    local c = currentClass()
    M.emptyTxt:SetText(isClass
      and ((c and not c.ready) and (c.name .. ": deaktiviert (bald). Für diese Klasse gibt es noch keine Makros.") or "Keine Klasse gewählt.")
      or "Noch keine allgemeinen Makros. Sie erscheinen hier, sobald welche hinzukommen.")
    M.emptyTxt:ClearAllPoints(); M.emptyTxt:SetPoint("TOP", M.emptyTxt:GetParent(), "TOP", 0, -150)
    M.emptyTxt:Show()
  else
    M.emptyTxt:Hide()
  end
  if pages > 1 then
    M.prev:Show(); M.next:Show(); M.pageTxt:Show(); M.pageTxt:SetText("Seite " .. ms.page .. " / " .. pages)
  else
    M.prev:Hide(); M.next:Hide(); M.pageTxt:Hide()
  end
end
