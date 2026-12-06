-- Fenster des Raid-Planers im Stil von GuildHorizon (Farben, Flaechen, Schrift kommen aus GuildHorizonAPI.GetUI()).
-- Links: Gruppen (bis 8 x 5 Plaetze) und Zusammensetzung; rechts: Abdeckung von Raid-Buffs, Gruppen-Buffs, Debuffs und Hilfen.
-- Platz anklicken -> Auswahl (Klasse, Gildenmitglied, Skillung); Rechtsklick leert den Platz. UNVERIFIED im Client: Darstellung.
local ADDON, RC = ...
if RC.blocked then return end

local API, P = RC.api, RC.Planner
local UI = API.GetUI()
if not UI then RC.blocked = true; return end
local create, surface, text, C = UI.create, UI.surface, UI.text, UI.COLORS

local S = { cat = "raid", page = 1, rows = {}, slots = {}, groups = {}, chips = {} }
RC.UI = S

local WIDTH, HEIGHT = 1020, 660
local ROWS = 13
local LOGO = "Interface\\AddOns\\" .. (RC.ADDON or "GuildHorizon_RaidCoverage") .. "\\Media\\logo"
local ROLE_COLOR = { tank = { 0.30, 0.62, 0.95 }, heal = { 0.37, 0.82, 0.41 }, dps = { 0.94, 0.40, 0.30 } }

local function classColor(token) return (UI.CLASS_COLORS and UI.CLASS_COLORS[token]) or C.accent or { 1, 1, 1 } end
local function className(token) local c = RC.CLASS_BY_ID[token]; return c and c.name or tostring(token) end
local function setShown(w, on) if on then w:Show() else w:Hide() end end
local function level(f) local ok, l = pcall(f.GetFrameLevel, f); return (ok and tonumber(l)) or 1 end
local function dot(parent, size, col)
  local d = create("Frame", nil, parent); d:SetSize(size, size)
  d.n = UI.nine(d, "ARTWORK", col or C.idle, math.max(2, size / 2), 0)
  return d
end

-- Schaltflaeche mit fester Schriftfarbe (z. B. Klassenfarbe); sel = gewaehlt
local function pickButton(parent, w, h, onclick)
  local b = create("Button", nil, parent); b:SetSize(w, h)
  b.surf = surface(b, "panel2", 7, "line")
  b.st = { hover = false, sel = false }
  local function apply() b.surf:SetRole((b.st.sel or b.st.hover) and "hover" or "panel2"); b.surf:SetEdge(b.st.sel and "accentHi" or "line") end
  b.apply = apply
  b:SetScript("OnEnter", function() b.st.hover = true; apply() end)
  b:SetScript("OnLeave", function() b.st.hover = false; apply() end)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", function(self, button) onclick(self, button) end)
  return b
end

local function tip(owner, lines)
  local t = GameTooltip
  if type(t) ~= "table" then return end
  pcall(function()
    t:SetOwner(owner, "ANCHOR_RIGHT"); t:ClearLines()
    for _, l in ipairs(lines) do t:AddLine(l) end
    t:Show()
  end)
end
local function untip() if type(GameTooltip) == "table" then pcall(function() GameTooltip:Hide() end) end end

-- ---------------------------------------------------------------- Auswahl eines Platzes
local pop   -- Popup (lazy)
local function rosterFor(token)
  local list = {}
  for _, m in ipairs(API.GetRoster()) do if m.class == token then list[#list + 1] = m end end
  table.sort(list, function(a, b)
    if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
    return a.name < b.name
  end)
  return list
end
S.RosterFor = rosterFor

local function commit(class, name, spec)
  local plan = RC.Plan()
  local i = pop.slot
  if name and not spec then spec = RC.DB().specs[name] end
  if spec and not (RC.SPEC_BY_ID[class] and RC.SPEC_BY_ID[class][spec]) then spec = nil end
  P.Set(plan, i, class, name, spec)
  if name then RC.RememberSpec(name, spec) end
  pop.frame:Hide()
  S.Refresh()
end

local function refreshPop()
  if not (pop and pop.frame:IsShown()) then return end
  local plan = RC.Plan()
  local cur = plan.slots[pop.slot]
  pop.title:SetText("Platz " .. pop.slot .. "  ·  Gruppe " .. P.GroupOf(pop.slot))
  for _, cb in ipairs(pop.classBtns) do cb.st.sel = (cb.class == pop.class); cb.apply() end
  -- Mitglieder
  local list = pop.class and rosterFor(pop.class) or {}
  local pages = math.max(1, math.ceil(#list / #pop.memRows))
  pop.mpage = math.max(1, math.min(pop.mpage or 1, pages))
  for k, row in ipairs(pop.memRows) do
    local m = list[(pop.mpage - 1) * #pop.memRows + k]
    if m then
      row.m = m
      local at = P.SlotOf(plan, m.name)
      row.name:SetText(m.name)
      local c = classColor(m.class)
      row.name:SetTextColor(c[1], c[2], c[3])
      row.info:SetText((at and ("G" .. P.GroupOf(at) .. "  ") or "") .. (m.level and ("St. " .. m.level) or ""))
      row.st.sel = (cur and cur.name == m.name) and true or false; row.apply()
      row:Show()
    else row.m = nil; row:Hide() end
  end
  if pop.class == nil then pop.empty:SetText("Links eine Klasse wählen.")
  elseif #list == 0 then pop.empty:SetText(API.IsActive() and "Kein Gildenmitglied dieser Klasse bekannt." or "Keine Gilde – nur Platzhalter möglich.")
  else pop.empty:SetText("") end
  pop.mtext:SetText(#list > 0 and ("Seite " .. pop.mpage .. "/" .. pages .. "  ·  " .. #list .. " Mitglieder") or "")
  -- Skillungen
  local specs = pop.class and RC.SPECS[pop.class] or {}
  for k, b in ipairs(pop.specBtns) do
    local sp = specs[k - 1]
    if k == 1 then
      b.spec = nil; b.label:SetText("Keine Angabe"); b.label:SetTextColor(C.muted[1], C.muted[2], C.muted[3]); b.st.sel = (pop.class ~= nil and pop.spec == nil); b.apply(); setShown(b, pop.class ~= nil)
    elseif sp then
      b.spec = sp.id; b.label:SetText(sp.name)
      local rc = ROLE_COLOR[sp.role]; b.label:SetTextColor(rc[1], rc[2], rc[3])
      b.st.sel = (pop.spec == sp.id); b.apply(); b:Show()
    else b:Hide() end
  end
  pop.note:SetText("")
  setShown(pop.onlyBtn, pop.class ~= nil)
end

local function buildPop(f)
  local p = create("Frame", nil, f)
  p:SetSize(560, 440); p:SetPoint("CENTER", f, "CENTER", 0, 0)
  p:SetFrameStrata("FULLSCREEN_DIALOG"); p:EnableMouse(true)
  p.surf = surface(p, "bg", 14, "accent")
  pop = { frame = p, classBtns = {}, memRows = {}, specBtns = {}, slot = 1 }
  pop.title = text(p, 16, "bone", "LEFT", "display"); pop.title:SetPoint("TOPLEFT", p, "TOPLEFT", 18, -14); pop.title:SetWidth(400)
  local h1 = text(p, 12, "muted", "LEFT"); h1:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -44); h1:SetText("Klasse")
  local h2 = text(p, 12, "muted", "LEFT"); h2:SetPoint("TOPLEFT", p, "TOPLEFT", 156, -44); h2:SetText("Gildenmitglieder")
  local h3 = text(p, 12, "muted", "LEFT"); h3:SetPoint("TOPLEFT", p, "TOPLEFT", 402, -44); h3:SetText("Skillung")
  for i, c in ipairs(RC.CLASSES) do
    local b = pickButton(p, 128, 30, function(self)
      pop.class = c.id; pop.mpage = 1
      local cur = RC.Plan().slots[pop.slot]
      pop.spec = (cur and cur.class == c.id) and cur.spec or nil
      refreshPop()
    end)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -62 - (i - 1) * 34)
    b.class = c.id
    b.label = text(b, 13, classColor(c.id), "LEFT", "medium"); b.label:SetPoint("LEFT", b, "LEFT", 10, 0); b.label:SetWidth(108); b.label:SetText(c.name)
    pop.classBtns[i] = b
  end
  for k = 1, 10 do
    local r = pickButton(p, 236, 26, function(self)
      if self.m then commit(self.m.class, self.m.name, pop.spec) end
    end)
    r:SetPoint("TOPLEFT", p, "TOPLEFT", 156, -62 - (k - 1) * 28)
    r.name = text(r, 13, "text", "LEFT", "game"); r.name:SetPoint("LEFT", r, "LEFT", 8, 0); r.name:SetWidth(140)
    r.info = text(r, 11, "muted", "RIGHT"); r.info:SetPoint("RIGHT", r, "RIGHT", -8, 0); r.info:SetWidth(80)
    pop.memRows[k] = r
  end
  pop.empty = text(p, 12, "muted", "LEFT"); pop.empty:SetPoint("TOPLEFT", p, "TOPLEFT", 160, -70); pop.empty:SetWidth(230)
  pop.mtext = text(p, 11, "muted", "LEFT"); pop.mtext:SetPoint("TOPLEFT", p, "TOPLEFT", 200, -352); pop.mtext:SetWidth(190)
  local prev = UI.Button(p, "‹", 28, 24, false, function() pop.mpage = (pop.mpage or 1) - 1; refreshPop() end)
  prev:SetPoint("TOPLEFT", p, "TOPLEFT", 156, -348)
  local nxt = UI.Button(p, "›", 28, 24, false, function() pop.mpage = (pop.mpage or 1) + 1; refreshPop() end)
  nxt:SetPoint("TOPLEFT", p, "TOPLEFT", 364, -348)
  for k = 1, 5 do
    local b = pickButton(p, 140, 30, function(self)
      if not pop.class then return end
      pop.spec = (pop.spec == self.spec) and nil or self.spec
      local cur = RC.Plan().slots[pop.slot]
      if cur and cur.class == pop.class then   -- Platz schon mit dieser Klasse belegt: Skillung sofort uebernehmen
        P.Set(RC.Plan(), pop.slot, cur.class, cur.name, pop.spec)
        if cur.name then RC.RememberSpec(cur.name, pop.spec) end
        S.Refresh()
      end
      refreshPop()
    end)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", 402, -62 - (k - 1) * 34)
    b.label = text(b, 12, "text", "LEFT", "medium"); b.label:SetPoint("LEFT", b, "LEFT", 10, 0); b.label:SetWidth(124)
    pop.specBtns[k] = b
  end
  pop.note = UI.wrap(text(p, 11, "muted", "LEFT"), 140, 60); pop.note:SetPoint("TOPLEFT", p, "TOPLEFT", 402, -240)
  pop.onlyBtn = UI.Button(p, "Nur Klasse einsetzen", 190, 32, true, function()
    if pop.class then commit(pop.class, nil, pop.spec) end
  end)
  pop.onlyBtn:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 16, 16)
  local clr = UI.Button(p, "Platz leeren", 130, 32, false, function() P.Clear(RC.Plan(), pop.slot); p:Hide(); S.Refresh() end)
  clr:SetPoint("LEFT", pop.onlyBtn, "RIGHT", 10, 0)
  local cls = UI.Button(p, "Schließen", 110, 32, false, function() p:Hide() end)
  cls:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -16, 16)
  p:Hide()
end

function S.Picker() return pop end

function S.OpenPicker(i)
  if not S.frame then return end
  if not pop then buildPop(S.frame) end
  pop.slot = i
  local cur = RC.Plan().slots[i]
  pop.class, pop.spec, pop.mpage = cur and cur.class or nil, cur and cur.spec or nil, 1
  pop.frame:SetFrameLevel(level(S.frame) + 60)
  pop.frame:Show()
  refreshPop()
end

-- ---------------------------------------------------------------- Anzeige
local function statusColor(st, core)
  if st == "ok" then return C.ok end
  if st == "maybe" or st == "partial" or st == "full" then return C.warn end
  if st == "empty" then return C.idle end
  return core and C.err or C.idle
end

local STATUS_TEXT = { ok = "vorhanden", maybe = "Skillung offen", partial = "nur teilweise", full = "alle Plätze belegt", missing = "fehlt", empty = "keine Spieler" }

local function rowTip(e)
  local d = e.def
  local lines = { d.name .. "  (" .. d.en .. ")", (d.core and "Pflicht" or "Optional") .. (d.tag and ("  ·  " .. d.tag) or ""),
                  "Kommt von: " .. P.ProviderText(d) }
  if d.pool then lines[#lines + 1] = "Je " .. RC.CLASS_BY_ID[RC.POOLS[d.pool].class].name .. " nur ein(e/n) " .. RC.POOLS[d.pool].name .. " gleichzeitig." end
  if d.cat == "group" then
    for g = 1, S.result.ngroups do
      local st = e.groups and e.groups[g]
      if st then lines[#lines + 1] = "Gruppe " .. g .. ": " .. (STATUS_TEXT[st] or st) end
    end
  else lines[#lines + 1] = "Status: " .. (STATUS_TEXT[e.status] or e.status) end
  lines[#lines + 1] = "Daten: Classic-Basis, für WoW Forever (1.60.1) ungeprüft."
  return lines
end

local function catList(cat)
  local out = {}
  for _, e in ipairs(RC.EFFECTS) do if e.cat == cat then out[#out + 1] = e end end
  return out
end

function S.Refresh()
  if not S.frame then return end
  local plan = RC.Plan()
  local R = P.Evaluate(plan)
  S.result = R
  -- Groessenknoepfe
  for size, b in pairs(S.sizeBtns) do b:SetActive(size == R.size) end
  -- Gruppen und Plaetze
  local roster = {}
  for _, m in ipairs(API.GetRoster()) do roster[m.name] = m end
  for g = 1, 8 do
    local box = S.groups[g]
    if g <= R.ngroups then
      box.frame:Show()
      local gr = R.groups[g]
      box.sum:SetText(gr.total == 0 and "" or ("T" .. gr.roles.tank .. " H" .. gr.roles.heal .. " D" .. gr.roles.dps))
    else box.frame:Hide() end
  end
  for i = 1, 40 do
    local b = S.slots[i]
    if i <= R.size then
      local s = plan.slots[i]
      b:Show()
      if s then
        local col = classColor(s.class)
        b.stripe:SetVertexColor(col[1], col[2], col[3], 1)
        b.label:SetText(s.name or className(s.class))
        b.label:SetTextColor(col[1], col[2], col[3], 1)
        if not s.name then b.label:SetTextColor(col[1] * 0.8, col[2] * 0.8, col[3] * 0.8) end
        local role = P.RoleOf(s)
        b.dot.n:SetColor(role and ROLE_COLOR[role] or C.idle)
        b.dot:Show()
      else
        b.stripe:SetVertexColor(C.line[1], C.line[2], C.line[3], 1)
        b.label:SetText("frei"); b.label:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
        b.dot:Hide()
      end
    else b:Hide() end
  end
  -- Zusammensetzung
  for i, c in ipairs(RC.CLASSES) do
    local ch = S.chips[i]
    local n = R.classes[c.id] or 0
    ch.count:SetText(tostring(n))
    local col = classColor(c.id)
    local a = n > 0 and 1 or 0.35
    ch.count:SetTextColor(col[1] * a, col[2] * a, col[3] * a)
  end
  local hint = P.RoleHint(R.size)
  local function roleLine(fs, label, n, need)
    local txt = label .. " " .. n .. (need and (" / " .. need) or "")
    fs:SetText(txt)
    local col = (need and n < need) and C.warn or C.text
    fs:SetTextColor(col[1], col[2], col[3])
  end
  roleLine(S.roleTank, "Tanks", R.roles.tank, hint.tank)
  roleLine(S.roleHeal, "Heiler", R.roles.heal, hint.heal)
  roleLine(S.roleDps, "Schaden", R.roles.dps)
  S.roleUnknown:SetText("ohne Skillung " .. R.roles.unknown)
  S.occupied:SetText("Besetzt: " .. R.total .. " von " .. R.size .. " Plätzen  ·  Richtwerte für " .. R.size .. " Spieler (Schätzung, nicht geprüft)")
  -- Abdeckung
  S.score:SetText(R.score .. " %")
  S.bar:SetValue(R.score / 100, R.score >= 80 and C.ok or (R.score >= 50 and C.warn or C.err))
  if R.total == 0 then
    S.missing:SetText("Plätze belegen: auf einen Platz klicken und Klasse, Gildenmitglied und Skillung wählen.")
  elseif #R.missing == 0 then
    S.missing:SetText("Alle Pflicht-Buffs sind abgedeckt.")
  else
    local names = {}
    for k = 1, math.min(6, #R.missing) do names[k] = R.missing[k].name end
    S.missing:SetText("Fehlt: " .. table.concat(names, ", ") .. (#R.missing > 6 and (" und " .. (#R.missing - 6) .. " weitere") or ""))
  end
  S.guildNote:SetText(API.IsActive() and "" or "Keine Gilde erkannt – Mitgliederliste leer, Platzhalter nutzbar.")
  -- Reiter und Zeilen
  for id, b in pairs(S.catBtns) do b:SetActive(id == S.cat) end
  local list = catList(S.cat)
  local pages = math.max(1, math.ceil(#list / ROWS))
  S.page = math.max(1, math.min(S.page, pages))
  S.pageText:SetText("Seite " .. S.page .. "/" .. pages)
  for k = 1, ROWS do
    local row = S.rows[k]
    local def = list[(S.page - 1) * ROWS + k]
    if def then
      local e = R.effects[def.id]
      row.e = e
      row:Show()
      row.name:SetText(def.name)
      local nc = def.core and C.bone or C.text
      row.name:SetTextColor(nc[1], nc[2], nc[3])
      row.dot.n:SetColor(statusColor(e.status, def.core))
      if def.cat == "group" then
        row.info:SetText("")
        for g = 1, 8 do
          local d = row.gdots[g]
          if g <= R.ngroups then d:Show(); d.n:SetColor(statusColor(e.groups[g] or "empty", def.core)) else d:Hide() end
        end
      else
        for g = 1, 8 do row.gdots[g]:Hide() end
        local t
        if e.status == "ok" then
          local parts = {}
          for _, c in ipairs(RC.CLASSES) do
            local n = e.classes and e.classes[c.id]
            if n then parts[#parts + 1] = (n > 1 and (n .. "× ") or "") .. c.name end
          end
          t = table.concat(parts, ", ")
        elseif e.status == "maybe" then t = "Skillung offen"
        elseif e.status == "full" then t = "weiterer " .. className(RC.POOLS[def.pool].class) .. " nötig"
        else t = "braucht " .. P.ProviderText(def) end
        row.info:SetText(t)
      end
    else row.e = nil; row:Hide() end
  end
  if pop then refreshPop() end
end

-- ---------------------------------------------------------------- Gruppe einlesen
-- Ersetzt den Plan durch die aktuelle Gruppe/den Raid. Ist der Plan nicht leer, verlangt der erste Klick eine Bestaetigung (4 s gueltig).
local armedUntil = 0
function S.ScanGroup(force)
  local now = (type(GetTime) == "function" and GetTime()) or 0
  local plan = RC.Plan()
  local filled = next(plan.slots) ~= nil
  if filled and not force and now >= armedUntil then
    armedUntil = now + 4
    if S.scanBtn then S.scanBtn.label:SetText("Plan ersetzen?") end
    RC.say("Der Plan wird durch die aktuelle Gruppe ersetzt – zum Bestätigen noch einmal klicken.")
    if C_Timer and C_Timer.After then C_Timer.After(4.2, function() if S.scanBtn then S.scanBtn.label:SetText("Gruppe einlesen") end end) end
    return false
  end
  armedUntil = 0
  if S.scanBtn then S.scanBtn.label:SetText("Gruppe einlesen") end
  local ok, placed, mode, skipped = RC.Scan.Run()
  if not ok then
    RC.say("Keine Gruppe gefunden – du bist weder in einer Gruppe noch in einem Raid." .. ((skipped or 0) > 0 and (" (" .. skipped .. " ohne erkennbare Klasse)") or ""))
    return false
  end
  if pop then pop.frame:Hide() end
  RC.say((mode == "raid" and "Raid" or "Gruppe") .. " eingelesen: " .. placed .. " Spieler" .. ((skipped or 0) > 0 and (", " .. skipped .. " ohne erkennbare Klasse übersprungen") or "") .. ". Skillungen bitte bei Bedarf nachtragen.")
  S.Refresh()
  return true
end

-- ---------------------------------------------------------------- Aufbau
local function buildSlot(parent, i, box)
  local b = pickButton(parent, 120, 26, function(self, button)
    if button == "RightButton" then P.Clear(RC.Plan(), i); S.Refresh() else S.OpenPicker(i) end
  end)
  b.stripe = b:CreateTexture(nil, "ARTWORK")
  b.stripe:SetSize(3, 16); b.stripe:SetPoint("LEFT", b, "LEFT", 5, 0)
  if b.stripe.SetColorTexture then b.stripe:SetColorTexture(1, 1, 1, 1) else b.stripe:SetTexture(1, 1, 1, 1) end
  b.label = text(b, 12, "muted", "LEFT", "game"); b.label:SetPoint("LEFT", b, "LEFT", 13, 0); b.label:SetWidth(84)
  b.dot = dot(b, 8, C.idle); b.dot:SetPoint("RIGHT", b, "RIGHT", -7, 0)
  local oldEnter = b:GetScript("OnEnter")
  b:SetScript("OnEnter", function(self)
    if oldEnter then oldEnter(self) end
    local s = RC.Plan().slots[i]
    local lines = { s and (s.name or ("Platzhalter " .. className(s.class))) or "Freier Platz" }
    if s then
      local sp = s.spec and RC.SPEC_BY_ID[s.class][s.spec]
      lines[#lines + 1] = className(s.class) .. (sp and ("  ·  " .. sp.name) or "  ·  Skillung offen")
      for _, m in ipairs(API.GetRoster()) do if m.name == s.name then lines[#lines + 1] = (m.level and ("Stufe " .. m.level) or "") .. (m.rank and ("  ·  " .. m.rank) or ""); break end end
    end
    lines[#lines + 1] = "Linksklick: wählen  ·  Rechtsklick: leeren"
    tip(self, lines)
  end)
  local oldLeave = b:GetScript("OnLeave")
  b:SetScript("OnLeave", function(self) if oldLeave then oldLeave(self) end; untip() end)
  return b
end

function S.Create()
  local parent = UIParent
  local f = create("Frame", "GuildHorizonRaidCoverageFrame", parent)
  S.frame = f
  f:SetSize(WIDTH, HEIGHT)
  f:SetFrameStrata("DIALOG"); f:SetToplevel(true); f:SetClampedToScreen(true); f:SetMovable(true); f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  local pos = RC.DB().ui or {}
  f:SetPoint(pos.point or "CENTER", parent, pos.rel or "CENTER", pos.x or 30, pos.y or -20)
  f.surf = surface(f, "bg", 14, "accentDim")
  local bgt = f:CreateTexture(nil, "ARTWORK")
  bgt:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1); bgt:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  UI.reg(function() UI.StyleBgTexture(bgt) end)
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local ok, point, _, rel, x, y = pcall(self.GetPoint, self)
    if ok then RC.DB().ui = { point = point, rel = rel, x = x, y = y } end
  end)
  if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "GuildHorizonRaidCoverageFrame") end

  -- Kopf
  local hdr = create("Frame", nil, f); hdr:SetSize(WIDTH, 76); hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  if UI.divider then UI.divider(hdr, 20, -72, 0.9) else UI.glow(hdr, "BOTTOM", 16, -3, 0.9) end
  local logo = hdr:CreateTexture(nil, "ARTWORK"); logo:SetSize(60, 60); logo:SetPoint("TOPLEFT", hdr, "TOPLEFT", 16, -8); logo:SetTexture(LOGO)
  local title = text(hdr, 24, "bone", "LEFT", "display"); title:SetPoint("TOPLEFT", hdr, "TOPLEFT", 86, -14); title:SetText("RaidCoverage")
  local slogan = text(hdr, 12, "muted", "LEFT", "display"); slogan:SetPoint("TOPLEFT", hdr, "TOPLEFT", 88, -44); slogan:SetText("Buffs & Gruppen planen")
  local close = UI.Button(hdr, "×", 30, 30, "danger", function() f:Hide() end)
  close:SetPoint("TOPRIGHT", hdr, "TOPRIGHT", -16, -16)
  local clear = UI.Button(hdr, "Plan leeren", 110, 30, false, function() P.ClearAll(RC.Plan()); if pop then pop.frame:Hide() end; S.Refresh() end)
  clear:SetPoint("RIGHT", close, "LEFT", -10, 0)
  S.sizeBtns = {}
  local prevB = clear
  for k = #RC.SIZES, 1, -1 do
    local size = RC.SIZES[k]
    local b = UI.Button(hdr, tostring(size), 46, 30, false, function() RC.Plan().size = size; S.Refresh() end)
    b:SetPoint("RIGHT", prevB, "LEFT", k == #RC.SIZES and -20 or -6, 0)
    S.sizeBtns[size] = b; prevB = b
  end
  local sl = text(hdr, 12, "muted", "RIGHT"); sl:SetPoint("RIGHT", prevB, "LEFT", -8, 0); sl:SetWidth(120); sl:SetText("Spielerzahl")
  S.scanBtn = UI.Button(hdr, "Gruppe einlesen", 150, 30, true, function() S.ScanGroup() end)
  S.scanBtn:SetPoint("RIGHT", sl, "LEFT", -14, 0)
  local scanEnter, scanLeave = S.scanBtn:GetScript("OnEnter"), S.scanBtn:GetScript("OnLeave")
  S.scanBtn:SetScript("OnEnter", function(self)
    if scanEnter then scanEnter(self) end
    tip(self, { "Gruppe einlesen", "Übernimmt alle Spieler deiner aktuellen Gruppe oder deines Raids", "(Name, Klasse, Gruppennummer) in den Plan.", "Skillungen bleiben offen, außer sie sind dir von früher bekannt.", "Ersetzt den bisherigen Plan." })
  end)
  S.scanBtn:SetScript("OnLeave", function(self) if scanLeave then scanLeave(self) end; untip() end)

  -- Gruppen
  local gc = UI.card(f, 16, -88, 568, 392)
  local gt = text(gc, 14, "accentHi", "LEFT", "display"); gt:SetPoint("TOPLEFT", gc, "TOPLEFT", 18, -14); gt:SetText("Gruppen")
  local gh = text(gc, 11, "muted", "RIGHT"); gh:SetPoint("TOPRIGHT", gc, "TOPRIGHT", -18, -17); gh:SetWidth(380)
  gh:SetText("Platz anklicken: Klasse, Mitglied, Skillung · Rechtsklick leert")
  for g = 1, 8 do
    local fr = create("Frame", nil, gc)
    fr:SetSize(132, 166)
    fr:SetPoint("TOPLEFT", gc, "TOPLEFT", 14 + ((g - 1) % 4) * 138, -44 - math.floor((g - 1) / 4) * 172)
    fr.surf = surface(fr, "panel2", 8, "line")
    local ht = text(fr, 12, "accentHi", "LEFT", "medium"); ht:SetPoint("TOPLEFT", fr, "TOPLEFT", 10, -7); ht:SetText("Gruppe " .. g)
    local hs = text(fr, 11, "muted", "RIGHT"); hs:SetPoint("TOPRIGHT", fr, "TOPRIGHT", -8, -8); hs:SetWidth(60)
    S.groups[g] = { frame = fr, sum = hs }
    for k = 1, RC.GROUP_SIZE do
      local i = (g - 1) * RC.GROUP_SIZE + k
      local b = buildSlot(fr, i, S.groups[g])
      b:SetPoint("TOPLEFT", fr, "TOPLEFT", 6, -28 - (k - 1) * 27)
      S.slots[i] = b
    end
  end

  -- Zusammensetzung
  local cc = UI.card(f, 16, -492, 568, 152)
  local ct = text(cc, 14, "accentHi", "LEFT", "display"); ct:SetPoint("TOPLEFT", cc, "TOPLEFT", 18, -14); ct:SetText("Zusammensetzung")
  for i, c in ipairs(RC.CLASSES) do
    local ch = create("Frame", nil, cc); ch:SetSize(58, 48); ch:SetPoint("TOPLEFT", cc, "TOPLEFT", 10 + (i - 1) * 61, -40)
    ch.surf = surface(ch, "panel2", 8, "line")
    ch.count = text(ch, 20, "text", "CENTER", "display"); ch.count:SetPoint("TOP", ch, "TOP", 0, -5); ch.count:SetWidth(54)
    local nm = text(ch, 10, classColor(c.id), "CENTER"); nm:SetPoint("BOTTOM", ch, "BOTTOM", 0, 6); nm:SetWidth(56); nm:SetText(c.name)
    S.chips[i] = ch
  end
  S.roleTank = text(cc, 13, "text", "LEFT", "medium"); S.roleTank:SetPoint("TOPLEFT", cc, "TOPLEFT", 18, -100); S.roleTank:SetWidth(120)
  S.roleHeal = text(cc, 13, "text", "LEFT", "medium"); S.roleHeal:SetPoint("TOPLEFT", cc, "TOPLEFT", 150, -100); S.roleHeal:SetWidth(120)
  S.roleDps = text(cc, 13, "text", "LEFT", "medium"); S.roleDps:SetPoint("TOPLEFT", cc, "TOPLEFT", 282, -100); S.roleDps:SetWidth(120)
  S.roleUnknown = text(cc, 13, "muted", "LEFT"); S.roleUnknown:SetPoint("TOPLEFT", cc, "TOPLEFT", 414, -100); S.roleUnknown:SetWidth(140)
  S.occupied = text(cc, 11, "muted", "LEFT"); S.occupied:SetPoint("TOPLEFT", cc, "TOPLEFT", 18, -124); S.occupied:SetWidth(540)

  -- Abdeckung
  local rc = UI.card(f, 596, -88, 408, 556)
  local rt = text(rc, 14, "accentHi", "LEFT", "display"); rt:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -14); rt:SetText("Abdeckung")
  S.score = text(rc, 30, "bone", "LEFT", "display"); S.score:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -38); S.score:SetWidth(100)
  S.bar = UI.pill(rc, 270, 10); S.bar:SetPoint("TOPLEFT", rc, "TOPLEFT", 120, -54)
  S.missing = UI.wrap(text(rc, 12, "muted", "LEFT"), 372, 44); S.missing:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -84)
  S.guildNote = text(rc, 11, "warn", "LEFT"); S.guildNote:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -122); S.guildNote:SetWidth(372)
  S.catBtns = {}
  for k, c in ipairs(RC.CATS) do
    local b = UI.Button(rc, c.name, 92, 28, false, function() S.cat = c.id; S.page = 1; RC.DB().cat = c.id; S.Refresh() end)
    b:SetPoint("TOPLEFT", rc, "TOPLEFT", 18 + (k - 1) * 98, -138)
    S.catBtns[c.id] = b
  end
  for k = 1, ROWS do
    local r = pickButton(rc, 384, 24, function() end)
    r:SetPoint("TOPLEFT", rc, "TOPLEFT", 12, -174 - (k - 1) * 25)
    r.dot = dot(r, 10, C.idle); r.dot:SetPoint("LEFT", r, "LEFT", 8, 0)
    r.name = text(r, 13, "text", "LEFT", "medium"); r.name:SetPoint("LEFT", r, "LEFT", 26, 0); r.name:SetWidth(200)
    r.info = text(r, 11, "muted", "RIGHT"); r.info:SetPoint("RIGHT", r, "RIGHT", -8, 0); r.info:SetWidth(150)
    r.gdots = {}
    for g = 1, 8 do
      local d = dot(r, 10, C.idle); d:SetPoint("RIGHT", r, "RIGHT", -8 - (8 - g) * 13, 0); r.gdots[g] = d
    end
    r:SetScript("OnEnter", function(self) self.st.hover = true; self.apply(); if self.e then tip(self, rowTip(self.e)) end end)
    r:SetScript("OnLeave", function(self) self.st.hover = false; self.apply(); untip() end)
    S.rows[k] = r
  end
  -- Legende und Seitenwechsel
  local lg = text(rc, 11, "muted", "LEFT"); lg:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -506); lg:SetWidth(250); lg:SetHeight(32)
  lg:SetText("grün da · gelb offen/teilweise · rot Pflicht fehlt · grau optional")
  S.pageText = text(rc, 11, "muted", "RIGHT"); S.pageText:SetPoint("TOPRIGHT", rc, "TOPRIGHT", -84, -512); S.pageText:SetWidth(90)
  local pv = UI.Button(rc, "‹", 28, 24, false, function() S.page = S.page - 1; S.Refresh() end); pv:SetPoint("TOPRIGHT", rc, "TOPRIGHT", -46, -508)
  local nx = UI.Button(rc, "›", 28, 24, false, function() S.page = S.page + 1; S.Refresh() end); nx:SetPoint("TOPRIGHT", rc, "TOPRIGHT", -14, -508)
  local ft = UI.wrap(text(rc, 10, "muted", "LEFT"), 372, 16); ft:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -534)
  ft:SetText("Daten: Classic-Basis, für WoW Forever (1.60.1) noch nicht geprüft.")

  local acc = 0
  f:SetScript("OnUpdate", function(_, dt)
    acc = acc + (dt or 0)
    if acc >= 2 then acc = 0; pcall(S.Refresh) end
  end)
  f:SetScript("OnShow", function() pcall(UI.Reflow, 0); pcall(S.Refresh) end)
  if RC.DB().cat then S.cat = RC.DB().cat end
  f:Hide()
end

function S.Ensure()
  if S.frame then return true end
  local ok, err = pcall(S.Create)
  if not ok then S.frame = nil; RC.say("Fenster konnte nicht erstellt werden: " .. tostring(err)); return false end
  return true
end

function S.Show()
  if not S.Ensure() then return false end
  pcall(API.RequestRoster)
  S.frame:Show()
  S.Refresh()
  return true
end

function S.Toggle()
  if not S.Ensure() then return false end
  if S.frame:IsShown() then S.frame:Hide() else S.Show() end
  return true
end
