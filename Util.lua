-- GuildHorizon Util (Lua 5.1-kompatibel). Gemeinsame Hilfsfunktionen und Konstanten.
-- Alle WoW-API-Zugriffe laufen ueber ns.call / ns.api (pcall + Existenzpruefung):
-- fehlende oder fehlerhafte APIs fuehren nie zu einem Absturz, sondern zu nil.
local ADDON_NAME, ns = ...
ns = ns or {}

ns.ADDON_NAME = ADDON_NAME or "GuildHorizon"
ns.VERSION = "0.29.5"        -- synchron mit ## Version in der .toc (Test prueft das)
ns.DB_VERSION = 1           -- Format der SavedVariables (Companion erwartet db_version = 1)
ns.SCHEMA_VERSION = 1       -- Datenvertrag v1

-- Limits (muessen zum Datenvertrag passen, contracts/snapshot-v1.schema.json)
ns.LIMITS = { name = 48, realm = 64, guild = 64, rank = 64, zone = 64, note = 255, roster = 1000, guid = 40 }

ns.env = nil                -- Tests duerfen eine Mock-Umgebung setzen; sonst _G

function ns.resolve(env, path)
  local cur = env
  for part in string.gmatch(path, "[^%.]+") do
    if type(cur) ~= "table" then return nil end
    cur = cur[part]
  end
  return cur
end

function ns.api(path)
  return ns.resolve(ns.env or _G, path)
end

-- Ruft eine API-Funktion geschuetzt auf. Rueckgabe wie pcall: ok, ... ; fehlende Funktion -> false
function ns.call(path, ...)
  local fn = ns.api(path)
  if type(fn) ~= "function" then return false, "missing" end
  return pcall(fn, ...)
end

function ns.say(msg)
  local p = ns.api("print")
  if type(p) == "function" then p("|cff33ff99GuildHorizon|r: " .. tostring(msg)) end
end

-- Kuerzt auf maximal `max` BYTES, ohne ein UTF-8-Zeichen zu zerschneiden.
-- (Byte-Limit <= Zeichen-Limit des Vertrags, also immer konform.)
function ns.trunc(s, max)
  if type(s) ~= "string" then return nil end
  if #s <= max then return s end
  local cut = string.sub(s, 1, max)
  local j = #cut
  while j > 0 do
    local b = string.byte(cut, j)
    if b >= 0x80 and b < 0xC0 then j = j - 1 else break end
  end
  if j == 0 then return "" end
  local lead = string.byte(cut, j)
  local need = 1
  if lead >= 0xF0 then need = 4 elseif lead >= 0xE0 then need = 3 elseif lead >= 0xC0 then need = 2 end
  if (#cut - j + 1) < need then cut = string.sub(cut, 1, j - 1) end
  return cut
end

-- Nicht-leerer String (gekuerzt) oder nil.
function ns.str(s, max)
  if type(s) ~= "string" or s == "" then return nil end
  return ns.trunc(s, max)
end

function ns.int_in(n, lo, hi)
  if type(n) ~= "number" or n ~= n then return nil end
  n = math.floor(n)
  if n < lo or n > hi then return nil end
  return n
end

function ns.class_token(s)
  if type(s) == "string" and string.match(s, "^[A-Z_]+$") and #s >= 3 and #s <= 32 then return s end
  return nil
end

function ns.guid(s)
  if type(s) == "string" and #s <= ns.LIMITS.guid and string.match(s, "^Player%-%d+%-%x+$") then return s end
  return nil
end

-- Eigener Name so, wie er in Gruppen-/Gildenmeldungen steht: UnitName liefert im Forever-Client teils nur den Vornamen
-- ("Glorius"), das Roster den vollen ("Glorius Gotteskeule"). Voller Name aus dem Roster (je GUID gemerkt) oder dem letzten Snapshot.
function ns.MyName()
  local ok, short = ns.call("UnitName", "player")
  if not (ok and type(short) == "string" and short ~= "") then short = nil end
  local fn = ns.state and ns.state.fullName
  if fn and type(fn.name) == "string" and (not short or string.sub(fn.name, 1, #short) == short) then return fn.name end
  local snap = type(GuildHorizonDB) == "table" and GuildHorizonDB.snapshot
  local saved = snap and snap.source and snap.source.character_name
  if type(saved) == "string" and (not short or string.sub(saved, 1, #short) == short) then return saved end
  return short
end

function ns.now()
  local ok, t = ns.call("GetServerTime")
  if ok and type(t) == "number" then return t end
  local tm = ns.api("time")
  if type(tm) == "function" then return tm() end
  return 0
end

-- Sekundenbruchteile fuer kurze Zeitfenster (GetTime), sonst Server-Sekunden.
function ns.clock()
  local ok, t = ns.call("GetTime")
  if ok and type(t) == "number" then return t end
  return ns.now()
end

function ns.random_id()
  local seed = ns.now()
  local ok, gt = ns.call("GetTime")
  if ok and type(gt) == "number" then seed = seed + math.floor(gt * 1000) end
  pcall(math.randomseed, seed)          -- in manchen Clients eingeschraenkt: darf nie scheitern
  local x = seed % 2147483647
  if x <= 0 then x = 12345 end
  local t = {}
  for i = 1, 16 do
    local okr, r = pcall(math.random, 0, 15)
    if not okr or type(r) ~= "number" then
      x = (x * 48271) % 2147483647      -- Ersatz-Zufall, falls math.random nicht nutzbar ist
      r = x % 16
    end
    t[i] = string.format("%x", r)
  end
  return table.concat(t)
end

function ns.count(t)
  local n = 0
  if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end
  return n
end
