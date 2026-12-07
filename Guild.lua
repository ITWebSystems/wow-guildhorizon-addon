-- Gilden-Roster. Felder werden per fester Position gelesen (im Client 1.60.1 per /dump geprueft, 1 Eintrag):
--   1 Name ("Vorname Nachname", ohne Realm)  2 Rangname  4 Level  6 Zone  7 OEFFENTLICHE Notiz
--   9 online  11 Klassen-Token  17 GUID
-- Index 8 (OFFIZIERSNOTIZ) wird NIE gelesen, gespeichert oder exportiert. Die uebrigen Rueckgabewerte
-- (3, 5, 10, 12-16) werden ignoriert.
local _, ns = ...

ns.ROSTER_INDEX = { name = 1, rank = 2, level = 4, zone = 6, note = 7, online = 9, class = 11, guid = 17 }
ns.ROSTER_SCAN_CAP = 3000   -- harte Obergrenze der Schleife, falls GetNumGuildMembers fehlt
local MIN_REQUEST_INTERVAL = 15

ns.state = ns.state or { lastRosterRequest = -1000 }

-- Fordert das Roster beim Server an (gedrosselt). Welche API existiert, ist im Client UNVERIFIED:
-- C_GuildInfo.GuildRoster oder GuildRoster; beide werden per Existenzpruefung versucht.
function ns.RequestRoster(force)
  local now = ns.now()
  if not force and now - ns.state.lastRosterRequest < MIN_REQUEST_INTERVAL then return false, "throttled" end
  local ok = ns.call("C_GuildInfo.GuildRoster")
  if not ok then ok = ns.call("GuildRoster") end
  if ok then ns.state.lastRosterRequest = now end
  return ok and true or false, ok and "requested" or "api-missing"
end

-- Liefert Liste der Roster-Eintraege (Vertragsfelder) und Metadaten, oder nil wenn kein Roster lesbar ist.
function ns.CollectRoster()
  local readFn = ns.api("GetGuildRosterInfo")
  if type(readFn) ~= "function" then return nil, { reason = "api-missing" } end
  local okn, total = ns.call("GetNumGuildMembers")
  if not okn or type(total) ~= "number" then total = nil end
  local limit = total and math.min(math.floor(total), ns.ROSTER_SCAN_CAP) or ns.ROSTER_SCAN_CAP
  local IDX, L = ns.ROSTER_INDEX, ns.LIMITS
  local notes = not (GuildHorizonDB and GuildHorizonDB.settings and GuildHorizonDB.settings.notes == false)
  local list, seen, truncated = {}, 0, false
  for i = 1, limit do
    local r = { pcall(readFn, i) }          -- r[1] = ok, Werte ab r[2]; r[9] (Offiziersnotiz) wird nie benutzt
    if not r[1] then break end
    local name = r[IDX.name + 1]
    if type(name) ~= "string" or name == "" then
      if not total then break end           -- ohne Gesamtzahl: erstes leeres Ergebnis beendet die Suche
    else
      seen = seen + 1
      if #list >= L.roster then
        truncated = true
        break
      end
      local e = { name = ns.trunc(name, L.name) }
      e.rank_name = ns.str(r[IDX.rank + 1], L.rank)
      e.level = ns.int_in(r[IDX.level + 1], 1, 100)
      e.zone = ns.str(r[IDX.zone + 1], L.zone)
      if notes and type(r[IDX.note + 1]) == "string" then e.public_note = ns.trunc(r[IDX.note + 1], L.note) end
      if r[IDX.online + 1] ~= nil then e.observed_online = r[IDX.online + 1] and true or false end
      e.class_token = ns.class_token(r[IDX.class + 1])
      e.guid = ns.guid(r[IDX.guid + 1])
      list[#list + 1] = e
    end
  end
  if seen == 0 then return nil, { reason = "empty", total = total } end
  return list, { total = total, truncated = truncated }
end
