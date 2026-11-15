# Manuelle Testcheckliste – Forever-Client (Phase 0)

Status: teilweise erledigt (Build- und Roster-Dump durch den Nutzer, siehe api-compatibility.md); Rest offen. Ergebnisse hier mit Datum, Build, OS eintragen.

## Installation

1. WoW-Ordner finden, z. B. `<WoW>/_forever_/Interface/AddOns/` (Pfad **im eigenen Setup prüfen**; unter Linux ggf. im Wine-/Proton-Prefix).
2. Ordner `WoWForever/` aus diesem Repo nach `Interface/AddOns/WoWForever/` kopieren.
3. Client starten, im Charakterauswahl-Menü „AddOns“ → `WoW-Forever Guild Hub (Probe)` aktivieren. Falls „veraltet“: „Veraltete Addons laden“ aktivieren und Interface-Version notieren.

## Tests

| # | Schritt | Erwartung | Ergebnis |
| --- | --- | --- | --- |
| 1 | Einloggen | keine Lua-Fehler (`/console scriptErrors 1`) | |
| 2 | `/dump GetBuildInfo()` | Build/Interface notieren → `.toc` prüfen | |
| 3 | `/dump C_Map.GetBestMapForUnit("player")` | Zahl oder nil | |
| 4 | `/dump C_Map.GetPlayerMapPosition(C_Map.GetBestMapForUnit("player"),"player")` | Objekt mit `:GetXY()` | |
| 5 | `/dump IsInGuild(), GetGuildInfo("player")` | Werte notieren | |
| 6 | `/dump GetNumGuildMembers()` und `/dump GetGuildRosterInfo(1)` | **Rückgabereihenfolge exakt notieren** | |
| 7 | `/dump GetProfessions` und `/dump C_GuildInfo` | existiert? | |
| 8 | `/wfprobe` | Chatmeldung | |
| 9 | `/reload` | Datei schreibt sich | |
| 10 | Datei prüfen: `<WoW>/_forever_/WTF/Account/<ACCOUNT>/SavedVariables/WoWForever.lua` | enthält `WoWForeverDB.probe`; `api_present` ausgefüllt | |
| 11 | Datei (anonymisiert) als Fixture ablegen | `tests/fixtures/real-*.lua` | |
| 12 | Auf Linux/Wine: Pfad der Datei dokumentieren | in `api-compatibility.md` | |

Danach `api-compatibility.md` Spalte „geprüft“ mit `ja`, Datum, Build ausfüllen.
