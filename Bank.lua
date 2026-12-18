-- Bank-Speicher: liest beim Oeffnen die eigene Bank und die Gildenbank (alle sichtbaren Faecher) und behaelt den Stand bis zum naechsten Oeffnen,
-- damit man unterwegs nachsehen kann, was in der Bank liegt. Nur lokal in GuildHorizonDB.bank (NICHT im Snapshot, wird nie hochgeladen).
-- Reiner Lese-Zugriff auf Client-Daten; es werden keine Gegenstaende bewegt. Wie alles im Addon nur aktiv, solange der Charakter in einer Gilde ist.
-- UNVERIFIED im Forever-Client (alles Classic-Annahmen, defensiv aufgerufen): Ereignisse BANKFRAME_OPENED/CLOSED, BAG_UPDATE,
-- GUILDBANKFRAME_OPENED/CLOSED, GUILDBANKBAGSLOTS_CHANGED; Funktionen GetContainerNumSlots/GetContainerItemInfo/-Link (auch C_Container.*),
-- GetBagName, GetNumGuildBankTabs, GetGuildBankTabInfo, QueryGuildBankTab, GetGuildBankItemInfo/-Link, GetCurrentGuildBankTab, GetGuildBankMoney.
-- Format: bank = { v = 1, chars = { [Name-Realm] = { name, at, containers = { { id, name, items = { { s, l, n, i } } } } } },
--                          guilds = { [Gildenname] = { at, money, tabs = { [t] = { name, icon, at, items } } } } }   (s Platz, l Link, n Anzahl, i Symbol)
local _, ns = ...

local B = {}
ns.Bank = B

B.EVENT_LIST = { "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "GUILDBANKBAGSLOTS_CHANGED",
  "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }   -- die beiden letzten: neuere Clients (Typ 10 = Gildenbank), UNVERIFIED
B.GUILD_BANKER_TYPE = 10
B.seen = {}                 -- Diagnose: wie oft kam welches Ereignis seit dem Login (/gh bankdebug)
B.BAG_EVENTS = { "BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED" }   -- nur solange die Bank offen ist (BAG_UPDATE feuert sonst dauernd)
B.ISEVENT = {}
for _, ev in ipairs(B.EVENT_LIST) do B.ISEVENT[ev] = true end
for _, ev in ipairs(B.BAG_EVENTS) do B.ISEVENT[ev] = true end
B.GUILD_SLOTS = 98          -- Plaetze je Gildenbank-Fach
B.MAX_GUILD_TABS = 8
B.MAX_BAG_SLOTS = 40        -- Obergrenze je Behaelter (Schutz gegen unsinnige Rueckgaben)
B.QUERY_WAIT = 2            -- s zwischen Fach-Abfrage und Lesen
B.DEBOUNCE = 1              -- s nach einer Aenderung, bevor neu gelesen wird

local state = { due = nil, guildQueue = nil, guildWait = nil, guildTab = nil, personalDirty = false }
B.state = state

-- ---------------------------------------------------------------- Speicher
function B.DB()
  local db = GuildHorizonDB
  if type(db) ~= "table" then return nil end
  if type(db.bank) ~= "table" or db.bank.v ~= 1 then db.bank = { v = 1, chars = {}, guilds = {} } end
  if type(db.bank.chars) ~= "table" then db.bank.chars = {} end
  if type(db.bank.guilds) ~= "table" then db.bank.guilds = {} end
  return db.bank
end

function B.CharKey()
  local name = ns.MyName()
  if not name then return nil end
  local realm = ns.CollectRealm() or "?"
  local key = name .. "-" .. realm
  local chars = type(GuildHorizonDB) == "table" and type(GuildHorizonDB.bank) == "table" and GuildHorizonDB.bank.chars
  if type(chars) == "table" and not chars[key] then   -- nur Vorname bekannt: vorhandenen Eintrag mit vollem Namen nehmen
    for k, c in pairs(chars) do
      if type(c) == "table" and type(c.name) == "string" and #c.name > #name and string.sub(c.name, 1, #name + 1) == name .. " " and string.match(k, "%-([^%-]*)$") == realm then return k end
    end
  end
  return key
end

-- Klasse des aktuellen Charakters nachtragen, falls eine aeltere Speicherung sie noch nicht kennt
function B.FillClass()
  local bank, key = B.DB(), B.CharKey()
  local c = bank and key and bank.chars[key]
  if type(c) == "table" and not c.class then
    local ok, _, cls = ns.call("UnitClass", "player")
    if ok and type(cls) == "string" and cls ~= "" then c.class = cls end
  end
end

-- Gildenname; liefert der Client ihn kurz nach dem Login/Update noch nicht (GetGuildInfo = nil), gilt der zuletzt bekannte
-- (sonst waere die gespeicherte Gildenbank bis dahin "leer")
function B.GuildKey()
  local name, inGuild = ns.CollectGuildName()
  local db = GuildHorizonDB
  local bank = type(db) == "table" and type(db.bank) == "table" and db.bank or nil
  if name then
    if bank and bank.lastGuild ~= name then bank.lastGuild = name end
    return name
  end
  if inGuild and bank and type(bank.lastGuild) == "string" then return bank.lastGuild end
  return nil
end

-- Der Client meldet kurz nach dem Login nur den Vornamen ("Mila" statt "Mila Kuhhnis"): solche Eintraege in den vollen Namen
-- (gleicher Realm) uebernehmen; der neuere Stand gewinnt.
function B.Heal()
  local bank = type(GuildHorizonDB) == "table" and type(GuildHorizonDB.bank) == "table" and GuildHorizonDB.bank
  if not (bank and type(bank.chars) == "table") then return end
  local realmOf = function(key) return string.match(key, "%-([^%-]*)$") or "" end
  local list = {}
  for k, c in pairs(bank.chars) do if type(c) == "table" and type(c.name) == "string" then list[#list + 1] = k end end
  for _, k in ipairs(list) do
    local c = bank.chars[k]
    if c then
      for _, k2 in ipairs(list) do
        local c2 = bank.chars[k2]
        if c2 and k2 ~= k and realmOf(k2) == realmOf(k) and #c2.name > #c.name and string.sub(c2.name, 1, #c.name + 1) == c.name .. " " then
          if (c.at or 0) > (c2.at or 0) then
            c.name, c.class = c2.name, c.class or c2.class
            bank.chars[k2] = c
          else
            c2.class = c2.class or c.class
          end
          bank.chars[k] = nil
          break
        end
      end
    end
  end
end

-- Charaktere mit gespeicherter Bank { key, name, at }, zuletzt gescannte zuerst
function B.Chars()
  local bank = B.DB()
  local out = {}
  if not bank then return out end
  B.Heal()
  B.FillClass()
  for key, c in pairs(bank.chars) do
    if type(c) == "table" then out[#out + 1] = { key = key, name = c.name or key, at = c.at or 0, class = c.class } end
  end
  table.sort(out, function(a, b) local x, y = string.lower(a.name), string.lower(b.name); if x ~= y then return x < y end return a.key < b.key end)   -- alphabetisch (stabile Reihenfolge in der Aufklappliste)
  return out
end

-- ---------------------------------------------------------------- Lesen (defensiv)
local function num(v) v = tonumber(v); if v and v == v and v >= 0 and v < 2 ^ 31 then return math.floor(v) end return nil end

local function containerSlots(bag)
  for _, path in ipairs({ "C_Container.GetContainerNumSlots", "GetContainerNumSlots" }) do
    local ok, n = ns.call(path, bag)
    if ok and num(n) then return math.min(num(n), B.MAX_BAG_SLOTS) end
  end
  return 0
end

-- Rueckgabe: link, anzahl, symbol (oder nil, wenn der Platz leer ist)
local function containerItem(bag, slot)
  local ok, info = ns.call("C_Container.GetContainerItemInfo", bag, slot)
  if ok and type(info) == "table" then
    local link = info.hyperlink
    if type(link) ~= "string" then
      local okl, l = ns.call("C_Container.GetContainerItemLink", bag, slot)
      link = okl and l or nil
    end
    if type(link) == "string" then return link, num(info.stackCount) or 1, info.iconFileID end
    return nil
  end
  local ok2, icon, count, _, _, _, _, link = ns.call("GetContainerItemInfo", bag, slot)
  if ok2 and icon then
    if type(link) ~= "string" then
      local okl, l = ns.call("GetContainerItemLink", bag, slot)
      link = okl and l or nil
    end
    if type(link) == "string" then return link, num(count) or 1, icon end
  end
  return nil
end

local function bagIds()
  local nb = ns.api("NUM_BAG_SLOTS"); nb = (type(nb) == "number") and nb or 4
  local nk = ns.api("NUM_BANKBAGSLOTS"); nk = (type(nk) == "number") and nk or 7
  local ids = { -1 }
  for i = 1, nk do ids[#ids + 1] = nb + i end
  return ids
end

local function bagName(id)
  if id == -1 then return "Bankfach" end
  local ok, n = ns.call("GetBagName", id)
  if ok and type(n) == "string" and n ~= "" then return ns.trunc(n, 40) end
  return "Tasche"
end

-- Eigene Bank lesen. Liefert die Anzahl Gegenstaende oder nil, wenn die Bank nicht lesbar ist (dann bleibt der alte Stand).
function B.ScanPersonal()
  local bank, key = B.DB(), B.CharKey()
  if not (bank and key) then return nil end
  if containerSlots(-1) == 0 then return nil end     -- Bank nicht geoeffnet/lesbar: nie mit Leere ueberschreiben
  local containers, total = {}, 0
  for _, id in ipairs(bagIds()) do
    local n = containerSlots(id)
    if n > 0 then
      local items = {}
      for s = 1, n do
        local link, count, icon = containerItem(id, s)
        if link then items[#items + 1] = { s = s, l = ns.trunc(link, 200), n = count, i = icon } end
      end
      total = total + #items
      containers[#containers + 1] = { id = id, name = bagName(id), size = n, items = items }
    end
  end
  local okc, _, cls = ns.call("UnitClass", "player")
  local old = bank.chars[key]
  bank.chars[key] = { name = ns.MyName(), at = ns.now(), containers = containers, class = (okc and type(cls) == "string" and cls ~= "") and cls or (old and old.class) or nil }
  state.personalDirty = false
  B.Heal()
  return total
end

local function guildTabCount()
  local ok, n = ns.call("GetNumGuildBankTabs")
  n = ok and num(n) or 0
  return math.min(n, B.MAX_GUILD_TABS)
end

local function tabInfo(t)
  local ok, name, icon, viewable = ns.call("GetGuildBankTabInfo", t)
  if not ok then return nil end
  return { name = type(name) == "string" and ns.trunc(name, 40) or ("Fach " .. t), icon = icon, viewable = viewable and true or false }
end

function B.ReadMoney()
  local gk, bank = B.GuildKey(), B.DB()
  if not (gk and bank) then return end
  local ok, m = ns.call("GetGuildBankMoney")
  if ok and num(m) then
    bank.guilds[gk] = bank.guilds[gk] or { tabs = {} }
    bank.guilds[gk].money = num(m)
  end
end

-- Ein Gildenbank-Fach aus dem Client-Speicher lesen (das Fach muss vorher abgefragt worden sein)
function B.ReadGuildTab(t)
  local gk, bank = B.GuildKey(), B.DB()
  if not (gk and bank) then return nil end
  local info = tabInfo(t)
  if not (info and info.viewable) then return nil end
  local items = {}
  for s = 1, B.GUILD_SLOTS do
    local okl, link = ns.call("GetGuildBankItemLink", t, s)
    if okl and type(link) == "string" then
      local _, icon, count = ns.call("GetGuildBankItemInfo", t, s)   -- erster Wert = ok-Flag; danach Symbol, Anzahl
      items[#items + 1] = { s = s, l = ns.trunc(link, 200), n = num(count) or 1, i = icon }
    end
  end
  local g = bank.guilds[gk] or { tabs = {} }
  bank.guilds[gk] = g
  g.tabs = g.tabs or {}
  g.at = ns.now()
  local old = g.tabs[t]
  if #items == 0 and old and old.items and #old.items > 0 then
    -- Der Client liefert ein Fach manchmal noch leer, bevor die Daten da sind: einen gespeicherten Inhalt nie sofort mit Leere
    -- ueberschreiben, erst wenn zwei Lesungen hintereinander leer sind (Fach wurde wirklich geleert).
    old.emptyReads = (old.emptyReads or 0) + 1
    if old.emptyReads < 2 then return #old.items end
  end
  g.tabs[t] = { name = info.name, icon = info.icon, at = ns.now(), items = items }
  B.ReadMoney()
  return #items
end

-- ---------------------------------------------------------------- Ereignisse
local function regBagEvents(on)
  local f = ns.frame
  if not f then return end
  local fn = on and f.RegisterEvent or f.UnregisterEvent
  if type(fn) ~= "function" then return end
  for _, ev in ipairs(B.BAG_EVENTS) do pcall(fn, f, ev) end
end

local function guildStep(now)
  local q = state.guildQueue
  if not q then return end
  local t = table.remove(q, 1)
  if not t then state.guildQueue, state.guildWait, state.guildTab = nil, nil, nil; return end
  state.guildTab = t
  ns.call("QueryGuildBankTab", t)
  state.guildWait = now + B.QUERY_WAIT
end

function B.OnEvent(event, arg1)
  B.seen[event] = (B.seen[event] or 0) + 1
  -- Eigene Bank: auch ohne Gilde (Zweitcharaktere); alles zur Gildenbank nur, solange der Charakter in einer Gilde ist
  local personalEv = event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" or event == "BAG_UPDATE" or event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERBANKBAGSLOTS_CHANGED"
  if not personalEv and not ns.Active() then return end
  local now = ns.now()
  if event == "BANKFRAME_OPENED" then
    state.personalOpen = true
    regBagEvents(true)
    state.due = now          -- sofort und danach noch einmal, wenn der Client alles geliefert hat
    state.second = now + 1.5
  elseif event == "BANKFRAME_CLOSED" then
    if state.personalOpen and state.personalDirty then pcall(B.ScanPersonal) end   -- letzte Aenderung (ist der Behaelter nicht mehr lesbar, bleibt der Stand)
    state.personalOpen, state.due, state.second = false, nil, nil
    regBagEvents(false)
  elseif event == "BAG_UPDATE" or event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERBANKBAGSLOTS_CHANGED" then
    if state.personalOpen then state.personalDirty = true; state.due = state.due or (now + B.DEBOUNCE) end
  elseif event == "GUILDBANKFRAME_OPENED" then
    B.OpenGuild(now)
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
    if arg1 == B.GUILD_BANKER_TYPE then B.OpenGuild(now) end
  elseif event == "GUILDBANKFRAME_CLOSED" or (event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" and arg1 == B.GUILD_BANKER_TYPE) then
    state.guildOpen, state.guildQueue, state.guildWait, state.guildTab, state.guildRetry = false, nil, nil, nil, nil
  elseif event == "GUILDBANKBAGSLOTS_CHANGED" then
    if not state.guildOpen then B.OpenGuild(now) end   -- Oeffnen-Ereignis fehlt in diesem Client: die Daten kommen trotzdem
    -- das angezeigte Fach (vom Spieler gewaehlt oder nach Ein-/Auszahlung) sofort uebernehmen
    local ok, cur = ns.call("GetCurrentGuildBankTab")
    cur = ok and num(cur) or nil
    if cur then pcall(B.ReadGuildTab, cur) end   -- immer: die Daten treffen oft erst mit diesem Ereignis ein
    B.ReadMoney()
    if state.guildRetry then B.BuildGuildQueue(now) end
  end
end

-- Gildenbank wurde geoeffnet: lesbare Faecher nacheinander abfragen. Ist die Fachzahl noch 0 (Client liefert sie spaeter), wird bis zu 6 s nachgefasst.
function B.BuildGuildQueue(now)
  local q = {}
  for t = 1, guildTabCount() do
    local info = tabInfo(t)
    if info and info.viewable then q[#q + 1] = t end
  end
  if #q == 0 then
    state.guildRetry = (state.guildRetry or 0) + 1
    if state.guildRetry > 6 then state.guildRetry = nil else state.guildRetryAt = now + 1 end
    return
  end
  state.guildRetry, state.guildRetryAt = nil, nil
  state.guildQueue, state.guildTotal = q, #q
  guildStep(now)
end

function B.OpenGuild(now)
  state.guildOpen = true
  state.guildRetry = 0
  B.ReadMoney()
  B.BuildGuildQueue(now)
end

function B.Tick(now)
  if state.due and now >= state.due then
    state.due = nil
    pcall(B.ScanPersonal)
  end
  if state.second and now >= state.second then
    state.second = nil
    if state.personalOpen then pcall(B.ScanPersonal) end
  end
  if state.guildOpen and state.guildRetry and state.guildRetryAt and now >= state.guildRetryAt then
    state.guildRetryAt = nil
    B.BuildGuildQueue(now)
  end
  -- Fallback: kommt kein Oeffnen-Ereignis, aber das Gildenbank-Fenster ist sichtbar, gilt sie als geoeffnet
  if ns.Active() and not state.guildOpen and (not state.poll or now >= state.poll) then
    state.poll = now + 1
    local fr = _G and _G.GuildBankFrame
    if type(fr) == "table" and type(fr.IsShown) == "function" then
      local ok, shown = pcall(fr.IsShown, fr)
      if ok and shown then B.seen.poll = (B.seen.poll or 0) + 1; B.OpenGuild(now) end
    end
  end
  if state.retryTab and state.retryAt and now >= state.retryAt then
    local t, n = state.retryTab, state.retryN or 1
    state.retryTab, state.retryAt = nil, nil
    if state.guildOpen then
      ns.call("QueryGuildBankTab", t)
      local ok, got = pcall(B.ReadGuildTab, t)
      if ok and got == 0 and n < 3 then state.retryTab, state.retryAt, state.retryN = t, now + 2, n + 1 end
    end
  end
  if state.guildWait and now >= state.guildWait then
    local t = state.guildTab
    state.guildWait = nil
    if t then
      local ok, n = pcall(B.ReadGuildTab, t)
      if ok and n == 0 and state.guildOpen then state.retryTab, state.retryAt, state.retryN = t, now + 2, 1 end   -- leer gelesen: Daten kommen evtl. spaeter
    end
    guildStep(now)
  end
end

-- Fortschritt der Gildenbank-Abfrage fuer die Anzeige: "Fach 2 von 5" oder nil
function B.Progress()
  if state.guildOpen and state.guildTab and (state.guildTotal or 0) > 0 then
    local left = #(state.guildQueue or {})
    local done = state.guildTotal - left
    if left == 0 and not state.guildWait then return nil end
    return "Fach " .. math.min(done, state.guildTotal) .. " von " .. state.guildTotal
  end
  return nil
end

-- Diagnose fuer /gh bankdebug: welche Funktionen/Ereignisse gibt es im Client?
function B.Debug()
  local lines = {}
  for _, fn in ipairs({ "GetNumGuildBankTabs", "GetGuildBankTabInfo", "QueryGuildBankTab", "GetGuildBankItemLink", "GetGuildBankItemInfo", "GetCurrentGuildBankTab", "GetGuildBankMoney" }) do
    local ok, a, b, c = ns.call(fn, 1, 1)
    lines[#lines + 1] = fn .. ": " .. (ns.api(fn) and "vorhanden" or "FEHLT") .. (ok and (" -> " .. tostring(a) .. ", " .. tostring(b) .. ", " .. tostring(c)) or "")
  end
  local ev = {}
  for _, e in ipairs(B.EVENT_LIST) do ev[#ev + 1] = e .. "=" .. (B.seen[e] or 0) end
  lines[#lines + 1] = "Ereignisse: " .. table.concat(ev, ", ") .. ", Fenster-Erkennung=" .. (B.seen.poll or 0)
  lines[#lines + 1] = "GuildBankFrame: " .. type(_G and _G.GuildBankFrame) .. ", Gildenbank offen: " .. tostring(state.guildOpen == true) .. ", Gilde: " .. tostring(B.GuildKey())
  local bank = B.DB()
  local parts = {}
  for gname, g in pairs(bank and bank.guilds or {}) do
    local tabs = {}
    for t, tb in pairs(g.tabs or {}) do tabs[#tabs + 1] = t .. "=" .. #(tb.items or {}) end
    table.sort(tabs)
    parts[#parts + 1] = tostring(gname) .. " [" .. table.concat(tabs, ",") .. "]"
  end
  lines[#lines + 1] = "Gespeichert: " .. (#parts > 0 and table.concat(parts, "; ") or "nichts") .. " | zuletzt bekannte Gilde: " .. tostring(bank and bank.lastGuild)
  return lines
end

function B.IsOpen() return state.personalOpen == true, state.guildOpen == true end

-- ---------------------------------------------------------------- Auswertung fuer die Anzeige
function B.LinkColor(link)
  local h = type(link) == "string" and string.match(link, "|c%x%x(%x%x%x%x%x%x)")
  if not h then return nil end
  return { tonumber(string.sub(h, 1, 2), 16) / 255, tonumber(string.sub(h, 3, 4), 16) / 255, tonumber(string.sub(h, 5, 6), 16) / 255 }
end

function B.LinkName(link)
  return type(link) == "string" and string.match(link, "%[(.-)%]") or nil
end

-- Quelle: kind "personal" (Charakter charKey, sonst der aktuelle) oder "guild" (aktuelle Gilde).
-- Rueckgabe { containers = { { id, name, items } }, at, money, title } oder nil, wenn noch nichts gespeichert ist.
function B.Source(kind, charKey)
  local bank = B.DB()
  if not bank then return nil end
  if kind == "guild" then
    local g = bank.guilds[B.GuildKey() or ""]
    if not g then return nil end
    local list = {}
    for t = 1, B.MAX_GUILD_TABS do
      local tb = g.tabs and g.tabs[t]
      if tb then list[#list + 1] = { id = t, name = tb.name or ("Fach " .. t), items = tb.items or {}, at = tb.at } end
    end
    return { containers = list, at = g.at, money = g.money, title = B.GuildKey() }
  end
  if charKey == "*" then   -- alle Charaktere: je Charakter ein "Behaelter" (id = Schluessel), Gegenstaende tragen "Charakter - Fach"
    local list, at = {}, nil
    for _, ch in ipairs(B.Chars()) do
      local c = bank.chars[ch.key]
      local items = {}
      for _, cont in ipairs(c.containers or {}) do
        for _, it in ipairs(cont.items or {}) do
          items[#items + 1] = { l = it.l, n = it.n, i = it.i, s = it.s, wh = (c.name or ch.key) .. " – " .. (cont.name or "?") }
        end
      end
      list[#list + 1] = { id = ch.key, name = c.name or ch.key, items = items, class = c.class }
      if c.at and (not at or c.at > at) then at = c.at end
    end
    return { containers = list, at = at, title = "alle Charaktere", all = true }
  end
  B.FillClass()
  local key = charKey or B.CharKey()
  local c = key and bank.chars[key]
  if not c then return nil end
  return { containers = c.containers or {}, at = c.at, title = c.name or key, key = key, class = c.class }
end

-- Flache Liste { link, n, icon, where, name } (optional ein Behaelter, Suchtext)
function B.Items(src, containerId, query)
  local out = {}
  if not src then return out end
  query = (type(query) == "string" and query ~= "") and string.lower(query) or nil
  for _, c in ipairs(src.containers) do
    if containerId == nil or c.id == containerId then
      for _, it in ipairs(c.items) do
        local nm = B.LinkName(it.l)
        if not query or (nm and string.find(string.lower(nm), query, 1, true)) then
          out[#out + 1] = { link = it.l, n = it.n or 1, icon = it.i, where = it.wh or c.name, name = nm }
        end
      end
    end
  end
  return out
end
