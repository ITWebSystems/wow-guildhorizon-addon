-- Fraktions-Themes der Oberflaeche (EINZIGE Stelle, an der Farben definiert werden). Zwei Themes mit identischer Komponentenstruktur:
-- "allianz" (Stormwind: koeniglich, blau/gold) und "horde" (Orgrimmar: duester, rot/bronze); dazu "auto" (nach Spielerfraktion).
-- Alle Komponenten holen Farben ueber Rollen (UI.COLORS[rolle]); es gibt keine festen Farben in einzelnen Komponenten.
-- Tokens (Hex laut Gestaltungsvorgabe):
--   bg         Hauptfenster                 panel / panel2   Flaechen (dunkel / sekundaer)      hover  erhoehte Flaeche (= Elevated Surface)
--   line       Hauptrahmen                  gold / goldHi    Primaer- / Hellgold (Rahmen, Ueberschriften, aktive Markierung)
--   accent     Fraktionsfarbe (Blau / Rot)  accentLight      helle Fraktionsfarbe (Hover, Glow)   accentDark  dunkle Fraktionsfarbe
--   text       Haupttext                    textSecondary    Nebentext                           textMuted   gedaempft (deaktiviert, Hinweise)
-- Abgeleitete Rollen fuer vorhandene Komponenten: accentHi = goldHi (Ueberschriften/aktive Marker gold), muted = textSecondary
-- (lesbarer Nebentext), dim = textMuted, onAccent = Schrift auf Akzentflaeche, doneBg = erreichter Erfolg.
-- Gespeicherte Altwerte: "stonefield" -> horde, "alliance" -> allianz, "gold"/"emerald"/"violet" (entfallen) -> auto.
local _, ns = ...

local function hex(h)
  h = string.gsub(h, "^#", "")
  return { tonumber(string.sub(h, 1, 2), 16) / 255, tonumber(string.sub(h, 3, 4), 16) / 255, tonumber(string.sub(h, 5, 6), 16) / 255, 1 }
end

-- Fenster-Flaeche ist leicht durchscheinend (Hintergrundbild darunter bleibt unveraendert)
local function build(p)
  local bg = hex(p.bg); bg[4] = 0.97
  return {
    bg = bg, panel = hex(p.panel), panel2 = hex(p.panel2), hover = hex(p.elevated), line = hex(p.border),
    gold = hex(p.gold), goldHi = hex(p.goldHi), accent = hex(p.accent), accentLight = hex(p.accentLight), accentDark = hex(p.accentDark),
    text = hex(p.text), bone = hex(p.bone), textSecondary = hex(p.text2), textMuted = hex(p.muted),
    accentHi = hex(p.goldHi), muted = hex(p.text2), dim = hex(p.muted), onAccent = hex(p.onAccent), doneBg = hex(p.done),
  }
end

ns.THEMES = {
  -- art: Name des farbigen Fensterhintergrunds Media/bg_<art> (UNVERAENDERT) und der Zierecken Media/orn_<art>
  { id = "allianz", art = "allianz", name = "Allianz", tokens = build({
    bg = "#101820", panel = "#17232D", panel2 = "#1E303D", elevated = "#263B49", border = "#405666",
    gold = "#C6A15B", goldHi = "#E2C47D", accent = "#3C78B5", accentLight = "#77A9D6", accentDark = "#2B5683",
    text = "#E9E4D8", bone = "#F4EFE3", text2 = "#A9B2B9", muted = "#747F88", onAccent = "#F4F8FC", done = "#12302F" }) },
  -- Horde: "hellrot" ist abgeleitet (die Vorgabe nennt nur Horde Red und Dark Red)
  { id = "horde", art = "horde", name = "Horde", tokens = build({
    bg = "#17100F", panel = "#241715", panel2 = "#33201D", elevated = "#402823", border = "#634039",
    gold = "#B98C49", goldHi = "#D9AC60", accent = "#A63C35", accentLight = "#C95B52", accentDark = "#712A28",
    text = "#E9E0D5", bone = "#F5ECDF", text2 = "#B5A49A", muted = "#81736D", onAccent = "#FAF1E8", done = "#1C2A1A" }) },
}
ns.THEME_BY_ID = {}
for _, th in ipairs(ns.THEMES) do ns.THEME_BY_ID[th.id] = th end
ns.DEFAULT_THEME = "horde"
ns.THEME_ALIAS = { stonefield = "horde", alliance = "allianz", gold = "auto", emerald = "auto", violet = "auto" }

-- Feste Statusfarben (in beiden Themes gleich, wie auf der Website)
ns.STATUS_COLORS = { ok = { 0.37, 0.82, 0.41 }, warn = { 0.94, 0.71, 0.16 }, err = { 0.94, 0.25, 0.25 }, idle = { 0.50, 0.50, 0.55 } }

-- "auto": Allianz -> Allianz, sonst Horde
function ns.ResolveTheme(id)
  id = ns.THEME_ALIAS[id] or id
  if id == "auto" then
    local faction
    local ok, f = ns.call("UnitFactionGroup", "player")
    if ok and type(f) == "string" then faction = f end
    local snap = GuildHorizonDB and GuildHorizonDB.snapshot
    if not faction and snap and snap.character then faction = snap.character.faction end
    if faction == "Alliance" then return "allianz" end
    return "horde"
  end
  if ns.THEME_BY_ID[id] then return id end
  return ns.DEFAULT_THEME
end
