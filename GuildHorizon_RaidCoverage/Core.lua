-- GuildHorizon_RaidCoverage: Raid-Planer (Buffs, Gruppen-Uebersicht) als Zusatz-Addon von GuildHorizon.
-- PFLICHT: Das Gildenaddon GuildHorizon (## Dependencies in der .toc). Mitglieder und Klassen kommen ausschliesslich ueber
-- GuildHorizonAPI (Api.lua im Gildenaddon); dieses Addon liest keine Gildendaten selbst, sendet nichts und speichert nur den Plan.
-- Geladen wird es per Knopf im GuildHorizon-Fenster (LoadOnDemand) oder mit /ghrc, sobald es dort schon einmal geladen wurde.
local ADDON, RC = ...

RC.ADDON = ADDON or "GuildHorizon_RaidCoverage"
RC.VERSION = "0.1.1"        -- synchron mit ## Version in der .toc (Test prueft das)
RC.API_MIN = 1              -- benoetigte Version von GuildHorizonAPI

local function say(msg)
  local p = print
  if type(p) == "function" then p("|cff33ff99GuildHorizon RaidCoverage|r: " .. tostring(msg)) end
end
RC.say = say

-- Ohne Gildenaddon geht nichts (die .toc verhindert das Laden schon; das ist die zweite Absicherung)
local API = GuildHorizonAPI
if type(API) ~= "table" or type(API.GetRoster) ~= "function" or (tonumber(API.version) or 0) < RC.API_MIN then
  RC.blocked = true
  say("GuildHorizon fehlt oder ist zu alt (benötigt Schnittstelle " .. RC.API_MIN .. "). Das Addon bleibt inaktiv – bitte GuildHorizon installieren/aktualisieren.")
  return
end
RC.api = API

-- Gespeicherte Daten (SavedVariables GuildHorizonRaidCoverageDB): plan, specs (Name -> Skillung), ui (Fensterposition), cat (letzter Reiter)
function RC.DB()
  local db = GuildHorizonRaidCoverageDB
  if type(db) ~= "table" then db = {}; GuildHorizonRaidCoverageDB = db end
  if not db.cleaned then
    db.plan = RC.Planner.Sanitize(db.plan)
    if type(db.specs) ~= "table" then db.specs = {} end
    db.cleaned = true
  end
  return db
end

function RC.Plan() return RC.DB().plan end

function RC.RememberSpec(name, spec)
  if type(name) ~= "string" then return end
  local db = RC.DB()
  db.specs[name] = spec
end

function RC.Open() if RC.UI and RC.UI.Show then return RC.UI.Show() end return false end
function RC.Toggle() if RC.UI and RC.UI.Toggle then return RC.UI.Toggle() end return false end

API.RegisterModule("raidcoverage", { name = "RaidCoverage", version = RC.VERSION, open = RC.Open, toggle = RC.Toggle })
