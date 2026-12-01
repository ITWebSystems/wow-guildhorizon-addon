-- Zusatz-Addons nachladen (LoadOnDemand): Status, Laden, Oeffnen. Aktuell: GuildHorizon_RaidCoverage (Raid-Planer), GuildHorizon_RaidGuide (Boss-Guide).
-- Das Zusatz-Addon haengt per "## Dependencies: GuildHorizon" verpflichtend am Gildenaddon; geladen wird es hier per Knopf
-- (Kopfzeile des Fensters, /gh raid) oder beim Start, wenn es schon einmal geladen wurde ("rc_autoload").
-- UNVERIFIED im Forever-Client: C_AddOns.GetAddOnInfo/GetAddOnInfo, C_AddOns.LoadAddOn/LoadAddOn, IsAddOnLoaded (alle mit Existenzpruefung).
local _, ns = ...

local M = {}
ns.Modules = M

M.LIST = {
  raidcoverage = { addon = "GuildHorizon_RaidCoverage", name = "RaidCoverage", setting = "rc_autoload" },
  raidguide = { addon = "GuildHorizon_RaidGuide", name = "RaidGuide", setting = "rg_autoload" },
}
M.ORDER = { "raidcoverage", "raidguide" }

local REASON = {
  DISABLED = "ist in der AddOn-Liste deaktiviert", MISSING = "ist nicht installiert", DEP_MISSING = "braucht ein fehlendes Addon",
  DEP_DISABLED = "braucht ein deaktiviertes Addon", INTERFACE_VERSION = "ist für diese Client-Version veraltet",
  CORRUPT = "ist beschädigt", INCOMPATIBLE = "ist nicht kompatibel", DEMAND_LOADED = "",
}
function M.ReasonText(r) return REASON[r] or (r and tostring(r)) or "konnte nicht geladen werden" end

local function def(id) return M.LIST[id] end

-- ok, loadable, reason, installed
local function info(addon)
  for _, path in ipairs({ "C_AddOns.GetAddOnInfo", "GetAddOnInfo" }) do
    local ok, name, _, _, loadable, reason = ns.call(path, addon)
    if ok and type(name) == "table" then   -- neuere Clients: Tabelle
      local t = name
      return true, t.loadable, t.reason, type(t.name) == "string"
    end
    if ok and type(name) == "string" then return true, loadable, reason, true end
    if ok and name == nil then return true, false, "MISSING", false end   -- Funktion vorhanden, Addon unbekannt
  end
  return false
end

function M.IsLoaded(id)
  local d = def(id)
  if not d then return false end
  for _, path in ipairs({ "C_AddOns.IsAddOnLoaded", "IsAddOnLoaded" }) do
    local ok, loaded = ns.call(path, d.addon)
    if ok then return loaded and true or false end
  end
  return false
end

-- "loaded" | "loadable" | "missing" | "disabled" | "blocked" (Abhaengigkeit/Version) | "unknown" (API fehlt)
function M.Status(id)
  local d = def(id)
  if not d then return "missing" end
  if M.IsLoaded(id) then return "loaded" end
  local ok, loadable, reason, installed = info(d.addon)
  if not ok then return "unknown" end
  if not installed or reason == "MISSING" then return "missing" end
  if reason == "DISABLED" then return "disabled" end
  if loadable or reason == "DEMAND_LOADED" then return "loadable" end
  return "blocked", reason
end

-- true oder false, Grund (deutscher Text)
function M.Load(id)
  local d = def(id)
  if not d then return false, "unbekanntes Modul" end
  if M.IsLoaded(id) then return true end
  for _, path in ipairs({ "C_AddOns.LoadAddOn", "LoadAddOn" }) do
    local fn = ns.api(path)
    if type(fn) == "function" then
      local ok, loaded, reason = pcall(fn, d.addon)
      if ok and (loaded or M.IsLoaded(id)) then return true end
      return false, M.ReasonText(ok and reason or nil)
    end
  end
  return false, "Laden wird vom Client nicht angeboten"
end

local function setAuto(id, on)
  local s = GuildHorizonDB and GuildHorizonDB.settings
  if s and def(id) then s[def(id).setting] = on and true or false end
end
function M.AutoOn(id)
  local s = GuildHorizonDB and GuildHorizonDB.settings
  return (s and def(id) and s[def(id).setting] == true) or false
end
M.SetAuto = setAuto

-- Knopf: laden (falls noetig) und oeffnen. Meldungen im Chat, nie ein Fehler.
function M.Activate(id)
  local d = def(id)
  if not d then return false end
  local st = M.Status(id)
  if st == "missing" then
    ns.say(d.name .. " ist nicht installiert: Ordner " .. d.addon .. " in Interface/AddOns kopieren und den Client neu starten.")
    return false
  elseif st == "disabled" then
    ns.say(d.name .. " ist in der AddOn-Liste (Charakterauswahl) deaktiviert. Dort aktivieren und /reload.")
    return false
  elseif st == "blocked" then
    local _, reason = M.Status(id)
    ns.say(d.name .. " " .. M.ReasonText(reason) .. ".")
    return false
  end
  if st ~= "loaded" then
    local ok, why = M.Load(id)
    if not ok then ns.say(d.name .. " " .. tostring(why) .. "."); return false end
    setAuto(id, true)   -- ab jetzt beim Start mitladen (abschaltbar: /gh raid autoload off)
  end
  if not (ns.API and ns.API.OpenModule(id)) then
    ns.say(d.name .. " ist geladen, meldet sich aber nicht an (Version prüfen).")
    return false
  end
  return true
end

-- beim Start: bereits einmal genutzte Module laden (kein Oeffnen)
function M.AutoLoad()
  for _, id in ipairs(M.ORDER) do
    if M.AutoOn(id) and M.Status(id) == "loadable" then pcall(M.Load, id) end
  end
end

-- Beschriftung des Knopfs in der Kopfzeile
function M.ButtonLabel(id)
  local st = M.Status(id)
  local name = (def(id) and def(id).name) or tostring(id)
  if st == "loaded" then return name .. " öffnen" end
  if st == "loadable" then return name .. " laden" end
  if st == "missing" then return name .. " fehlt" end
  if st == "disabled" then return name .. " aus" end
  return name .. " ?"
end
