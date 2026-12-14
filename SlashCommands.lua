-- /gh status | scan | ruhm | privacy | probe | help
local _, ns = ...

local function onoff(v) return v and "an" or "aus" end

local function status()
  local db = GuildHorizonDB or {}
  local s, set = db.snapshot, db.settings or {}
  ns.say("v" .. ns.VERSION .. " (Datenvertrag v" .. ns.SCHEMA_VERSION .. ", Install-ID " .. tostring(db.install_id) .. ")")
  if s then
    local age = ns.now() - (s.captured_at or 0)
    ns.say("Letzter Snapshot #" .. tostring(s.revision) .. " vor " .. math.floor(age / 60) .. " Min. - Charakter: "
           .. tostring(s.source and s.source.character_name) .. ", Gilde: " .. tostring(s.source and s.source.guild_name or "keine"))
    ns.say("Roster: " .. (s.guild_roster and (#s.guild_roster .. " Eintraege") or "nicht enthalten (noch nicht gelesen oder zu alt)")
           .. "; Position: " .. (s.position and ("Karte " .. tostring(s.position.map_id)) or "keine"))
  else
    ns.say("Noch kein Snapshot. Er entsteht ca. " .. ns.STARTUP_DELAY .. " s nach dem Einloggen oder mit /gh scan.")
  end
  if ns.Progress then
    local m = ns.Progress.Metrics()
    local pts, n = ns.Progress.Points()
    ns.say("Gildenruhm (lokal, vorlaeufig): " .. pts .. " Punkte, " .. n .. "/" .. #ns.ACHIEVEMENTS .. " Erfolge | Monster " .. m.kills
           .. ", Gold gesammelt " .. math.floor(m.gold_earned / 10000) .. ", Gold max. " .. math.floor(m.gold_max / 10000)
           .. ", Einzahlungen " .. math.floor(m.bank_deposit / 10000) .. ", Aufnahmen " .. m.invites .. ", Klassen Lv" .. ns.CLASS_LEVEL_GOAL .. ": " .. m.classes .. "/9")
  end
  if not ns.Active() then ns.say("Keine Gilde: das Addon ruht (nichts wird erfasst).") end
  ns.say("Datenschutz: Position " .. onoff(set.position) .. ", oeffentliche Notizen " .. onoff(set.notes)
         .. " (Senden steuert der Companion; Offiziersnotizen werden nie gelesen).")
  ns.say("Die Datei wird von WoW erst bei /reload oder Abmelden geschrieben.")
  local fb = db.meta and db.meta.forbidden
  if fb then ns.say("Letzte Blockierung (Taint): " .. tostring(fb.func) .. " waehrend " .. tostring(fb.during) .. ", davor: " .. tostring(fb.recent) .. " (" .. tostring(fb.count) .. "x)") end
  if ns.state.lastError then ns.say("FEHLER im Addon: " .. tostring(ns.state.lastError)) end
  if ns.state.lastCommitError then ns.say("Hinweis: letzter Snapshot fehlgeschlagen (" .. tostring(ns.state.lastCommitError) .. ").") end
end

local function privacy(arg1, arg2)
  local set = GuildHorizonDB and GuildHorizonDB.settings
  if not set then return ns.say("Noch nicht geladen.") end
  local key = (arg1 == "position" and "position") or ((arg1 == "notes" or arg1 == "notizen") and "notes") or nil
  if key and (arg2 == "on" or arg2 == "an" or arg2 == "off" or arg2 == "aus") then
    set[key] = (arg2 == "on" or arg2 == "an")
    ns.say(key == "position" and ("Position wird " .. (set.position and "" or "nicht mehr ") .. "gesammelt.")
           or ("Oeffentliche Notizen werden " .. (set.notes and "" or "nicht mehr ") .. "gesammelt."))
    ns.Commit("privacy")
    return
  end
  ns.say("Datenschutz: Position " .. onoff(set.position) .. ", Notizen " .. onoff(set.notes))
  ns.say("Aendern: /gh privacy position on|off   /gh privacy notes on|off")
end

local function help()
  ns.say("Befehle: /gh - Fenster oeffnen/schliessen | /gh status - Zustand im Chat | /gh scan - jetzt erfassen | "
         .. "/gh ruhm - Gildenruhm | /gh log - Kill-Protokoll | /gh spiele - Tetris und Gilden-Bestenliste | /gh makros - Makro-Sammlung | /ghs NAME - wer kann dieses Rezept / hat diesen Beruf (/gh berufe öffnet den Reiter) | /gh bank [gilde] - gespeicherter Inhalt von Bank/Gildenbank | /gh wuerfel - letzte Bedarf/Gier-Wuerfe | /gh raid - RaidCoverage laden/öffnen | /gh guide - RaidGuide (Boss-Taktik) laden/öffnen | /gh hud - Banner/Feed/Beute-Hinweis verschieben | /gh beutetest - Beute-Hinweis testen | /gh beutestatus - Diagnose | /gh wurftest [Item-Nr. ...] - Test-Wuerfelfeed (ohne Nr.: 3 Gegenstaende parallel) | /gh privacy [position|notes] [on|off] | /gh minimap [on|off] | /gh probe - API-Pruefung | /gh help")
  ns.say("Daten landen in GuildHorizonDB; der Companion laedt sie nach /reload oder Abmelden hoch. Dieses Addon nutzt kein Netzwerk; nur die Spiel-Bestwerte gehen per Addon-Nachricht an den Gildenkanal (abschaltbar: Einstellungen > Gilden-Sync).")
end

-- Fenster oeffnen/schliessen; ohne verfuegbare Oberflaeche erscheint die Hilfe im Chat (kein Fehler).
local function window(action)
  local ui = ns.UI
  local ok = false
  if ui then
    if action == "hide" then ui.Hide() ok = true
    elseif action == "show" then ok = ui.Show()
    else ok = ui.Toggle() end
  end
  if not ok then help() end
end

local function minimap(arg)
  local set = GuildHorizonDB and GuildHorizonDB.settings
  if not set then return ns.say("Noch nicht geladen.") end
  if arg == "on" or arg == "an" then set.minimap = true
  elseif arg == "off" or arg == "aus" then set.minimap = false
  else set.minimap = not (set.minimap ~= false) end
  if ns.UI then ns.UI.UpdateMinimapVisibility() end
  ns.say("Minimap-Symbol: " .. onoff(set.minimap ~= false))
end

-- /ghs NAME (und /gh berufe NAME): Chat-Ausgabe der Suche; ohne Namen den Reiter "Berufe" oeffnen
function ns.ProfessionSearch(msg)
  local q = string.gsub(tostring(msg or ""), "^%s+", "")
  q = string.gsub(q, "%s+$", "")
  if q == "" then
    if not (ns.UI and ns.UI.Show(ns.UI.TAB_PROFS or 9)) then ns.say("Benutzung: /ghs NAME – Rezept oder Beruf suchen, z. B. /ghs kreuzfahrer") end
    return
  end
  if ns.Professions then ns.Professions.Say(q) end
end

local function dispatch(msg)
  local words = {}
  for w in string.gmatch(string.lower(msg or ""), "%S+") do words[#words + 1] = w end
  local cmd = words[1]
  if cmd == nil or cmd == "toggle" then window("toggle")
  elseif cmd == "show" or cmd == "open" or cmd == "fenster" then window("show")
  elseif cmd == "hide" then window("hide")
  elseif cmd == "minimap" then minimap(words[2])
  elseif cmd == "log" then
    if ns.Progress then ns.Progress.ToggleLog() end
  elseif cmd == "ruhm" or cmd == "erfolge" then
    if not (ns.UI and ns.UI.Show(2)) then help() end
  elseif cmd == "berufe" or cmd == "professions" then
    ns.ProfessionSearch((string.gsub(tostring(msg or ""), "^%s*%S+%s*", "")))
  elseif cmd == "makros" or cmd == "macros" then
    if not (ns.UI and ns.UI.Show(ns.UI.TAB_MACROS or 6)) then help() end
  elseif cmd == "bank" then
    if ns.UI and ns.UI.BankSelect then ns.UI.BankSelect((words[2] == "gilde" or words[2] == "guild") and "guild" or "personal") end
    if not (ns.UI and ns.UI.Show(ns.UI.TAB_BANK or 8)) then help() end
    if ns.UI and ns.UI.RefreshBank then pcall(ns.UI.RefreshBank) end
  elseif cmd == "posdebug" then
    local u = GuildHorizonDB and GuildHorizonDB.ui
    ns.say("Fensterposition gespeichert: " .. (u and (tostring(u.point) .. "/" .. tostring(u.rel) .. " " .. tostring(u.x) .. " / " .. tostring(u.y)) or "keine"))
    if ns.UI and ns.UI.PosLog then ns.say("jetzt: " .. tostring(ns.UI.PosLog("debug"))) end
    local lg = GuildHorizonDB and GuildHorizonDB.ui_log
    if type(lg) == "table" then for i = math.max(1, #lg - 6), #lg do ns.say(lg[i]) end end
  elseif cmd == "berufdebug" then
    if ns.Professions then for _, l in ipairs(ns.Professions.Debug()) do ns.say(l) end end
  elseif cmd == "bankdebug" then
    if ns.Bank then for _, l in ipairs(ns.Bank.Debug()) do ns.say(l) end end
  elseif cmd == "spiele" or cmd == "tetris" or cmd == "games" then
    if not (ns.UI and ns.UI.Show(ns.UI.TAB_GAMES or 5)) then help() end
  elseif cmd == "status" then status()
  elseif cmd == "scan" then ns.Scan()
  elseif cmd == "privacy" or cmd == "datenschutz" then privacy(words[2], words[3])
  elseif cmd == "wurftest" then
    if ns.Hud then ns.Hud.TestFeed(unpack(words, 2)) end
  elseif cmd == "hud" then
    if ns.Hud then
      local on = ns.Hud.ToggleUnlock()
      ns.say(on and "Banner und Würfel-Feed sind verschiebbar – mit der Maus ziehen, danach /gh hud erneut." or "Positionen gespeichert.")
    end
  elseif cmd == "raid" or cmd == "raidcoverage" or cmd == "guide" or cmd == "raidguide" then
    local id = (cmd == "guide" or cmd == "raidguide") and "raidguide" or "raidcoverage"
    if words[2] == "autoload" and ns.Modules then
      local on = words[3] ~= "off" and words[3] ~= "aus"
      ns.Modules.SetAuto(id, on)
      ns.say(ns.Modules.LIST[id].name .. " wird beim Start " .. (on and "" or "nicht mehr ") .. "geladen.")
    elseif ns.Modules then ns.Modules.Activate(id) end
  elseif cmd == "beutestatus" then
    ns.say(ns.Alerts.Status())
  elseif cmd == "beutetest" then
    local ok, why = ns.Alerts.Test()
    if not ok then ns.say("Beute-Test nicht möglich: " .. tostring(why)) end
  elseif cmd == "wuerfel" or cmd == "rolls" then if ns.Rolls then ns.Rolls.Print() end
  elseif cmd == "probe" then ns.RunProbe()
  else help() end
end

function ns.HandleSlash(msg)
  local ok, err = pcall(dispatch, msg)
  if not ok then ns.Fail("Befehl", err) end
end

local slash = ns.api("SlashCmdList")
if type(slash) == "table" then
  slash["GUILDHORIZON"] = function(msg) ns.HandleSlash(msg) end
  slash["GUILDHORIZONSEARCH"] = function(msg) ns.ProfessionSearch(msg) end   -- /ghs NAME: wer kann das Rezept / welchen Beruf?
  local g = ns.env or _G
  g.SLASH_GUILDHORIZON1 = "/gh"
  g.SLASH_GUILDHORIZON2 = "/guildhorizon"
  g.SLASH_GUILDHORIZONSEARCH1 = "/ghs"
end
