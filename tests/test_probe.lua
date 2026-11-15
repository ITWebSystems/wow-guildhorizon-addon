-- Ausfuehren: lua tests/test_probe.lua   (aus dem Repo-Root)
-- Testet Probe.lua mit gemockter WoW-Umgebung. KEIN Ersatz fuer In-Game-Test.
local failures, total = 0, 0
local function check(cond, msg)
  total = total + 1
  if not cond then failures = failures + 1; print("FAIL: " .. msg) end
end

local function load_probe()
  local chunk = assert(loadfile("WoWForever/Probe.lua"))
  local ns = {}
  chunk("WoWForever", ns)
  return ns
end

-- 1) Leere Umgebung: darf nicht abstuerzen, alles nil/false.
local ns = load_probe()
local data = ns.Collect({})
check(data.verified == false, "verified muss false sein")
check(data.position == nil, "Position ohne C_Map -> nil")
check(data.character.name == nil, "ohne UnitName kein Name")
check(data.api_present["UnitName"] == false, "UnitName fehlt")

-- 2) Mock-Umgebung
local env = {
  UnitName = function() return "Thorgar" end,
  GetRealmName = function() return "Example-Realm" end,
  UnitClass = function() return "Krieger", "WARRIOR" end,
  UnitLevel = function() return 60 end,
  UnitFactionGroup = function() return "Alliance" end,
  IsInGuild = function() return true end,
  GetGuildInfo = function() return "WoW-Forever" end,
  GetServerTime = function() return 1763197200 end,
  GetBuildInfo = function() return "1.60.1", "12345", "Nov 1 2026", 16001 end,
  C_Map = {
    GetBestMapForUnit = function() return 1453 end,
    GetPlayerMapPosition = function()
      return { GetXY = function() return 0.52, 0.68 end }
    end,
  },
}
data = ns.Collect(env)
check(data.character.name == "Thorgar", "Name")
check(data.character.class_token == "WARRIOR", "Klassen-Token")
check(data.character.guild_name == "WoW-Forever", "Gilde")
check(data.position and data.position.x == 0.52, "Position X")
check(data.captured_at_epoch == 1763197200, "Zeit")
check(data.api_present["C_Map.GetBestMapForUnit"] == true, "C_Map erkannt")

-- 3) Fehlerhafte API (wirft Fehler) -> Position nil, kein Absturz
env.C_Map.GetBestMapForUnit = function() error("secret value") end
data = ns.Collect(env)
check(data.position == nil, "Fehler in C_Map -> nil")

print(string.format("%d Pruefungen, %d fehlgeschlagen", total, failures))
os.exit(failures == 0 and 0 or 1)
