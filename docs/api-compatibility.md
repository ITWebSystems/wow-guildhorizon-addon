# API-Kompatibilität (Gate vor Phase 4)

Stand: Phase 0, 2026-11-15. **Im echten WoW-Forever-Client wurde bisher NICHTS geprüft.** Alle Signaturen unten sind Hypothesen aus Spezifikation/Mainline-Wissen und gelten als `unverified`, bis die Spalte „geprüft“ mit `ja` + Datum + Client-Build belegt ist. Das Probe-Addon (`WoWForever/`) speichert pro Funktion nur Existenz (`api_present`) – daraus entstehen die verifizierten Werte.

Gate-Status: **BLOCKED** – kein Zugriff auf den Forever-Client in dieser Umgebung. Bestanden erst, wenn SavedVariables-Export und ein Testdatensatz des eigenen Charakters im Client geprüft sind (Roster separat).

| Zweck | Kandidat-API | geprüft | Signatur (Hypothese) | Fehlerfall / Fallback |
| --- | --- | --- | --- | --- |
| Interface-Version | `.toc` `## Interface: 16001` | nein | 16001 „mutmaßlich“ für 1.60.1 | `GetBuildInfo()` im Spiel vergleichen; bei Abweichung „Veraltete Addons laden“ bzw. `.toc` anpassen |
| SavedVariables | `## SavedVariables: WoWForeverDB` | nein | Tabelle wird bei `/reload`/Logout geschrieben | Datei fehlt → Companion meldet „keine Daten“ |
| Client-Build | `GetBuildInfo()` | nein | `version, build, date, tocversion` | nil → `client_build=null` |
| Zeit | `GetServerTime()` / `time()` | nein | Unix-Epoch (UTC) | Fallback `time()` (lokal-Epoch, dokumentieren) |
| Name/Realm | `UnitName("player")`, `GetRealmName()`, `GetNormalizedRealmName()` | nein | String | nil tolerieren |
| Klasse | `UnitClass("player")` | nein | `localized, TOKEN, id` | nil → Feld weglassen |
| Level / Fraktion | `UnitLevel`, `UnitFactionGroup` | nein | Zahl / `"Alliance"`/`"Horde"` | nil |
| GUID | `UnitGUID("player")` | nein | String | optional, nie erfunden |
| Gildenmitgliedschaft | `IsInGuild()`, `GetGuildInfo("player")` | nein | bool / `name, rank, rankIndex` | nil |
| Roster-Event | `GUILD_ROSTER_UPDATE` | nein | Event | prüfen, ob/wann gefeuert |
| Roster anfordern | `C_GuildInfo.GuildRoster()` oder `GuildRoster()` | nein | unbekannt, welche existiert | beide per Existenzprüfung, gedrosselt |
| Roster lesen | `GetNumGuildMembers()`, `GetGuildRosterInfo(i)` | nein | Rückgabereihenfolge **nicht** annehmen | im Client per `/dump` prüfen; ggf. moderne Alternative |
| Öffentliche Notiz | Rückgabewert von `GetGuildRosterInfo` | nein | Feldposition ungeprüft | Offiziersnotiz **nie** auslesen/speichern |
| Rosterrechte | Gildenrang-Berechtigungen | nein | unbekannt | Fehler → leeres Roster, kein Absturz |
| Karte | `C_Map.GetBestMapForUnit("player")` | nein | mapID oder nil | nil → `position=null` |
| Koordinaten | `C_Map.GetPlayerMapPosition(mapID,"player")` | nein | `Vector2D` (`:GetXY()`) oder nil | nil/Fehler/„secret values“ → `null`, nie erfinden |
| Berufe (selbst) | `GetProfessions()`, `GetProfessionInfo()` | nein | unbekannt, ob in Forever vorhanden | sonst `unknown`; Notiz-Inferenz separate Quelle |
| Addon-Metadaten | `C_AddOns.GetAddOnMetadata` / `GetAddOnMetadata` | nein | beide Varianten möglich | Version hartcodieren |
| API-Limits / Eventrate | – | nein | unbekannt | Drosselung ≥ 10 s, Event-Sturm-Schutz |
| „Secret values“ | – | nein | Mainline-Konzept, Geltung in Forever unklar | `pcall` + Typprüfung (`type(x)=="number"`) |

## Linux (Wine/Proton)

Pfade variieren je Setup (Wine-Prefix, Proton `compatdata/<appid>/pfx`, Lutris, nativ). Nicht annehmen; Companion nutzt `--wow-path`/Config + begrenzte Kandidatenliste (Phase 3). Konkrete Pfade des Nutzers: **offen** (Spec §17.5).

## Referenzen (nicht verifiziert, nur Recherchestart)

- https://warcraft.wiki.gg/wiki/Saved_Variables
- https://foreverbase.org/en/addons/install/
- https://github.com/Gethe/wow-ui-source
- https://github.com/Atraeau/WoW-Addons

In Phase 0 wurden diese Quellen **nicht** online abgerufen; Inhalte sind nicht Grundlage der Tabelle.
