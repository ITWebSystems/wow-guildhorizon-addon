-- Farbschemata der Oberflaeche. Das Standard-Schema "stonefield" folgt der Website (Stonefield Crusade: warmes Schwarz,
-- Rot #e0262c, Knochenweiss). Tokens: bg (Fenster), panel/panel2/hover (Flaechen), line (Rahmen), text/bone/muted,
-- accent/accentHi/onAccent (Akzent und Schrift darauf), doneBg (erreichter Erfolg). "auto" waehlt nach Fraktion.
local _, ns = ...

local function t(bg, panel, panel2, hover, line, text, muted, accent, accentHi, onAccent, doneBg)
  return { bg = bg, panel = panel, panel2 = panel2, hover = hover, line = line, text = text, bone = { 0.96, 0.94, 0.93 }, muted = muted,
           accent = accent, accentHi = accentHi, onAccent = onAccent, doneBg = doneBg }
end

ns.THEMES = {
  { id = "stonefield", name = "Stonefield (Rot)", tokens = t(
    { 0.039, 0.027, 0.031, 0.97 }, { 0.075, 0.055, 0.063, 1 }, { 0.108, 0.078, 0.086, 1 }, { 0.150, 0.105, 0.118, 1 },
    { 0.200, 0.122, 0.133, 1 }, { 0.96, 0.93, 0.92 }, { 0.76, 0.72, 0.72 },
    { 0.878, 0.149, 0.173 }, { 0.941, 0.255, 0.247 }, { 0.98, 0.95, 0.94 }, { 0.075, 0.125, 0.085, 1 }) },
  { id = "gold", name = "Gold", tokens = t(
    { 0.055, 0.045, 0.030, 0.97 }, { 0.105, 0.088, 0.058, 1 }, { 0.145, 0.122, 0.080, 1 }, { 0.190, 0.160, 0.105, 1 },
    { 0.260, 0.210, 0.120, 1 }, { 0.96, 0.94, 0.90 }, { 0.80, 0.75, 0.65 },
    { 0.96, 0.74, 0.30 }, { 1.0, 0.83, 0.48 }, { 0.09, 0.07, 0.02 }, { 0.075, 0.15, 0.10, 1 }) },
  { id = "alliance", name = "Allianz (Blau)", tokens = t(
    { 0.030, 0.043, 0.075, 0.97 }, { 0.062, 0.082, 0.130, 1 }, { 0.090, 0.118, 0.180, 1 }, { 0.125, 0.160, 0.240, 1 },
    { 0.150, 0.200, 0.310, 1 }, { 0.92, 0.94, 0.98 }, { 0.70, 0.76, 0.88 },
    { 0.27, 0.55, 0.95 }, { 0.45, 0.72, 1.0 }, { 0.98, 0.99, 1.0 }, { 0.06, 0.14, 0.14, 1 }) },
  { id = "emerald", name = "Smaragd (Grün)", tokens = t(
    { 0.027, 0.047, 0.043, 0.97 }, { 0.055, 0.090, 0.082, 1 }, { 0.080, 0.130, 0.118, 1 }, { 0.110, 0.175, 0.158, 1 },
    { 0.140, 0.235, 0.210, 1 }, { 0.91, 0.96, 0.94 }, { 0.70, 0.82, 0.78 },
    { 0.20, 0.78, 0.52 }, { 0.40, 0.92, 0.68 }, { 0.02, 0.08, 0.05 }, { 0.07, 0.16, 0.10, 1 }) },
  -- Fraktions-Schemata mit farbigen Bildern (art): Fensterhintergrund Media/bg_<art>, Wuerfel-Karten Media/roll_<art>
  { id = "horde", art = "horde", name = "Horde (Bild)", tokens = t(
    { 0.043, 0.024, 0.024, 0.97 }, { 0.082, 0.047, 0.047, 1 }, { 0.118, 0.067, 0.063, 1 }, { 0.165, 0.094, 0.086, 1 },
    { 0.255, 0.133, 0.110, 1 }, { 0.96, 0.92, 0.89 }, { 0.80, 0.72, 0.68 },
    { 0.80, 0.16, 0.14 }, { 0.96, 0.50, 0.28 }, { 0.98, 0.95, 0.92 }, { 0.075, 0.125, 0.085, 1 }) },
  { id = "allianz", art = "allianz", name = "Allianz (Bild)", tokens = t(
    { 0.024, 0.035, 0.071, 0.97 }, { 0.050, 0.070, 0.125, 1 }, { 0.075, 0.100, 0.175, 1 }, { 0.110, 0.145, 0.240, 1 },
    { 0.200, 0.235, 0.330, 1 }, { 0.93, 0.94, 0.98 }, { 0.72, 0.76, 0.88 },
    { 0.27, 0.50, 0.92 }, { 0.96, 0.80, 0.42 }, { 0.98, 0.99, 1.0 }, { 0.06, 0.14, 0.14, 1 }) },
  { id = "violet", name = "Arkan (Violett)", tokens = t(
    { 0.047, 0.035, 0.071, 0.97 }, { 0.085, 0.067, 0.122, 1 }, { 0.122, 0.097, 0.175, 1 }, { 0.165, 0.133, 0.235, 1 },
    { 0.215, 0.170, 0.320, 1 }, { 0.94, 0.92, 0.98 }, { 0.76, 0.72, 0.88 },
    { 0.62, 0.42, 0.95 }, { 0.78, 0.62, 1.0 }, { 0.98, 0.96, 1.0 }, { 0.07, 0.14, 0.13, 1 }) },
}
ns.THEME_BY_ID = {}
for _, th in ipairs(ns.THEMES) do ns.THEME_BY_ID[th.id] = th end
ns.DEFAULT_THEME = "stonefield"

-- Feste Statusfarben (in allen Schemata gleich, wie auf der Website)
ns.STATUS_COLORS = { ok = { 0.37, 0.82, 0.41 }, warn = { 0.94, 0.71, 0.16 }, err = { 0.94, 0.25, 0.25 }, idle = { 0.50, 0.50, 0.55 } }

-- "auto": Horde -> Stonefield (Rot), Allianz -> Blau, sonst Standard
function ns.ResolveTheme(id)
  if id == "auto" then
    local faction
    local ok, f = ns.call("UnitFactionGroup", "player")
    if ok and type(f) == "string" then faction = f end
    local snap = GuildHorizonDB and GuildHorizonDB.snapshot
    if not faction and snap and snap.character then faction = snap.character.faction end
    if faction == "Alliance" then return "alliance" end
    return "stonefield"
  end
  if ns.THEME_BY_ID[id] then return id end
  return ns.DEFAULT_THEME
end
