<p align="center"><img src="docs/img/logo.png" alt="GuildHorizon" width="180"></p>

# GuildHorizon – WoW-Addon

> **Your Guild. Connected.**

Repo `wow-guildhorizon-addon`. WoW-Addon `GuildHorizon` für World of Warcraft: Forever (Interface 16001 / Client 1.60.1). Lua 5.1, **kein Netzwerkzugriff**: Das Addon sammelt Daten in der SavedVariable `GuildHorizonDB`; der [Companion](https://github.com/ITWebSystems/wow-guildhorizon-companion) liest die Datei und lädt sie zur [API](https://github.com/ITWebSystems/wow-guildhorizon-api) hoch.

**Version:** 0.39.3 (Fix: Bank-Charaktere doppelt unter Vor- und Vollname; zuvor 0.39.2: Texte angepasst, überlappende Texte in den Einstellungen behoben; zuvor 0.39.1: Berufe: „Gifte“ unter Charakterspezifisch; zuvor 0.39.0: Berufe: Abklingzeiten (CD) je Charakter, Kategorie-Diagnose; zuvor 0.38.0: Berufe: Sammelberufe, Knopf „Alle Berufe“; zuvor 0.37.2: Berufe: Stöbern gegliedert nach Kategorien wie im Berufsfenster; zuvor 0.37.1: Berufe: Mausrad blättert; zuvor 0.37.0: Berufe: Haupt-/Nebenberufe, Stöbern je Beruf, Fix doppelter Eintrag; zuvor 0.36.1: Fix: Aufklapp-Zeichen, Material-Farben, Item-Tooltips; zuvor 0.36.0: Berufe: Symbole, Klick auf ein Rezept zeigt Materialien und wo sie liegen; zuvor 0.35.3: Fix: Berufsname aus Rezept-Skill-Linie, Kategorie oder Fenstertitel; zuvor 0.35.2: Fix: Berufsfenster wird auch ohne Ereignisse gelesen; zuvor 0.35.1: Berufe: eigene Rezepte lesen, in der Gilde teilen, `/ghs NAME` und Reiter „Berufe“; zuvor 0.34.0: Sounds: Erfolgs-Sound, Würfel-Sound bei 1 und 100, je abschaltbar; zuvor 0.33.7: Fix: Position des Würfelfensters bleibt nach dem Neustart erhalten; zuvor 0.33.6: Diagnose `/gh posdebug` für die Fensterposition, Position wird nach dem Öffnen nochmals gesetzt; zuvor 0.33.5: Fix: /gh hud zeigt die Würfel-Vorschaukarte wieder; zuvor 0.33.4: Fix: Fensterposition wird bei jedem Öffnen neu gesetzt; zuvor 0.33.3: Fix: Fensterposition wird auch beim Schließen und Abmelden gesichert und nach der Skalierung gesetzt; zuvor 0.33.2: Fix: hoher Würfel-Stapel ragte oben aus dem Bildschirm; Würfel-Protokoll `roll_log` in den SavedVariables; zuvor 0.33.1: Fix: Würfel-Stapel wächst nach oben, der Anker unten rechts wandert nicht mehr; zuvor 0.33.0: Würfel-Fenster kompakt (272 px), Anker unten rechts, weitere Drops stapeln sich darüber; zuvor 0.32.3: Gildenbank: Fach wird bei jedem Daten-Ereignis neu gelesen, leere Lesungen werden bis zu 3-mal wiederholt; zuvor 0.32.2: Fix: geheime Chat-Werte werden verworfen (Taint „Blockiert“), `/gh bankdebug` zeigt den gespeicherten Bankstand; zuvor 0.32.1: Fix: gespeicherte Gildenbank bleibt nach Login/Update sichtbar und wird nicht durch leere Lesungen überschrieben; zuvor 0.32.0: Mitglieder-Liste sortierbar: Online zuerst, nach Stufe, Name oder zuletzt gehört; zuvor 0.31.1: Fix: direkt gelootete Gegenstände (z. B. Grünes eines Gruppenmitglieds) zeigen keinen Würfel-Ablauf mehr; zuvor 0.31.0: Weltkarten-Markierungen entfernt, Koordinaten der Mitglieder bleiben; zuvor 0.30.0: Würfel-Verlauf in Sitzungen: neuer Verlauf je Instanz/Gruppenbeitritt, Aufklappliste der letzten 5, veralteter Verlauf nur auf Klick; zuvor 0.29.5: Fix: Kampflog-Ereignis nicht mehr registriert, das der Client für Addons sperrt – Ursache der Meldung „GuildHorizon wurde geblockt“; zuvor 0.29.4: .toc an der Repo-Wurzel, Repo = Addon; zuvor 0.29.3: Repo enthält nur noch das Addon: Tests, Hilfsskripte und Doku im neuen Repo wow-guildhorizon-tools; zuvor 0.29.2: Diagnose für Taint-Meldungen „GuildHorizon wurde geblockt“; zuvor 0.29.1: Repo-Umbenennung auf wow-guildhorizon-*; zuvor 0.29.0: Zusatz-Addons RaidCoverage/RaidGuide in eigene Repos ausgelagert, Release-Workflow; zuvor 0.28.0: Bank auch für Zweitcharaktere ohne Gilde, Dropdown im Vordergrund; zuvor 0.27.1: Bank: Taschengrößen, Klassenfarben, Quadrat-Fix; zuvor 0.27.0: Bank: Charakter-Aufklappliste mit „Alle Charaktere“, Suche über alle gespeicherten Charaktere; zuvor 0.26.1: Gildenbank-Erkennung robuster, Diagnose `/gh bankdebug`; zuvor 0.26.0: Reiter „Bank“ und `/gh bank`: Inhalt von eigener Bank und Gildenbank wird beim Öffnen gespeichert und unterwegs angezeigt; zuvor 0.25.0: RaidCoverage 0.2.0: Knopf „Gruppe einlesen“ übernimmt die aktuelle Gruppe/den Raid in den Plan; zuvor 0.24.0: Warcraft-Oberfläche: zwei Fraktions-Themes Allianz/Horde, Metall-Komponenten, Zierecken; zuvor 0.23.3: Fix: laufender Wurf wird nicht mehr durch einen alten Drop gleichen Namens beendet; zuvor 0.23.2: Würfelfenster: jeder laufende Drop bekommt eine Karte, auch bei 5+ gleichzeitigen; zuvor 0.23.1: RaidGuide 0.2.1: größere Schrift, echte Gegenstands-Tooltips mit Symbolen; zuvor 0.23.0: RaidGuide 0.2.0: getrennt in Raids und Dungeons, Dungeon Scholomance mit Eingang, Bossen, Quests, Loot; zuvor 0.22.1: RaidGuide 0.1.1: Karte von Onyxias Hort als Hintergrund; zuvor 0.22.0: Zusatz-Addon GuildHorizon_RaidGuide 0.1.0: Onyxia als Animation mit Phasen, dein Job je Klasse und Rolle, Gilden-Übersicht; zuvor 0.21.1: RaidCoverage 0.1.1: Fraktionsannahme entfernt, Datenbasis klar als Classic-Ausgangspunkt für Forever 1.60.1 gekennzeichnet; zuvor 0.21.0: Zusatz-Addon GuildHorizon_RaidCoverage (Raid-Planer, Buffs und Gruppen) mit Start-Knopf und Schnittstelle GuildHorizonAPI; zuvor 0.20.1: Fix: Beute-Hinweis wird über den Frame-Pool erkannt; zuvor 0.20.0: Beute-Hinweis „Ihr habt erhalten“ im Addon-Stil und verschiebbar; zuvor 0.19.0: Tetris: Pfeiltaste halten = gleiten; zuvor 0.18.0: Makros: Hexer – alle Klassen freigeschaltet; zuvor 0.17.0: Makros: Schamane; zuvor 0.16.0: Makros: Schurke; zuvor 0.15.0: Makros: Priester; zuvor 0.14.0: Makros: Magier mit 47 Vorlagen; zuvor 0.13.0: Makros: Druide mit 46 Vorlagen; zuvor 0.12.0: Mitglieder als Punkte auf der Weltkarte; zuvor 0.11.1: Probe: Weltkarte; zuvor 0.11.0: Reiter „Mitglieder“: wer nutzt das Addon, Koordinaten nur mit Einwilligung; zuvor 0.10.0: Snake, Tetris mit 3-Stein-Vorschau, Bestenliste je Spiel, „WASD frei lassen“, Chat-Meldungen standardmäßig aus; zuvor 0.9.7: Makros: Sprache Deutsch/English in den Einstellungen; zuvor 0.9.6: Makros: Klassenwechsel setzt Unterkategorie zurück; zuvor 0.9.5: Makros: Krieger; zuvor 0.9.4: Makros: Paladin; zuvor 0.9.3: Makro-Buttons in Klassenfarbe; zuvor 0.9.2: Makros: Unterkategorien, 14 Tierherrschafts-Makros; zuvor 0.9.1: 16 Jäger-Makros mit Symbolen und deutschen Zaubernamen; zuvor 0.9.0: neuer Reiter „Makros“ (Makroviewer, Jäger zuerst); zuvor 0.8.3: ohne Gilde ruht alles mit Hinweiskarten, Info-Reiter „Credits“; zuvor 0.8.2: Fix „Von dir gewonnen“ und doppelter Bestenlisten-Eintrag, Farbschema-Auswahl überarbeitet; zuvor 0.8.1: Würfel-Verlauf überarbeitet: Symbol, Gegenstands-Tooltip, Detailkarte; zuvor 0.8.0: neue Rubrik „Spiele“ mit Tetris und Gilden-Bestenliste; zuvor 0.7.1: Horde/Allianz ersetzen Rot/Blau, neue Kartenrahmen je Fraktion und neutral, dunkle Rauch-Kartenfläche; zuvor 0.7.0: Farbschemata Horde und Allianz mit Bildern; zuvor 0.6.9: Würfelfenster blendet weich aus, Anzeigedauer einstellbar; zuvor 0.6.8: veraltete Drops im Feed ausgeblendet; zuvor 0.6.7: Test-Drops nur noch beim manuellen Test; zuvor 0.6.6: Entzaubern entfernt; zuvor 0.6.5: Würfelfenster-Absturz bei Entzaubern behoben, Fehlerprotokoll; zuvor 0.6.4: Würfel-Rahmen nicht mehr verdeckt; zuvor 0.6.3: Würfel-Karten: Namen optional, Rand ohne Rahmentextur; zuvor 0.6.2: Rahmen als eine Textur, größeres X, Test mit 5 Spielern/3 parallelen Drops; zuvor 0.6.1: Würfel-Rahmen folgt dem Farbschema, Hover nur am Symbol; zuvor 0.6.0: Würfeln im eigenen Gildenfenster, ersetzt das Blizzard-Würfelfenster, neuer Kartenrahmen; zuvor 0.5.11: Würfel-Karten: X zum Wegklicken, neues Layout; zuvor 0.5.10: Würfel-Feed verschiebbar, keine Doppelkarten, kyrillische Namen; zuvor 0.5.9: Würfel-Feed größer/einstellbar, Klassenfarben; zuvor 0.5.8: Würfel-Karten: echter Name, Shift+Klick in den Chat, Symbolliste Würfel/Münze/X; zuvor 0.5.7: Würfel-Feed über C_LootHistory (inkl. „Offen“, Klassenfarben), Symbol über C_Item; zuvor 0.5.6: Würfel-Feed: Übersicht auf der Karte, Symbol nachladen; zuvor 0.5.5: Würfel-Feed als Karten mit Balken und Zählern, nur Grün bis Legendär; zuvor 0.5.4: Gegenstandssymbol + Tooltip; zuvor 0.5.3: Test-Würfelfeed; zuvor 0.5.2: Gegner zählen nur mit Erfahrung/Ruf/Ehre, ohne Schalter; zuvor 0.5.1: Gegner über Erfahrungszeile robuster, optionale Chat-Meldung; zuvor 0.5.0: Erfolgs-Banner, Live-Würfel-Feed, Würfel-Verlauf-Reiter, „Fast geschafft“; zuvor 0.4.14: Hintergrund je Farbschema eingefärbt, halbtransparente Flächen, Gold-Schema ohne Blau; zuvor 0.4.13: Hintergrundbild, abschaltbar; zuvor 0.4.12: Übersicht repariert; zuvor 0.4.11: Erfolge anklickbar mit Detailansicht, „Errungen am“-Datum, Filter Alle/Errungen/Offen; zuvor 0.4.10: 88 Erfolge mit Klassen-Meilensteinen 25/45/60, Berufe über GetProfessions, Kills auch über Erfahrungszeile; zuvor 0.4.9: Berufs-Erfolge, 64 Erfolge; zuvor 0.4.8: Kills auch aus dem Kampflog-Reiter; zuvor 0.4.7: 54 Test-Erfolge, sauberere Ränder; zuvor 0.4.6: Würfel-Übersicht Bedarf/Gier per Tooltip; zuvor 0.4.3: Kills über Chat, stufenloser Skalierungsregler, 27 Test-Erfolge; Etappe 1 von 4; Addon ruht ohne Gilde). **Nur mit Mock-Tests geprüft – im echten Client noch NICHT verifiziert** (siehe [docs/manual-test-checklist.md](https://github.com/ITWebSystems/wow-guildhorizon-tools/blob/main/addon/docs/manual-test-checklist.md)).

## Was es sammelt
- eigener Charakter: Name, Klasse (Token), Level, Fraktion, GUID
- eigene Position: Karten-ID, x/y (0–1), Zonenname – nur wenn gültig; in Instanzen/bei Fehlern keine
- Gilden-Roster (nur öffentlich sichtbare Felder): Name („Vorname Nachname“), Rang, Level, Klasse, Zone, **öffentliche** Notiz, zuletzt beobachteter Online-Status, GUID
- **Nie:** Offiziersnotizen (Roster-Index 8 wird nicht gelesen, nicht gespeichert; ein Test prüft das), Chat, Inventar, Tokens/Zugangsdaten

Es gibt immer genau **einen** aktuellen Snapshot (kein Wachstum). Das Roster geht nur ein, wenn es aus dieser Sitzung stammt und jünger als 5 Minuten ist. Hinweis: WoW schreibt SavedVariables nur bei `/reload` und Abmelden – „live“ ist das nie; der „Online“-Wert bedeutet *zuletzt beobachtet*.

## Nur mit Gilde
Das Addon arbeitet **ausschließlich in einer Gilde**. Ohne Gilde ruht es vollständig: kein Scan, keine Zähler, kein Kampflog, kein Snapshot.

## Gildenruhm (Erfolge, lokal; seit 0.4.0)
Provisorischer Katalog (Kategorien: **Gemeinsam** und **Persönlich** mit Unterkategorien wie Gemeinschaft, Klassen, Wirtschaft, Berufsfähigkeit, PvP, Abenteuer) mit Stufen **Leicht · Normal · Schwer · Episch · Legendär** und vorläufigen Punkten (`Achievements.lua`). Das Addon zählt je Charakter Gegner (Kills werden aus den Chat-Zeilen „Euer Charakter besiegt …“ erkannt; nur Gegner, die **Erfahrung, Ruf oder Ehre** geben – nicht abschaltbar), gesammeltes Gold (nur Zunahmen), Besitz, bestätigte Gildenbank-Einzahlungen, aufgenommene Mitglieder und Klasse/Level; der Fortschritt liegt in `GuildHorizonDB.progress` (nicht im Snapshot, Datenvertrag v1 bleibt). Die offizielle Wertung und der Gilden-Gesamtstand kommen später vom Server (Etappe 3). Mindeststufe: Testphase 1, zum Final-Release 60 (mit Reset). **Alle zugehörigen APIs sind im Client noch ungeprüft**, siehe [docs/api-compatibility.md](https://github.com/ITWebSystems/wow-guildhorizon-tools/blob/main/addon/docs/api-compatibility.md).

## Viele gleichzeitige Drops (seit 0.23.2)
Jeder laufende Wurf hat eine eigene Karte (bis 10), älteste oben, neue hängen unten an. Ab 4 Karten ohne Namenslisten (Namen im Tooltip der Knöpfe), zu hohe Stapel werden verkleinert. Das × erscheint erst nach deiner Wahl. Blizzards Würfelfenster wird nur für Drops mit sichtbarer Karte geschlossen. **Im Client nicht verifiziert.**

## Würfel-Übersicht (seit 0.4.4)
Maus über Bedarf/Gier/Passen oder das Gegenstandssymbol im Würfelfenster: der Tooltip zeigt zusätzlich, wer was gewählt hat (Würfe sortiert, Gewinner). Quelle sind die Chat-Zeilen; abschaltbar in den Einstellungen. **Im Client nicht verifiziert.**

## Banner, Würfel-Feed und Verlauf (seit 0.5.0)
- **Erfolgs-Banner:** Einblendung beim Freischalten (Sound separat abschaltbar). **Live-Würfel-Feed** (seit 0.33.0 kompakte Karten, der erste Drop sitzt unten rechts, weitere darüber): eigenes Fenster mit den Wahlen bei Bedarf/Gier. Beide verschiebbar: Einstellungen › „Banner & Würfel“ › „Anzeigen verschieben“ oder `/gh hud`.
- **Reiter „Würfel“:** Verlauf abgeschlossener Würfe (lokal, bis 300, löschbar), **je Sitzung**: Betreten einer Instanz oder Beitritt zu einer Gruppe beginnt einen neuen Verlauf; gezeigt wird nur die aktive Sitzung, ältere (die letzten 5) über die Aufklappliste oder „Veralteten Verlauf anzeigen“ mit Gewinner, Datum und Tooltip. **Übersicht:** „Fast geschafft“ zeigt die drei nächsten Erfolge. Alles im Client **nicht verifiziert**.

## Installation
1. Ordner `GuildHorizon/` nach `<WoW>/_forever_/Interface/AddOns/` kopieren (Linux: im Wine-/Proton-Prefix).
2. **WoW komplett beenden und neu starten** – neue Addons erkennt der Client nur beim Start (`/reload` oder Charakterwechsel genügen nicht). Unter „AddOns“ muss *GuildHorizon* erscheinen und aktiviert sein.
3. Beim Einloggen steht im Chat „GuildHorizon: … geladen“; ca. 6 s später entsteht der erste Snapshot.
4. Companion einrichten (GUI oder CLI), der die Datei `…/WTF/Account/<ACCOUNT>/SavedVariables/GuildHorizon.lua` hochlädt.

**Repo-Aufbau:** Die Repo-Wurzel *ist* das Addon (`GuildHorizon.toc` liegt direkt im Wurzelverzeichnis, kein Unterordner). Zum Installieren aus dem Git-Checkout den Repo-Inhalt in einen Ordner `GuildHorizon/` unter `Interface/AddOns/` kopieren oder besser die ZIP aus den Releases nehmen (enthält den Ordner `GuildHorizon/`).

## Zusatz-Addons (eigene Repos, seit 0.29.0)
Die beiden **nachladbaren** Zusatz-Addons liegen seit 0.29.0 in eigenen Repositories (die Historie der Ordner ist dort erhalten). Beide haben **GuildHorizon als Pflicht-Abhängigkeit** und beziehen Mitglieder/Klassen nur über die Schnittstelle `GuildHorizonAPI` (`Api.lua`, ohne Notizen und GUIDs). Hier bleiben `Api.lua`, `Modules.lua` und die Start-Knöpfe in der Kopfzeile (`/gh raid`, `/gh guide`); ist ein Zusatz-Addon nicht installiert, zeigt der Knopf „… fehlt“.

| Addon | Repo | Zweck | Start |
| --- | --- | --- | --- |
| **GuildHorizon_RaidCoverage** | [wow-guildhorizon-raidcoverage](https://github.com/ITWebSystems/wow-guildhorizon-raidcoverage) | Raid-Planer: Buff-/Debuff-Abdeckung, Gruppe einlesen | `/gh raid`, `/ghrc` |
| **GuildHorizon_RaidGuide** | [wow-guildhorizon-raidguide](https://github.com/ITWebSystems/wow-guildhorizon-raidguide) | Guide für Raids (Onyxia) und Dungeons (Scholomance) | `/gh guide`, `/ghrg` |

Installation: Ordner des Zusatz-Addons (oder die ZIP aus dessen Releases) neben `GuildHorizon/` nach `Interface/AddOns/` legen, WoW neu starten. Nach dem ersten Laden lädt GuildHorizon sie beim Start mit (`/gh raid autoload off`, `/gh guide autoload off`).

## Ingame-Fenster
`/gh` (oder Klick auf das **Minimap-Symbol**) öffnet das Fenster im Aufbau des „Forever Guide“: **Seitenleiste** (Übersicht, Gildenruhm, Würfel, Einstellungen, Spiele, Makros, Mitglieder, Info – je mit Symbol und Statuszeile, unten die Gildenkarte) und rechts der Inhalt. Im **Gildenruhm** steht zusätzlich der Kategorie-Baum (Gemeinsam/Persönlich mit Unterkategorien) neben der Erfolgsliste mit Symbolen, Fortschrittsbalken und Stufenfarben; Mausrad oder Pfeile blättern; **Klick auf einen Erfolg** öffnet die Detailansicht (inkl. „Errungen am“ mit Datum/Uhrzeit), Filter Alle/Errungen/Offen. **Einstellungen:** Schalter (Minimap, Erfolgs-Meldungen, Position sammeln, öffentliche Notizen, Position mit Gilden-Addons teilen – Opt-in, Gilden-Sync), stufenloser Regler für die Fenstergröße (60–160 %) und **Faction Theme**: **Horde** (düster, Rot/Bronze, Standard), **Allianz** (königlich, Blau/Gold) oder **Auto** (nach Spielerfraktion). Beide Themes haben dieselben Komponenten (Metall-Buttons mit Hover/Gedrückt/Aktiv/Deaktiviert, Schalter, Slider, Reiter), goldenen 2-px-Rahmen, Zierecken und Trennlinien; nur Farben, Zierecken-Form und Kartenrahmen unterscheiden sich. Das Hintergrundbild (`Media/bg_*.tga`) bleibt unverändert. Die Kartenfläche ist dunkles, leicht transparentes Rauchgrau (`Media/roll_frame_*.tga`, `addon/tools/make_roll.py` im Tools-Repo; Zierecken `make_ornament.py`). Die früheren Schemata Gold, Smaragd und Arkan entfallen und werden zu Auto; „Stonefield“/„Allianz (Blau)“ wurden zu Horde/Allianz. Aufbau und Farbrollen: [docs/ui-design.md](https://github.com/ITWebSystems/wow-guildhorizon-tools/blob/main/addon/docs/ui-design.md). **Spiele** (`/gh spiele`): **Tetris** mit klassischer Steuerung (Pfeil links/rechts bewegen (gehalten = gleiten), hoch drehen, runter schneller, **Leertaste lässt den Stein sofort fallen**, Esc/P pausiert; Vorschau der nächsten 3 Steine), **Snake** (Pfeiltasten, Durchfahren der Wände an/aus, Sonderfutter selten/grün +2, rar/blau +3, episch/lila +6 mit Gegenstands-Symbol) und die **Gilden-Bestenliste** (je Spiel wählbar). Während des Spiels gehören alle Tasten dem Spiel (W A S D steuern mit); mit „WASD frei lassen“ sind nur Pfeiltasten, Leertaste, P und Esc gesperrt. Bei Pause, Spielende oder Reiterwechsel sind alle Tasten wieder frei. Jedes Gildenmitglied mit dem Addon erscheint in der Liste, sobald seine Bestleistung eingetroffen ist (Addon-Nachricht im Gildenkanal, nur Name, Punkte, Zeilen bzw. Länge, Stufe; abschaltbar über „Gilden-Sync“; die Werte meldet jeder selbst, sie sind nicht fälschungssicher; **im Forever-Client NICHT verifiziert**, ohne die API zeigt die Liste nur eigene Werte). **Makros** (`/gh makros`, auch ohne Gilde): klassenspezifische und allgemeine Makros als markierbare, schreibgeschützte Textfelder zum Kopieren; alle neun Klassen, jeweils Klassenweit plus die drei Skillungen (PvE-Reiter der Quelle Classic WoW Forever, CC BY 4.0): zusammen rund 400 Einträge, mit Zauber-Symbol und deutschen Namen über `[known:...]` (bei langen Texten, `castsequence` und Gegenständen getrennte Fassungen „– Englisch/– Deutsch“); PvP-Reiter folgen später; Sammlung in `Macros.lua` erweiterbar. Die **Sprache der Makros** (Deutsch/English) stellst du in den Einstellungen ein. **Mitglieder:** welche Gildenmitglieder GuildHorizon nutzen (sortierbar per Knopf: Online zuerst [Standard, dann Stufe absteigend], Nach Stufe, Nach Name, Zuletzt gehört; Stufe, Version, Ort und Koordinaten, zuletzt gehört); Koordinaten nur von Mitgliedern, die „Position mit Gilden-Addons teilen“ eingeschaltet haben (Opt-in), nur im Arbeitsspeicher, Austausch per Addon-Nachricht `GHMEM` (abschaltbar über „Gilden-Sync“). **Berufe** (`/ghs NAME` (Klick auf ein Rezept: Materialien und Fundort), `/gh berufe`): wer in der Gilde ein Rezept kann oder einen Beruf hat, z. B. `/ghs kreuzfahrer` oder `/ghs alchemie`; gelesen werden nur die vom Client als gelernt gemeldeten Rezepte deiner geöffneten Berufsfenster (auch Zweitcharaktere), geteilt per Addon-Nachricht `GHPRO` (Schalter „Berufe mit der Gilde teilen“, Standard an; **NOT VERIFIED**). **Info:** Verfügbarkeit der APIs, Kampf-Diagnose, Befehle. Fenster ziehen = verschieben (wird gemerkt), `ESC` schließt.
Gestaltung: Stil der Website (warmes Schwarz, Rot, Glow-Kante), Schriften **Cinzel** (Überschriften) und **Barlow** (Text) – Latin-Teilmengen unter SIL OFL 1.1, siehe `Media/OFL-Fonts.txt`; abgerundete Flächen aus `Media/r2–r15.tga` (Füllung) und `e2–e15.tga` (Rand) (`make_round.py`, Tools-Repo), Hintergrundbild `Media/bg.tga` (`make_bg.py`, Tools-Repo, in den Einstellungen abschaltbar). Keine Blizzard-Vorlagen, Erzeugung beim ersten Öffnen, fehlergeschützt. **Im echten Client noch nicht gesehen** – Vorschau aus dem Mock: `TAB=2 lua5.1 ../wow-guildhorizon-tools/addon/tests/dump_ui.lua > ui.json && python3 ../wow-guildhorizon-tools/addon/tests/render_ui.py ui.json out.png` (grob: Frame-Ebenen, Rundungen und Glow werden nicht dargestellt).

## Befehle (`/gh` oder `/guildhorizon`)
| Befehl | Wirkung |
| --- | --- |
| `/gh` | Fenster öffnen/schließen (auch `/gh show`, `/gh hide`) |
| `/gh status` | Zustand: letzter Snapshot, Roster-Anzahl, Position, Datenschutz |
| `/gh ruhm` | Gildenruhm-Reiter öffnen |
| `/gh log` | Kill-/Kampfzeilen mit Ereignisnamen im Chat protokollieren (Fehlersuche, 60 Zeilen) |
| `/gh wurftest [Nr.]` | Test-Würfelfeed für einen Gegenstand (Standard 2291) |
| `/gh hud` | Banner, Würfel-Feed und Beute-Hinweis zum Verschieben ein-/ausblenden |
| `/gh raid` | Zusatz-Addon RaidCoverage laden/öffnen (`/gh raid autoload on\|off`) |
| `/gh guide` | Zusatz-Addon RaidGuide (Raids und Dungeons) laden/öffnen (`/gh guide autoload on\|off`) |
| `/gh wuerfel` | letzte Bedarf/Gier-Würfe im Chat (Übersicht auch als Tooltip am Würfelfenster) |
| `/gh scan` | Roster anfragen und Snapshot jetzt erstellen (Datei erst nach `/reload`) |
| `/gh privacy [position\|notes] [on\|off]` | Position / öffentliche Notizen sammeln ein/aus (Standard: an – **gesendet** wird erst, wenn der Companion es erlaubt; dort ist die Position standardmäßig aus) |
| `/gh minimap [on\|off]` | Minimap-Symbol ein/aus |
| `/gh probe` | prüft, welche APIs/Events im Client existieren (Diagnose) |
| `/gh help` | Hilfe |

## Aufbau
`Tetris.lua`/`Snake.lua` (Spiellogik) · `Games.lua` (Bestwerte, Bestenliste, Gilden-Sync) · `Members.lua`/`MembersUI.lua` (Mitglieder, Reiter) · `GamesUI.lua` (Reiter „Spiele“) · `Macros.lua` (Makro-Sammlung) · `MacrosUI.lua` (Reiter „Makros“) · `Util.lua` (Hilfen, Limits) · `Character.lua` · `Position.lua` · `Guild.lua` (Roster per fester Indexposition) · `Snapshot.lua` · `Core.lua` (Events, 1-s-Ticker, Drosselung: Roster-Anfrage ≥ 15 s, ungefragte Events ≥ 60 s, Auto-Refresh alle 5 Min.) · `Theme.lua` (Farbschemata) · `Achievements.lua` (Katalog) · `Progress.lua` (Zähler) · `UI.lua` (Fenster mit Reitern, Minimap-Symbol) · `SlashCommands.lua` · `Probe.lua` · `Media/` (Logo als TGA). Alle API-Aufrufe sind `pcall`-geschützt; fehlende Felder werden weggelassen, nie erfunden. Format der Datei: [Companion-Doku](https://github.com/ITWebSystems/wow-guildhorizon-companion/blob/main/docs/savedvariables-format.md); Datenvertrag v1 im API-Repo.

## Tests
Tests, Hilfsskripte und Entwickler-Doku liegen **nicht in diesem Repo**, sondern in [wow-guildhorizon-tools](https://github.com/ITWebSystems/wow-guildhorizon-tools) (als Geschwisterordner auschecken; hier liegt nur das Addon, damit das Release-ZIP sauber bleibt). ```bash
../wow-guildhorizon-tools/run-tests.sh addon     # WoW nutzt Lua 5.1; auch luajit und lua5.4+ möglich
```
Mock-Umgebung (`addon/tests/harness.lua`, inkl. Fake-Widgets für die GUI) prüft u. a.: Migration, kompletter Ablauf, Offiziersnotiz nie in den Daten, Drosselung/Event-Sturm, Datenschutzschalter, fehlende/fehlerhafte APIs, Vertragslimits (UTF-8-sicheres Kürzen, Roster ≤ 1000), Slash-Befehle, GUI (Öffnen, Status-Ampel, Schalter, Buttons, Minimap-Symbol, Fehlerfall). **Kein Ersatz für den Test im Spiel.** luacheck (`addon/.luacheckrc`) ist nicht installiert und wurde nicht ausgeführt.

## Kompatibilität
| Addon | Datenvertrag | `db_version` | Companion | API |
| --- | --- | --- | --- | --- |
| 0.8.3 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.8.2 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.8.1 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.8.0 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.7.1 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.7.0 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.9 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.8 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.7 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.6 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.5 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.4 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.3 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.2 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.1 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.6.0 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.11 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.10 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.9 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.8 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.7 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.6 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.5 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.4 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.3 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.2 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.1 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.5.0 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.14 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.13 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.12 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.11 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.10 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.9 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.8 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.7 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.6 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.5 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.4 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.3 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.2 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.1 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.4.0 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.3.2 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.3.1 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |
| 0.3.0 | v1 (inkl. guid/zone) | 1 | ≥ 0.3.0 | ≥ 0.4.0 |

## Credits

Die Mitwirkenden stehen in `Credits.lua` (Anzeige: Info › Credits). Namen einfach in die Listen eintragen oder eine Gruppe `{ title = "...", names = { "..." } }` anhängen, mehr ist nicht nötig.


Das Vorgehen zum Ersetzen des Blizzard-Würfelfensters (Ereignisse, `GetLootRollItemInfo`, `RollOnLoot`, `GroupLootContainer_RemoveFrame`, Zuordnung zum Beuteverlauf) folgt dem Addon **BetterGroupLoot** von Karl-Heinz Schneider (MIT-Lizenz, https://github.com/Karl-HeinzSchneider/WoW-BetterGroupLoot). Es wird kein Code daraus ausgeliefert.
