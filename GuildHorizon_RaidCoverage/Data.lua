-- Datenbasis des Raid-Planers: Klassen, Skillungen (Rollen), Buffs/Debuffs/Hilfen je Anbieter.
-- Zielspiel ist WoW Forever (Client 1.60.1) - NICHT exakt Classic. Die Eintraege hier sind eine Ausgangsbasis nach Classic-Wissen
-- und fuer Forever ALLES UNVERIFIED (welche Buffs/Totems/Auren es gibt, Talente, Reichweiten, Stapelregeln, deutsche Namen,
-- Raidgroessen, Fraktionsbindung der Klassen). Es gibt bewusst keine Fraktionsregeln (z. B. Paladine auch bei der Horde).
-- Korrekturen nur hier in Data.lua.
local _, RC = ...

RC.CLASSES = {
  { id = "DRUID", name = "Druide" }, { id = "HUNTER", name = "Jäger" }, { id = "MAGE", name = "Magier" },
  { id = "PALADIN", name = "Paladin" }, { id = "PRIEST", name = "Priester" }, { id = "ROGUE", name = "Schurke" },
  { id = "SHAMAN", name = "Schamane" }, { id = "WARLOCK", name = "Hexer" }, { id = "WARRIOR", name = "Krieger" },
}
RC.CLASS_BY_ID = {}
for _, c in ipairs(RC.CLASSES) do RC.CLASS_BY_ID[c.id] = c end

-- Skillungen: id (je Klasse eindeutig), Name, Rolle tank | heal | dps
RC.SPECS = {
  DRUID = { { id = "balance", name = "Gleichgewicht", role = "dps" }, { id = "feral_tank", name = "Wilder Kampf (Tank)", role = "tank" },
            { id = "feral_dps", name = "Wilder Kampf (DPS)", role = "dps" }, { id = "resto", name = "Wiederherstellung", role = "heal" } },
  HUNTER = { { id = "bm", name = "Tierherrschaft", role = "dps" }, { id = "mm", name = "Treffsicherheit", role = "dps" }, { id = "surv", name = "Überleben", role = "dps" } },
  MAGE = { { id = "arcane", name = "Arkan", role = "dps" }, { id = "fire", name = "Feuer", role = "dps" }, { id = "frost", name = "Frost", role = "dps" } },
  PALADIN = { { id = "holy", name = "Heilig", role = "heal" }, { id = "prot", name = "Schutz", role = "tank" }, { id = "ret", name = "Vergeltung", role = "dps" } },
  PRIEST = { { id = "disc", name = "Disziplin", role = "heal" }, { id = "holy", name = "Heilig", role = "heal" }, { id = "shadow", name = "Schatten", role = "dps" } },
  ROGUE = { { id = "assa", name = "Meucheln", role = "dps" }, { id = "combat", name = "Kampf", role = "dps" }, { id = "sub", name = "Täuschung", role = "dps" } },
  SHAMAN = { { id = "ele", name = "Elementar", role = "dps" }, { id = "enh", name = "Verstärkung", role = "dps" }, { id = "resto", name = "Wiederherstellung", role = "heal" } },
  WARLOCK = { { id = "aff", name = "Gebrechen", role = "dps" }, { id = "demo", name = "Dämonologie", role = "dps" }, { id = "destro", name = "Zerstörung", role = "dps" } },
  WARRIOR = { { id = "arms", name = "Waffen", role = "dps" }, { id = "fury", name = "Furor", role = "dps" }, { id = "prot", name = "Schutz", role = "tank" } },
}
RC.SPEC_BY_ID = {}
for cls, list in pairs(RC.SPECS) do
  RC.SPEC_BY_ID[cls] = {}
  for _, s in ipairs(list) do RC.SPEC_BY_ID[cls][s.id] = s end
end

RC.ROLES = { tank = "Tanks", heal = "Heiler", dps = "Schaden" }
RC.SIZES = { 5, 10, 20, 40 }                      -- Gruppengroessen (Classic-Annahme; Forever evtl. anders: hier anpassen)
RC.GROUP_SIZE = 5
RC.ROLE_HINT = { [5] = { tank = 1, heal = 1 }, [10] = { tank = 1, heal = 2 }, [20] = { tank = 2, heal = 4 }, [40] = { tank = 3, heal = 8 } }  -- Richtwerte

-- Kategorien (Reiter): raid = Buffs auf den ganzen Raid, group = wirkt nur in der eigenen 5er-Gruppe, debuff = auf dem Gegner, util = Hilfen
RC.CATS = {
  { id = "raid", name = "Raid" }, { id = "group", name = "Gruppe" }, { id = "debuff", name = "Debuffs" }, { id = "util", name = "Hilfen" },
}

-- Pools: je Anbieter-Spieler nur ein Eintrag gleichzeitig (ein Paladin = ein Segen/eine Aura, ein Schamane = ein Totem je Element,
-- ein Hexer = ein Fluch). Reihenfolge der Eintraege = Prioritaet.
RC.POOLS = {
  blessing = { class = "PALADIN", name = "Segen" }, aura = { class = "PALADIN", name = "Aura" }, curse = { class = "WARLOCK", name = "Fluch" },
  t_earth = { class = "SHAMAN", name = "Erdtotem" }, t_fire = { class = "SHAMAN", name = "Feuertotem" },
  t_water = { class = "SHAMAN", name = "Wassertotem" }, t_air = { class = "SHAMAN", name = "Lufttotem" },
}

-- Effekte. from = Liste moeglicher Anbieter { class, specs = { ... } (nur diese Skillungen) }. core = Pflicht fuer eine gute Raid-Abdeckung.
-- tag = Wer profitiert (Hinweis). en = englischer Name (zum Suchen im Spiel).
local function E(id, cat, name, en, from, core, tag, pool)
  return { id = id, cat = cat, name = name, en = en, from = from, core = core and true or false, tag = tag, pool = pool }
end
local function C(class, specs) return { class = class, specs = specs } end

RC.EFFECTS = {
  -- Raid-Buffs
  E("motw", "raid", "Mal der Wildnis", "Mark of the Wild", { C("DRUID") }, true, "Werte, Rüstung"),
  E("fort", "raid", "Machtwort: Seelenstärke", "Power Word: Fortitude", { C("PRIEST") }, true, "Ausdauer"),
  E("ai", "raid", "Arkane Intelligenz", "Arcane Intellect", { C("MAGE") }, true, "Intelligenz, Mana"),
  E("spirit", "raid", "Göttlicher Wille", "Divine Spirit", { C("PRIEST", { "disc" }) }, false, "Willenskraft (Talent Disziplin)"),
  E("shadowprot", "raid", "Schattenschutz", "Shadow Protection", { C("PRIEST") }, false, "Schattenwiderstand"),
  E("b_wisdom", "raid", "Segen der Weisheit", "Blessing of Wisdom", { C("PALADIN") }, true, "Mana-Regeneration", "blessing"),
  E("b_might", "raid", "Segen der Macht", "Blessing of Might", { C("PALADIN") }, true, "Nahkampf-Angriffskraft", "blessing"),
  E("b_kings", "raid", "Segen der Könige", "Blessing of Kings", { C("PALADIN", { "prot" }) }, true, "Alle Werte +10 % (Talent Schutz)", "blessing"),
  E("b_salv", "raid", "Segen der Rettung", "Blessing of Salvation", { C("PALADIN") }, true, "Bedrohung -30 %", "blessing"),
  E("b_light", "raid", "Segen des Lichts", "Blessing of Light", { C("PALADIN") }, false, "Mehr Heilung", "blessing"),
  E("b_sanct", "raid", "Segen des Refugiums", "Blessing of Sanctuary", { C("PALADIN", { "prot" }) }, false, "Tanks (Talent Schutz)", "blessing"),
  -- Gruppen-Buffs (wirken nur in der eigenen 5er-Gruppe)
  E("battle", "group", "Schlachtruf", "Battle Shout", { C("WARRIOR") }, true, "Nahkampf-Angriffskraft"),
  E("lotp", "group", "Anführer des Rudels", "Leader of the Pack", { C("DRUID", { "feral_tank", "feral_dps" }) }, true, "Nahkampf-Krit (Talent Wilder Kampf)"),
  E("moonkin", "group", "Mondkin-Aura", "Moonkin Aura", { C("DRUID", { "balance" }) }, true, "Zauber-Krit (Talent Gleichgewicht)"),
  E("trueshot", "group", "Aura des Volltreffers", "Trueshot Aura", { C("HUNTER", { "mm" }) }, false, "Angriffskraft (Talent Treffsicherheit)"),
  E("bloodpact", "group", "Blutpakt (Wichtel)", "Blood Pact", { C("WARLOCK") }, false, "Ausdauer, Wichtel beschwören"),
  E("a_devo", "group", "Aura der Hingabe", "Devotion Aura", { C("PALADIN") }, true, "Rüstung", "aura"),
  E("a_conc", "group", "Aura der Konzentration", "Concentration Aura", { C("PALADIN") }, false, "Zauberwirker, Heiler", "aura"),
  E("a_ret", "group", "Aura der Vergeltung", "Retribution Aura", { C("PALADIN") }, false, "Schaden auf Angreifer", "aura"),
  E("a_res", "group", "Widerstandsaura", "Shadow/Frost/Fire Resistance Aura", { C("PALADIN") }, false, "je nach Boss", "aura"),
  E("t_str", "group", "Totem der Erdstärke", "Strength of Earth Totem", { C("SHAMAN") }, true, "Nahkampf (Stärke)", "t_earth"),
  E("t_skin", "group", "Totem der Steinhaut", "Stoneskin Totem", { C("SHAMAN") }, false, "Nahkampfschaden verringern", "t_earth"),
  E("t_trem", "group", "Totem des Erdstoßes", "Tremor Totem", { C("SHAMAN") }, false, "Furcht/Charme-Schutz", "t_earth"),
  E("t_flame", "group", "Totem der Flammenzunge", "Flametongue Totem", { C("SHAMAN") }, false, "Zauberwirker", "t_fire"),
  E("t_frostres", "group", "Totem des Frostwiderstands", "Frost Resistance Totem", { C("SHAMAN") }, false, "je nach Boss", "t_fire"),
  E("t_mana", "group", "Totem der Manaquelle", "Mana Spring Totem", { C("SHAMAN") }, true, "Mana-Regeneration", "t_water"),
  E("t_heal", "group", "Totem des Heilungsstroms", "Healing Stream Totem", { C("SHAMAN") }, false, "Heilung", "t_water"),
  E("t_tide", "group", "Totem der Manaflut", "Mana Tide Totem", { C("SHAMAN", { "resto" }) }, false, "Mana (Talent Wiederherstellung)", "t_water"),
  E("t_fireres", "group", "Totem des Feuerwiderstands", "Fire Resistance Totem", { C("SHAMAN") }, false, "je nach Boss", "t_water"),
  E("t_wf", "group", "Totem des Windzorns", "Windfury Totem", { C("SHAMAN") }, true, "Nahkampf (Extra-Angriffe)", "t_air"),
  E("t_grace", "group", "Totem der Luftanmut", "Grace of Air Totem", { C("SHAMAN") }, false, "Nahkampf (Beweglichkeit)", "t_air"),
  E("t_tranq", "group", "Totem der Luftberuhigung", "Tranquil Air Totem", { C("SHAMAN") }, false, "Bedrohung -20 %", "t_air"),
  E("t_natres", "group", "Totem des Naturwiderstands", "Nature Resistance Totem", { C("SHAMAN") }, false, "je nach Boss", "t_air"),
  -- Debuffs auf dem Gegner
  E("d_sunder", "debuff", "Rüstung zerreißen", "Sunder Armor", { C("WARRIOR") }, true, "Rüstung -, mehr Physisch"),
  E("d_expose", "debuff", "Rüstung freilegen", "Expose Armor", { C("ROGUE") }, false, "Rüstung -"),
  E("d_ff", "debuff", "Feenfeuer", "Faerie Fire", { C("DRUID") }, false, "Rüstung -, Tarnung aufdecken"),
  E("d_tc", "debuff", "Donnerknall", "Thunder Clap", { C("WARRIOR") }, false, "Angriffstempo des Gegners -"),
  E("d_demo", "debuff", "Demoralisierender Ruf", "Demoralizing Shout/Roar", { C("WARRIOR"), C("DRUID", { "feral_tank", "feral_dps" }) }, false, "Angriffskraft des Gegners -"),
  E("d_mark", "debuff", "Mal des Jägers", "Hunter's Mark", { C("HUNTER") }, false, "Fernkampf-Angriffskraft +"),
  E("d_scorch", "debuff", "Versengen", "Scorch", { C("MAGE", { "fire" }) }, false, "Feuerschaden + (Talent Feuer)"),
  E("d_sw", "debuff", "Schattenwebung", "Shadow Weaving", { C("PRIEST", { "shadow" }) }, false, "Schattenschaden + (Talent Schatten)"),
  E("d_jow", "debuff", "Richturteil der Weisheit", "Judgement of Wisdom", { C("PALADIN") }, false, "Mana für Nahkämpfer"),
  E("c_elem", "debuff", "Fluch der Elemente", "Curse of the Elements", { C("WARLOCK") }, true, "Feuer-/Frost-/Arkan-/Schattenschaden +", "curse"),
  E("c_reck", "debuff", "Fluch der Tollkühnheit", "Curse of Recklessness", { C("WARLOCK") }, false, "Rüstung -", "curse"),
  E("c_shadow", "debuff", "Fluch der Schatten", "Curse of Shadow", { C("WARLOCK") }, false, "Schattenschaden +, Rüstung -", "curse"),
  E("c_weak", "debuff", "Fluch der Schwäche", "Curse of Weakness", { C("WARLOCK") }, false, "Angriffskraft des Gegners -", "curse"),
  E("c_tongues", "debuff", "Fluch der Sprachen", "Curse of Tongues", { C("WARLOCK") }, false, "Zauberzeit des Gegners +", "curse"),
  -- Hilfen
  E("u_curse", "util", "Fluch aufheben", "Remove Curse", { C("DRUID"), C("MAGE") }, false, "Flüche entfernen"),
  E("u_dispel", "util", "Magie bannen", "Dispel Magic / Cleanse", { C("PRIEST"), C("PALADIN") }, false, "Magie entfernen"),
  E("u_poison", "util", "Gift heilen", "Cure/Abolish Poison", { C("DRUID"), C("PALADIN"), C("SHAMAN") }, false, "Gift entfernen"),
  E("u_disease", "util", "Krankheit heilen", "Cure/Abolish Disease", { C("PRIEST"), C("PALADIN"), C("SHAMAN") }, false, "Krankheit entfernen"),
  E("u_rebirth", "util", "Kampfwiederbelebung", "Rebirth / Soulstone", { C("DRUID"), C("WARLOCK") }, false, "Gefallene im Kampf zurückholen"),
  E("u_innervate", "util", "Anregen", "Innervate", { C("DRUID") }, false, "Mana für Heiler"),
  E("u_tranq", "util", "Einlullender Schuss", "Tranquilizing Shot", { C("HUNTER") }, false, "Wut entfernen"),
}
RC.EFFECT_BY_ID = {}
for _, e in ipairs(RC.EFFECTS) do RC.EFFECT_BY_ID[e.id] = e end
