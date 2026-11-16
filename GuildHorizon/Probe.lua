-- Diagnose: prueft, welche APIs/Events im echten Client existieren (/gh probe). Rein lesend, ohne Inhalte.
-- Ergebnis wird im Chat ausgegeben und (nur Ja/Nein-Werte) unter GuildHorizonDB.meta.api_present abgelegt,
-- damit docs/api-compatibility.md mit realen Werten verifiziert werden kann.
local _, ns = ...

ns.API_CANDIDATES = {
  "UnitName", "UnitClass", "UnitLevel", "UnitFactionGroup", "UnitGUID", "GetRealmName", "GetBuildInfo",
  "GetServerTime", "IsInGuild", "GetGuildInfo", "GetNumGuildMembers", "GetGuildRosterInfo", "GuildRoster",
  "C_GuildInfo.GuildRoster", "C_Map.GetBestMapForUnit", "C_Map.GetPlayerMapPosition", "C_Map.GetMapInfo",
  "GetRealZoneText", "GetZoneText", "GetTime", "CreateFrame", "C_Timer.After", "GetCursorPosition",
  -- Gildenruhm / Sync (0.4.0): jeweils im Client zu pruefen
  "GetMoney", "CombatLogGetCurrentEventInfo", "hooksecurefunc", "DepositGuildBankMoney", "GuildInvite", "C_GuildInfo.Invite",
  "SendAddonMessage", "C_ChatInfo.SendAddonMessage", "RegisterAddonMessagePrefix", "C_ChatInfo.RegisterAddonMessagePrefix",
  "C_ChatInfo.IsAddonMessagePrefixRegistered", "SendChatMessage",
}

function ns.CollectApiPresence()
  local present = {}
  for _, path in ipairs(ns.API_CANDIDATES) do
    present[path] = type(ns.api(path)) == "function"
  end
  return present
end

function ns.RunProbe()
  local present = ns.CollectApiPresence()
  local missing, ok = {}, 0
  for _, path in ipairs(ns.API_CANDIDATES) do
    if present[path] then ok = ok + 1 else missing[#missing + 1] = path end
  end
  if GuildHorizonDB then
    GuildHorizonDB.meta = GuildHorizonDB.meta or {}
    GuildHorizonDB.meta.api_present = present
    GuildHorizonDB.meta.events_registered = ns.state and ns.state.events or nil
  end
  ns.say("API-Pruefung: " .. ok .. " von " .. #ns.API_CANDIDATES .. " vorhanden.")
  if #missing > 0 then ns.say("Fehlt: " .. table.concat(missing, ", ")) end
  local ev, evbad = {}, {}
  for name, registered in pairs((ns.state and ns.state.events) or {}) do
    if registered then ev[#ev + 1] = name else evbad[#evbad + 1] = name end
  end
  table.sort(ev); table.sort(evbad)
  ns.say("Events registriert: " .. (#ev > 0 and table.concat(ev, ", ") or "-"))
  if #evbad > 0 then ns.say("Event NICHT akzeptiert: " .. table.concat(evbad, ", ")) end
  return present
end
