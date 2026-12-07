-- Beute-Hinweis ("Ihr habt erhalten: ...", Blizzard LootWonAlertFrame): im Addon-Stil und frei verschiebbar.
-- Die Hinweisfenster sind namenlose Frames aus Blizzards AlertFrame-System (Pool, Frame-Stack: UIParent.<id> mit Kind .Background,
-- AlertFrameSystems.xml). Darum gibt es keinen festen Namen; das Addon haengt sich per hooksecurefunc an LootWonAlertFrame_SetUp
-- (liefert den Frame samt Link) und
--   1. blendet die Blizzard-Grafik aus und zeichnet eine eigene Flaeche (Farbe der Gegenstandsqualitaet als Rand und Streifen),
--   2. setzt die Anker aller aktiven Beute-Hinweise auf einen eigenen Anker (Hud.AlertAnchor), den man mit "Anzeigen verschieben"
--      (/gh hud) zieht; mehrere Hinweise stapeln sich dort (nach oben, steht der Anker in der oberen Bildschirmhaelfte nach unten).
-- Wichtig: Alle Feldnamen des Blizzard-Frames (Background, glow, shine, Label, ItemName, RollValue ...) und die Signatur von
-- LootWonAlertFrame_SetUp sind im Forever-Client UNVERIFIED; fehlt etwas, wird es uebersprungen (kein Fehler, Standardoptik bleibt).
-- Andere Hinweise (Erfolge, Geld ...) bleiben bei Blizzard; sie ordnen sich in Blizzards Kette hinter den Beute-Hinweisen an.
local _, ns = ...

local A = {}
ns.Alerts = A

A.GAP = 6
A.SAMPLE_W, A.SAMPLE_H = 276, 76
A.ART = { "Background", "BGAtlas", "glow", "shine", "PvPBackground", "RatedBackground" }   -- Blizzard-Grafik, die ausgeblendet wird

local state = { hooked = false, active = {}, busy = false, count = 0 }
A.state = state
local styled = setmetatable({}, { __mode = "k" })   -- Frame -> eigene Teile (keine Felder an Blizzard-Frames)

function A.On()
  local s = GuildHorizonDB and GuildHorizonDB.settings
  return not (s and s.loot_alert == false)
end

local function colors() return (ns.UI and ns.UI.COLORS) or {} end

-- Farbe der Qualitaet: aus dem Link, sonst aus der Textfarbe des Gegenstandsnamens (setzt Blizzard selbst)
local function qualityColor(link, nameFs)
  local R = ns.Rolls
  local q = link and R and R.Quality and R.Quality({ link = link })
  local c = q and R.QualityColor and R.QualityColor(q)
  if c then return c end
  if type(nameFs) == "table" and nameFs.GetTextColor then
    local ok, r, g, b = pcall(nameFs.GetTextColor, nameFs)
    if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" then return { r, g, b } end
  end
  return colors().accent or { 0.86, 0.17, 0.15 }
end

-- ---------------------------------------------------------------- Aussehen
local function setTextColor(fs, c)
  if type(fs) == "table" and type(c) == "table" and fs.SetTextColor then pcall(fs.SetTextColor, fs, c[1], c[2], c[3]) end
end

local function setFont(fs, size)
  if type(fs) == "table" and fs.SetFont and ns.UI and ns.UI.setFont then pcall(ns.UI.setFont, fs, size, "medium") end
end

-- eigene Teile einmal je Frame anlegen
local function build(frame)
  local UI = ns.UI
  local rec = { orig = {} }
  rec.surf = UI.surface(frame, "panel", UI.R.tab, "line")
  local bar = frame:CreateTexture(nil, "ARTWORK")
  bar:SetWidth(3)
  bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -10)
  bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 6, 10)
  if bar.SetColorTexture then bar:SetColorTexture(1, 1, 1, 1) else bar:SetTexture(1, 1, 1, 1) end
  rec.bar = bar
  for _, k in ipairs(A.ART) do
    local r = frame[k]
    if type(r) == "table" and r.GetAlpha then
      local ok, a = pcall(r.GetAlpha, r)
      rec.orig[k] = ok and a or 1
    end
  end
  -- Anker: Blizzard setzt sie bei jedem Neuordnen; danach wieder auf unseren Anker (siehe Reanchor)
  local hs = ns.api("hooksecurefunc")
  if type(hs) == "function" and type(frame.SetPoint) == "function" then
    pcall(hs, frame, "SetPoint", function(self) A.Reanchor(self) end)
  end
  if type(frame.HookScript) == "function" then pcall(frame.HookScript, frame, "OnHide", function(self) A.Untrack(self) end) end
  return rec
end

local function setLook(frame, rec, on)
  for _, t in ipairs(rec.surf.fill.parts) do if on then t:Show() else t:Hide() end end
  if rec.surf.edge then for _, t in ipairs(rec.surf.edge.parts) do if on then t:Show() else t:Hide() end end end
  if on then rec.bar:Show() else rec.bar:Hide() end
  for k, a in pairs(rec.orig) do
    local r = frame[k]
    if type(r) == "table" and r.SetAlpha then pcall(r.SetAlpha, r, on and 0 or a) end
  end
end

-- ---------------------------------------------------------------- Position
local function heightOf(f)
  local ok, h = pcall(f.GetHeight, f)
  return (ok and type(h) == "number" and h > 0) and h or 80
end

-- +1: nach oben stapeln, -1: nach unten (Anker steht in der oberen Bildschirmhaelfte)
local function direction(anchor)
  local ok, _, cy = pcall(anchor.GetCenter, anchor)
  local parent = ns.api("UIParent")
  local okh, ph = pcall(function() return parent:GetHeight() end)
  if ok and okh and type(cy) == "number" and type(ph) == "number" and ph > 0 and cy > ph / 2 then return -1 end
  return 1
end

function A.Track(frame)
  for _, f in ipairs(state.active) do if f == frame then return end end
  state.active[#state.active + 1] = frame
end

function A.Untrack(frame)
  for i = #state.active, 1, -1 do if state.active[i] == frame then table.remove(state.active, i) end end
end

function A.Reanchor(frame)
  if state.busy or not A.On() or not styled[frame] then return end
  local hud = ns.Hud
  local anchor = hud and hud.AlertAnchor and hud.AlertAnchor()
  if not anchor then return end
  local dir, off = direction(anchor), 0
  for _, f in ipairs(state.active) do
    if f == frame then break end
    local okv, shown = pcall(f.IsShown, f)
    if okv and shown then off = off + heightOf(f) + A.GAP end
  end
  state.busy = true
  local ok = pcall(function()
    frame:ClearAllPoints()
    if dir > 0 then frame:SetPoint("BOTTOM", anchor, "BOTTOM", 0, off) else frame:SetPoint("TOP", anchor, "TOP", 0, -off) end
  end)
  state.busy = false
  if ok then state.count = state.count + 1 end
end

function A.ReanchorAll()
  for _, f in ipairs({ unpack(state.active) }) do A.Reanchor(f) end
end

-- ---------------------------------------------------------------- Einhaengen
-- Nach LootWonAlertFrame_SetUp(frame, itemLink, quantity, rollType, roll, ...)
function A.Style(frame, link)
  local UI = ns.UI
  if type(frame) ~= "table" or not (UI and UI.surface) then return false end
  local rec = styled[frame]
  if not A.On() then
    if rec then setLook(frame, rec, false) end
    return false
  end
  if not rec then rec = build(frame); styled[frame] = rec end
  setLook(frame, rec, true)
  local qc = qualityColor(link, frame.ItemName)
  rec.surf.edge:SetColor(qc)
  rec.bar:SetVertexColor(qc[1], qc[2], qc[3], 1)
  local C = colors()
  setFont(frame.Label, 11); setTextColor(frame.Label, C.accentHi)
  setFont(frame.ItemName, 13)
  setFont(frame.RollValue, 13); setTextColor(frame.RollValue, C.bone)
  A.Track(frame)
  A.Reanchor(frame)
  return true
end

function A.OnSetUp(frame, link)
  local ok, err = pcall(A.Style, frame, link)
  if not ok then state.lastError = tostring(err) end
end

-- Blizzard uebergibt LootWonAlertFrame_SetUp dem LootAlertSystem beim Laden als Referenz; ein spaeterer Haken auf die globale
-- Funktion greift darum im Client nicht (Praxistest 0.20.0). Hauptweg ist deshalb die Abfrage des Frame-Pools
-- (LootAlertSystem.alertFramePool:EnumerateActive, UNVERIFIED), ersatzweise die Suche unter UIParent nach Frames mit
-- Label/ItemName/RollValue. Alle 0,2 s, nur Lesen; schon eingerichtete Frames werden uebersprungen.
local function visible(f)
  if type(f) ~= "table" or not f.IsShown then return false end
  local ok, v = pcall(f.IsShown, f)
  return ok and v and true or false
end

local function linkOf(f)
  local ok, l = pcall(function() return f.hyperlink or f.hyperLink or f.itemLink end)
  return ok and type(l) == "string" and l or nil
end

local function handle(f)
  if not visible(f) then return end
  state.seen = (state.seen or 0) + 1
  local tracked = false
  for _, a in ipairs(state.active) do if a == f then tracked = true; break end end
  if tracked and styled[f] and A.On() then return end
  if not styled[f] and not A.On() then return end
  A.OnSetUp(f, linkOf(f))
end

function A.Scan()
  local sys = ns.api("LootAlertSystem")
  local pool = type(sys) == "table" and sys.alertFramePool or nil
  if type(pool) == "table" and type(pool.EnumerateActive) == "function" then
    state.source = "pool"
    local ok = pcall(function() for f in pool:EnumerateActive() do handle(f) end end)
    if ok then return end
  end
  state.source = "UIParent"
  local parent = ns.api("UIParent")
  if type(parent) ~= "table" or not parent.GetChildren then return end
  local ok, kids = pcall(function() return { parent:GetChildren() } end)
  if not ok then return end
  for _, f in ipairs(kids) do
    if type(f) == "table" and type(f.ItemName) == "table" and type(f.Label) == "table" and type(f.RollValue) == "table" then handle(f) end
  end
end

local function startPoll()
  if state.poll or not (ns.UI and ns.UI.create) then return end
  local ok, f = pcall(ns.UI.create, "Frame", nil, ns.api("UIParent"))
  if not ok or not f then return end
  state.poll, state.acc = f, 0
  f:SetScript("OnUpdate", function(_, dt)
    state.acc = state.acc + (dt or 0)
    if state.acc < 0.2 then return end
    state.acc = 0
    local okp, err = pcall(A.Scan)
    if not okp then state.lastError = tostring(err) end
  end)
end

-- true, wenn der Haken auf LootWonAlertFrame_SetUp sitzt (idempotent; Zusatzweg, greift laut Praxistest meist nicht).
-- Die Abfrage (A.Scan) startet immer. Fehlt alles, bleibt die Optik bei Blizzard.
function A.Hook()
  startPoll()
  if state.hooked then return true end
  local hs = ns.api("hooksecurefunc")
  if type(hs) ~= "function" or type(ns.api("LootWonAlertFrame_SetUp")) ~= "function" then return false end
  if pcall(hs, "LootWonAlertFrame_SetUp", function(frame, link) A.OnSetUp(frame, link) end) then state.hooked = true end
  return state.hooked
end

function A.Status()
  local sys = ns.api("LootAlertSystem")
  local pool = type(sys) == "table" and sys.alertFramePool or nil
  return string.format("Beute-Hinweis: Schalter %s, SetUp-Haken %s, LootAlertSystem %s, Frame-Pool %s, Quelle %s, gesehen %d, gestylt %d, Neuanordnungen %d%s",
    A.On() and "an" or "aus", state.hooked and "ja" or "nein", type(sys) == "table" and "ja" or "nein",
    (type(pool) == "table" and type(pool.EnumerateActive) == "function") and "ja" or "nein", tostring(state.source or "-"),
    state.seen or 0, ns.count and ns.count(styled) or 0, state.count, state.lastError and (", Fehler: " .. state.lastError) or "")
end

-- ---------------------------------------------------------------- Vorschau (Anker in "Anzeigen verschieben")
function A.FillSample(f)
  local UI = ns.UI
  local W = A.SAMPLE_W
  local bar = f:CreateTexture(nil, "ARTWORK")
  bar:SetWidth(3); bar:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -10); bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 6, 10)
  if bar.SetColorTexture then bar:SetColorTexture(0.64, 0.21, 0.93, 1) else bar:SetTexture(0.64, 0.21, 0.93, 1) end
  local ic = f:CreateTexture(nil, "ARTWORK"); ic:SetSize(44, 44); ic:SetPoint("LEFT", f, "LEFT", 18, 0)
  ic:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
  local head = UI.text(f, 11, "accentHi", "LEFT", "medium"); head:SetPoint("TOPLEFT", f, "TOPLEFT", 74, -16); head:SetWidth(W - 150)
  head:SetText("Ihr habt erhalten:")
  local name = UI.text(f, 13, { 0.64, 0.21, 0.93 }, "LEFT", "medium"); name:SetPoint("TOPLEFT", f, "TOPLEFT", 74, -36); name:SetWidth(W - 90)
  name:SetText("Beispiel-Gegenstand")
  local roll = UI.text(f, 13, "bone", "RIGHT", "medium"); roll:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -16); roll:SetWidth(50)
  roll:SetText("66")
  f.sample = { bar = bar, icon = ic, head = head, name = name, roll = roll }
end

-- ---------------------------------------------------------------- Test
-- Loest einen echten Beute-Hinweis aus (LootAlertSystem:AddAlert, Argumente UNVERIFIED); Rueckgabe ok, Hinweistext
function A.Test()
  local sys = ns.api("LootAlertSystem")
  if type(sys) ~= "table" or type(sys.AddAlert) ~= "function" then return false, "LootAlertSystem nicht gefunden" end
  local link
  for slot = 1, 19 do
    local ok, l = ns.call("GetInventoryItemLink", "player", slot)
    if ok and type(l) == "string" then link = l; break end
  end
  if not link then return false, "kein angelegter Gegenstand für den Test gefunden" end
  local ok, err = pcall(sys.AddAlert, sys, link, 1, 1, 66)
  if not ok then return false, "AddAlert schlug fehl: " .. tostring(err) end
  return true
end
