-- Baut den Snapshot (Format: docs/savedvariables-format.md im Companion-Repo, db_version 1) und schreibt ihn in
-- GuildHorizonDB.snapshot. Es gibt immer genau EINEN aktuellen Snapshot (kein unbegrenztes Wachstum).
-- Das Roster geht nur ein, wenn es aus dieser Sitzung stammt und juenger als ROSTER_MAX_AGE ist; ein veraltetes
-- Roster wuerde sonst mit neuem captured_at faelschlich als frisch gelten.
local _, ns = ...

ns.ROSTER_MAX_AGE = 300

local function settings()
  return (GuildHorizonDB and GuildHorizonDB.settings) or {}
end

function ns.BuildSnapshot(now)
  now = now or ns.now()
  local char = ns.CollectCharacter()
  local guildName, inGuild = ns.CollectGuildName()
  local roster = ns.state.roster
  local entries
  if inGuild ~= false and roster and (now - roster.at) <= ns.ROSTER_MAX_AGE then entries = roster.entries end

  -- Eigener Name: das Roster liefert den VOLLEN Namen ("Vorname Nachname"); UnitName kann kuerzer sein (unverified).
  -- Der volle Name wird gemerkt (je GUID), damit er auch ohne frisches Roster (z. B. beim Abmelden) nicht auf
  -- den kuerzeren UnitName zurueckfaellt.
  local S = ns.state
  if entries and char.guid then
    for _, e in ipairs(entries) do
      if e.guid == char.guid then S.fullName = { guid = char.guid, name = e.name } break end
    end
  end
  if S.fullName and char.guid and S.fullName.guid == char.guid then char.name = S.fullName.name end
  if not char.name then return nil, "charakter-unbekannt" end
  -- In einer Gilde gilt der Name erst als vollstaendig, wenn er aus dem Roster stammt. Ein Snapshot mit dem
  -- kuerzeren UnitName wuerde beim Hochladen einen falschen (doppelten) Charakter anlegen.
  if inGuild == true and not (S.fullName and S.fullName.guid == char.guid) then return nil, "name-unvollstaendig" end

  local snap = {
    captured_at = now,
    addon_version = ns.VERSION,
    source = { realm = ns.CollectRealm() or "unbekannt", guild_name = guildName, character_name = char.name },
    character = char,
  }
  local okb, version, build = ns.call("GetBuildInfo")
  if okb and type(version) == "string" then
    snap.client_build = ns.trunc(build and (version .. " (" .. tostring(build) .. ")") or version, 32)
  end
  if settings().position ~= false then snap.position = ns.CollectPosition() end
  if entries then snap.guild_roster = entries end
  return snap
end

function ns.Commit(reason)
  if not ns.state.active then return false, "keine-gilde" end
  -- Beim Abmelden (und bei fehlgeschlagenem Roster-Lesen) mit veraltetem Roster NICHT neu schreiben: der Snapshot waere sonst ohne Roster, waehrend der
  -- vorhandene (mit Roster, ehrlicher captured_at) besser ist. Der Companion laedt dann diesen hoch.
  if (reason == "logout" or reason == "roster") and ns.state.roster and ns.now() - ns.state.roster.at > ns.ROSTER_MAX_AGE then
    local cur = GuildHorizonDB and GuildHorizonDB.snapshot
    if type(cur) == "table" and cur.guild_roster then return false, "roster-veraltet" end
  end
  -- Beim Abmelden das Roster noch einmal aus dem Client-Cache lesen (keine Serveranfrage noetig); so entsteht
  -- auch in kurzen Sitzungen ein Snapshot mit vollem Namen.
  if reason == "logout" and ns.state.roster == nil then
    local entries = ns.CollectRoster()
    if entries then ns.state.roster = { entries = entries, at = ns.now() } end
  end
  local snap, why = ns.BuildSnapshot()
  if not snap then
    ns.state.lastCommitError = why
    return false, why
  end
  local db = GuildHorizonDB
  db.last_revision = (db.last_revision or 0) + 1
  snap.revision = db.last_revision
  db.snapshot = snap
  ns.state.lastCommitAt = snap.captured_at
  ns.state.lastCommitReason = reason
  ns.state.lastCommitError = nil
  if ns.Progress then pcall(ns.Progress.Touch) end
  return true
end
