-- Katalog des Gildenruhms (Erfolge). Die Punkte sind PROVISORISCH (Excel-Liste folgt). Massgeblich ist spaeter der
-- Server; hier wird nur lokal angezeigt, wie weit dieser Account ist. Neue Erfolge: einfach hier ergaenzen.
-- Metriken (siehe Progress.lua): kills, gold_earned, gold_max, bank_deposit (Kupfer bei Gold), invites, guild_size, classes.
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

-- Kategorien wie bei Blizzard: Hauptkategorie > Unterkategorie. Leere Unterkategorien zeigen einen Hinweis ("soon").
ns.CATEGORIES = {
  { id = "shared", name = "Gemeinsam", note = "Die ganze Gilde zählt zusammen.", children = {
    { id = "community_s", name = "Gemeinschaft" },
    { id = "economy_s",   name = "Wirtschaft" },
    { id = "adventure_s", name = "Abenteuer" },
  } },
  { id = "personal", name = "Persönlich", note = "Deine eigenen Erfolge – sie zählen für den Gildenruhm.", children = {
    { id = "community_p", name = "Gemeinschaft" },
    { id = "classes",     name = "Klassen" },
    { id = "economy",     name = "Wirtschaft" },
    { id = "professions", name = "Berufsfähigkeit", soon = "Berufserfolge kommen nach und nach dazu." },
    { id = "pvp",         name = "PvP", soon = "PvP-Erfolge kommen nach und nach dazu." },
    { id = "adventure",   name = "Abenteuer", soon = "Dungeons und Raids kommen nach und nach dazu." },
  } },
}
ns.CAT_BY_ID, ns.MAIN_OF = {}, {}
for _, m in ipairs(ns.CATEGORIES) do
  ns.CAT_BY_ID[m.id] = m
  for _, c in ipairs(m.children) do ns.CAT_BY_ID[c.id] = c; ns.MAIN_OF[c.id] = m.id end
end

ns.ACH_FALLBACK_ICON = "INV_Misc_QuestionMark"

ns.ACHIEVEMENTS = {
  { id = "welcome",      cat = "community_s", tier = "easy",   points = 5,  metric = "guild_size",   goal = 5,
    title = "Willkommen in der Gilde", desc = "Die Gilde hat 5 Mitglieder.", icon = "Spell_Holy_LayOnHands" },
  { id = "community",    cat = "community_s", tier = "normal", points = 10, metric = "guild_size",   goal = 10,
    title = "Wir sind eine Gemeinschaft", desc = "Die Gilde hat 10 Mitglieder.", icon = "Spell_Holy_DevotionAura" },
  { id = "first_steps",  cat = "adventure_s", tier = "easy",   points = 5,  metric = "kills",        goal = 100,
    title = "Erste Schritte", desc = "Besiegt gemeinsam 100 Gegner, die Ruf oder Ehre geben.", icon = "INV_Sword_04" },
  { id = "bank_no1",     cat = "economy_s",   tier = "normal", points = 10, metric = "bank_deposit", goal = 100 * G, unit = "gold",
    title = "Bank der Nr. 1", desc = "Zahlt gemeinsam 100 Gold in die Gildenbank ein.", icon = "INV_Misc_Coin_17" },
  { id = "gold_hoarder", cat = "economy_s",   tier = "hard",   points = 25, metric = "gold_earned",  goal = 1000 * G, unit = "gold",
    title = "Goldhorter", desc = "Sammelt gemeinsam 1000 Gold – jede Zunahme zählt.",
    icon = "INV_Jewelry_Ring_03" },
  { id = "recruiter",    cat = "community_p", tier = "easy",   points = 5,  metric = "invites",      goal = 5,
    title = "Anwerber", desc = "Nimm 5 Mitglieder über das Spiel in die Gilde auf.", icon = "Spell_Holy_Restoration" },
  { id = "all_classes",  cat = "classes",     tier = "hard",   points = 25, metric = "classes",      goal = 9,
    title = "Meister aller Klassen", desc = "Erreiche mit jeder Klasse Level 25.", icon = "INV_Shield_09", classes = true },
  { id = "small_change", cat = "economy",     tier = "easy",   points = 5,  metric = "gold_max",     goal = 10 * G, unit = "gold",
    title = "Kleingeld", desc = "Besitze 10 Gold.", icon = "INV_Misc_Coin_01" },
  { id = "first_wealth", cat = "economy",     tier = "easy",   points = 5,  metric = "gold_max",     goal = 100 * G, unit = "gold",
    title = "Erster Reichtum", desc = "Besitze 100 Gold.", icon = "INV_Misc_Coin_02" },
  { id = "gold_digger",  cat = "economy",     tier = "normal", points = 10, metric = "gold_max",     goal = 1000 * G, unit = "gold",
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
