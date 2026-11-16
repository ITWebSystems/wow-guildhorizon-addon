-- Katalog des Gildenruhms (Erfolge). Die Punkte sind PROVISORISCH (Excel-Liste folgt). Massgeblich ist spaeter der
-- Server; hier wird nur lokal angezeigt, wie weit dieser Account ist. Neue Erfolge: einfach hier ergaenzen.
-- Metriken (siehe Progress.lua): kills, gold_earned, gold_max, bank_deposit, invites (Kupfer bei Gold), classes (Anzahl).
-- Icons: Spiel-Icons per Pfad (Interface\Icons\<Name>), Namen aus thewowdb.com/icons. UNVERIFIED im Forever-Client.
local _, ns = ...

local G = 10000   -- Kupfer pro Gold

ns.TIERS = {
  easy      = { order = 1, name = "Leicht",    color = { 0.62, 0.86, 0.62 } },
  normal    = { order = 2, name = "Normal",    color = { 0.95, 0.95, 0.95 } },
  hard      = { order = 3, name = "Schwer",    color = { 0.30, 0.64, 1.00 } },
  epic      = { order = 4, name = "Episch",    color = { 0.69, 0.35, 0.95 } },
  legendary = { order = 5, name = "Legendär",  color = { 1.00, 0.55, 0.10 } },
}
ns.TIER_ORDER = { "easy", "normal", "hard", "epic", "legendary" }

ns.CATEGORIES = {
  { id = "community", name = "Gemeinschaft", scope = "Gilde (zählt gemeinsam)" },
  { id = "levels",    name = "Stufen & Klassen", scope = "Persönlich" },
  { id = "economy",   name = "Wirtschaft", scope = "Persönlich" },
}

ns.ACH_FALLBACK_ICON = "INV_Misc_QuestionMark"

ns.ACHIEVEMENTS = {
  { id = "welcome",      cat = "community", tier = "easy",   points = 5,  metric = "invites",      goal = 5,
    title = "Willkommen in der Gilde", desc = "Nimm 5 Mitglieder in die Gilde auf.", icon = "Spell_Holy_LayOnHands" },
  { id = "community",    cat = "community", tier = "normal", points = 10, metric = "invites",      goal = 10,
    title = "Wir sind eine Gemeinschaft", desc = "Nimm 10 Mitglieder in die Gilde auf.", icon = "Spell_Holy_DevotionAura" },
  { id = "first_steps",  cat = "community", tier = "easy",   points = 5,  metric = "kills",        goal = 100,
    title = "Erste Schritte", desc = "Erledige 100 Monster.", icon = "INV_Sword_04" },
  { id = "bank_no1",     cat = "community", tier = "normal", points = 10, metric = "bank_deposit", goal = 100 * G, unit = "gold",
    title = "Bank der Nr. 1", desc = "Zahle 100 Gold in die Gildenbank ein.", icon = "INV_Misc_Coin_17" },
  { id = "gold_hoarder", cat = "community", tier = "hard",   points = 25, metric = "gold_earned",  goal = 1000 * G, unit = "gold",
    title = "Goldhorter", desc = "Sammelt gemeinsam 1000 Gold (jede Goldzunahme zählt, auch wenn es später ausgegeben wird).",
    icon = "INV_Jewelry_Ring_03" },
  { id = "all_classes",  cat = "levels",    tier = "hard",   points = 25, metric = "classes",      goal = 9,
    title = "Meister aller Klassen", desc = "Erreiche mit jeder Klasse Level 25.", icon = "INV_Shield_09", classes = true },
  { id = "small_change", cat = "economy",   tier = "easy",   points = 5,  metric = "gold_max",     goal = 10 * G, unit = "gold",
    title = "Kleingeld", desc = "Besitze 10 Gold.", icon = "INV_Misc_Coin_01" },
  { id = "first_wealth", cat = "economy",   tier = "easy",   points = 5,  metric = "gold_max",     goal = 100 * G, unit = "gold",
    title = "Erster Reichtum", desc = "Besitze 100 Gold.", icon = "INV_Misc_Coin_02" },
  { id = "gold_digger",  cat = "economy",   tier = "normal", points = 10, metric = "gold_max",     goal = 1000 * G, unit = "gold",
    title = "Goldgräber", desc = "Besitze 1000 Gold.", icon = "INV_Misc_GemVariety_01" },
}

ns.ACH_BY_ID = {}
for _, a in ipairs(ns.ACHIEVEMENTS) do ns.ACH_BY_ID[a.id] = a end

-- Klassen (Classic): Token -> Anzeigename und Position im Klassen-Atlas (4x4-Raster, Interface\WorldStateFrame\ICONS-CLASSES)
ns.CLASS_LEVEL_GOAL = 25
ns.CLASSES = {
  { token = "WARRIOR", name = "Krieger",    tc = { 0, 0.25, 0, 0.25 } },
  { token = "MAGE",    name = "Magier",     tc = { 0.25, 0.5, 0, 0.25 } },
  { token = "ROGUE",   name = "Schurke",    tc = { 0.5, 0.75, 0, 0.25 } },
  { token = "DRUID",   name = "Druide",     tc = { 0.75, 1, 0, 0.25 } },
  { token = "HUNTER",  name = "Jäger",      tc = { 0, 0.25, 0.25, 0.5 } },
  { token = "SHAMAN",  name = "Schamane",   tc = { 0.25, 0.5, 0.25, 0.5 } },
  { token = "PRIEST",  name = "Priester",   tc = { 0.5, 0.75, 0.25, 0.5 } },
  { token = "WARLOCK", name = "Hexenmeister", tc = { 0.75, 1, 0.25, 0.5 } },
  { token = "PALADIN", name = "Paladin",    tc = { 0, 0.25, 0.5, 0.75 } },
}
