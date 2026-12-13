-- Wuerfel-Uebersicht (Bedarf/Gier): sammelt die Loot-Roll-Zeilen aus dem Chat (wer hat fuer welchen Gegenstand was gewaehlt,
-- welcher Wurf) und zeigt sie als Zusatzzeilen im Tooltip der Blizzard-Wuerfelfenster (Maus ueber Bedarf/Gier/Passen
-- oder das Gegenstandssymbol). Rein lokal, nichts wird gespeichert oder gesendet.
-- UNVERIFIED im Forever-Client: Chat-Ereignis der Roll-Zeilen (Kandidaten CHAT_MSG_LOOT/SYSTEM), Global-Strings LOOT_ROLL_*,
-- Frames GroupLootFrame1-4 samt Schaltflaechen, GetLootRollItemLink, Ereignis START_LOOT_ROLL.
local _, ns = ...

local R = {}
ns.Rolls = R

R.MAX_ITEMS = 12
R.MAX_PLAYERS = 40
R.EVENTS = { CHAT_MSG_LOOT = true, CHAT_MSG_SYSTEM = true }
R.CHOICE_LABEL = { need = "Bedarf", greed = "Gier", pass = "Gepasst" }
R.CHOICE_COLOR = { need = "ff5fd06a", greed = "ffffd24a", pass = "ff9a9a9a" }
R.CHOICE_ORDER = { "need", "greed", "pass" }   -- Entzaubern gibt es im Forever-Client nicht
R.CHOICE_LABEL.open, R.CHOICE_COLOR.open = "Offen", "ff7fa6d6"
R.CHOICE_ICON = { need = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", greed = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
                  pass = "Interface\\Buttons\\UI-GroupLoot-Pass-Up" }
local LIST_ORDER = { "need", "greed", "pass", "open" }   -- Anzeige inkl. "noch nicht entschieden" (nur aus C_LootHistory)

-- { Global-String, Art, selbst?, Wurf?, Gewinner?, alle gepasst? }
local SPECS = {
  { "LOOT_ROLL_NEED", "need" }, { "LOOT_ROLL_GREED", "greed" },
  { "LOOT_ROLL_PASSED", "pass" }, { "LOOT_ROLL_PASSED_AUTO", "pass" }, { "LOOT_ROLL_PASSED_AUTO_FEMALE", "pass" },
  { "LOOT_ROLL_NEED_SELF", "need", true }, { "LOOT_ROLL_GREED_SELF", "greed", true },
  { "LOOT_ROLL_PASSED_SELF", "pass", true },
  { "LOOT_ROLL_PASSED_SELF_AUTO", "pass", true },
  { "LOOT_ROLL_ROLLED_NEED", "need", false, true }, { "LOOT_ROLL_ROLLED_GREED", "greed", false, true },
  { "LOOT_ROLL_WON", nil, false, false, true }, { "LOOT_ROLL_YOU_WON", nil, true, false, true },
  { "LOOT_ROLL_ALL_PASSED", nil, false, false, false, true },
}
-- Fallback, falls die Global-Strings fehlen (deutsch/englisch, Wortlaut unverified)
local FALLBACK = {
  LOOT_ROLL_NEED = "%s hat für %s Bedarf gewählt.", LOOT_ROLL_GREED = "%s hat für %s Gier gewählt.",
  LOOT_ROLL_PASSED = "%s hat für %s gepasst.",
  LOOT_ROLL_NEED_SELF = "Ihr habt für %s Bedarf gewählt.", LOOT_ROLL_GREED_SELF = "Ihr habt für %s Gier gewählt.",
  LOOT_ROLL_PASSED_SELF = "Ihr habt für %s gepasst.", LOOT_ROLL_WON = "%s hat %s gewonnen.",
  LOOT_ROLL_YOU_WON = "Ihr habt %s gewonnen.",
}
local EN_FALLBACK = {
  LOOT_ROLL_NEED = "%s has selected Need for: %s", LOOT_ROLL_GREED = "%s has selected Greed for: %s",
  LOOT_ROLL_PASSED = "%s passed on: %s",
  LOOT_ROLL_NEED_SELF = "You have selected Need for: %s", LOOT_ROLL_GREED_SELF = "You have selected Greed for: %s",
  LOOT_ROLL_PASSED_SELF = "You passed on: %s", LOOT_ROLL_WON = "%s won: %s", LOOT_ROLL_YOU_WON = "You won: %s",
  LOOT_ROLL_ROLLED_NEED = "Need Roll - %d for %s by %s", LOOT_ROLL_ROLLED_GREED = "Greed Roll - %d for %s by %s",
}

local function S() return ns.state end

local function esc(s) return (string.gsub(s, "([%(%)%.%%%+%-%*%?%[%^%$%]])", "%%%1")) end

-- "%s hat ... %d" -> Lua-Muster + Liste der Platzhalter (auch "%1$s")
local function compile(g)
  if type(g) ~= "string" then return nil end
  local caps, pat, pos = {}, "", 1
  while true do
    local s, e, posn, typ = string.find(g, "%%(%d*)%$?([sd])", pos)
    if not s then pat = pat .. esc(string.sub(g, pos)); break end
    pat = pat .. esc(string.sub(g, pos, s - 1)) .. (typ == "d" and "(%d+)" or "(.-)")
    caps[#caps + 1] = { typ = typ, idx = tonumber(posn) }
    pos = e + 1
  end
  if #caps == 0 then return nil end
  return "^" .. pat .. "$", caps
end

function R.Patterns()
  if R.patterns then return R.patterns end
  local list = {}
  local seen = {}
  local function add(spec, g)
    local pat, caps = compile(g)
    if pat and not seen[spec[1] .. pat] then
      seen[spec[1] .. pat] = true
      list[#list + 1] = { pat = pat, caps = caps, kind = spec[2], self = spec[3], roll = spec[4], won = spec[5], allpassed = spec[6] }
    end
  end
  for _, spec in ipairs(SPECS) do
    add(spec, ns.api(spec[1]))
    add(spec, FALLBACK[spec[1]])
    add(spec, EN_FALLBACK[spec[1]])
  end
  R.patterns = list
  return list
end

local function isItem(s)
  return type(s) == "string" and (string.find(s, "|H", 1, true) ~= nil or string.find(s, "^|c") ~= nil or string.find(s, "^%[.*%]$") ~= nil)
end

-- Wortlaut aus dem echten Client (Chat-Screenshot 2026-11-21): "X hat für [Item] Gier ausgewählt", 'Ihr habt "Gier" ausgewählt für: [Item]',
-- "Wurf für eigenen Bedarf: 57 für [Item] von X", "Gewonnen von X: [Item]", "X bekommt Beute: [Item]."
local function kindOf(word)
  word = string.lower(tostring(word or ""))
  if string.find(word, "bedarf", 1, true) then return "need" end
  if string.find(word, "gier", 1, true) then return "greed" end
  if string.find(word, "pass", 1, true) then return "pass" end
  return nil
end
local function stripDot(x) return (string.gsub(x, "%.$", "")) end
local EXTRA = {
  { "^(.-) hat für (.+) (%a+) ausgewählt%.?$", function(a, b, c) return { player = a, item = b, kind = kindOf(c) } end },
  { "^Ihr habt \"(.-)\" ausgewählt für: (.+)$", function(a, b) return { self = true, item = stripDot(b), kind = kindOf(a) } end },
  { "^Wurf für (.-): (%d+) für (.+) von (.+)$", function(a, b, c, d) return { kind = kindOf(a), roll = tonumber(b), item = c, player = d } end },
  { "^Gewonnen von (.-): (.+)$", function(a, b) return { won = true, player = a, item = stripDot(b) } end },
  -- "X bekommt Beute" ist die Meldung fuer JEDES Looten (auch ohne Wurf, z. B. ein gruener Gegenstand): nur ein bereits laufender Wurf wird damit beendet
  { "^(.-) bekommt Beute: (.+)$", function(a, b) return { won = true, loot = true, player = a, item = stripDot(b) } end },
  { "^(.-) hat für (.+) gepasst%.?$", function(a, b) return { player = a, item = b, kind = "pass" } end },
  { "^(.-) hat bei (.+) gepasst%.?$", function(a, b) return { player = a, item = b, kind = "pass" } end },
  { "^Alle haben auf (.+) gepasst%.?$", function(a) return { item = a, allpassed = true } end },
}

local function normalize(text)
  text = string.gsub(text, "^%[Beute%]:%s*", "")
  text = string.gsub(text, "|Hplayer:[^|]*|h%[?([^|%]]*)%]?|h", "%1")
  return text
end

local function myName() return ns.MyName() or "Du" end

-- Zeile -> { kind, player, item, roll, won, allpassed } oder nil
function R.Parse(text)
  if type(text) ~= "string" or text == "" then return nil end
  text = normalize(text)
  for _, p in ipairs(R.Patterns()) do
    local caps = { string.match(text, p.pat) }
    if caps[1] ~= nil then
      local vals, roll = {}, nil
      for i, c in ipairs(p.caps) do
        local v = caps[i]
        if c.typ == "d" then roll = tonumber(v) else vals[#vals + 1] = v end
      end
      local item, player
      for _, v in ipairs(vals) do
        if not item and isItem(v) then item = v elseif not player then player = v end
      end
      if not item then   -- kein Link erkennbar: Reihenfolge wie im englischen Original
        if p.roll then item, player = vals[1], vals[2] else
          if p.self or p.allpassed then item = vals[1] else player, item = vals[1], vals[2] end
        end
      end
      if p.self then player = player or myName() end
      if item then return { kind = p.kind, player = player, item = item, roll = roll, won = p.won, allpassed = p.allpassed, self = p.self } end
    end
  end
  for _, e in ipairs(EXTRA) do
    local caps = { string.match(text, e[1]) }
    if caps[1] ~= nil then
      local r = e[2]((unpack or table.unpack)(caps))
      if r and r.item and (r.kind or r.won or r.allpassed) then
        if r.self then r.player = myName() end
        return r
      end
    end
  end
  return nil
end

local function itemKey(link)
  if type(link) ~= "string" then return nil end
  return string.match(link, "|h%[(.-)%]|h") or string.match(link, "%[(.-)%]") or link
end
R.ItemKey = itemKey

-- Qualitaeten, die verfolgt werden (Feed und Verlauf): Gruen, Blau, Episch (Lila), Legendaer (Orange)
R.ROLL_SECONDS = 60   -- angenommene Dauer eines Wurfs fuer den Balken (UNVERIFIED)
local QUALITY_COLOR = { [2] = { 0.118, 1, 0 }, [3] = { 0, 0.439, 0.867 }, [4] = { 0.639, 0.208, 0.933 }, [5] = { 1, 0.5, 0 } }
local HEX_QUALITY = { ["9d9d9d"] = 0, ["ffffff"] = 1, ["1eff00"] = 2, ["0070dd"] = 3, ["a335ee"] = 4, ["ff8000"] = 5 }
function R.QualityColor(q) return q and QUALITY_COLOR[q] or nil end

-- Gegenstandsdaten: im Forever-Client liefert C_Item.GetItemInfo (Test-Addon belegt: GetItemInfo allein nicht), sonst GetItemInfo.
-- Rueckgabe { name, link, quality, icon } oder nil, wenn der Client den Gegenstand (noch) nicht kennt.
function R.ItemInfo(x)
  if x == nil then return nil end
  for _, path in ipairs({ "C_Item.GetItemInfo", "GetItemInfo" }) do
    local ok, name, link, quality, _, _, _, _, _, _, icon = ns.call(path, x)
    if ok and type(name) == "string" then
      if icon == nil then
        local ok2, t = ns.call("C_Item.GetItemIconByID", tonumber(x) or 0)
        if ok2 then icon = t end
      end
      return { name = name, link = link, quality = tonumber(quality), icon = icon }
    end
  end
  local id = tonumber(x) or (type(x) == "string" and tonumber(string.match(x, "item:(%d+)"))) or nil
  if id then
    for _, path in ipairs({ "C_Item.GetItemIconByID", "GetItemIcon" }) do
      local ok, t = ns.call(path, id)
      if ok and t then return { icon = t } end
    end
  end
  return nil
end

-- Qualitaet eines Eintrags: aus der Linkfarbe, sonst GetItemInfo (unverified); nil = unbekannt. Ergebnis wird gemerkt.
function R.Quality(it)
  if type(it) ~= "table" then return nil end
  if it.quality then return it.quality end
  local q
  if type(it.link) == "string" then
    local hex = string.match(it.link, "|c%x%x(%x%x%x%x%x%x)")
    q = hex and HEX_QUALITY[string.lower(hex)]
  end
  if q == nil and (it.link or it.id) then
    local info = R.ItemInfo(it.link or it.id)
    if info and info.quality then q = info.quality end
  end
  if q then it.quality = q end
  return q
end

-- Nur Gruen bis Legendaer; unbekannte Qualitaet wird nicht ausgeblendet
function R.Tracked(it)
  local q = R.Quality(it)
  return q == nil or (q >= 2 and q <= 5)
end

function R.Reset() R.histSeen = nil; S().rolls = { items = {}, diag = { lines = 0, event = nil, hooks = 0 } } end
local function store()
  local st = S()
  if not st.rolls then R.Reset() end
  return st.rolls
end
function R.Items() return store().items end

-- rollID: ein laufender Wurf bekommt einen eigenen Eintrag, wenn der offene Eintrag schon zu einem anderen Wurf gehoert
-- (derselbe Gegenstand zweimal gleichzeitig)
local function entry(link, rollID)
  local st = store()
  local key = itemKey(link)
  if not key then return nil end
  for i = #st.items, 1, -1 do
    local it = st.items[i]
    if it.key == key then
      if not it.done and not (rollID and it.rollID and it.rollID ~= rollID) then return it end
      if it.done then break end   -- bereits abgeschlossener Wurf: neuer Eintrag (gleicher Gegenstand erneut)
    end
  end
  local it = { key = key, link = link, players = {}, order = {}, at = ns.now() }
  st.items[#st.items + 1] = it
  while #st.items > R.MAX_ITEMS do   -- aeltesten ABGESCHLOSSENEN Eintrag verwerfen, laufende Wuerfe (rollID) bleiben
    local drop
    for i, x in ipairs(st.items) do if not x.rollID and x ~= it then drop = i; break end end
    if not drop then break end
    table.remove(st.items, drop)
  end
  return it
end

local function setPlayer(it, player, kind, roll)
  if type(player) ~= "string" or player == "" or not kind then return end
  local p = it.players[player]
  if not p then
    if #it.order >= R.MAX_PLAYERS then return end
    p = {}
    it.players[player] = p
    it.order[#it.order + 1] = player
  end
  p.choice = kind
  if roll then
    p.roll = roll
    if (roll == 1 or roll == 100) and R.IsMe(player) and ns.Hud and ns.Hud.RollSound then pcall(ns.Hud.RollSound, it, roll) end
  end
end

-- bin ich das (Name ohne Realm)?
function R.IsMe(name)
  if type(name) ~= "string" then return false end
  local me = ns.MyName()
  if not me then return name == "Du" end
  return (string.match(name, "^([^%-]+)") or name) == me or name == "Du"
end

function R.Feed(text, event)
  if R.histSeen then return false end   -- Beuteverlauf des Clients liefert die Wuerfe: Chat nicht doppelt auswerten
  local r = R.Parse(text)
  local d = store().diag
  if not r then
    if type(text) == "string" and (string.find(text, "Beute", 1, true) or string.find(text, "Bedarf", 1, true) or string.find(text, "Gier", 1, true) or string.find(text, "Wurf", 1, true)) then
      d.unmatched = d.unmatched or {}
      d.unmatched[#d.unmatched + 1] = string.sub(text, 1, 160)
      while #d.unmatched > 5 do table.remove(d.unmatched, 1) end
    end
    return false
  end
  if r.loot then   -- reine Beute-Meldung: nur einen offenen Wurf dieses Gegenstands beenden, nie eine Karte neu anlegen
    local key = itemKey(r.item)
    local open
    for i = #store().items, 1, -1 do
      local x = store().items[i]
      if x.key == key and not x.done and (x.rollID or #x.order > 0) then open = x; break end
    end
    if not open then return false end
  end
  d.lines = d.lines + 1
  d.event = event or d.event
  local it = entry(r.item)
  if not it then return false end
  if r.allpassed then it.done, it.allpassed = true, true
  elseif r.won then it.winner, it.done = r.player or myName(), true
  else setPlayer(it, r.player, r.kind, r.roll) end
  if it.done then R.SafeArchive(it) end
  R.HudUpdate(it)
  return true
end

-- ---------------------------------------------------------------- Verlauf (GuildHorizonDB.roll_history, nicht im Snapshot)
R.MAX_HISTORY = 300

function R.HistoryOn()
  local set = GuildHorizonDB and GuildHorizonDB.settings
  return not (set and set.roll_history == false)
end

-- Kleines Wuerfel-Protokoll (letzte 80 Zeilen, GuildHorizonDB.roll_log) zur Fehlersuche im SavedVariables-File; keine Namen anderer Spieler.
R.LOG_MAX = 80
function R.Log(msg)
  if type(GuildHorizonDB) ~= "table" then return end
  local l = GuildHorizonDB.roll_log
  if type(l) ~= "table" then l = {}; GuildHorizonDB.roll_log = l end
  l[#l + 1] = tostring(ns.now() or 0) .. " " .. tostring(msg)   -- Unix-Zeit
  while #l > R.LOG_MAX do table.remove(l, 1) end
end

function R.SafeArchive(it)
  local ok, err = pcall(R.Archive, it)
  if not ok then R.Log("Archivfehler: " .. tostring(err)) end
end

function R.Archive(it)
  if it.archived or not R.HistoryOn() or type(GuildHorizonDB) ~= "table" or not R.Tracked(it) then return end
  it.archived = true
  if type(GuildHorizonDB.roll_history) ~= "table" then GuildHorizonDB.roll_history = {} end
  local cur = R.CurrentSession() or R.NewSession("other", "Unterwegs")   -- ohne erkannte Gruppe/Instanz: eigene Sitzung, damit nichts verloren geht
  local h = GuildHorizonDB.roll_history   -- erst nach NewSession lesen (kann aeltere Sitzungen samt Wuerfen entfernen)
  local players, order = {}, {}
  for i, n in ipairs(it.order) do
    local p = it.players[n]
    players[n] = { choice = p.choice, roll = p.roll }
    order[i] = n
  end
  h[#h + 1] = { session = cur and cur.id or nil, at = it.at or ns.now(), done = ns.now(), key = it.key, link = it.link, id = it.id, icon = it.icon, quality = R.Quality(it), winner = it.winner, allpassed = it.allpassed,
                players = players, order = order, me = myName() }
  while #h > R.MAX_HISTORY do table.remove(h, 1) end
end

function R.History()
  return (GuildHorizonDB and type(GuildHorizonDB.roll_history) == "table") and GuildHorizonDB.roll_history or {}
end

-- ---------------------------------------------------------------- Sitzungen
-- Ein neuer Verlauf ("Sitzung") beginnt beim Betreten einer Instanz und beim Beitritt zu einer Gruppe. Gespeichert werden die
-- letzten R.MAX_SESSIONS Sitzungen (GuildHorizonDB.roll_sessions, aelteste zuerst); aeltere fallen samt ihren Wuerfen weg.
-- Eintraege ohne Sitzung (vor 0.30.0) gehoeren zur Pseudo-Sitzung 0 "Aelterer Verlauf". Alle Gruppen-/Instanz-APIs sind UNVERIFIED.
R.MAX_SESSIONS = 5

local function sessList()
  if type(GuildHorizonDB) ~= "table" then return {} end
  if type(GuildHorizonDB.roll_sessions) ~= "table" then GuildHorizonDB.roll_sessions = {} end
  return GuildHorizonDB.roll_sessions
end

function R.Sessions() return sessList() end

function R.SessionById(id)
  for _, x in ipairs(sessList()) do if x.id == id then return x end end
  return nil
end

function R.CurrentSession()
  local id = type(GuildHorizonDB) == "table" and GuildHorizonDB.roll_session_cur or nil
  local x = id and R.SessionById(id) or nil
  if x and not x.ended then return x end
  return nil
end

function R.NewSession(kind, label, instKey)
  if type(GuildHorizonDB) ~= "table" or not R.HistoryOn() then return nil end
  local list = sessList()
  local cur = R.CurrentSession()
  if cur then cur.ended = ns.now() end
  local maxid = 0
  for _, x in ipairs(list) do if x.id > maxid then maxid = x.id end end
  local x = { id = maxid + 1, at = ns.now(), kind = kind, label = ns.trunc(label or "Gruppe", 40), instKey = instKey }
  list[#list + 1] = x
  GuildHorizonDB.roll_session_cur = x.id
  while #list > R.MAX_SESSIONS do
    local old = table.remove(list, 1)
    local h, keep = R.History(), {}
    for _, e in ipairs(h) do if e.session ~= old.id then keep[#keep + 1] = e end end
    GuildHorizonDB.roll_history = keep
  end
  return x
end

function R.EndSession()
  local cur = R.CurrentSession()
  if cur then cur.ended = ns.now() end
  if type(GuildHorizonDB) == "table" then GuildHorizonDB.roll_session_cur = nil end
end

-- Wuerfe einer Sitzung (aelteste zuerst); id 0 = Eintraege ohne Sitzung
function R.SessionEntries(id)
  local out = {}
  for _, e in ipairs(R.History()) do
    if (e.session or 0) == id then out[#out + 1] = e end
  end
  return out
end

-- Neueste Sitzung (ausser der aktiven), die Wuerfe enthaelt; sonst aelterer Verlauf (0); sonst nil
function R.LatestSessionId()
  local list = sessList()
  local cur = R.CurrentSession()
  for i = #list, 1, -1 do
    if not (cur and cur.id == list[i].id) and #R.SessionEntries(list[i].id) > 0 then return list[i].id end
  end
  if R.LegacyCount() > 0 then return 0 end
  return nil
end

function R.LegacyCount()
  local n = 0
  for _, e in ipairs(R.History()) do if not e.session then n = n + 1 end end
  return n
end

function R.SessionExists(id)
  if id == 0 then return R.LegacyCount() > 0 end
  return R.SessionById(id) ~= nil
end

-- Zustand der Gruppe/Instanz: inGroup (true/false/nil = nicht ermittelbar), instKey, instName
function R.GroupState()
  local inGroup
  local ok, v = ns.call("IsInGroup")
  if ok and v ~= nil then inGroup = v and true or false
  else
    for _, fn in ipairs({ "GetNumGroupMembers", "GetNumRaidMembers", "GetNumPartyMembers" }) do
      local ok2, n = ns.call(fn)
      if ok2 and type(n) == "number" then
        inGroup = (fn == "GetNumPartyMembers") and n > 0 or n > 1
        if fn == "GetNumRaidMembers" and n > 0 then inGroup = true end
        break
      end
    end
  end
  local instKey, instName
  local ok3, inst, typ = ns.call("IsInInstance")
  if ok3 and inst and (typ == nil or typ == "party" or typ == "raid" or typ == "scenario") then
    local ok4, name, _, _, _, _, _, _, id = ns.call("GetInstanceInfo")
    instName = ok4 and type(name) == "string" and name ~= "" and name or "Instanz"
    instKey = (ok4 and id) and tostring(id) or instName
  end
  return inGroup, instKey, instName
end

-- Bei Gruppen-/Zonenwechsel: neue Sitzung anlegen bzw. beenden
function R.CheckSession(reason)
  if type(GuildHorizonDB) ~= "table" or not R.HistoryOn() then return end
  local inGroup, instKey, instName = R.GroupState()
  local cur = R.CurrentSession()
  local was = R.wasGroup
  if instKey and (not cur or cur.instKey ~= instKey) then
    R.NewSession("instance", instName, instKey)
  elseif inGroup and (not cur or was == false) then
    R.NewSession("group", "Gruppe", nil)
  elseif cur and inGroup == false and not instKey then
    R.EndSession()
  end
  if inGroup ~= nil then R.wasGroup = inGroup end
end

function R.ClearHistory()
  if type(GuildHorizonDB) ~= "table" then return end
  GuildHorizonDB.roll_history = {}
  local cur = R.CurrentSession()
  GuildHorizonDB.roll_sessions = cur and { cur } or {}
  if not cur then GuildHorizonDB.roll_session_cur = nil end
end

-- Kennzahlen: Anzahl, von dir gewonnen, Gewinner-Rangliste
function R.Stats(list)
  local h = list or R.History()
  local me = myName()
  local st = { total = #h, mine = 0, passed = 0, wins = {}, last = h[#h] and h[#h].done or nil }
  for _, e in ipairs(h) do
    if e.allpassed then st.passed = st.passed + 1 end
    if e.winner then
      st.wins[e.winner] = (st.wins[e.winner] or 0) + 1
      if e.winner == me or e.winner == e.me then st.mine = st.mine + 1 end
    end
  end
  local best, bn = nil, 0
  for n, c in pairs(st.wins) do if c > bn or (c == bn and best and n < best) then best, bn = n, c end end
  st.top, st.topCount = best, bn
  return st
end

-- Karte im Feed aktualisieren; Fehler werden protokolliert (ns.Fail), nicht verschluckt
function R.HudUpdate(it)
  if not ns.Hud then return end
  local ok, err = pcall(ns.Hud.RollUpdate, it)
  if not ok then ns.Fail("Wuerfel-Feed", err) end
end

-- Spielername in Klassenfarbe (RAID_CLASS_COLORS), sonst unveraendert
-- Klasse eines Spielers im Raid/der Gruppe (UnitClass, unverified); Ergebnis wird gemerkt
local classCache = {}
function R.ClassFor(name)
  if type(name) ~= "string" then return nil end
  if classCache[name] then return classCache[name] end
  local function tryUnit(u)
    local okn, n = ns.call("UnitName", u)
    if okn and n == name then
      local okc, _, file = ns.call("UnitClass", u)
      if okc and type(file) == "string" then classCache[name] = file; return file end
    end
  end
  local f = tryUnit("player")
  if f then return f end
  for i = 1, 4 do f = tryUnit("party" .. i); if f then return f end end
  for i = 1, 40 do f = tryUnit("raid" .. i); if f then return f end end
  return nil
end
function R.ClearClassCache() classCache = {} end

function R.Me() return myName() end

function R.ClassName(name, class)
  class = class or R.ClassFor(name)
  local tbl = class and ns.api("RAID_CLASS_COLORS")
  local c = type(tbl) == "table" and tbl[class]
  if type(c) == "table" and c.r then
    return string.format("|cff%02x%02x%02x%s|r", c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5, name)
  end
  return name
end

-- ---------------------------------------------------------------- Beuteverlauf des Clients (C_LootHistory)
-- Im Test-Addon belegt: Ereignisse LOOT_HISTORY_UPDATE_DROP/_ENCOUNTER, C_LootHistory.GetSortedInfoForDrop(enc, key) mit
-- itemHyperlink, allPassed, rollInfos[{ state, playerName, playerClass, roll, isWinner }]; state 0/1 Bedarf, 2/3 Gier, 4 offen, 5 Pass.
local STATE_KIND = { [0] = "need", [1] = "need", [2] = "greed", [3] = "greed", [4] = "open", [5] = "pass" }

local function openEntryFor(link)
  local st = store()
  local key = itemKey(link)
  for i = #st.items, 1, -1 do
    local it = st.items[i]
    if it.key == key and not it.done and not it.histKey then return it end
  end
  return nil
end

-- allowNew: unbekannte Beute neu anlegen (nur fuer das Einzel-Ereignis), sonst nur bekannte/offene Wuerfe aktualisieren
function R.FromHistory(encID, listKey, allowNew)
  local ok, d = ns.call("C_LootHistory.GetSortedInfoForDrop", encID, listKey)
  if not ok or type(d) ~= "table" or type(d.itemHyperlink) ~= "string" then return false end
  local hk = tostring(encID) .. ":" .. tostring(listKey)
  local st = store()
  local it
  for i = #st.items, 1, -1 do if st.items[i].histKey == hk then it = st.items[i]; break end end
  -- Ist der Drop schon entschieden (Gewinner oder alle gepasst)?
  local finished = d.allPassed and true or false
  for _, ri in ipairs(type(d.rollInfos) == "table" and d.rollInfos or {}) do if ri.isWinner then finished = true end end
  if not it then
    -- Ein NEUER Bezug (noch ohne Verlaufsschluessel) darf nur auf einen unentschiedenen Drop zeigen. Faellt derselbe Gegenstand
    -- wiederholt, steht der Beuteverlauf voller alter, entschiedener Drops gleichen Namens; der laufende Wurf wuerde sonst an einen
    -- davon geraten und sofort als "beendet" gelten (Knoepfe tot, Karte nach Sekunden weg).
    if finished then
      local key = itemKey(d.itemHyperlink)
      local live, other = false, false
      for i = #st.items, 1, -1 do
        local x = st.items[i]
        if x.key == key and not x.histKey and not x.archived then
          if x.rollID then live = true else other = true end
        end
      end
      if live and not other then return false end   -- nur laufende Wuerfe dieses Gegenstands offen: alten Drop ignorieren
    end
    it = openEntryFor(d.itemHyperlink)
    if not it then   -- vorher per Chat abgeschlossener Eintrag desselben Gegenstands (frisch, ohne Verlaufsschluessel): uebernehmen
      local key = itemKey(d.itemHyperlink)
      for i = #st.items, 1, -1 do
        local x = st.items[i]
        if x.key == key and not x.histKey and not x.archived and (ns.now() - (x.at or 0)) < 180 then it = x; it.done = nil; it.winner = nil; break end
      end
    end
    if not it and allowNew then
      -- Ein schon entschiedener Drop ohne jede Wurf-Wahl (Bedarf/Gier/Passen) ist kein Wurf, sondern direkt gelooteter Gegenstand: ignorieren
      if finished then
        local real = false
        for _, ri in ipairs(type(d.rollInfos) == "table" and d.rollInfos or {}) do
          local k = STATE_KIND[ri.state]
          if k == "need" or k == "greed" or k == "pass" then real = true; break end
        end
        if not real and not d.allPassed then return false end
      end
      it = entry(d.itemHyperlink)
    end
    if not it then return false end
    it.histKey = hk
  end
  if it.done and it.archived then return false end
  it.link = d.itemHyperlink
  local players, order, winner = {}, {}, nil
  for _, ri in ipairs(type(d.rollInfos) == "table" and d.rollInfos or {}) do
    local n = ri.playerName
    if type(n) == "string" and n ~= "" and #order < R.MAX_PLAYERS then
      local rv = tonumber(ri.roll)   -- gueltig nur 1-100 (der Client liefert fuer "noch nicht gewuerfelt" Platzhalterwerte)
      players[n] = { choice = STATE_KIND[ri.state] or "open", roll = (rv and rv >= 1 and rv <= 100) and rv or nil, class = ri.playerClass }
      order[#order + 1] = n
      if ri.isWinner then winner = n end
    end
  end
  it.players, it.order = players, order
  for n, p in pairs(players) do
    if (p.roll == 1 or p.roll == 100) and R.IsMe(n) and ns.Hud and ns.Hud.RollSound then pcall(ns.Hud.RollSound, it, p.roll) end
  end
  R.histSeen = true
  if it.rollID then   -- Client meldet den Wurf noch als laufend (CANCEL_LOOT_ROLL fehlt noch): nicht per Verlauf beenden
    it.winner, it.allpassed = nil, nil
  elseif winner then it.winner, it.done = winner, true
  elseif d.allPassed then it.allpassed, it.done = true, true end
  if it.done then R.SafeArchive(it) end
  R.HudUpdate(it)
  return true
end

-- Alle bekannten, noch offenen Wuerfe gegen den Verlauf des Clients abgleichen
function R.RefreshHistory()
  local ok, encs = ns.call("C_LootHistory.GetAllEncounterInfos")
  if not ok or type(encs) ~= "table" then return end
  for _, e in ipairs(encs) do
    local ok2, drops = ns.call("C_LootHistory.GetSortedDropsForEncounter", e.encounterID)
    if ok2 and type(drops) == "table" then
      for _, dr in ipairs(drops) do
        if dr.lootListKey then pcall(R.FromHistory, e.encounterID, dr.lootListKey, false) end
      end
    end
  end
end

function R.OnHistory(event, a, b)
  local set = GuildHorizonDB and GuildHorizonDB.settings
  if set and set.roll_overview == false then return end
  if event == "LOOT_HISTORY_UPDATE_DROP" then pcall(R.FromHistory, a, b, true)
  else pcall(R.RefreshHistory) end
end

function R.OnChat(event, text)
  if not R.EVENTS[event] then return end
  local set = GuildHorizonDB and GuildHorizonDB.settings
  if set and set.roll_overview == false then return end
  pcall(R.Feed, text, event)
end

-- Tooltip-Zeilen fuer einen Gegenstand (reiner Text, testbar)
function R.Lines(link)
  local it
  local key = itemKey(link)
  for i = #store().items, 1, -1 do
    if store().items[i].key == key then it = store().items[i]; break end
  end
  return R.LinesOf(it), it
end

-- Zeilen fuer einen Eintrag { players, order, winner, allpassed } (live oder aus dem Verlauf)
function R.LinesOf(it, icons)
  local lines = {}
  if not it or #it.order == 0 then
    lines[1] = "Noch keine Wahl gesehen."
    return lines
  end
  for _, kind in ipairs(LIST_ORDER) do
    local names = {}
    for _, n in ipairs(it.order) do
      local p = it.players[n]
      if p.choice == kind then names[#names + 1] = { n = n, roll = p.roll, class = p.class } end
    end
    if #names > 0 then
      if kind ~= "pass" and kind ~= "open" then
        table.sort(names, function(a, b) return (a.roll or -1) > (b.roll or -1) end)
      end
      local parts = {}
      for _, e in ipairs(names) do parts[#parts + 1] = R.ClassName(e.n, e.class) .. (e.roll and (" (" .. e.roll .. ")") or "") end
      if icons and R.CHOICE_ICON[kind] then   -- Symbolzeile: Wuerfel = Bedarf, Muenze = Gier, rotes X = Gepasst
        lines[#lines + 1] = "|T" .. R.CHOICE_ICON[kind] .. ":14:14|t " .. table.concat(parts, ", ")
      elseif icons and kind == "open" then
        lines[#lines + 1] = "|c" .. R.CHOICE_COLOR[kind] .. "?|r  " .. table.concat(parts, ", ")
      else
        lines[#lines + 1] = "|c" .. R.CHOICE_COLOR[kind] .. R.CHOICE_LABEL[kind] .. " (" .. #names .. ")|r: " .. table.concat(parts, ", ")
      end
    end
  end
  if it.winner then lines[#lines + 1] = "|cffffffffGewonnen:|r " .. it.winner
  elseif it.allpassed then lines[#lines + 1] = "Alle haben gepasst." end
  return lines
end

local function showTooltip(frame)
  local set = GuildHorizonDB and GuildHorizonDB.settings
  if set and set.roll_overview == false then return end
  if not ns.Active() then return end
  local link
  local rid = type(frame) == "table" and frame.rollID
  if rid then
    local ok, l = ns.call("GetLootRollItemLink", rid)
    if ok and type(l) == "string" then link = l end
    link = link or store().links and store().links[rid]
  end
  link = link or store().lastLink
  if not link then return end
  local tip = ns.api("GameTooltip")
  if type(tip) ~= "table" then return end
  local lines = R.Lines(link)
  pcall(function()
    tip:AddLine(" ")
    tip:AddLine("GuildHorizon · Wer hat gewählt?", 1, 0.82, 0.3)
    for _, l in ipairs(lines) do tip:AddLine(l, 1, 1, 1, true) end
    tip:Show()
  end)
end
R.ShowTooltip = showTooltip

-- ---------------------------------------------------------------- Eigenes Wuerfelfenster (ersetzt das von Blizzard)
-- Vorbild: BetterGroupLoot (MIT, Karl-Heinz Schneider). Ablauf wie dort: START_LOOT_ROLL(rollID, Dauer), GetLootRollItemInfo,
-- RollOnLoot(rollID, Art), GetLootRollTimeLeft, Blizzards GroupLootFrame1-4 werden ueber GroupLootContainer_RemoveFrame geschlossen.
-- Alles im GuildHorizon-Addon unverified (im Client nicht geprueft).
R.ROLLTYPE = { pass = 0, need = 1, greed = 2, transmog = 4 }   -- 3 (Entzaubern) gibt es im Forever-Client nicht

function R.ReplaceOn()
  local set = GuildHorizonDB and GuildHorizonDB.settings or {}
  return set.roll_replace ~= false and set.roll_feed ~= false and ns.Active() and not R.replaceFailed
end

-- Daten eines laufenden Wurfs (rein aus der API): Symbol, Name, Qualitaet und was erlaubt ist
function R.RollItem(rollID)
  local ok, tex, name, count, quality, bop, canNeed, canGreed, _, rN, rG, _, _, canTM = ns.call("GetLootRollItemInfo", rollID)
  if not ok or type(name) ~= "string" then return nil end
  local function reason(allowed, code)
    if allowed or not code then return nil end
    local g = ns.api("LOOT_ROLL_INELIGIBLE_REASON" .. tostring(code))
    return type(g) == "string" and g or nil
  end
  return { name = name, texture = tex, count = tonumber(count) or 1, quality = tonumber(quality) or 1, bop = bop and true or false,
           canNeed = canNeed and true or false, canGreed = canGreed and true or false,
           canTransmog = canTM and true or false,
           reasonNeed = reason(canNeed, rN), reasonGreed = reason(canGreed, rG) }
end

local function rollEntry(rollID)
  for i = #store().items, 1, -1 do
    if store().items[i].rollID == rollID then return store().items[i] end
  end
end

local blizzHooked = false
-- Blizzards Wuerfelrahmen schliessen, aber nur wenn unser Fenster bereit ist UND dieser Wurf dort eine sichtbare Karte hat;
-- sonst bleibt Blizzards Fenster als Rueckfallebene (kein Wurf darf ohne Bedienung bleiben)
function R.SuppressBlizzard(rollID)
  if not (R.ReplaceOn() and ns.Hud and ns.Hud.Ready and ns.Hud.Ready()) then return end
  local it = rollID and rollEntry(rollID)
  if not (it and ns.Hud.Shows and ns.Hud.Shows(it)) then return end
  for i = 1, 4 do
    local f = ns.api("GroupLootFrame" .. i)
    if type(f) == "table" and f.rollID == rollID and f:IsShown() then
      ns.call("GroupLootContainer_RemoveFrame", ns.api("GroupLootContainer"), f)
    end
  end
end

function R.HideBlizzard()
  if blizzHooked then return end
  local hs = ns.api("hooksecurefunc")
  if type(hs) ~= "function" or type(ns.api("GroupLootContainer_OpenNewFrame")) ~= "function" then return end
  if pcall(hs, "GroupLootContainer_OpenNewFrame", function(rollID) pcall(R.SuppressBlizzard, rollID) end) then blizzHooked = true end
end

-- Roll beginnt: Gegenstand merken (Zuordnung rollID -> Link), Wurfdaten lesen, Karte zeigen, fehlende Haken nachholen
function R.OnStart(rollID, duration)
  local st = store()
  if rollID then
    local ok, l = ns.call("GetLootRollItemLink", rollID)
    if ok and type(l) == "string" then
      st.links = st.links or {}
      st.links[rollID] = l
      st.lastLink = l
      local it = rollEntry(rollID) or entry(l, rollID)
      if it then
        it.rollID, it.link = rollID, l
        it.duration = tonumber(duration) or it.duration
        it.rollEnded, it.dismissed = nil, nil
        R.Log("Start Wurf " .. tostring(rollID) .. " " .. tostring(it.key))
        -- Symbol/Qualitaet/erlaubte Wuerfe aus dem Wurffenster (GetLootRollItemInfo, unverified)
        local info = R.RollItem(rollID)
        if info then
          it.rollItem = info
          if info.texture then it.icon = info.texture end
          it.quality = info.quality
        end
        if ns.Hud then
          local okh, err = pcall(ns.Hud.RollUpdate, it)
          if not okh then
            R.replaceFailed = true   -- bis zum naechsten /reload bleibt Blizzards Fenster aktiv
            ns.Fail("Würfelfenster", err)   -- landet in /gh status und GuildHorizonDB.meta.last_error
            ns.say("Würfelfenster-Fehler, Blizzard-Fenster bleibt aktiv: " .. tostring(err))
          end
        end
        pcall(R.SuppressBlizzard, rollID)   -- erst nach dem Zeichnen der Karte (Shows)
      end
    end
  end
  R.InstallHooks()
end

-- Wurf beendet (CANCEL_LOOT_ROLL): Knoepfe inaktiv, Ergebnis kommt aus dem Beuteverlauf
function R.OnRollEnd(rollID)
  local it = rollID and rollEntry(rollID)
  if it then R.Log("Ende Wurf " .. tostring(rollID)) it.rollEnded, it.rollID = true, nil; R.HudUpdate(it) end
end
function R.OnRollEndAll()
  for _, it in ipairs(store().items) do
    if it.rollID then it.rollEnded, it.rollID = true, nil; R.HudUpdate(it) end
  end
end

-- MAIN_SPEC_NEED_ROLL(rollID, roll, isWinning): eigener Bedarfswurf
function R.OnNeedRoll(rollID, roll, isWinning)
  local it = rollID and rollEntry(rollID)
  if it then it.needRoll, it.needWin = tonumber(roll), isWinning and true or false; R.HudUpdate(it) end
end

-- Nach Ladebildschirm/Reload: laufende Wuerfe wieder zeigen
function R.SyncActive()
  local ok, ids = ns.call("GetActiveLootRollIDs")
  if not ok or type(ids) ~= "table" then return end
  for _, id in ipairs(ids) do
    if not rollEntry(id) then
      local okd, dur = ns.call("C_Loot.GetLootRollDuration", id)
      pcall(R.OnStart, id, okd and dur or nil)
    end
  end
end

-- Verbleibende Zeit eines laufenden Wurfs: Sekunden, Gesamtdauer (oder nil)
function R.TimeLeft(it)
  if it.rollID then
    local ok, ms = ns.call("GetLootRollTimeLeft", it.rollID)
    if ok and tonumber(ms) then return ms / 1000, (it.duration and it.duration > 0 and it.duration or (R.ROLL_SECONDS * 1000)) / 1000 end
  end
  return nil
end

-- Auf einen Wurf antworten (Bedarf/Gier/Transmog/Passen)
function R.Roll(it, kind)
  if type(it) ~= "table" or not R.ROLLTYPE[kind] then return false end
  if it.onRoll then it.onRoll(kind); it.myChoice = kind; return true end
  if not it.rollID then return false end
  local ok, err = ns.call("RollOnLoot", it.rollID, R.ROLLTYPE[kind])
  R.Log("Klick " .. tostring(kind) .. " Wurf " .. tostring(it.rollID) .. (ok and " ok" or (" FEHLER " .. tostring(err))))
  if ok then it.myChoice = kind end
  return ok and true or false
end

local BUTTONS = { "NeedButton", "GreedButton", "PassButton", "IconFrame" }
function R.InstallHooks()
  local st = store()
  st.hooked = st.hooked or {}
  for i = 1, 4 do
    local frame = ns.api("GroupLootFrame" .. i)
    if type(frame) == "table" then
      for _, name in ipairs(BUTTONS) do
        local id = i .. name
        if not st.hooked[id] then
          local btn = frame[name] or ns.api("GroupLootFrame" .. i .. name)
          if type(btn) == "table" and type(btn.HookScript) == "function" then
            local ok = pcall(btn.HookScript, btn, "OnEnter", function() pcall(showTooltip, frame) end)
            if ok then st.hooked[id] = true; st.diag.hooks = st.diag.hooks + 1 end
          end
        end
      end
    end
  end
end

-- /gh wuerfel: letzte Wuerfe im Chat
function R.Print()
  local d = store().diag
  if d.unmatched then
    ns.say("Nicht erkannte Zeilen (bitte melden):")
    for _, l in ipairs(d.unmatched) do ns.say("  " .. l) end
  end
  local items = R.Items()
  if #items == 0 then return ns.say("Noch keine Würfe gesehen (Bedarf/Gier-Zeilen kommen über den Chat).") end
  for i = #items, 1, -1 do
    local it = items[i]
    ns.say(it.link or it.key)
    for _, l in ipairs((R.Lines(it.link or it.key))) do ns.say("  " .. l) end
  end
end
