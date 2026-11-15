-- Eigener Charakter. Alle Felder optional (nil bei fehlender API). Nichts wird geraten.
local _, ns = ...

function ns.CollectCharacter()
  local c = {}
  local ok, v = ns.call("UnitName", "player")
  if ok then c.name = ns.str(v, ns.LIMITS.name) end
  local ok2, _, token = ns.call("UnitClass", "player")
  if ok2 then c.class_token = ns.class_token(token) end
  ok, v = ns.call("UnitLevel", "player")
  if ok then c.level = ns.int_in(v, 1, 100) end
  ok, v = ns.call("UnitFactionGroup", "player")
  if ok and (v == "Alliance" or v == "Horde" or v == "Neutral") then c.faction = v end
  ok, v = ns.call("UnitGUID", "player")
  if ok then c.guid = ns.guid(v) end
  return c
end

function ns.CollectRealm()
  local ok, v = ns.call("GetRealmName")
  if ok then return ns.str(v, ns.LIMITS.realm) end
  return nil
end

function ns.CollectGuildName()
  local inGuild = false
  local ok, v = ns.call("IsInGuild")
  if ok then inGuild = v and true or false end
  if not inGuild then return nil, false end
  local ok2, name = ns.call("GetGuildInfo", "player")
  if ok2 then return ns.str(name, ns.LIMITS.guild), true end
  return nil, true
end
