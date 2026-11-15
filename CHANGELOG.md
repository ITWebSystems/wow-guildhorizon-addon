# Changelog

Format nach [Keep a Changelog](https://keepachangelog.com/de/), Versionierung nach SemVer.

## [0.0.1] – 2026-11-15

### Hinzugefügt
- Probe-Addon `WoWForever` (Probe.lua, Core.lua, `.toc` Interface 16001 – unverifiziert), Slash `/wfprobe`.
- API-Kompatibilitätsdokument (alle Einträge `unverified`) und manuelle Testcheckliste.
- Lua-Mocktest und synthetische SavedVariables-Fixture.
- `.luacheckrc` mit WoW-Globals.

### Tests
- `lua tests/test_probe.lua`: bestanden (Mock). In-Game-Test: **BLOCKED / offen**.
