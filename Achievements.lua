-- Katalog des Gildenruhms (Erfolge). Die Punkte sind PROVISORISCH (Excel-Liste folgt). Massgeblich ist spaeter der
-- Server; hier wird nur lokal angezeigt, wie weit dieser Account ist. Neue Erfolge: einfach hier ergaenzen.
-- Metriken (siehe Progress.lua): kills, gold_earned, gold_max, bank_deposit (Kupfer bei Gold), invites, guild_size, classes,
-- max_level, days_active, zones, honor, prof_max, prof_sec, prof_n, prof_masters (Berufe: GetSkillLineInfo, unverified).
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
    { id = "classes",     name = "Stufen & Klassen" },
    { id = "economy",     name = "Wirtschaft" },
    { id = "professions", name = "Berufsfähigkeit" },
    { id = "pvp",         name = "PvP" },
    { id = "adventure",   name = "Abenteuer" },
  } },
}
ns.CAT_BY_ID, ns.MAIN_OF = {}, {}
for _, m in ipairs(ns.CATEGORIES) do
  ns.CAT_BY_ID[m.id] = m
  for _, c in ipairs(m.children) do ns.CAT_BY_ID[c.id] = c; ns.MAIN_OF[c.id] = m.id end
end

ns.ACH_FALLBACK_ICON = "INV_Misc_QuestionMark"

ns.ACHIEVEMENTS = {
  -- Gemeinsam > Gemeinschaft (Gildengroesse aus dem Roster)
  { id = "welcome",      cat = "community_s", tier = "easy",   points = 5,  metric = "guild_size", goal = 5,
    title = "Willkommen in der Gilde", desc = "Die Gilde hat 5 Mitglieder.", icon = "Spell_Holy_LayOnHands" },
  { id = "community",    cat = "community_s", tier = "normal", points = 10, metric = "guild_size", goal = 10,
    title = "Wir sind eine Gemeinschaft", desc = "Die Gilde hat 10 Mitglieder.", icon = "Spell_Holy_DevotionAura" },
  { id = "big_family",   cat = "community_s", tier = "normal", points = 10, metric = "guild_size", goal = 20,
    title = "Eine große Familie", desc = "Die Gilde hat 20 Mitglieder.", icon = "Spell_Holy_PrayerOfHealing" },
  { id = "guild_power",  cat = "community_s", tier = "hard",   points = 25, metric = "guild_size", goal = 50,
    title = "Eine Macht", desc = "Die Gilde hat 50 Mitglieder.", icon = "INV_Banner_02" },
  { id = "guild_30", cat = "community_s", tier = "normal", points = 15, metric = "guild_size", goal = 30,
    title = "Dreißig Mann", desc = "Die Gilde hat 30 Mitglieder.", icon = "INV_Banner_01" },
  { id = "guild_75", cat = "community_s", tier = "epic", points = 50, metric = "guild_size", goal = 75,
    title = "Eine Armee", desc = "Die Gilde hat 75 Mitglieder.", icon = "INV_Banner_03" },
  { id = "guild_100", cat = "community_s", tier = "legendary", points = 100, metric = "guild_size", goal = 100,
    title = "Hundert Mann", desc = "Die Gilde hat 100 Mitglieder.", icon = "INV_Misc_Flag_01" },
  -- Gemeinsam > Wirtschaft
  { id = "bank_no1",     cat = "economy_s",   tier = "normal", points = 10, metric = "bank_deposit", goal = 100 * G, unit = "gold",
    title = "Bank der Nr. 1", desc = "Zahlt gemeinsam 100 Gold in die Gildenbank ein.", icon = "INV_Misc_Coin_17" },
  { id = "bank_vault",   cat = "economy_s",   tier = "hard",   points = 25, metric = "bank_deposit", goal = 1000 * G, unit = "gold",
    title = "Tresor der Gilde", desc = "Zahlt gemeinsam 1000 Gold in die Gildenbank ein.", icon = "INV_Misc_Coin_06" },
  { id = "gold_hoarder", cat = "economy_s",   tier = "hard",   points = 25, metric = "gold_earned", goal = 1000 * G, unit = "gold",
    title = "Goldhorter", desc = "Sammelt gemeinsam 1000 Gold – jede Zunahme zählt.", icon = "INV_Jewelry_Ring_03" },
  { id = "golden_times", cat = "economy_s",   tier = "epic",   points = 50, metric = "gold_earned", goal = 10000 * G, unit = "gold",
    title = "Goldene Zeiten", desc = "Sammelt gemeinsam 10.000 Gold.", icon = "INV_Misc_Coin_05" },
  { id = "dragon_hoard", cat = "economy_s",   tier = "legendary", points = 100, metric = "gold_earned", goal = 100000 * G, unit = "gold",
    title = "Drachenhort", desc = "Sammelt gemeinsam 100.000 Gold.", icon = "INV_Misc_Gem_Variety_01" },
  { id = "bank_small", cat = "economy_s", tier = "easy", points = 5, metric = "bank_deposit", goal = 10 * G, unit = "gold",
    title = "Erste Spende", desc = "Zahlt gemeinsam 10 Gold in die Gildenbank ein.", icon = "INV_Misc_Coin_03" },
  { id = "bank_5000", cat = "economy_s", tier = "epic", points = 50, metric = "bank_deposit", goal = 5000 * G, unit = "gold",
    title = "Staatsschatz", desc = "Zahlt gemeinsam 5000 Gold in die Gildenbank ein.", icon = "INV_Misc_Coin_16" },
  { id = "hoard_100", cat = "economy_s", tier = "easy", points = 5, metric = "gold_earned", goal = 100 * G, unit = "gold",
    title = "Sparschwein", desc = "Sammelt gemeinsam 100 Gold.", icon = "INV_Misc_Coin_04" },
  -- Gemeinsam > Abenteuer
  { id = "first_steps",  cat = "adventure_s", tier = "easy",   points = 5,  metric = "kills", goal = 100,
    title = "Erste Schritte", desc = "Besiegt gemeinsam 100 Gegner.", icon = "INV_Sword_04" },
  { id = "veterans",     cat = "adventure_s", tier = "normal", points = 10, metric = "kills", goal = 1000,
    title = "Veteranen", desc = "Besiegt gemeinsam 1000 Gegner.", icon = "INV_Sword_27" },
  { id = "slayers",      cat = "adventure_s", tier = "epic",   points = 50, metric = "kills", goal = 10000,
    title = "Schlächter", desc = "Besiegt gemeinsam 10.000 Gegner.", icon = "INV_Axe_09" },
  { id = "kills_500", cat = "adventure_s", tier = "easy", points = 5, metric = "kills", goal = 500,
    title = "Jagdgesellschaft", desc = "Besiegt gemeinsam 500 Gegner.", icon = "INV_Weapon_Bow_05" },
  { id = "kills_5000", cat = "adventure_s", tier = "hard", points = 25, metric = "kills", goal = 5000,
    title = "Geißel der Monster", desc = "Besiegt gemeinsam 5000 Gegner.", icon = "INV_Axe_12" },
  { id = "kills_50000", cat = "adventure_s", tier = "legendary", points = 100, metric = "kills", goal = 50000,
    title = "Legende der Schlachtfelder", desc = "Besiegt gemeinsam 50.000 Gegner.", icon = "INV_Sword_48" },
  -- Persoenlich > Gemeinschaft
  { id = "regular",      cat = "community_p", tier = "easy",   points = 5,  metric = "days_active", goal = 3,
    title = "Stammgast", desc = "Spiele an 3 verschiedenen Tagen.", icon = "INV_Misc_PocketWatch_01" },
  { id = "loyal",        cat = "community_p", tier = "normal", points = 10, metric = "days_active", goal = 14,
    title = "Treue Seele", desc = "Spiele an 14 verschiedenen Tagen.", icon = "INV_Misc_PocketWatch_02" },
  { id = "days_7", cat = "community_p", tier = "easy", points = 5, metric = "days_active", goal = 7,
    title = "Woche der Treue", desc = "Spiele an 7 verschiedenen Tagen.", icon = "INV_Misc_PocketWatch_01" },
  { id = "days_30", cat = "community_p", tier = "hard", points = 25, metric = "days_active", goal = 30,
    title = "Monat der Treue", desc = "Spiele an 30 verschiedenen Tagen.", icon = "INV_Misc_PocketWatch_02" },
  { id = "days_100", cat = "community_p", tier = "legendary", points = 100, metric = "days_active", goal = 100,
    title = "Fels der Gilde", desc = "Spiele an 100 verschiedenen Tagen.", icon = "INV_Misc_Rune_01" },
  -- Persoenlich > Stufen & Klassen
  { id = "level_20",     cat = "classes",     tier = "easy",   points = 5,  metric = "max_level", goal = 20,
    title = "Auf dem Weg", desc = "Erreiche Level 20.", icon = "INV_Boots_05" },
  { id = "level_40",     cat = "classes",     tier = "normal", points = 10, metric = "max_level", goal = 40,
    title = "Erfahrener Abenteurer", desc = "Erreiche Level 40.", icon = "INV_Boots_08" },
  { id = "level_60",     cat = "classes",     tier = "hard",   points = 25, metric = "max_level", goal = 60,
    title = "Am Ziel", desc = "Erreiche Level 60.", icon = "INV_Gauntlets_29" },
  { id = "level_10", cat = "classes", tier = "easy", points = 5, metric = "max_level", goal = 10,
    title = "Frischling", desc = "Erreiche Level 10.", icon = "INV_Boots_02" },
  { id = "level_30", cat = "classes", tier = "easy", points = 5, metric = "max_level", goal = 30,
    title = "Fortgeschritten", desc = "Erreiche Level 30.", icon = "INV_Boots_07" },
  { id = "level_50", cat = "classes", tier = "normal", points = 10, metric = "max_level", goal = 50,
    title = "Fast geschafft", desc = "Erreiche Level 50.", icon = "INV_Gauntlets_21" },
  -- Persoenlich > Wirtschaft
  { id = "small_change", cat = "economy",     tier = "easy",   points = 5,  metric = "gold_max", goal = 10 * G, unit = "gold",
    title = "Kleingeld", desc = "Besitze 10 Gold.", icon = "INV_Misc_Coin_01" },
  { id = "first_wealth", cat = "economy",     tier = "easy",   points = 5,  metric = "gold_max", goal = 100 * G, unit = "gold",
    title = "Erster Reichtum", desc = "Besitze 100 Gold.", icon = "INV_Misc_Coin_02" },
  { id = "gold_digger",  cat = "economy",     tier = "normal", points = 10, metric = "gold_max", goal = 1000 * G, unit = "gold",
    title = "Goldgräber", desc = "Besitze 1000 Gold.", icon = "INV_Misc_GemVariety_01" },
  { id = "treasury",     cat = "economy",     tier = "hard",   points = 25, metric = "gold_max", goal = 5000 * G, unit = "gold",
    title = "Schatzkammer", desc = "Besitze 5000 Gold.", icon = "INV_Misc_Coin_05" },
  { id = "rich_20000", cat = "economy", tier = "epic", points = 50, metric = "gold_max", goal = 20000 * G, unit = "gold",
    title = "Reich", desc = "Besitze 20.000 Gold.", icon = "INV_Misc_Gem_Diamond_01" },
  { id = "rich_50000", cat = "economy", tier = "legendary", points = 100, metric = "gold_max", goal = 50000 * G, unit = "gold",
    title = "Krösus", desc = "Besitze 50.000 Gold.", icon = "INV_Misc_Gem_Variety_02" },
  -- Persoenlich > PvP (Ehrenmeldungen)
  { id = "honor_1",      cat = "pvp",         tier = "easy",   points = 5,  metric = "honor", goal = 1,
    title = "Erster Ehrensieg", desc = "Erringe einen ehrenhaften Sieg.", icon = "INV_Jewelry_TrinketPVP_01" },
  { id = "honor_50",     cat = "pvp",         tier = "normal", points = 10, metric = "honor", goal = 50,
    title = "Kriegsveteran", desc = "Erringe 50 ehrenhafte Siege.", icon = "INV_Jewelry_TrinketPVP_02" },
  { id = "honor_10", cat = "pvp", tier = "easy", points = 5, metric = "honor", goal = 10,
    title = "Kampfgeist", desc = "Erringe 10 ehrenhafte Siege.", icon = "INV_Jewelry_TrinketPVP_01" },
  { id = "honor_250", cat = "pvp", tier = "hard", points = 25, metric = "honor", goal = 250,
    title = "Kriegsheld", desc = "Erringe 250 ehrenhafte Siege.", icon = "INV_Jewelry_TrinketPVP_02" },
  { id = "honor_1000", cat = "pvp", tier = "epic", points = 50, metric = "honor", goal = 1000,
    title = "Schlachtenlenker", desc = "Erringe 1000 ehrenhafte Siege.", icon = "INV_Misc_Token_ArgentDawn" },
  { id = "honor_5000", cat = "pvp", tier = "legendary", points = 100, metric = "honor", goal = 5000,
    title = "Geißel der Gegner", desc = "Erringe 5000 ehrenhafte Siege.", icon = "INV_Misc_Head_Dragon_01" },
  -- Persoenlich > Berufsfaehigkeit (Hauptberufe: prof_max/prof_n/prof_masters, Nebenberufe: prof_sec)
  { id = "prof_first", cat = "professions", tier = "easy", points = 5, metric = "prof_n", goal = 1,
    title = "Erster Beruf", desc = "Lerne einen Hauptberuf.", icon = "INV_Misc_Note_01" },
  { id = "prof_two", cat = "professions", tier = "normal", points = 10, metric = "prof_n", goal = 2,
    title = "Zwei Berufe", desc = "Beherrsche zwei Hauptberufe mit einem Charakter.", icon = "INV_Hammer_20" },
  { id = "prof_75", cat = "professions", tier = "easy", points = 5, metric = "prof_max", goal = 75,
    title = "Lehrling", desc = "Erreiche 75 in einem Hauptberuf.", icon = "INV_Misc_Gear_01" },
  { id = "prof_150", cat = "professions", tier = "normal", points = 10, metric = "prof_max", goal = 150,
    title = "Geselle", desc = "Erreiche 150 in einem Hauptberuf.", icon = "INV_Misc_Gear_02" },
  { id = "prof_225", cat = "professions", tier = "hard", points = 25, metric = "prof_max", goal = 225,
    title = "Experte", desc = "Erreiche 225 in einem Hauptberuf.", icon = "INV_Misc_Gear_03" },
  { id = "prof_300", cat = "professions", tier = "epic", points = 50, metric = "prof_max", goal = 300,
    title = "Meister seines Fachs", desc = "Erreiche 300 in einem Hauptberuf.", icon = "INV_Misc_Gear_08" },
  { id = "prof_masters", cat = "professions", tier = "legendary", points = 100, metric = "prof_masters", goal = 2,
    title = "Doppelmeister", desc = "Meistere (300) zwei verschiedene Hauptberufe – auch mit verschiedenen Charakteren.", icon = "INV_Misc_Book_09" },
  { id = "sec_75", cat = "professions", tier = "easy", points = 5, metric = "prof_sec", goal = 75,
    title = "Hobby", desc = "Erreiche 75 in Angeln, Kochkunst oder Erster Hilfe.", icon = "INV_Misc_Fish_02" },
  { id = "sec_150", cat = "professions", tier = "normal", points = 10, metric = "prof_sec", goal = 150,
    title = "Leidenschaft", desc = "Erreiche 150 in einem Nebenberuf.", icon = "INV_Misc_Fish_05" },
  { id = "sec_300", cat = "professions", tier = "hard", points = 25, metric = "prof_sec", goal = 300,
    title = "Alleskönner", desc = "Erreiche 300 in einem Nebenberuf.", icon = "INV_Misc_Fish_08" },
  -- Persoenlich > Abenteuer (besuchte Zonen)
  { id = "explorer_5",   cat = "adventure",   tier = "easy",   points = 5,  metric = "zones", goal = 5,
    title = "Entdecker", desc = "Besuche 5 verschiedene Zonen.", icon = "INV_Misc_Map_01" },
  { id = "explorer_15",  cat = "adventure",   tier = "normal", points = 10, metric = "zones", goal = 15,
    title = "Weltenbummler", desc = "Besuche 15 verschiedene Zonen.", icon = "INV_Misc_Map02" },
  { id = "explorer_30", cat = "adventure", tier = "hard", points = 25, metric = "zones", goal = 30,
    title = "Kartograf", desc = "Besuche 30 verschiedene Zonen.", icon = "INV_Misc_Map_02" },
  { id = "explorer_50", cat = "adventure", tier = "epic", points = 50, metric = "zones", goal = 50,
    title = "Weitgereist", desc = "Besuche 50 verschiedene Zonen.", icon = "INV_Misc_Map03" },
}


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

-- Stufen & Klassen: Meilensteine bei Level 25, 45 und 60 fuer jede Klasse (Metrik cls_<TOKEN> = hoechste Stufe dieser Klasse)
-- und fuer alle Klassen zusammen (classes = Klassen ab Level 25, classes_45, classes_60).
local CLASS_ICON = { WARRIOR = "Warrior", MAGE = "Mage", ROGUE = "Rogue", DRUID = "Druid", HUNTER = "Hunter", SHAMAN = "Shaman",
                     PRIEST = "Priest", WARLOCK = "Warlock", PALADIN = "Paladin" }
local STEPS = {
  { level = 25, tier = "easy",   points = 5,  name = "Aufsteiger" },
  { level = 45, tier = "normal", points = 10, name = "Veteran" },
  { level = 60, tier = "hard",   points = 25, name = "Meister" },
}
for _, c in ipairs(ns.CLASSES) do
  for _, st in ipairs(STEPS) do
    ns.ACHIEVEMENTS[#ns.ACHIEVEMENTS + 1] = { id = "cls_" .. string.lower(c.token) .. "_" .. st.level, cat = "classes", tier = st.tier,
      points = st.points, metric = "cls_" .. c.token, goal = st.level, title = c.name .. ": " .. st.name,
      desc = "Erreiche mit einer Figur der Klasse " .. c.name .. " Level " .. st.level .. ".", icon = "ClassIcon_" .. CLASS_ICON[c.token] }
  end
end
local ALL = {
  { id = "all_classes", metric = "classes",    level = 25, tier = "hard",      points = 25,  title = "Alle Klassen: Aufsteiger" },
  { id = "classes_45",  metric = "classes_45", level = 45, tier = "epic",      points = 50,  title = "Alle Klassen: Veteranen" },
  { id = "classes_60",  metric = "classes_60", level = 60, tier = "legendary", points = 100, title = "Meister aller Klassen" },
}
for _, a in ipairs(ALL) do
  ns.ACHIEVEMENTS[#ns.ACHIEVEMENTS + 1] = { id = a.id, cat = "classes", tier = a.tier, points = a.points, metric = a.metric, goal = #ns.CLASSES,
    title = a.title, desc = "Erreiche mit jeder Klasse Level " .. a.level .. ".", icon = "INV_Shield_09", classes = true, level = a.level }
end

ns.ACH_BY_ID = {}
for _, a in ipairs(ns.ACHIEVEMENTS) do ns.ACH_BY_ID[a.id] = a end
