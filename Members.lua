-- Mitglieder: wer aus der Gilde nutzt GuildHorizon, und (nur mit Einwilligung) wo er gerade ist.
-- Austausch ueber Addon-Nachrichten im Gildenkanal (Praefix GHMEM), Format
--   M1|Version|Stufe|Karte|x|y      Karte = mapID (0 = Position nicht geteilt), x/y in Promille (0..1000)
--   MREQ                           bittet alle anderen, ihren M1-Eintrag zu senden
-- Position wird nur gesendet, wenn der Spieler "Position mit Gilden-Addons teilen" (settings.share_position, Opt-in) eingeschaltet hat,
-- und nur fuer den eigenen Charakter. Positionen anderer werden nur im Arbeitsspeicher gehalten (nicht in SavedVariables);
-- gespeichert wird je Mitglied nur Version, Stufe und "zuletzt gehoert" (GuildHorizonDB.members).
-- Die Addon-Nachrichten-API ist im Forever-Client UNVERIFIED (docs/api-compatibility.md). Werte sind nicht pruefbar (jeder meldet sich selbst).
local _, ns = ...
local M = {}
ns.Members = M

M.PREFIX = "GHMEM"
M.MAX = 300              -- hoechstens so viele Mitglieder merken
M.HELLO_DELAY = 15       -- s nach Aktivierung: melden und Liste anfragen
M.BEAT = 90              -- s zwischen zwei eigenen Meldungen
M.REQ_MIN = 60           -- s zwischen zwei Anfragen
M.REPLY_MIN = 30         -- s zwischen zwei Antworten auf Anfragen
M.STALE = 600            -- s: aeltere Positionen werden als veraltet markiert

local state = { registered = false, lastReq = -1000, lastReply = -1000, lastBeat = -1000, sent = 0, received = 0 }
M.diag = state
M.seen = {}              -- name -> { ver, level, map, x, y, at }  (Position nur Arbeitsspeicher)

local function senderFn()
  local f = ns.api("C_ChatInfo.SendAddonMessage")
  if type(f) == "function" then return f end
  f = ns.api("SendAddonMessage")
  if type(f) == "function" then return f end
  return nil
end

function M.SyncOn()
  local s = GuildHorizonDB and GuildHorizonDB.settings
  return not (s and s.sync == false)
end

function M.ShareOn()
  local s = GuildHorizonDB and GuildHorizonDB.settings
  return s and s.share_position == true or false
end

function M.Register()
  if state.registered then return true end
  local reg = ns.api("C_ChatInfo.RegisterAddonMessagePrefix") or ns.api("RegisterAddonMessagePrefix")
  if type(reg) == "function" then
    local ok = pcall(reg, M.PREFIX)
    state.registered = ok and true or false
  end
  return state.registered
end

local function send(msg)
  if not (M.SyncOn() and ns.Active()) then return false end
  local fn = senderFn()
  if not fn then return false end
  M.Register()
  local ok = pcall(fn, M.PREFIX, msg, "GUILD")
  if ok then state.sent = state.sent + 1 end
  return ok
end

local function permille(v)
  if type(v) ~= "number" then return nil end
  return ns.int_in(math.floor(v * 1000 + 0.5), 0, 1000)
end

-- eigene Stufe (nil wenn unbekannt)
local function myLevel()
  local ok, lv = ns.call("UnitLevel", "player")
  return ok and ns.int_in(lv, 1, 100) or nil
end

-- eigene Position (immer lesbar, nur lokal angezeigt); nil ohne Karte
function M.MyPosition()
  local pos = ns.CollectPosition and ns.CollectPosition()
  if pos and pos.map_id then return { map = pos.map_id, x = pos.x, y = pos.y } end
  return nil
end

function M.Message()
  local map, x, y = 0, 0, 0
  if M.ShareOn() then
    local p = M.MyPosition()
    if p and p.x and p.y then map, x, y = p.map, permille(p.x) or 0, permille(p.y) or 0 end
  end
  return string.format("M1|%s|%d|%d|%d|%d", tostring(ns.VERSION), myLevel() or 0, map, x, y)
end

function M.Broadcast()
  state.lastBeat = ns.now()
  return send(M.Message())
end

function M.Request()
  local now = ns.now()
  if now - state.lastReq < M.REQ_MIN then return false end
  state.lastReq = now
  return send("MREQ")
end

local function plainName(sender)
  if type(sender) ~= "string" then return nil end
  local n = string.match(sender, "^([^%-]+)") or sender
  return ns.str(n, 48)
end

local function store(name, e)
  local db = GuildHorizonDB
  if type(db) ~= "table" then return end
  if type(db.members) ~= "table" then db.members = {} end
  if not db.members[name] and ns.count(db.members) >= M.MAX then return end
  db.members[name] = { ver = e.ver, level = e.level, at = e.at }
end

-- CHAT_MSG_ADDON: prefix, text, channel, sender
function M.OnAddon(prefix, msg, channel, sender)
  if prefix ~= M.PREFIX or type(msg) ~= "string" or not M.SyncOn() then return end
  if channel ~= "GUILD" then return end
  local name = plainName(sender)
  if not name or name == ns.MyName() then return end
  if msg == "MREQ" then
    local now = ns.now()
    if now - state.lastReply >= M.REPLY_MIN then state.lastReply = now; M.Broadcast() end
    return
  end
  local ver, lv, map, x, y = string.match(msg, "^M1|([%w%.%-]+)|(%d+)|(%d+)|(%d+)|(%d+)$")
  if not ver then return end
  ver = ns.str(ver, 16)
  lv = ns.int_in(tonumber(lv), 0, 100)
  map, x, y = ns.int_in(tonumber(map), 0, 2147483647), ns.int_in(tonumber(x), 0, 1000), ns.int_in(tonumber(y), 0, 1000)
  if not (ver and lv and map and x and y) then return end
  if not M.seen[name] and ns.count(M.seen) >= M.MAX then return end
  state.received = state.received + 1
  local e = { ver = ver, level = lv > 0 and lv or nil, at = ns.now() }
  if map > 0 then e.map, e.x, e.y = map, x / 1000, y / 1000 end
  M.seen[name] = e
  store(name, e)
end

-- Kartenname zur mapID (nur Anzeige), nil wenn unbekannt
local mapNames = {}
function M.MapName(map)
  if type(map) ~= "number" then return nil end
  if mapNames[map] == nil then
    local ok, info = ns.call("C_Map.GetMapInfo", map)
    mapNames[map] = (ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "") and ns.str(info.name, 48) or false
  end
  return mapNames[map] or nil
end

-- "25,2 / 69,3"
function M.FormatXY(x, y)
  if type(x) ~= "number" or type(y) ~= "number" then return nil end
  local function f(v) return (string.gsub(string.format("%.1f", v * 100), "%.", ",")) end
  return f(x) .. " / " .. f(y)
end

-- Zeilen fuer die Anzeige. filter "addon" (nur Nutzer) oder "all" (auch Mitglieder ohne Addon).
-- Zeile: { name, class, level, addon, ver, map, x, y, at, shared, me, zone, stale }
function M.Rows(filter, sortKey)
  local out = {}
  if not ns.Active() then return out, { addon = 0, total = nil } end
  local me = ns.MyName()
  local roster = ns.state and ns.state.roster and ns.state.roster.entries or {}
  local byName = {}
  for _, r in ipairs(roster) do if r.name then byName[r.name] = r end end
  local db = GuildHorizonDB
  local persisted = (db and type(db.members) == "table") and db.members or {}
  local now = ns.now()
  local function row(name, r)
    local e = M.seen[name]
    local p = persisted[name]
    local o = { name = name, class = r and r.class_token, level = (r and r.level) or (e and e.level) or (p and p.level),
                zone = r and r.zone, online = r and r.observed_online or nil }
    if e or p then
      local src = e or p
      o.addon, o.ver, o.at = true, src.ver, src.at
    end
    if e and e.map then
      o.map, o.x, o.y, o.shared = e.map, e.x, e.y, true
      o.stale = (now - (e.at or 0)) > M.STALE
    end
    if not r and e and not o.stale then o.online = true end   -- nicht im Roster, aber gerade gehoert
    return o
  end
  local addonCount = 0
  -- ich selbst zuerst
  if me then
    local o = row(me, byName[me])
    o.me, o.addon, o.ver, o.at = true, true, ns.VERSION, now
    o.level = o.level or myLevel()
    local p = M.MyPosition()
    if p then o.map, o.x, o.y, o.shared = p.map, p.x, p.y, true end
    o.shareOff = not M.ShareOn()
    out[#out + 1] = o
    addonCount = addonCount + 1
  end
  local others = {}
  local used = {}
  for _, r in ipairs(roster) do
    if r.name and r.name ~= me then
      used[r.name] = true
      local o = row(r.name, r)
      if o.addon then addonCount = addonCount + 1 end
      if o.addon or filter ~= "addon" then others[#others + 1] = o end
    end
  end
  -- Addon-Nutzer, die (noch) nicht im Roster stehen
  for name in pairs(M.seen) do
    if not used[name] and name ~= me then
      local o = row(name, nil); addonCount = addonCount + 1; others[#others + 1] = o
    end
  end
  local function byName(a, b) return a.name < b.name end
  local function onl(o) return o.online and 1 or 0 end
  local function lvl(o) return o.level or 0 end
  table.sort(others, function(a, b)
    if sortKey == "name" then return byName(a, b) end
    if sortKey == "level" then
      if lvl(a) ~= lvl(b) then return lvl(a) > lvl(b) end
      if onl(a) ~= onl(b) then return onl(a) > onl(b) end
      return byName(a, b)
    end
    if sortKey == "online" then   -- online zuerst, dann Stufe
      if onl(a) ~= onl(b) then return onl(a) > onl(b) end
      if lvl(a) ~= lvl(b) then return lvl(a) > lvl(b) end
      return byName(a, b)
    end
    -- Standard: Addon-Nutzer zuerst, zuletzt gehoert zuerst
    if (a.addon and 1 or 0) ~= (b.addon and 1 or 0) then return a.addon end
    if a.addon and (a.at or 0) ~= (b.at or 0) then return (a.at or 0) > (b.at or 0) end
    return byName(a, b)
  end)
  for _, o in ipairs(others) do out[#out + 1] = o end
  return out, { addon = addonCount, total = #roster > 0 and #roster or nil }
end

function M.Tick(now)
  if state.helloAt and now >= state.helloAt then
    state.helloAt = nil
    M.Broadcast()
    M.Request()
  elseif not state.helloAt and now - state.lastBeat >= M.BEAT then
    M.Broadcast()
  end
end

function M.OnActivate()
  state.helloAt = ns.now() + M.HELLO_DELAY
  M.Register()
end
