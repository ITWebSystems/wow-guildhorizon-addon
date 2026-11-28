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

function UI.MacroList()
  if ms.mode == "general" then return (ns.MACROS and ns.MACROS.general) or {} end
  local c = currentClass()
  if not (c and c.ready) then return {} end
  local g = currentGroup()
  if g then return g.macros or {} end
  return c.macros or {}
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
    M.modeBtns[e[1]] = b
  end
  local help = text(p, 12, "muted", "RIGHT"); help:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -2); help:SetWidth(400); help:SetHeight(30); help:SetWordWrap(true)
  help:SetText("Feld anklicken, Strg+A, Strg+C – dann unter /macro einfügen\nVorlagen: Classic WoW Forever (CC BY 4.0)")

  -- Klassenwahl (alle Classic-Klassen; ohne Makros "deaktiviert (bald)")
  local row = UI.create("Frame", nil, p); row:SetSize(UI.BODY_W, 46); row:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -36)
  M.row = row
  local n = #classList()
  local bw, gap = 80, 5
  for i, c in ipairs(classList()) do
    local b = UI.Button(row, c.name, bw, 28, false, function()
      if not c.ready then return end
      ms.class, ms.page = c.id, 1
      UI.RefreshMacros(); if UI.RefreshNav then UI.RefreshNav() end
    end)
    b:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1) * (bw + gap), 0)
    local cap
    if not c.ready then
      b.label:SetTextColor(0.45, 0.45, 0.48)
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
    local bgc = card(cd, 18, -76, UI.BODY_W - 36, 100, "bg", 6)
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
    eb:SetScript("OnEditFocusGained", function(self) pcall(self.HighlightText, self) end)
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
  for k, b in pairs(M.modeBtns) do b:SetActive(k == ms.mode) end
  local isClass = ms.mode == "class"
  if isClass then M.row:Show() else M.row:Hide() end
  for id, e in pairs(M.cls) do e.btn:SetActive(isClass and id == ms.class and e.cls.ready) end
  local list = UI.MacroList()
  local gs = groupsOf()
  local extra = gs and GROUP_ROW or 0
  if gs then
    M.grow:Show()
    for i, e in ipairs(M.grp) do
      local g = gs[i]
      if g then
        e.btn:Show(); e.btn.label:SetText(g.name); e.btn:SetActive(g.ready and g.id == ms.group)
        if g.ready then e.btn.label:SetTextColor(0.92, 0.92, 0.92); e.cap:SetText("") else e.btn.label:SetTextColor(0.45, 0.45, 0.48); e.cap:SetText("deaktiviert (bald)") end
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
