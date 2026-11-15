# wow-stonefield-addon

WoW-Addon `WoWForever` für den Stonefield Guild Hub (World of Warcraft: Forever). Lua 5.1-kompatibel, kein HTTP – Daten landen in der SavedVariable `WoWForeverDB`; der [Companion](https://github.com/ITWebSystems/wow-stonefield-companion) lädt sie hoch.

**Version:** 0.0.4 (Phase 0 – Probe, nicht produktiv; Interface 16001 / Client 1.60.1 bestätigt, übrige APIs weitgehend ungeprüft)

## Status

Aktuell nur ein Probe-Addon: schreibt Charakterdaten, Position und eine Liste, welche WoW-API-Funktionen im Client existieren (`api_present`), nach `WoWForeverDB.probe`. Gilden-Roster, `/wf`-Befehle und Datenvertrag v1 folgen in Phase 4.

## Installation (Test)

1. Ordner `WoWForever/` nach `<WoW>/_forever_/Interface/AddOns/` kopieren (Pfad je Setup prüfen, unter Linux im Wine-/Proton-Prefix).
2. Im Spiel aktivieren (ggf. „Veraltete Addons laden“, `.toc` nutzt Interface `16001` – unverifiziert).
3. `/wfprobe`, dann `/reload`. Ergebnis: `.../WTF/Account/<ACCOUNT>/SavedVariables/WoWForever.lua`.

Siehe [docs/manual-test-checklist.md](docs/manual-test-checklist.md) und [docs/api-compatibility.md](docs/api-compatibility.md).

## Tests

```bash
lua tests/test_probe.lua      # Mock-Umgebung, kein Ersatz für In-Game-Test
luac -p WoWForever/*.lua      # Syntaxprüfung
```

luacheck ist für spätere Phasen vorgesehen (`.luacheckrc`).

## Kompatibilität

| Addon | Datenvertrag | Companion | API |
| --- | --- | --- | --- |
| 0.0.4 | – (Probe-Schema 0) | – | – |
