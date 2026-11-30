-- Oeffentliche Schnittstelle fuer Zusatz-Addons (z. B. GuildHorizon_RaidCoverage): globale Tabelle GuildHorizonAPI.
-- Zusatz-Addons haengen per "## Dependencies: GuildHorizon" am Gildenaddon (Pflicht) und lesen nur ueber diese Funktionen:
-- Mitglieder/Klassen (ohne Notizen, ohne GUID), das Oberflaechen-Werkzeug (Farben, Flaechen, Knoepfe) und ein Modul-Register.
-- Aenderungen, die Zusatz-Addons brechen koennten, erhoehen API.version (aktuell 1).
local _, ns = ...

local API = { version = 1, modules = {} }
ns.API = API
local g = ns.env or _G
g.GuildHorizonAPI = API

function API.GetAddonVersion() return ns.VERSION end

-- Addon ruht ohne Gilde (dann gibt es keine Mitgliederdaten)
function API.IsActive() return ns.Active and ns.Active() and true or false end

function API.GetGuildName()
  local snap = type(GuildHorizonDB) == "table" and GuildHorizonDB.snapshot
  local n = snap and snap.source and snap.source.guild_name
  return type(n) == "string" and n or nil
end

function API.GetMyName() return ns.MyName() end

-- Gildenroster als Kopien: { name, class (Token, z. B. "DRUID"), level, rank, zone, observed_online, addon (nutzt GuildHorizon), me }
-- Offiziersnotizen, oeffentliche Notizen und GUIDs werden NICHT weitergegeben.
function API.GetRoster()
  local out = {}
  if not API.IsActive() then return out end
  local entries = ns.state and ns.state.roster and ns.state.roster.entries or {}
  local me = ns.MyName()
  local M = ns.Members
  local persisted = type(GuildHorizonDB) == "table" and type(GuildHorizonDB.members) == "table" and GuildHorizonDB.members or {}
  for _, r in ipairs(entries) do
    if r.name then
      out[#out + 1] = { name = r.name, class = r.class_token, level = r.level, rank = r.rank_name, zone = r.zone,
                        observed_online = r.observed_online, me = (r.name == me),
                        addon = (r.name == me) or (M and M.seen and M.seen[r.name] ~= nil) or persisted[r.name] ~= nil }
    end
  end
  return out
end

-- Roster beim Server anfordern (gedrosselt)
function API.RequestRoster() return ns.RequestRoster(false) end

-- Oberflaechen-Werkzeug (UI.create/surface/text/Button/card/COLORS/reg/CLASS_COLORS ...), nil falls noch nicht geladen
function API.GetUI() return ns.UI end

function API.Say(msg) ns.say(msg) end

-- Modul-Register: Zusatz-Addons melden sich nach dem Laden an. def = { name, version, open = function() end, toggle = function() end }
function API.RegisterModule(id, def)
  if type(id) ~= "string" or type(def) ~= "table" then return false end
  API.modules[id] = def
  return true
end

function API.GetModule(id) return API.modules[id] end

function API.OpenModule(id)
  local m = API.modules[id]
  if not (m and type(m.open) == "function") then return false end
  local ok, err = pcall(m.open)
  if not ok then ns.Fail("Modul " .. id, err) end
  return ok
end
