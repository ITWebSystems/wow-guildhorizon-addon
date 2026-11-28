-- Mitwirkende von GuildHorizon (Reiter Info > Credits). Hier einfach erweitern:
--   * Namen in eine bestehende Gruppe eintragen:  names = { "Name1", "Name2" }
--   * oder eine neue Gruppe anhaengen:            { title = "Uebersetzung", names = { "Name" } }
-- Reihenfolge = Reihenfolge der Anzeige. Eine Gruppe ohne Namen zeigt "Namen folgen". Keine weiteren Aenderungen noetig.
local _, ns = ...

ns.CREDITS = {
  { title = "Entwicklung", names = { "ITWebSystems" } },
  { title = "Tests & Ideen", names = {
    -- hier die Namen der Mitwirkenden eintragen, z. B. "Spielername",
  } },
  { title = "Gildenmitglieder & Tester", names = {
    -- hier weitere Namen eintragen
  } },
  { title = "Danksagung", names = {
    "BetterGroupLoot von Karl-Heinz Schneider (MIT) - Vorbild fuers Wuerfelfenster",
    "Cinzel und Barlow (SIL OFL 1.1) - Schriften",
  } },
}
