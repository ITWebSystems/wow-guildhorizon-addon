-- WoWForever Probe (Phase 0). Lua 5.1-kompatibel.
-- Fragt ausschliesslich lesend ab und ist fuer fehlende APIs tolerant.
-- ALLE API-Namen hier sind UNVERIFIED, bis im echten Forever-Client bestaetigt
-- (siehe docs/api-compatibility.md). Es werden nur Existenz und pcall-Ergebnisse
-- gespeichert, nichts wird geraten.

local ADDON_NAME, ns = ...
ns = ns or {}
WoWForeverProbe = ns

ns.SCHEMA_VERSION = 0 -- Probe-Schema, nicht der Datenvertrag v1
ns.ADDON_VERSION = "0.0.1"

-- Zu pruefende globale Funktionen / Tabellenfunktionen.
ns.API_CANDIDATES = {
  "UnitName", "UnitClass", "UnitLevel", "UnitFactionGroup", "UnitGUID",
  "GetRealmName", "GetNormalizedRealmName", "GetBuildInfo", "GetServerTime",
  "IsInGuild", "GetGuildInfo", "GetNumGuildMembers", "GetGuildRosterInfo",
  "GuildRoster", "GetProfessions", "GetProfessionInfo", "GetAddOnMetadata",
  "C_Map.GetBestMapForUnit", "C_Map.GetPlayerMapPosition", "C_Map.GetMapInfo",
  "C_GuildInfo.GuildRoster", "C_GuildInfo.GetGuildRosterInfo",
  "C_AddOns.GetAddOnMetadata",
}

local function resolve(env, path)
  local cur = env
  for part in string.gmatch(path, "[^%.]+") do
    if type(cur) ~= "table" then return nil end
    cur = cur[part]
  end
  return cur
end

-- Ruft Funktion geschuetzt auf; gibt ok, ... zurueck. Fehlende Funktion -> false.
local function try(env, path, ...)
  local fn = resolve(env, path)
  if type(fn) ~= "function" then return false, "missing" end
  return pcall(fn, ...)
end

function ns.CollectApiPresence(env)
  local present = {}
  for _, path in ipairs(ns.API_CANDIDATES) do
    present[path] = type(resolve(env, path)) == "function"
  end
  return present
end

function ns.CollectCharacter(env)
  local c = { verified = false }
  local ok, v
  ok, v = try(env, "UnitName", "player"); if ok then c.name = v end
  ok, v = try(env, "GetRealmName");       if ok then c.realm = v end
  local ok2, _, token = try(env, "UnitClass", "player"); if ok2 then c.class_token = token end
  ok, v = try(env, "UnitLevel", "player"); if ok then c.level = v end
  ok, v = try(env, "UnitFactionGroup", "player"); if ok then c.faction = v end
  ok, v = try(env, "IsInGuild");          if ok then c.in_guild = v and true or false end
  if c.in_guild then
    ok, v = try(env, "GetGuildInfo", "player"); if ok then c.guild_name = v end
  end
  return c
end

function ns.CollectPosition(env)
  -- Position nur mit Map-ID; bei jedem Fehler nil (Instanzen / geheime Werte).
  local ok, mapID = try(env, "C_Map.GetBestMapForUnit", "player")
  if not ok or type(mapID) ~= "number" then return nil end
  local ok2, pos = try(env, "C_Map.GetPlayerMapPosition", mapID, "player")
  if not ok2 or pos == nil then return { map_id = mapID, verified = false } end
  local okx, x, y = pcall(function() return pos:GetXY() end)
  if not okx or type(x) ~= "number" or type(y) ~= "number" then
    return { map_id = mapID, verified = false }
  end
  return { map_id = mapID, x = x, y = y, verified = false }
end

function ns.Collect(env)
  env = env or _G
  local build = nil
  local ok, v, _, _, toc = try(env, "GetBuildInfo")
  if ok then build = { version = v, interface = toc } end
  local captured = nil
  local okt, t = try(env, "GetServerTime")
  if okt and type(t) == "number" then captured = t
  elseif type(env.time) == "function" then captured = env.time() end
  return {
    probe_schema = ns.SCHEMA_VERSION,
    addon_version = ns.ADDON_VERSION,
    captured_at_epoch = captured,
    client = build,
    api_present = ns.CollectApiPresence(env),
    character = ns.CollectCharacter(env),
    position = ns.CollectPosition(env),
    verified = false,
  }
end
