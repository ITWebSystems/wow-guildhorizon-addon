# Changelog

Format nach [Keep a Changelog](https://keepachangelog.com/de/), Versionierung nach SemVer.

## [0.0.4] – 2026-11-15

### Geändert
- Doku: `C_Map.GetBestMapForUnit`/`GetPlayerMapPosition`/`GetMapInfo` und Zonentexte im Client 1.60.1 geprüft (Desolace, Thunder Bluff). Instanz-Test offen.

## [0.0.3] – 2026-11-15

### Geändert
- `GetBuildInfo()` im Client geprüft: 1.60.1, Build 70938, Interface `16001` bestätigt (`.toc` stimmt).

## [0.0.2] – 2026-11-15

### Geändert
- `docs/api-compatibility.md`: `GetGuildRosterInfo(4)` per echtem `/dump` teilweise verifiziert (Feldtabelle, Offiziersnotiz geschwärzt). Rest bleibt `unverified`.

## [0.0.1] – 2026-11-15

### Hinzugefügt
- Probe-Addon `WoWForever` (Probe.lua, Core.lua, `.toc` Interface 16001 – unverifiziert), Slash `/wfprobe`.
- API-Kompatibilitätsdokument (alle Einträge `unverified`) und manuelle Testcheckliste.
- Lua-Mocktest und synthetische SavedVariables-Fixture.
- `.luacheckrc` mit WoW-Globals.

### Tests
- `lua tests/test_probe.lua`: bestanden (Mock). In-Game-Test: **BLOCKED / offen**.
