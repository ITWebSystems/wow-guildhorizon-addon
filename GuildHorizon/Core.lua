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
                 "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED" }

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
  if type(db.snapshot) == "table" then db.snapshot.guild_roster = nil end -- Roster aus frueherer Sitzung nie wiederverwenden
  GuildHorizonDB = db
  return db
end

function ns.OnRosterUpdate(force)
  local now = ns.now()
  if not (force or S.wantRoster or now - S.lastRosterAt >= ns.ROSTER_EVENT_MIN) then return end
  local entries, info = ns.CollectRoster()
  S.lastRosterAt = now
  S.wantRoster = false
  S.jobs.scanFallback = nil
  if entries then
    S.roster = { entries = entries, at = now, info = info }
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

local function handleEvent(event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 == ns.ADDON_NAME then ns.InitDB() end
  elseif event == "PLAYER_LOGIN" then
    if type(GuildHorizonDB) ~= "table" then ns.InitDB() end
    S.jobs.startup = ns.now() + ns.STARTUP_DELAY
    ns.say("v" .. ns.VERSION .. " geladen - /gh oeffnet das Fenster, /gh help zeigt die Befehle. Erster Snapshot in ca. " .. ns.STARTUP_DELAY .. " s.")
    if ns.UI then
      local okm, errm = pcall(ns.UI.UpdateMinimapVisibility)
      if not okm then ns.Fail("Minimap", errm) end
    end
  elseif event == "GUILD_ROSTER_UPDATE" then
    ns.OnRosterUpdate(false)
  elseif event == "PLAYER_LOGOUT" then
    if GuildHorizonDB then ns.Commit("logout") end
  end
  -- PLAYER_ENTERING_WORLD / ZONE_CHANGED*: Position wird beim naechsten Commit frisch gelesen (kein eigener Zustand noetig).
end

local function onEvent(_, event, arg1)
  local ok, err = pcall(handleEvent, event, arg1)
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
