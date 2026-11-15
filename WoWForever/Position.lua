-- Eigene Position. Nur mit Map-ID; x/y nur wenn gueltige Zahlen in [0,1]. In Instanzen / bei Fehlern -> nil.
-- Verifiziert (Client 1.60.1): C_Map.GetBestMapForUnit liefert mapID, GetPlayerMapPosition ein Objekt mit
-- GetXY() sowie Feldern x/y.
local _, ns = ...

local function unit01(n)
  if type(n) == "number" and n == n and n >= 0 and n <= 1 then return n end
  return nil
end

function ns.CollectPosition()
  local ok, mapID = ns.call("C_Map.GetBestMapForUnit", "player")
  mapID = ok and ns.int_in(mapID, 0, 2147483647) or nil
  if not mapID then return nil end
  local pos = { map_id = mapID }
  local ok2, obj = ns.call("C_Map.GetPlayerMapPosition", mapID, "player")
  if ok2 and type(obj) == "table" then
    local x, y
    if type(obj.GetXY) == "function" then
      local okx, gx, gy = pcall(obj.GetXY, obj)
      if okx then x, y = gx, gy end
    end
    if x == nil then x, y = obj.x, obj.y end
    pos.x, pos.y = unit01(x), unit01(y)
    if pos.x == nil or pos.y == nil then pos.x, pos.y = nil, nil end
  end
  local okz, zone = ns.call("GetRealZoneText")
  if not okz or type(zone) ~= "string" or zone == "" then okz, zone = ns.call("GetZoneText") end
  if okz then pos.zone = ns.str(zone, ns.LIMITS.zone) end
  return pos
end
