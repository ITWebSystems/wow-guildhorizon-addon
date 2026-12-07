-- Reiter "Bank": zeigt den zuletzt gespeicherten Inhalt der eigenen Bank und der Gildenbank (Daten: ns.Bank, gespeichert beim Oeffnen der Bank).
-- Quelle waehlen (Meine Bank / Gildenbank), Fach waehlen, nach Namen suchen; Symbole mit Anzahl, Tooltip, Shift-Klick fuegt den Link in den Chat ein.
-- Funktioniert unterwegs: es wird nur der gespeicherte Stand gezeigt (mit Zeitangabe), nichts wird abgefragt.
local _, ns = ...
local UI = ns.UI
if not UI then return end

local COLS, ROWS, CELL, STEP = 14, 7, 42, 50
local PER_PAGE = COLS * ROWS
local st = { src = "personal", cont = nil, page = 1, query = "", charIdx = 1 }
UI.bank = st

local function money(c)
  c = tonumber(c) or 0
  local g, s = math.floor(c / 10000), math.floor((c % 10000) / 100)
  return g .. " G " .. s .. " S"
end

function UI.BankSub()
  if not ns.Bank then return "" end
  local src = ns.Bank.Source("personal")
  local g = ns.Bank.Source("guild")
  if not (src or g) then return "noch nicht gescannt" end
  local at = math.max(src and src.at or 0, g and g.at or 0)
  return "Stand " .. UI.ago(math.max(0, ns.now() - at))
end

local function classRGB(cls)
  local cc = cls and UI.CLASS_COLORS and UI.CLASS_COLORS[cls]
  if cc then return cc end
  local t = UI.COLORS.text
  return { t[1], t[2], t[3] }
end
local function tint(fs, cls) local c = classRGB(cls); pcall(fs.SetTextColor, fs, c[1], c[2], c[3]) end

local function tip(owner, cell)
  local t = ns.api("GameTooltip")
  if type(t) ~= "table" then return end
  pcall(function()
    t:SetOwner(owner, "ANCHOR_RIGHT")
    local shown = false
    if cell.link and type(t.SetHyperlink) == "function" then shown = pcall(t.SetHyperlink, t, cell.link) end
    if not shown then t:AddLine(cell.name or "?", 1, 0.82, 0.3) end
    if cell.where then t:AddLine("Fach: " .. cell.where, 0.6, 0.65, 0.7) end
    t:Show()
  end)
end
local function untip() local t = ns.api("GameTooltip"); if type(t) == "table" then pcall(function() t:Hide() end) end end

function UI.BuildBank(p, w)
  local C = UI.COLORS
  local text, card = UI.text, UI.card
  local K = {}
  w.bank = K
  K.src = {}
  for i, e in ipairs({ { "personal", "Meine Bank" }, { "guild", "Gildenbank" } }) do
    local b = UI.Button(p, e[2], 150, 28, false, function() st.src, st.cont, st.page = e[1], nil, 1; UI.RefreshBank() end)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", (i - 1) * 158, 0)
    K.src[e[1]] = b
  end
  -- Suche (eingelassenes Textfeld)
  local sb = card(p, UI.BODY_W - 190, 0, 190, 28, "bg", UI.R.small, true)
  K.searchBg = sb
  K.hint = text(sb, 12, "muted", "LEFT"); K.hint:SetPoint("LEFT", sb, "LEFT", 10, 0); K.hint:SetText("Suchen …")
  local eb = UI.create("EditBox", nil, sb)
  eb:SetSize(170, 22); eb:SetPoint("LEFT", sb, "LEFT", 10, 0)
  pcall(eb.SetAutoFocus, eb, false)
  pcall(eb.SetMaxLetters, eb, 30)
  local okf = pcall(function() return eb:SetFont("Fonts\\ARIALN.TTF", 13, "") end)
  if not okf then pcall(eb.SetFontObject, eb, "ChatFontNormal") end
  pcall(eb.SetTextColor, eb, 0.92, 0.92, 0.92)
  eb:SetScript("OnTextChanged", function(self)
    local t = self:GetText() or ""
    st.query, st.page = t, 1
    if t == "" then K.hint:Show() else K.hint:Hide() end
    UI.RefreshBank()
  end)
  eb:SetScript("OnEscapePressed", function(self) self:SetText(""); pcall(self.ClearFocus, self) end)
  eb:SetScript("OnEnterPressed", function(self) pcall(self.ClearFocus, self) end)
  eb:SetScript("OnEditFocusGained", function() sb.surf:SetEdge("accentLight") end)
  eb:SetScript("OnEditFocusLost", function() sb.surf:SetEdge("line") end)
  K.edit = eb
  -- Charakter waehlen: Aufklappliste ("Alle Charaktere" + je gespeicherter Charakter), nur bei mehreren gespeicherten Banken
  K.menu = card(p, UI.BODY_W - 388, -32, 190, 8, "panel2", UI.R.small, true)
  pcall(function() K.menu:SetFrameStrata("DIALOG"); K.menu:SetFrameLevel(300) end)
  K.menu:Hide()
  K.menuBtns = {}
  K.charBtn = UI.Button(p, "", 190, 28, false, function()
    if K.menu:IsShown() then K.menu:Hide() else K.menu:Show() end
    UI.RefreshBank()
  end)
  K.charBtn:SetPoint("TOPRIGHT", p, "TOPRIGHT", -198, 0)

  local lc = card(p, 0, -40, UI.BODY_W, 516)
  K.title = text(lc, 15, "bone", "LEFT", "medium"); K.title:SetPoint("TOPLEFT", lc, "TOPLEFT", 18, -14); K.title:SetWidth(430)
  K.info = text(lc, 12, "muted", "LEFT"); K.info:SetPoint("TOPLEFT", lc, "TOPLEFT", 18, -34); K.info:SetWidth(UI.BODY_W - 36)
  K.money = text(lc, 13, "accentHi", "RIGHT", "medium"); K.money:SetPoint("TOPRIGHT", lc, "TOPRIGHT", -18, -16); K.money:SetWidth(260)
  K.conts = {}
  for i = 1, 9 do
    local b = UI.Button(lc, "", 76, 26, false, function(self) st.cont, st.page = self.cid, 1; UI.RefreshBank() end)
    b:SetPoint("TOPLEFT", lc, "TOPLEFT", 18 + (i - 1) * 80, -62)
    K.conts[i] = b
  end
  K.cells = {}
  for i = 1, PER_PAGE do
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    local b = UI.create("Button", nil, lc)
    b:SetSize(CELL, CELL)
    b:SetPoint("TOPLEFT", lc, "TOPLEFT", 18 + col * STEP, -100 - row * STEP)
    b.edge = UI.rect(b, "BACKGROUND", C.line, 1); b.edge:SetAllPoints(b)
    b.fill = UI.rect(b, "BORDER", C.bg, 1); b.fill:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2); b.fill:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3); b.tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
    b.cnt = text(b, 12, "bone", "RIGHT", "medium"); b.cnt:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3); b.cnt:SetWidth(CELL - 6)
    b:SetScript("OnEnter", function(self) if self.cell then tip(self, self.cell) end end)
    b:SetScript("OnLeave", untip)
    b:SetScript("OnClick", function(self)
      local _, shift = ns.call("IsShiftKeyDown")
      if self.cell and shift and ns.API then ns.API.InsertChatLink(self.cell.link) end
    end)
    b:Hide()
    K.cells[i] = b
  end
  K.empty = UI.wrap(text(lc, 13, "muted", "CENTER"), UI.BODY_W - 120, 90); K.empty:SetPoint("TOPLEFT", lc, "TOPLEFT", 60, -200)
  K.prev = UI.Button(lc, "‹ Zurück", 110, 28, false, function() st.page = st.page - 1; UI.RefreshBank() end)
  K.prev:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", 18, 44)
  K.next = UI.Button(lc, "Weiter ›", 110, 28, false, function() st.page = st.page + 1; UI.RefreshBank() end)
  K.next:SetPoint("BOTTOMRIGHT", lc, "BOTTOMRIGHT", -18, 44)
  K.pageTxt = text(lc, 12, "muted", "CENTER"); K.pageTxt:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", (UI.BODY_W - 240) / 2, 50); K.pageTxt:SetWidth(240)
  K.note = UI.wrap(text(lc, 11, "muted", "LEFT"), UI.BODY_W - 36, 32); K.note:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", 18, 8)
  K.note:SetText("Stand vom letzten Öffnen der Bank; nur lokal gespeichert, nicht hochgeladen. Die Gildenbank liest alle für dich sichtbaren Fächer nacheinander (ein paar Sekunden). Im Forever-Client noch nicht geprüft.")
  UI.RefreshBank()
end

-- Quelle ("personal" | "guild") im Reiter waehlen (fuer /gh bank)
function UI.BankSelect(kind)
  st.src, st.cont, st.page = (kind == "guild") and "guild" or "personal", nil, 1
end

function UI.RefreshBank()
  local w = UI.w
  local K = w and w.bank
  if not (K and ns.Bank) then return end
  for k, b in pairs(K.src) do b:SetActive(k == st.src) end
  local chars = ns.Bank.Chars()
  local charKey
  local searching = st.query ~= ""
  if st.src == "personal" then
    if #chars > 0 then
      st.charIdx = math.max(1, math.min(st.charIdx, #chars))
      -- ohne Auswahl zuerst der aktuelle Charakter
      if not st.charPicked then
        local mine = ns.Bank.CharKey()
        for i, c in ipairs(chars) do if c.key == mine then st.charIdx = i end end
      end
      charKey = chars[st.charIdx].key
      -- Suche und "Alle Charaktere" gelten fuer alle gespeicherten Banken
      if #chars > 1 and (st.all or searching) then charKey = "*" end
    end
    if #chars > 1 then
      local cur = st.all and "Alle Charaktere" or chars[st.charIdx].name
      K.charBtn.label:SetText(ns.trunc(cur, 18) .. "  v"); K.charBtn:Show()
      tint(K.charBtn.label, (not st.all) and chars[st.charIdx].class or nil)
      local entries = { { all = true, name = "Alle Charaktere" } }
      for i, c in ipairs(chars) do entries[#entries + 1] = { idx = i, name = c.name } end
      local n = math.min(#entries, 12)
      K.menu:SetHeight(n * 28 + 8)
      for i = 1, 12 do
        local e = entries[i]
        local mb = K.menuBtns[i]
        if e and not mb then
          mb = UI.Button(K.menu, "", 182, 26, false, function(self)
            local en = self.entry
            if en.all then st.all = true else st.all, st.charIdx, st.charPicked = false, en.idx, true end
            st.cont, st.page = nil, 1
            K.menu:Hide()
            UI.RefreshBank()
          end)
          mb:SetPoint("TOPLEFT", K.menu, "TOPLEFT", 4, -4 - (i - 1) * 28)
          pcall(function() mb:SetFrameStrata("DIALOG"); mb:SetFrameLevel(310) end)
          K.menuBtns[i] = mb
        end
        if mb then
          if e then
            mb.entry = e; mb.label:SetText(ns.trunc(e.name, 22)); mb:SetActive(e.all and st.all or (not st.all and e.idx == st.charIdx)); mb:Show()
            tint(mb.label, e.idx and chars[e.idx].class or nil)
          else mb:Hide() end
        end
      end
    else K.charBtn:Hide(); K.menu:Hide() end
  else K.charBtn:Hide(); K.menu:Hide() end
  local src = ns.Bank.Source(st.src, charKey)
  local conts = src and src.containers or {}
  -- Fachknoepfe: "Alle" + je Behaelter
  local labels = { { id = nil, name = "Alle" } }
  for _, c in ipairs(conts) do labels[#labels + 1] = c end
  if st.cont ~= nil then
    local found = false
    for _, c in ipairs(conts) do if c.id == st.cont then found = true end end
    if not found then st.cont = nil end
  end
  for i, b in ipairs(K.conts) do
    local l = labels[i]
    if l then
      b.cid = l.id
      local lbl = l.name
      if l.size and l.id ~= -1 then lbl = l.size .. "er " .. lbl end   -- Taschengroesse (6er, 8er, ...)
      b.label:SetText(ns.trunc(lbl, 11))
      b:SetActive(l.id == st.cont)
      tint(b.label, l.class)
      b:Show()
    else b:Hide() end
  end
  local items = ns.Bank.Items(src, st.cont, st.query)
  local pages = math.max(1, math.ceil(#items / PER_PAGE))
  st.page = math.max(1, math.min(st.page, pages))
  for i, b in ipairs(K.cells) do
    local it = items[(st.page - 1) * PER_PAGE + i]
    if it then
      b.cell = it
      local col = ns.Bank.LinkColor(it.link) or UI.COLORS.line
      b.edge:SetColorTexture(col[1], col[2], col[3], 1)
      b.tex:SetTexture(it.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      b.cnt:SetText(it.n and it.n > 1 and tostring(it.n) or "")
      b:Show()
    else b.cell = nil; b:Hide() end
  end
  local prog = ns.Bank.Progress()
  local pOpen, gOpen = ns.Bank.IsOpen()
  if src then
    K.title:SetText((st.src == "guild" and "Gildenbank" or "Bank") .. " – " .. tostring(src.title or ""))
    local bagTxt = ""
    if st.src == "personal" and not src.all then
      local sizes, tot, used = {}, 0, 0
      for _, c in ipairs(conts) do
        tot = tot + (c.size or 0); used = used + #c.items
        if c.id ~= -1 and c.size then sizes[#sizes + 1] = c.size .. "er" end
      end
      bagTxt = "  ·  Plätze " .. used .. "/" .. tot .. (#sizes > 0 and ("  ·  Taschen " .. table.concat(sizes, " ")) or "  ·  keine Bank-Taschen")
    end
    K.info:SetText("Stand: " .. (src.at and UI.ago(math.max(0, ns.now() - src.at)) or "unbekannt") .. "  ·  " .. #items .. " Gegenstände"
      .. (searching and (" für „" .. st.query .. "“" .. (src.all and " in allen Charakteren" or "")) or "") .. (prog and ("  ·  liest " .. prog) or "") .. bagTxt)
    tint(K.title, st.src == "personal" and src.class or nil)
    K.money:SetText(st.src == "guild" and src.money and ("Gildenbank-Gold: " .. money(src.money)) or "")
    K.empty:SetText((#items == 0) and (st.query ~= "" and "Nichts gefunden." or (src and src.all and "Keine Gegenstände gespeichert." or "Dieses Fach ist leer.")) or "")
  else
    tint(K.title, nil)
    K.title:SetText(st.src == "guild" and "Gildenbank" or "Meine Bank")
    K.info:SetText(prog and ("liest " .. prog) or "")
    K.money:SetText("")
    K.empty:SetText(st.src == "guild"
      and "Noch keine Gildenbank gespeichert. Öffne die Gildenbank einmal beim Gildentresor – danach siehst du den Inhalt hier, auch unterwegs."
      or "Noch keine Bank gespeichert. Öffne deine Bank einmal beim Bankier – danach siehst du den Inhalt hier, auch unterwegs.")
  end
  K.pageTxt:SetText("Seite " .. st.page .. " / " .. pages)
  if st.page > 1 then K.prev:Show() else K.prev:Hide() end
  if st.page < pages then K.next:Show() else K.next:Hide() end
end
