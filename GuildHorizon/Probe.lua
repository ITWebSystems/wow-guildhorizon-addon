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
  "C_ChatInfo.IsAddonMessagePrefixRegistered", "SendChatMessage", "C_Timer.NewTicker", "UnitIsPlayer",
}

function ns.CollectApiPresence()
  local present = {}
  for _, path in ipairs(ns.API_CANDIDATES) do
    present[path] = type(ns.api(path)) == "function"
  end
  return present
end

-- Lange Listen in kurze Chat-Zeilen teilen (sonst werden sie am Fensterrand abgeschnitten).
local function say_list(label, list, per)
  per = per or 3
  if #list == 0 then ns.say(label .. ": -") return end
  for i = 1, #list, per do
    local part = {}
    for j = i, math.min(i + per - 1, #list) do part[#part + 1] = list[j] end
    ns.say((i == 1 and (label .. ": ") or "   ") .. table.concat(part, ", "))
  end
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
  if #missing > 0 then say_list("Fehlt", missing) end
  local ev, evbad = {}, {}
  for name, registered in pairs((ns.state and ns.state.events) or {}) do
    if registered then ev[#ev + 1] = name else evbad[#evbad + 1] = name end
  end
  table.sort(ev); table.sort(evbad)
  say_list("Events registriert", ev)
  if #evbad > 0 then say_list("Event NICHT akzeptiert", evbad) end
  local d = ns.state and ns.state.diag
  if d then
    ns.say("Kampf-Diagnose: Ereignisse " .. d.combat .. ", eigene Kills " .. d.kills .. ", Ruf/Ehre-Meldungen " .. d.rewards
           .. ", gezaehlt " .. d.counted .. (ns.state.rewardFallback and " (Ruf/Ehre-Events fehlen: alle Kills zaehlen)" or ""))
  end
  return present
end
