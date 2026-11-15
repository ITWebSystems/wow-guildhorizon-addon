# Manuelle Testcheckliste – Forever-Client (Addon 0.1.0)

Status: **offen** – das Addon ist nur mit Mocks getestet. Ergebnisse mit Datum, Build, OS eintragen. Bereits per Dump geprüft: `GetBuildInfo`, `GetGuildRosterInfo(4)`, `C_Map`-Position (siehe `api-compatibility.md`).

## Installation
1. Ordner `WoWForever/` nach `<WoW>/_forever_/Interface/AddOns/WoWForever/` kopieren (Linux: im Wine-/Proton-Prefix; Pfad notieren).
2. Im Charaktermenü „AddOns“: **WoW-Forever Guild Hub** aktivieren (Interface 16001 = Client-Version, sollte nicht „veraltet“ sein).
3. Alte Probe-Datei (`WoWForever.lua` vom Probe-Addon) kann bleiben, wird automatisch migriert.

## Tests im Spiel
| # | Schritt | Erwartung | Ergebnis |
| --- | --- | --- | --- |
| 1 | `/console scriptErrors 1`, einloggen | keine Lua-Fehler | |
| 2 | `/wf help` | Befehlsliste | |
| 3 | `/wf probe` | „API-Prüfung: n von 22 vorhanden“, Events registriert – **Ausgabe notieren** | |
| 4 | `/dump UnitName("player")` und `/dump UnitFullName("player")` | voller Name oder nur Vorname? | |
| 5 | `/dump GetRealmName()` und `/dump GetNumGuildMembers()` | Wert notieren | |
| 6 | ~10 s nach Login: `/wf status` | Snapshot #n, Roster: Anzahl > 0 | |
| 7 | `/wf scan` | „Scan fertig: N Roster-Einträge“ | |
| 8 | `/wf privacy`, `/wf privacy position off`, danach `/wf status` | Position „keine“ | |
| 9 | `/wf privacy position on` | wieder aktiv | |
| 10 | Zone wechseln (offene Welt, Stadt, **Instanz/Dungeon**), `/wf scan`, `/wf status` | Position Karte/„keine“ ohne Fehler | |
| 11 | `/reload` | Datei `…/WTF/Account/<ACCOUNT>/SavedVariables/WoWForever.lua` aktualisiert | |
| 12 | Datei öffnen und prüfen | enthält `snapshot` mit `guild_roster`, **keine** Offiziersnotiz (suche nach deinem Offiziersnotiz-Text!) | |
| 13 | Companion: `wowforever-sync scan` bzw. GUI „Jetzt synchronisieren“ | Datei gültig, Upload ok | |
| 14 | Web/Datenbank prüfen | Mitglieder, Notizen, Berufe sichtbar | |
| 15 | Gilde verlassen/ohne Gilde testen (falls möglich) | kein Fehler, kein Roster | |
| 16 | Abmelden, erneut einloggen | neue Revision, kein altes Roster | |

## Rückmeldung
Bitte die Ausgabe von `/wf probe`, die Ergebnisse von 4/5 und die Datei (Namen/Notizen gerne anonymisiert) als `tests/fixtures/real-*.lua` (wird nicht committet, `.gitignore`) bereitstellen – damit werden Parser, Vertrag und die Tabelle „geprüft“ abgeglichen.
