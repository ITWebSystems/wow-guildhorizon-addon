<p align="center"><img src="docs/img/logo.png" alt="GuildHorizon" width="180"></p>

# GuildHorizon – WoW-Addon

> **Your Guild. Connected.**

Repo `wow-stonefield-addon` (Repo-Name wird später umgestellt). WoW-Addon `GuildHorizon` für World of Warcraft: Forever (Interface 16001 / Client 1.60.1). Lua 5.1, **kein Netzwerkzugriff**: Das Addon sammelt Daten in der SavedVariable `GuildHorizonDB`; der [Companion](https://github.com/ITWebSystems/wow-stonefield-companion) liest die Datei und lädt sie zur [API](https://github.com/ITWebSystems/wow-stonefield-api) hoch.

**Version:** 0.3.2 (Phase 4; Gildenmitglieder werden nie mit unvollständigem Namen gespeichert). **Nur mit Mock-Tests geprüft – im echten Client noch NICHT verifiziert** (siehe [docs/manual-test-checklist.md](docs/manual-test-checklist.md)).

## Was es sammelt
- eigener Charakter: Name, Klasse (Token), Level, Fraktion, GUID
- eigene Position: Karten-ID, x/y (0–1), Zonenname – nur wenn gültig; in Instanzen/bei Fehlern keine
- Gilden-Roster (nur öffentlich sichtbare Felder): Name („Vorname Nachname“), Rang, Level, Klasse, Zone, **öffentliche** Notiz, zuletzt beobachteter Online-Status, GUID
- **Nie:** Offiziersnotizen (Roster-Index 8 wird nicht gelesen, nicht gespeichert; ein Test prüft das), Chat, Inventar, Tokens/Zugangsdaten

Es gibt immer genau **einen** aktuellen Snapshot (kein Wachstum). Das Roster geht nur ein, wenn es aus dieser Sitzung stammt und jünger als 5 Minuten ist. Hinweis: WoW schreibt SavedVariables nur bei `/reload` und Abmelden – „live“ ist das nie; der „Online“-Wert bedeutet *zuletzt beobachtet*.

## Installation
1. Ordner `GuildHorizon/` nach `<WoW>/_forever_/Interface/AddOns/` kopieren (Linux: im Wine-/Proton-Prefix).
2. **WoW komplett beenden und neu starten** – neue Addons erkennt der Client nur beim Start (`/reload` oder Charakterwechsel genügen nicht). Unter „AddOns“ muss *GuildHorizon* erscheinen und aktiviert sein.
3. Beim Einloggen steht im Chat „GuildHorizon: … geladen“; ca. 6 s später entsteht der erste Snapshot.
4. Companion einrichten (GUI oder CLI), der die Datei `…/WTF/Account/<ACCOUNT>/SavedVariables/GuildHorizon.lua` hochlädt.

## Ingame-Fenster
`/gh` (oder Klick auf das **Minimap-Symbol**) öffnet das GuildHorizon-Fenster mit Logo: Status-Ampel in Klartext (Bereit / Snapshot ohne Roster / Noch kein Snapshot / Fehler), Charakter, Gilde, Roster-Anzahl, Position und letzter Snapshot, die Schaltflächen **Jetzt scannen**, **Status im Chat** und **Hilfe**, die Datenschutz-Schalter (Position, öffentliche Notizen, Minimap-Symbol) und eine Kurzanleitung. Fenster ziehen = verschieben (wird gemerkt), `ESC` schließt. Minimap-Symbol: Linksklick Fenster, Rechtsklick scannen, ziehen = verschieben.
Die Oberfläche nutzt **keine** Blizzard-Vorlagen (eigene Texturen/Schriften), wird erst beim ersten Öffnen erzeugt und ist fehlergeschützt: ein UI-Problem kann die Datenerfassung nie stören. **Im echten Client noch nicht gesehen** – Vorschau aus dem Mock: `tests/dump_ui.lua` + `tests/render_ui.py` (grob, Schrift/Skalierung weichen ab).

## Befehle (`/gh` oder `/guildhorizon`)
| Befehl | Wirkung |
| --- | --- |
| `/gh` | Fenster öffnen/schließen (auch `/gh show`, `/gh hide`) |
| `/gh status` | Zustand: letzter Snapshot, Roster-Anzahl, Position, Datenschutz |
| `/gh scan` | Roster anfragen und Snapshot jetzt erstellen (Datei erst nach `/reload`) |
| `/gh privacy [position\|notes] [on\|off]` | Position / öffentliche Notizen sammeln ein/aus (Standard: an – **gesendet** wird erst, wenn der Companion es erlaubt; dort ist die Position standardmäßig aus) |
| `/gh minimap [on\|off]` | Minimap-Symbol ein/aus |
| `/gh probe` | prüft, welche APIs/Events im Client existieren (Diagnose) |
| `/gh help` | Hilfe |

## Aufbau
`Util.lua` (Hilfen, Limits) · `Character.lua` · `Position.lua` · `Guild.lua` (Roster per fester Indexposition) · `Snapshot.lua` · `Core.lua` (Events, 1-s-Ticker, Drosselung: Roster-Anfrage ≥ 15 s, ungefragte Events ≥ 60 s, Auto-Refresh alle 5 Min.) · `UI.lua` (Fenster, Minimap-Symbol) · `SlashCommands.lua` · `Probe.lua` · `Media/` (Logo als TGA). Alle API-Aufrufe sind `pcall`-geschützt; fehlende Felder werden weggelassen, nie erfunden. Format der Datei: [Companion-Doku](https://github.com/ITWebSystems/wow-stonefield-companion/blob/main/docs/savedvariables-format.md); Datenvertrag v1 im API-Repo.

## Tests
```bash
lua5.1 tests/test_addon.lua     # WoW nutzt Lua 5.1; auch luajit und lua5.4+ möglich
```
Mock-Umgebung (`tests/harness.lua`, inkl. Fake-Widgets für die GUI) prüft u. a.: Migration, kompletter Ablauf, Offiziersnotiz nie in den Daten, Drosselung/Event-Sturm, Datenschutzschalter, fehlende/fehlerhafte APIs, Vertragslimits (UTF-8-sicheres Kürzen, Roster ≤ 1000), Slash-Befehle, GUI (Öffnen, Status-Ampel, Schalter, Buttons, Minimap-Symbol, Fehlerfall). **Kein Ersatz für den Test im Spiel.** luacheck (`.luacheckrc`) ist nicht installiert und wurde nicht ausgeführt.

## Kompatibilität
| Addon | Datenvertrag | `db_version` | Companion | API |
| --- | --- | --- | --- | --- |
| 0.3.2 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.3.1 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.3.0 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
