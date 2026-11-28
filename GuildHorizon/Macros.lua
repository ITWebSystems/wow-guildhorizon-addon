-- Makro-Sammlung (Reiter "Makros"). Hier einfach erweitern:
--   * Neues Makro: in macros = { ... } einer Klasse bzw. unter general einen Eintrag anhaengen:
--       { title = "Name", info = "Kurze Erklaerung", text = "#showtooltip ...\n/cast ..." }
--     (text: Zeilenumbruch = \n; WoW erlaubt je Makro hoechstens 255 Zeichen, die Anzeige zaehlt mit)
--   * Klasse freischalten: ready = true setzen und macros eintragen (bis dahin "deaktiviert (bald)").
-- Die Makros sind Textvorlagen zum Kopieren; das Addon fuehrt nichts aus. Syntax im Forever-Client: UNVERIFIED.
local _, ns = ...

ns.MACRO_MAX = 255

ns.MACROS = {
  classes = {
    { id = "DRUID",   name = "Druide",    ready = false, macros = {} },
    { id = "HUNTER",  name = "Jäger",     ready = true,  macros = {
      { title = "Mal des Jägers (DE + EN)",
        info = "Zeigt und wirkt Mal des Jägers, egal ob der Client deutsch oder englisch ist. Der Begleiter greift mit an.",
        text = "#showtooltip [known:Hunter's Mark] Hunter's Mark; Mal des Jägers\n/petattack\n/cast [known:Hunter's Mark] Hunter's Mark; Mal des Jägers" },
    } },
    { id = "MAGE",    name = "Magier",    ready = false, macros = {} },
    { id = "PALADIN", name = "Paladin",   ready = false, macros = {} },
    { id = "PRIEST",  name = "Priester",  ready = false, macros = {} },
    { id = "ROGUE",   name = "Schurke",   ready = false, macros = {} },
    { id = "SHAMAN",  name = "Schamane",  ready = false, macros = {} },
    { id = "WARLOCK", name = "Hexer",     ready = false, macros = {} },
    { id = "WARRIOR", name = "Krieger",   ready = false, macros = {} },
  },
  general = {},
}
