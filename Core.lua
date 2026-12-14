-- Initialisierung, Events, Zeitsteuerung. Keine hochfrequenten Schleifen: ein 1-s-Ticker, Roster gedrosselt.
local ADDON_NAME, ns = ...

ns.state = ns.state or { lastRosterRequest = -1000 }
local S = ns.state
S.lastRosterAt = S.lastRosterAt or -1000
S.jobs = S.jobs or {}
S.events = S.events or {}

ns.STARTUP_DELAY = 6          -- s nach PLAYER_LOGIN bis zum ersten Snapshot
ns.ROSTER_REFRESH = 300       -- s zwischen automatischen Roster-Abfragen
ns.ROSTER_EVENT_MIN = 60      -- s: ungefragte GUILD_ROSTER_UPDATE-Events hoechstens so oft auswerten
ns.SCAN_FALLBACK = 8          -- s: nach /gh scan notfalls ohne Event auslesen

local EVENTS = { "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "GUILD_ROSTER_UPDATE",
                 "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "PLAYER_GUILD_UPDATE", "PLAYER_LEVEL_UP", "PLAYER_MONEY", "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL",
                 "ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED" }   -- Diagnose: Taint-Meldungen mit den zuletzt behandelten Ereignissen festhalten
local COMBAT_EVENT = "COMBAT_LOG_EVENT_UNFILTERED"   -- wird NICHT registriert: im Forever-Client fuer Addons gesperrt (ADDON_ACTION_FORBIDDEN, Taint-Log 7.12.2026); Kills kommen aus den Chat-Zeilen
local REWARD_EVENTS = { "CHAT_MSG_COMBAT_FACTION_CHANGE", "CHAT_MSG_COMBAT_HONOR_GAIN" }   -- Ruf-/Ehre-Meldungen (Kills zaehlen nur damit)
local ACTIVE_EVENTS = { REWARD_EVENTS[1], REWARD_EVENTS[2], "START_LOOT_ROLL",
                        "LOOT_HISTORY_UPDATE_DROP", "LOOT_HISTORY_UPDATE_ENCOUNTER", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS", "MAIN_SPEC_NEED_ROLL", "CHAT_MSG_ADDON",
                        "GROUP_ROSTER_UPDATE", "GROUP_JOINED", "GROUP_LEFT" }   -- Gruppenwechsel: neue Wuerfel-Sitzung
for _, ev in ipairs(ns.Professions and ns.Professions.EVENT_LIST or {}) do EVENTS[#EVENTS + 1] = ev end   -- Berufsfenster lesen
for _, ev in ipairs(ns.Bank and ns.Bank.EVENT_LIST or {}) do EVENTS[#EVENTS + 1] = ev end   -- Bank-Speicher laeuft auch ohne Gilde (nur lokal)
S.diag = S.diag or { combat = 0, kills = 0, rewards = 0, counted = 0, killMsg = 0, chat = {} }
-- Kandidaten fuer die Chat-Zeile "Euer Charakter besiegt ..." (welches Ereignis sie liefert, ist unverified)
local CHAT_EVENTS = {
  "CHAT_MSG_COMBAT_SELF_HITS", "CHAT_MSG_COMBAT_SELF_MISSES", "CHAT_MSG_COMBAT_MISC_INFO", "CHAT_MSG_COMBAT_XP_GAIN",
  "CHAT_MSG_COMBAT_HOSTILE_DEATH", "CHAT_MSG_COMBAT_FRIENDLY_DEATH", "CHAT_MSG_COMBAT_PARTY_HITS", "CHAT_MSG_COMBAT_PET_HITS",
  "CHAT_MSG_COMBAT_CREATURE_VS_SELF_HITS", "CHAT_MSG_COMBAT_HOSTILEPLAYER_HITS", "CHAT_MSG_SPELL_SELF_DAMAGE", "CHAT_MSG_SPELL_SELF_BUFF",
  "CHAT_MSG_SPELL_PERIODIC_SELF_DAMAGE", "CHAT_MSG_SPELL_PERIODIC_SELF_BUFFS", "CHAT_MSG_SPELL_PARTY_DAMAGE", "CHAT_MSG_SPELL_PET_DAMAGE",
  "CHAT_MSG_SPELL_CREATURE_VS_SELF_DAMAGE", "CHAT_MSG_SYSTEM", "CHAT_MSG_MONSTER_EMOTE", "CHAT_MSG_TEXT_EMOTE",
  "CHAT_MSG_LOOT", "CHAT_MSG_COMBAT_LOG", "CHAT_MSG_COMBAT_SELF_DEATH", "CHAT_MSG_SPELL_AURA_GONE_SELF",
}
local CHAT_SET = {}
for _, ev in ipairs(CHAT_EVENTS) do CHAT_SET[ev] = true end
S.chatEvents = S.chatEvents or {}
ns.ACTIVE_CHECK = 5                                  -- s zwischen Pruefungen "in einer Gilde?"

-- Das Addon arbeitet NUR, solange der Charakter in einer Gilde ist. Ohne Gilde: kein Scan, keine Zaehler, kein Snapshot.
function ns.Active() return S.active == true end

local function setCombatEvent(on)
  local f = ns.frame
  if not f then return end
  local fn = on and f.RegisterEvent or f.UnregisterEvent
  for _, ev in ipairs(ACTIVE_EVENTS) do
    if type(fn) ~= "function" then S.events[ev] = false
    else
      S.curEvent = "Registrierung " .. ev   -- falls der Client hier blockiert, steht es in der Taint-Diagnose
      local ok = pcall(fn, f, ev)
      S.curEvent = nil
      if on then S.events[ev] = ok and true or false end
    end
  end
  for _, ev in ipairs(CHAT_EVENTS) do
    if type(fn) ~= "function" then S.chatEvents[ev] = nil
    else
      local ok = pcall(fn, f, ev)
      if on then S.chatEvents[ev] = ok and true or nil end
    end
  end
end

function ns.OnActivate()
  S.jobs.startup = ns.now() + ns.STARTUP_DELAY
  setCombatEvent(true)
  if ns.Progress then ns.Progress.Start() end
  if ns.Games then pcall(ns.Games.OnActivate) end
  if ns.Members then pcall(ns.Members.OnActivate) end
  if ns.Professions then pcall(ns.Professions.OnActivate) end
end

function ns.OnDeactivate()
  S.jobs.startup, S.jobs.rosterRefresh, S.jobs.scanFallback = nil, nil, nil
  S.wantRoster, S.roster, S.pendingDeposit = false, nil, nil
  setCombatEvent(false)
end

function ns.RefreshActive()
  local ok, v = ns.call("IsInGuild")
  local now = (ok and v) and true or false
  if now == (S.active == true) then return end
  S.active = now
  if now then ns.OnActivate() else ns.OnDeactivate() end
end

-- DB anlegen / migrieren (db_version 1). Alte Probe-Daten (0.0.x) werden verworfen, install_id bleibt erhalten.
function ns.InitDB()
  local db = GuildHorizonDB
  if type(db) ~= "table" then db = {} end
  GuildHorizonDB = db                  -- sofort zuweisen: selbst bei spaeterem Fehler wird eine Tabelle gespeichert
  db.db_version = ns.DB_VERSION
  if db.probe then db.probe = nil end
  if type(db.install_id) ~= "string" or not string.match(db.install_id, "^[A-Za-z0-9_%-]+$") or #db.install_id < 8 then
    db.install_id = ns.random_id()
  end
  if type(db.last_revision) ~= "number" then
    db.last_revision = (type(db.snapshot) == "table" and type(db.snapshot.revision) == "number") and db.snapshot.revision or 0
  end
  if type(db.settings) ~= "table" then db.settings = {} end
  if db.settings.position == nil then db.settings.position = true end   -- lokal sammeln; Senden entscheidet der Companion (Standard: aus)
  if db.settings.notes == nil then db.settings.notes = true end
  if db.settings.minimap == nil then db.settings.minimap = true end
  if db.settings.notify == nil then db.settings.notify = false end   -- ab 0.10.0 standardmaessig aus
  if not db.settings.notify_off_v2 then db.settings.notify_off_v2 = true; db.settings.notify = false end   -- einmalig: alter Standard "an" war nie bewusst gewaehlt
  if db.settings.share_position == nil then db.settings.share_position = false end   -- Opt-in (Sync folgt in 0.5.0)
  if db.settings.sync == nil then db.settings.sync = true end
  if db.settings.roll_overview == nil then db.settings.roll_overview = true end
  if db.settings.bg_image == nil then db.settings.bg_image = true end
  if db.settings.banner == nil then db.settings.banner = true end
  if db.settings.banner_sound == nil then db.settings.banner_sound = true end
  if db.settings.share_professions == nil then db.settings.share_professions = true end   -- Rezepte sind oeffentlich; abschaltbar
  if db.settings.sound_roll1 == nil then db.settings.sound_roll1 = true end
  if db.settings.sound_roll100 == nil then db.settings.sound_roll100 = true end
  if db.settings.roll_feed == nil then db.settings.roll_feed = true end
  if db.settings.roll_history == nil then db.settings.roll_history = true end
  db.settings.map_pins = nil   -- Weltkarten-Markierungen entfernt (0.31.0)
  if type(db.meta) == "table" then db.meta.map_present = nil end
  if type(db.roll_history) ~= "table" then db.roll_history = {} end
  if db.settings.kill_chat == nil then db.settings.kill_chat = false end   -- Chat-Meldung je Gegner: Standard aus
  db.settings.kills_need_reward = nil   -- Schalter entfernt: es zaehlen nur Gegner mit Erfahrung, Ruf oder Ehre (keine Graue-Gegner-Farm)
  if type(db.snapshot) == "table" then db.snapshot.guild_roster = nil end -- Roster aus frueherer Sitzung nie wiederverwenden
  GuildHorizonDB = db
  if ns.Progress then ns.Progress.Init() end
  return db
end

function ns.OnRosterUpdate(force)
  if not S.active then return end
  local now = ns.now()
  if not (force or S.wantRoster or now - S.lastRosterAt >= ns.ROSTER_EVENT_MIN) then return end
  local entries, info = ns.CollectRoster()
  S.lastRosterAt = now
  S.wantRoster = false
  S.jobs.scanFallback = nil
  if entries then
    S.roster = { entries = entries, at = now, info = info }
    if ns.Progress then ns.Progress.OnRoster(entries) end
  else
    S.rosterInfo = info
  end
  local ok, why = ns.Commit("roster")
  if S.reportScan then
    S.reportScan = false
    if entries then
      ns.say("Scan fertig: " .. #entries .. " Roster-Eintraege" .. (info.truncated and " (auf " .. ns.LIMITS.roster .. " begrenzt)" or "")
             .. ". Mit /reload oder beim Abmelden wird die Datei geschrieben.")
    else
      ns.say("Scan: kein Roster gelesen (" .. tostring(info and info.reason or "?") .. "). Bist du in einer Gilde?")
    end
    if not ok then ns.say("Hinweis: Snapshot nicht erstellt (" .. tostring(why) .. ").") end
  end
end

function ns.Scan()
  ns.RefreshActive()
  if not S.active then
    ns.say("Du bist in keiner Gilde - das Addon ruht und erfasst nichts.")
    return false
  end
  S.wantRoster = true
  S.reportScan = true
  S.jobs.scanFallback = ns.now() + ns.SCAN_FALLBACK
  local ok, why = ns.RequestRoster(true)
  if not ok then ns.say("Roster-Anfrage nicht moeglich (" .. tostring(why) .. "); lese vorhandene Daten.") end
  local okc = ns.Commit("scan")   -- Charakter/Position sofort, Roster folgt per Event
  return okc
end

function ns.Tick()
  local now = ns.now()
  local jobs = S.jobs
  if now - (S.lastActiveCheck or -1000) >= ns.ACTIVE_CHECK then
    S.lastActiveCheck = now
    ns.RefreshActive()
  end
  if ns.Professions then ns.Professions.Tick(now) end   -- Lesen auch ohne Gilde (Zweitcharaktere), Senden nur mit Gilde
  if ns.Bank then ns.Bank.Tick(now) end   -- auch ohne Gilde (eigene Bank von Zweitcharakteren)
  if not S.active then return end
  if ns.Games then ns.Games.Tick(now) end
  if ns.Members then ns.Members.Tick(now) end
  if jobs.startup and now >= jobs.startup then
    jobs.startup = nil
    S.wantRoster = true
    ns.RequestRoster(true)
    ns.Commit("startup")
    jobs.scanFallback = jobs.scanFallback or (now + ns.SCAN_FALLBACK)
    jobs.rosterRefresh = now + ns.ROSTER_REFRESH
  end
  if jobs.rosterRefresh and now >= jobs.rosterRefresh then
    jobs.rosterRefresh = now + ns.ROSTER_REFRESH
    S.wantRoster = true
    ns.RequestRoster(false)
    jobs.scanFallback = now + ns.SCAN_FALLBACK
  end
  if jobs.scanFallback and now >= jobs.scanFallback then
    jobs.scanFallback = nil
    ns.OnRosterUpdate(true)      -- Event blieb aus: vorhandene Roster-Daten trotzdem lesen
  end
end

-- Fehler sichtbar machen (Chat, einmal) und in den Daten vermerken; das Addon laeuft weiter.
function ns.Fail(where, err)
  local msg = tostring(where) .. ": " .. tostring(err)
  S.lastError = string.sub(msg, 1, 300)
  if type(GuildHorizonDB) == "table" then
    GuildHorizonDB.meta = type(GuildHorizonDB.meta) == "table" and GuildHorizonDB.meta or {}
    GuildHorizonDB.meta.last_error = S.lastError
  end
  if not S.errorShown then
    S.errorShown = true
    ns.say("Fehler im Addon (" .. S.lastError .. "). Bitte melden - Details mit /gh status.")
  end
end

local function handleEvent(event, arg1, ...)
  if event == "ADDON_ACTION_FORBIDDEN" or event == "ADDON_ACTION_BLOCKED" then
    if arg1 == ns.ADDON_NAME then
      local fn = tostring((...) or "?")
      local recent = table.concat(S.recent or {}, ",")
      if type(GuildHorizonDB) == "table" then
        GuildHorizonDB.meta = type(GuildHorizonDB.meta) == "table" and GuildHorizonDB.meta or {}
        GuildHorizonDB.meta.forbidden = { kind = event, func = fn, at = ns.now(), during = S.curEvent, recent = recent, count = ((GuildHorizonDB.meta.forbidden and GuildHorizonDB.meta.forbidden.count) or 0) + 1 }
      end
      if not S.forbiddenShown then
        S.forbiddenShown = true
        ns.say("Blockiert: " .. fn .. " (waehrend " .. tostring(S.curEvent) .. "; zuletzt: " .. recent .. "). Details mit /gh status - bitte melden.")
      end
    end
    return
  end
  if event == "ADDON_LOADED" then
    if arg1 == ns.ADDON_NAME then ns.InitDB() end
  elseif event == "PLAYER_LOGIN" then
    if type(GuildHorizonDB) ~= "table" then ns.InitDB() end
    ns.RefreshActive()
    if ns.Rolls then pcall(ns.Rolls.HideBlizzard) end
    if ns.Alerts then pcall(ns.Alerts.Hook) end
    if ns.Modules then pcall(ns.Modules.AutoLoad) end
    S.lastActiveCheck = ns.now()
    ns.say("v" .. ns.VERSION .. " geladen - /gh oeffnet das Fenster, /gh help zeigt die Befehle."
           .. (S.active and (" Erster Snapshot in ca. " .. ns.STARTUP_DELAY .. " s.") or " Keine Gilde erkannt - das Addon ruht."))
    if ns.UI then
      local okm, errm = pcall(ns.UI.UpdateMinimapVisibility)
      if not okm then ns.Fail("Minimap", errm) end
    end
  elseif event == "GUILD_ROSTER_UPDATE" then
    ns.OnRosterUpdate(false)
  elseif event == "PLAYER_GUILD_UPDATE" then
    ns.RefreshActive()
  elseif event == "PLAYER_LEVEL_UP" then
    if ns.Progress then ns.Progress.OnLevel(arg1) end
  elseif event == "SKILL_LINES_CHANGED" or event == "CHAT_MSG_SKILL" then
    if ns.Progress and S.active then ns.Progress.OnSkills() end
  elseif event == "PLAYER_MONEY" then
    if ns.Progress then ns.Progress.OnMoney() end
  elseif event == COMBAT_EVENT then
    if ns.Progress then ns.Progress.OnCombat(arg1, ...) end
  elseif event == REWARD_EVENTS[1] or event == REWARD_EVENTS[2] then
    if ns.Progress then ns.Progress.OnReward(event == REWARD_EVENTS[2] and "honor" or "rep") end
  elseif CHAT_SET[event] then
    if ns.Progress then ns.Progress.OnChat(event, arg1) end
    if ns.Rolls then ns.Rolls.OnChat(event, arg1) end
  elseif event == "START_LOOT_ROLL" then
    if ns.Rolls and S.active then ns.Rolls.OnStart(arg1, ...) end
  elseif event == "CANCEL_LOOT_ROLL" then
    if ns.Rolls and S.active then ns.Rolls.OnRollEnd(arg1) end
  elseif event == "CANCEL_ALL_LOOT_ROLLS" then
    if ns.Rolls and S.active then ns.Rolls.OnRollEndAll() end
  elseif event == "MAIN_SPEC_NEED_ROLL" then
    if ns.Rolls and S.active then ns.Rolls.OnNeedRoll(arg1, ...) end
  elseif event == "CHAT_MSG_ADDON" then
    if ns.Games and S.active then ns.Games.OnAddon(arg1, ...) end
    if ns.Members and S.active then ns.Members.OnAddon(arg1, ...) end
    if ns.Professions and S.active then ns.Professions.OnAddon(arg1, ...) end
  elseif ns.Professions and ns.Professions.ISEVENT[event] then
    ns.Professions.OnEvent(event)
  elseif ns.Bank and (ns.Bank.ISEVENT[event]) then
    ns.Bank.OnEvent(event, arg1)
  elseif event == "PLAYER_ENTERING_WORLD" then
    if ns.Rolls and S.active then ns.Rolls.SyncActive(); pcall(ns.Rolls.CheckSession, event) end
  elseif event == "GROUP_ROSTER_UPDATE" or event == "GROUP_JOINED" or event == "GROUP_LEFT" then
    if ns.Rolls and S.active then ns.Rolls.CheckSession(event) end
  elseif event == "LOOT_HISTORY_UPDATE_DROP" or event == "LOOT_HISTORY_UPDATE_ENCOUNTER" then
    if ns.Rolls and S.active then ns.Rolls.OnHistory(event, arg1, ...) end
  elseif event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" then
    if ns.Progress and S.active then ns.Progress.OnZone() end
    if ns.Rolls and S.active and event == "ZONE_CHANGED_NEW_AREA" then pcall(ns.Rolls.CheckSession, event) end
  elseif event == "PLAYER_LOGOUT" then
    if ns.UI and ns.UI.SavePosition then pcall(ns.UI.SavePosition) end
    if GuildHorizonDB and S.active then ns.Commit("logout") end
  end
  -- PLAYER_ENTERING_WORLD / ZONE_CHANGED*: Position wird beim naechsten Commit frisch gelesen (kein eigener Zustand noetig).
end

-- "Geheime Werte" (neuere Engine): Chat-Texte/Absender koennen im Kampf/in Instanzen gesperrt sein. Jede Zeichenkettenoperation darauf
-- aus Addon-Code wird geblockt und taintet die Ausfuehrung. Solche Ereignisse werden daher unbesehen verworfen. UNVERIFIED: issecretvalue.
local function anySecret(...)
  local f = _G and _G.issecretvalue
  if type(f) ~= "function" then return false end
  for i = 1, select("#", ...) do
    local ok, sec = pcall(f, (select(i, ...)))
    if ok and sec then return true end
  end
  return false
end
ns.AnySecret = anySecret

local function onEvent(_, event, ...)
  if type(event) == "string" and event:sub(1, 9) == "CHAT_MSG_" and anySecret(...) then
    S.secretSkipped = (S.secretSkipped or 0) + 1
    return
  end
  if event ~= COMBAT_EVENT then   -- Ring der letzten Ereignisse (nur zur Taint-Diagnose; Kampflog-Ereignis ist zu haeufig)
    local r = S.recent
    if not r then r = {}; S.recent = r end
    r[#r + 1] = event
    if #r > 8 then table.remove(r, 1) end
  end
  S.curEvent = event
  local ok, err = pcall(handleEvent, event, ...)
  S.curEvent = nil
  if not ok then ns.Fail(event, err) end
end
ns.OnEvent = onEvent

function ns.Start()
  local create = ns.api("CreateFrame")
  if type(create) ~= "function" then return false end
  local frame = create("Frame")
  ns.frame = frame
  for _, ev in ipairs(EVENTS) do
    local ok = pcall(frame.RegisterEvent, frame, ev)   -- unbekannte Events duerfen das Addon nicht stoppen
    S.events[ev] = ok and true or false
  end
  frame:SetScript("OnEvent", onEvent)
  local acc = 0
  frame:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + (elapsed or 0)
    if acc >= 1 then
      acc = 0
      local ok, err = pcall(ns.Tick)
      if not ok then ns.Fail("Tick", err) end
    end
  end)
  return true
end

ns.Start()
