-- Reiter "Berufe": wer in der Gilde welches Rezept kann (Daten: ns.Professions, gesammelt beim Oeffnen der eigenen Berufsfenster
-- und per Addon-Nachricht von anderen GuildHorizon-Nutzern). Suche nach Rezept oder Beruf; ohne Suchtext die Uebersicht je Beruf.
-- Entspricht dem Chat-Befehl /ghs NAME.
local _, ns = ...
local UI = ns.UI
if not UI then return end

local ROWS, RH = 9, 46
local st = { query = "", page = 1, open = nil }
UI.profs = st

function UI.ProfsSub()
  local P = ns.Professions
  if not (P and ns.Active()) then return "" end
  local n = ns.count((GuildHorizonDB and GuildHorizonDB.profs) or {})
  return n == 1 and "1 Charakter" or (n .. " Charaktere")
end

function UI.BuildProfessions(p, w)
  local text, card = UI.text, UI.card
  local K = {}
  w.profs = K
  local hint = UI.text(p, 12, "muted", "LEFT"); hint:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -6); hint:SetWidth(430)
  hint:SetText("Rezept oder Beruf suchen – oder unten einen Beruf anklicken.")
  K.hintTop = hint
  K.back = UI.Button(p, "‹ Alle Berufe", 150, 28, false, function()
    st.query, st.browse, st.open, st.page, st.collapsed = "", nil, nil, 1, {}
    if K.edit then pcall(K.edit.SetText, K.edit, "") end
    pcall(K.edit.ClearFocus, K.edit)
    UI.RefreshProfessions()
  end)
  K.back:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0); K.back:Hide()
  -- Suchfeld (eingelassenes Textfeld)
  local sb = card(p, UI.BODY_W - 300, 0, 300, 28, "bg", UI.R.small, true)
  K.searchBg = sb
  K.hint = text(sb, 12, "muted", "LEFT"); K.hint:SetPoint("LEFT", sb, "LEFT", 10, 0); K.hint:SetText("z. B. Kreuzfahrer oder Alchemie")
  local eb = UI.create("EditBox", nil, sb)
  eb:SetSize(280, 22); eb:SetPoint("LEFT", sb, "LEFT", 10, 0)
  pcall(eb.SetAutoFocus, eb, false)
  pcall(eb.SetMaxLetters, eb, 40)
  local okf = pcall(function() return eb:SetFont("Fonts\\ARIALN.TTF", 13, "") end)
  if not okf then pcall(eb.SetFontObject, eb, "ChatFontNormal") end
  pcall(eb.SetTextColor, eb, 0.92, 0.92, 0.92)
  eb:SetScript("OnTextChanged", function(self)
    local t = self:GetText() or ""
    st.query, st.page, st.open = t, 1, nil
    if t ~= "" then st.browse = nil end
    if t == "" then K.hint:Show() else K.hint:Hide() end
    UI.RefreshProfessions()
  end)
  eb:SetScript("OnEscapePressed", function(self) self:SetText(""); pcall(self.ClearFocus, self) end)
  eb:SetScript("OnEnterPressed", function(self) pcall(self.ClearFocus, self) end)
  eb:SetScript("OnEditFocusGained", function() sb.surf:SetEdge("accentLight") end)
  eb:SetScript("OnEditFocusLost", function() sb.surf:SetEdge("line") end)
  K.edit = eb

  local lc = card(p, 0, -40, UI.BODY_W, 516)
  K.count = text(lc, 14, "bone", "LEFT", "medium"); K.count:SetPoint("TOPLEFT", lc, "TOPLEFT", 18, -14); K.count:SetWidth(UI.BODY_W - 36)
  pcall(lc.EnableMouseWheel, lc, true)   -- Mausrad blaettert (Zeilen geben das Rad an die Karte weiter)
  lc:SetScript("OnMouseWheel", function(_, delta) st.page = st.page + (delta > 0 and -1 or 1); UI.RefreshProfessions() end)
  K.rows = {}
  for i = 1, ROWS do
    local y = -44 - (i - 1) * RH
    local b = UI.create("Button", nil, lc)
    b:SetSize(UI.BODY_W - 20, RH - 4); b:SetPoint("TOPLEFT", lc, "TOPLEFT", 10, y)
    local r = { btn = b }
    r.bg = UI.rect(b, "BACKGROUND", UI.COLORS.panel2, 0.9); r.bg:SetAllPoints(b)
    r.ico = b:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(34, 34); r.ico:SetPoint("LEFT", b, "LEFT", 8, 0)
    r.title = text(b, 14, "text", "LEFT", "medium"); r.title:SetPoint("TOPLEFT", b, "TOPLEFT", 50, -5); r.title:SetWidth(UI.BODY_W - 90)
    r.sub = text(b, 12, "muted", "LEFT"); r.sub:SetPoint("TOPLEFT", b, "TOPLEFT", 50, -23); r.sub:SetWidth(UI.BODY_W - 90)
    b:SetScript("OnClick", function() if r.onclick then r.onclick() end end)
    b:SetScript("OnEnter", function(self)
      local t = ns.api("GameTooltip")
      if type(t) ~= "table" or not r.link then return end
      pcall(function()
        t:SetOwner(self, "ANCHOR_RIGHT")
        local shown = type(t.SetHyperlink) == "function" and pcall(t.SetHyperlink, t, r.link)
        if not shown then t:AddLine(r.tipName or "?", 1, 0.82, 0.3) end
        t:Show()
      end)
    end)
    b:SetScript("OnLeave", function() local t = ns.api("GameTooltip"); if type(t) == "table" then pcall(function() t:Hide() end) end end)
    b:Hide()
    K.rows[i] = r
  end
  K.empty = UI.wrap(text(lc, 13, "muted", "CENTER"), UI.BODY_W - 80, 100); K.empty:SetPoint("TOPLEFT", lc, "TOPLEFT", 40, -190)
  K.prev = UI.Button(lc, "‹ Zurück", 110, 28, false, function() st.page = st.page - 1; UI.RefreshProfessions() end)
  K.prev:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", 18, 44)
  K.next = UI.Button(lc, "Weiter ›", 110, 28, false, function() st.page = st.page + 1; UI.RefreshProfessions() end)
  K.next:SetPoint("BOTTOMRIGHT", lc, "BOTTOMRIGHT", -18, 44)
  K.pageTxt = text(lc, 12, "muted", "CENTER"); K.pageTxt:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", (UI.BODY_W - 200) / 2, 50); K.pageTxt:SetWidth(200)
  K.note = UI.wrap(text(lc, 12, "muted", "LEFT"), UI.BODY_W - 36, 36); K.note:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", 18, 8)
  K.note:SetText("Gelesen wird beim Öffnen deiner Berufsfenster; andere Mitglieder senden ihre Rezepte, sobald sie GuildHorizon nutzen (Einstellungen > Berufe teilen). * = nicht online. Zahl = Berufsstufe.")
  UI.RefreshProfessions()
end

local function nameList(list, max)
  local parts = {}
  for i, e in ipairs(list) do
    if i > max then parts[#parts + 1] = "+" .. (#list - max) .. " weitere"; break end
    parts[#parts + 1] = e.who .. (e.me and " (du)" or "") .. (e.online and "" or "*") .. ((e.rank or 0) > 0 and (" " .. e.rank) or "")
  end
  return table.concat(parts, ", ")
end


-- Rezeptzeilen (je Rezept einmal) samt aufgeklappten Materialien
local function recipeRows(rows, recs)
  local P = ns.Professions
  local idx
  for _, rec in ipairs(recs) do
    local open = (st.open == rec.id)
    local cd = {}
    for _, e in ipairs(rec.who) do
      local left = P.CooldownLeft(e.who, rec.id)
      if left then cd[#cd + 1] = e.who .. " " .. P.FormatLeft(left) end
    end
    local sub = nameList(rec.who, 9)
    if #cd > 0 then sub = sub .. "   ·   CD: " .. table.concat(cd, ", ") end
    rows[#rows + 1] = { title = rec.name .. (open and "  [-]" or "  [+]"), sub = sub, icon = P.RecipeIcon(rec.id), link = "spell:" .. rec.id, name = rec.name,
                        onclick = function() st.open = (st.open ~= rec.id) and rec.id or nil; UI.RefreshProfessions() end }
    if open then
      idx = idx or P.HoldingIndex()
      local rg = P.Reagents(rec.id)
      if #rg == 0 then
        rows[#rows + 1] = { title = "Materialien unbekannt", sub = "Der Client nennt sie nur für Rezepte, die du selbst kennst – öffne dazu einmal dein Berufsfenster.", indent = true, nocount = true }
      end
      for _, m in ipairs(rg) do
        local h = P.Holdings(idx, m.id)
        local where, have = {}, 0
        for i, e in ipairs(h) do
          have = have + e.n
          if i <= 5 then where[#where + 1] = e.who .. " " .. e.n end
        end
        local col = have >= m.n and { 0.45, 0.9, 0.45 } or (have > 0 and { 1, 0.75, 0.3 } or { 1, 0.4, 0.4 })
        rows[#rows + 1] = { title = m.n .. "× " .. (m.name or ("Gegenstand " .. m.id)) .. "   (vorhanden: " .. have .. ")", icon = m.icon, indent = true, nocount = true,
                            color = col, link = "item:" .. m.id, name = m.name,
                            sub = #where > 0 and ("Liegt bei: " .. table.concat(where, ", ")) or "In keiner gespeicherten Bank/Tasche (Bank einmal öffnen, damit sie erfasst wird)" }
      end
    end
  end
end

-- Zeilen fuer die aktuelle Suche: { title, sub, onclick }
function UI.ProfessionRows()
  local P = ns.Professions
  local rows = {}
  if not P then return rows end
  local q = st.query or ""
  if string.gsub(q, "%s", "") == "" then
    if st.browse then
      local br = P.Browse(st.browse)
      rows[#rows + 1] = { title = "< Alle Berufe   –   " .. st.browse, sub = "Können: " .. nameList(br.members, 8), nocount = true, header = true,
                          onclick = function() st.browse, st.open, st.page = nil, nil, 1; UI.RefreshProfessions() end }
      -- gegliedert wie im Berufsfenster; Klick auf die Kategorie klappt sie zu/auf
      local cats, order = {}, {}
      for _, rec in ipairs(br.rows) do
        local cn = rec.cat or "Sonstige"
        if not cats[cn] then cats[cn] = {}; order[#order + 1] = cn end
        local l = cats[cn]; l[#l + 1] = rec
      end
      table.sort(order, function(a, b)
        if (a == "Sonstige") ~= (b == "Sonstige") then return b == "Sonstige" end
        return P.Fold(a) < P.Fold(b)
      end)
      st.collapsed = st.collapsed or {}
      for _, cn in ipairs(order) do
        local closed = st.collapsed[cn]
        rows[#rows + 1] = { title = cn .. "  (" .. #cats[cn] .. ")  " .. (closed and "[+]" or "[-]"), nocount = true, section = true,
                            onclick = function() st.collapsed[cn] = not closed or nil; UI.RefreshProfessions() end }
        if not closed then recipeRows(rows, cats[cn]) end
      end
      st.brCount = #br.rows
      return rows
    end
    local by, order = {}, {}
    for _, e in ipairs(P.All()) do
      local g = by[e.prof]
      if not g then g = { prof = e.prof, list = {} }; by[e.prof] = g; order[#order + 1] = g end
      g.list[#g.list + 1] = e
    end
    table.sort(order, function(a, b) return P.Fold(a.prof) < P.Fold(b.prof) end)
    for _, kind in ipairs({ "main", "gather", "secondary", "class" }) do
      local first = true
      for _, g in ipairs(order) do
        if P.Kind(g.prof) == kind then
          if first then
            rows[#rows + 1] = { title = kind == "class" and "Charakterspezifisch" or (kind == "secondary" and "Nebenberufe" or (kind == "gather" and "Sammelberufe" or "Hauptberufe")), nocount = true, section = true }
            first = false
          end
          table.sort(g.list, function(a, b)
            if (a.online and 1 or 0) ~= (b.online and 1 or 0) then return a.online end
            if (a.rank or 0) ~= (b.rank or 0) then return (a.rank or 0) > (b.rank or 0) end
            return a.who < b.who
          end)
          rows[#rows + 1] = { title = g.prof .. "  –  " .. #g.list .. (#g.list == 1 and " Charakter" or " Charaktere"), sub = nameList(g.list, 8),
                              onclick = function() st.browse, st.open, st.page, st.collapsed = g.prof, nil, 1, {}; UI.RefreshProfessions() end }
        end
      end
    end
    return rows
  end
  local res = P.Search(q, 200)
  if res.kind == "prof" then
    for _, e in ipairs(res.rows) do
      rows[#rows + 1] = { title = e.who .. (e.me and "  (du)" or "") .. "  –  " .. e.prof .. " " .. (e.rank or 0) .. (e.max and e.max > 0 and ("/" .. e.max) or ""),
                          sub = (e.online and "online" or "nicht online") .. "  ·  " .. e.n .. " Rezepte" }
    end
  elseif res.kind == "recipe" then
    recipeRows(rows, res.rows)
    st.total = res.total
  end
  return rows
end

function UI.RefreshProfessions()
  local w = UI.w
  local K = w and w.profs
  if not (K and ns.Professions) then return end
  local rows = UI.ProfessionRows()
  local pages = math.max(1, math.ceil(#rows / ROWS))
  st.page = math.max(1, math.min(st.page, pages))
  for i = 1, ROWS do
    local e, r = rows[(st.page - 1) * ROWS + i], K.rows[i]
    if e then
      r.title:SetText(e.title); r.sub:SetText(e.sub or ""); r.onclick = e.onclick; r.link = e.link; r.tipName = e.name; r.btn:Show()
      local c = e.color or (e.section and { 1, 0.82, 0.3 }) or (e.header and { 0.8, 0.85, 0.95 })
      if c then pcall(r.title.SetTextColor, r.title, c[1], c[2], c[3]) else pcall(r.title.SetTextColor, r.title, 0.92, 0.92, 0.92) end
      local dx = e.indent and 28 or 0
      local tx = (e.icon or e.indent) and (50 + dx) or 10
      r.ico:ClearAllPoints(); r.ico:SetPoint("LEFT", r.btn, "LEFT", 8 + dx, 0)
      r.title:ClearAllPoints(); r.title:SetPoint("TOPLEFT", r.btn, "TOPLEFT", tx, -5)
      r.sub:ClearAllPoints(); r.sub:SetPoint("TOPLEFT", r.btn, "TOPLEFT", tx, -23)
      if e.icon then r.ico:SetTexture(e.icon); r.ico:Show()
      elseif e.indent then r.ico:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark"); r.ico:Show()
      else r.ico:Hide() end
    else
      r.onclick = nil; r.link = nil; r.btn:Hide()
    end
  end
  local q = st.query or ""
  local searching = string.gsub(q, "%s", "") ~= ""
  local hits = 0
  for _, e in ipairs(rows) do if not e.nocount then hits = hits + 1 end end
  if st.browse and not searching then
    K.count:SetText(st.browse .. ": " .. (st.brCount or hits) .. ((st.brCount or hits) == 1 and " Rezept" or " Rezepte"))
  else K.count:SetText(searching and (hits .. (hits == 1 and " Treffer" or " Treffer") .. " für „" .. q .. "“") or (hits .. (hits == 1 and " Beruf" or " Berufe") .. " bekannt")) end
  local n = ns.count((GuildHorizonDB and GuildHorizonDB.profs) or {})
  K.empty:SetText(#rows == 0 and (searching and "Kein Treffer. Es zählen nur Rezepte, die Gildenmitglieder mit GuildHorizon geöffnet und geteilt haben."
    or "Noch keine Berufe gespeichert. Öffne deine Berufsfenster einmal; andere Mitglieder erscheinen, sobald sie ihre senden.") or "")
  local away = st.browse or searching
  if away then K.back:Show(); K.hintTop:Hide() else K.back:Hide(); K.hintTop:Show() end
  K.pageTxt:SetText("Seite " .. st.page .. " / " .. pages)
  if st.page > 1 then K.prev:Show() else K.prev:Hide() end
  if st.page < pages then K.next:Show() else K.next:Hide() end
end
