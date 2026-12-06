<p align="center"><img src="docs/img/logo.png" alt="GuildHorizon" width="180"></p>

# GuildHorizon – WoW-Addon

> **Your Guild. Connected.**

Repo `wow-stonefield-addon` (Repo-Name wird später umgestellt). WoW-Addon `GuildHorizon` für World of Warcraft: Forever (Interface 16001 / Client 1.60.1). Lua 5.1, **kein Netzwerkzugriff**: Das Addon sammelt Daten in der SavedVariable `GuildHorizonDB`; der [Companion](https://github.com/ITWebSystems/wow-stonefield-companion) liest die Datei und lädt sie zur [API](https://github.com/ITWebSystems/wow-stonefield-api) hoch.

**Version:** 0.28.0 (Bank auch für Zweitcharaktere ohne Gilde, Dropdown im Vordergrund; zuvor 0.27.1: Bank: Taschengrößen, Klassenfarben, Quadrat-Fix; zuvor 0.27.0: Bank: Charakter-Aufklappliste mit „Alle Charaktere“, Suche über alle gespeicherten Charaktere; zuvor 0.26.1: Gildenbank-Erkennung robuster, Diagnose `/gh bankdebug`; zuvor 0.26.0: Reiter „Bank“ und `/gh bank`: Inhalt von eigener Bank und Gildenbank wird beim Öffnen gespeichert und unterwegs angezeigt; zuvor 0.25.0: RaidCoverage 0.2.0: Knopf „Gruppe einlesen“ übernimmt die aktuelle Gruppe/den Raid in den Plan; zuvor 0.24.0: Warcraft-Oberfläche: zwei Fraktions-Themes Allianz/Horde, Metall-Komponenten, Zierecken; zuvor 0.23.3: Fix: laufender Wurf wird nicht mehr durch einen alten Drop gleichen Namens beendet; zuvor 0.23.2: Würfelfenster: jeder laufende Drop bekommt eine Karte, auch bei 5+ gleichzeitigen; zuvor 0.23.1: RaidGuide 0.2.1: größere Schrift, echte Gegenstands-Tooltips mit Symbolen; zuvor 0.23.0: RaidGuide 0.2.0: getrennt in Raids und Dungeons, Dungeon Scholomance mit Eingang, Bossen, Quests, Loot; zuvor 0.22.1: RaidGuide 0.1.1: Karte von Onyxias Hort als Hintergrund; zuvor 0.22.0: Zusatz-Addon GuildHorizon_RaidGuide 0.1.0: Onyxia als Animation mit Phasen, dein Job je Klasse und Rolle, Gilden-Übersicht; zuvor 0.21.1: RaidCoverage 0.1.1: Fraktionsannahme entfernt, Datenbasis klar als Classic-Ausgangspunkt für Forever 1.60.1 gekennzeichnet; zuvor 0.21.0: Zusatz-Addon GuildHorizon_RaidCoverage (Raid-Planer, Buffs und Gruppen) mit Start-Knopf und Schnittstelle GuildHorizonAPI; zuvor 0.20.1: Fix: Beute-Hinweis wird über den Frame-Pool erkannt; zuvor 0.20.0: Beute-Hinweis „Ihr habt erhalten“ im Addon-Stil und verschiebbar; zuvor 0.19.0: Tetris: Pfeiltaste halten = gleiten; zuvor 0.18.0: Makros: Hexer – alle Klassen freigeschaltet; zuvor 0.17.0: Makros: Schamane; zuvor 0.16.0: Makros: Schurke; zuvor 0.15.0: Makros: Priester; zuvor 0.14.0: Makros: Magier mit 47 Vorlagen; zuvor 0.13.0: Makros: Druide mit 46 Vorlagen; zuvor 0.12.0: Mitglieder als Punkte auf der Weltkarte; zuvor 0.11.1: Probe: Weltkarte; zuvor 0.11.0: Reiter „Mitglieder“: wer nutzt das Addon, Koordinaten nur mit Einwilligung; zuvor 0.10.0: Snake, Tetris mit 3-Stein-Vorschau, Bestenliste je Spiel, „WASD frei lassen“, Chat-Meldungen standardmäßig aus; zuvor 0.9.7: Makros: Sprache Deutsch/English in den Einstellungen; zuvor 0.9.6: Makros: Klassenwechsel setzt Unterkategorie zurück; zuvor 0.9.5: Makros: Krieger; zuvor 0.9.4: Makros: Paladin; zuvor 0.9.3: Makro-Buttons in Klassenfarbe; zuvor 0.9.2: Makros: Unterkategorien, 14 Tierherrschafts-Makros; zuvor 0.9.1: 16 Jäger-Makros mit Symbolen und deutschen Zaubernamen; zuvor 0.9.0: neuer Reiter „Makros“ (Makroviewer, Jäger zuerst); zuvor 0.8.3: ohne Gilde ruht alles mit Hinweiskarten, Info-Reiter „Credits“; zuvor 0.8.2: Fix „Von dir gewonnen“ und doppelter Bestenlisten-Eintrag, Farbschema-Auswahl überarbeitet; zuvor 0.8.1: Würfel-Verlauf überarbeitet: Symbol, Gegenstands-Tooltip, Detailkarte; zuvor 0.8.0: neue Rubrik „Spiele“ mit Tetris und Gilden-Bestenliste; zuvor 0.7.1: Horde/Allianz ersetzen Rot/Blau, neue Kartenrahmen je Fraktion und neutral, dunkle Rauch-Kartenfläche; zuvor 0.7.0: Farbschemata Horde und Allianz mit Bildern; zuvor 0.6.9: Würfelfenster blendet weich aus, Anzeigedauer einstellbar; zuvor 0.6.8: veraltete Drops im Feed ausgeblendet; zuvor 0.6.7: Test-Drops nur noch beim manuellen Test; zuvor 0.6.6: Entzaubern entfernt; zuvor 0.6.5: Würfelfenster-Absturz bei Entzaubern behoben, Fehlerprotokoll; zuvor 0.6.4: Würfel-Rahmen nicht mehr verdeckt; zuvor 0.6.3: Würfel-Karten: Namen optional, Rand ohne Rahmentextur; zuvor 0.6.2: Rahmen als eine Textur, größeres X, Test mit 5 Spielern/3 parallelen Drops; zuvor 0.6.1: Würfel-Rahmen folgt dem Farbschema, Hover nur am Symbol; zuvor 0.6.0: Würfeln im eigenen Gildenfenster, ersetzt das Blizzard-Würfelfenster, neuer Kartenrahmen; zuvor 0.5.11: Würfel-Karten: X zum Wegklicken, neues Layout; zuvor 0.5.10: Würfel-Feed verschiebbar, keine Doppelkarten, kyrillische Namen; zuvor 0.5.9: Würfel-Feed größer/einstellbar, Klassenfarben; zuvor 0.5.8: Würfel-Karten: echter Name, Shift+Klick in den Chat, Symbolliste Würfel/Münze/X; zuvor 0.5.7: Würfel-Feed über C_LootHistory (inkl. „Offen“, Klassenfarben), Symbol über C_Item; zuvor 0.5.6: Würfel-Feed: Übersicht auf der Karte, Symbol nachladen; zuvor 0.5.5: Würfel-Feed als Karten mit Balken und Zählern, nur Grün bis Legendär; zuvor 0.5.4: Gegenstandssymbol + Tooltip; zuvor 0.5.3: Test-Würfelfeed; zuvor 0.5.2: Gegner zählen nur mit Erfahrung/Ruf/Ehre, ohne Schalter; zuvor 0.5.1: Gegner über Erfahrungszeile robuster, optionale Chat-Meldung; zuvor 0.5.0: Erfolgs-Banner, Live-Würfel-Feed, Würfel-Verlauf-Reiter, „Fast geschafft“; zuvor 0.4.14: Hintergrund je Farbschema eingefärbt, halbtransparente Flächen, Gold-Schema ohne Blau; zuvor 0.4.13: Hintergrundbild, abschaltbar; zuvor 0.4.12: Übersicht repariert; zuvor 0.4.11: Erfolge anklickbar mit Detailansicht, „Errungen am“-Datum, Filter Alle/Errungen/Offen; zuvor 0.4.10: 88 Erfolge mit Klassen-Meilensteinen 25/45/60, Berufe über GetProfessions, Kills auch über Erfahrungszeile; zuvor 0.4.9: Berufs-Erfolge, 64 Erfolge; zuvor 0.4.8: Kills auch aus dem Kampflog-Reiter; zuvor 0.4.7: 54 Test-Erfolge, sauberere Ränder; zuvor 0.4.6: Würfel-Übersicht Bedarf/Gier per Tooltip; zuvor 0.4.3: Kills über Chat, stufenloser Skalierungsregler, 27 Test-Erfolge; Etappe 1 von 4; Addon ruht ohne Gilde). **Nur mit Mock-Tests geprüft – im echten Client noch NICHT verifiziert** (siehe [docs/manual-test-checklist.md](docs/manual-test-checklist.md)).

## Was es sammelt
- eigener Charakter: Name, Klasse (Token), Level, Fraktion, GUID
- eigene Position: Karten-ID, x/y (0–1), Zonenname – nur wenn gültig; in Instanzen/bei Fehlern keine
- Gilden-Roster (nur öffentlich sichtbare Felder): Name („Vorname Nachname“), Rang, Level, Klasse, Zone, **öffentliche** Notiz, zuletzt beobachteter Online-Status, GUID
- **Nie:** Offiziersnotizen (Roster-Index 8 wird nicht gelesen, nicht gespeichert; ein Test prüft das), Chat, Inventar, Tokens/Zugangsdaten

Es gibt immer genau **einen** aktuellen Snapshot (kein Wachstum). Das Roster geht nur ein, wenn es aus dieser Sitzung stammt und jünger als 5 Minuten ist. Hinweis: WoW schreibt SavedVariables nur bei `/reload` und Abmelden – „live“ ist das nie; der „Online“-Wert bedeutet *zuletzt beobachtet*.

## Nur mit Gilde
Das Addon arbeitet **ausschließlich in einer Gilde**. Ohne Gilde ruht es vollständig: kein Scan, keine Zähler, kein Kampflog, kein Snapshot.

## Gildenruhm (Erfolge, lokal; seit 0.4.0)
Provisorischer Katalog (Kategorien: **Gemeinsam** und **Persönlich** mit Unterkategorien wie Gemeinschaft, Klassen, Wirtschaft, Berufsfähigkeit, PvP, Abenteuer) mit Stufen **Leicht · Normal · Schwer · Episch · Legendär** und vorläufigen Punkten (`Achievements.lua`). Das Addon zählt je Charakter Gegner (Kills werden aus den Chat-Zeilen „Euer Charakter besiegt …“ erkannt; nur Gegner, die **Erfahrung, Ruf oder Ehre** geben – nicht abschaltbar), gesammeltes Gold (nur Zunahmen), Besitz, bestätigte Gildenbank-Einzahlungen, aufgenommene Mitglieder und Klasse/Level; der Fortschritt liegt in `GuildHorizonDB.progress` (nicht im Snapshot, Datenvertrag v1 bleibt). Die offizielle Wertung und der Gilden-Gesamtstand kommen später vom Server (Etappe 3). Mindeststufe: Testphase 1, zum Final-Release 60 (mit Reset). **Alle zugehörigen APIs sind im Client noch ungeprüft**, siehe [docs/api-compatibility.md](docs/api-compatibility.md).

## Viele gleichzeitige Drops (seit 0.23.2)
Jeder laufende Wurf hat eine eigene Karte (bis 10), älteste oben, neue hängen unten an. Ab 4 Karten ohne Namenslisten (Namen im Tooltip der Knöpfe), zu hohe Stapel werden verkleinert. Das × erscheint erst nach deiner Wahl. Blizzards Würfelfenster wird nur für Drops mit sichtbarer Karte geschlossen. **Im Client nicht verifiziert.**

## Würfel-Übersicht (seit 0.4.4)
Maus über Bedarf/Gier/Passen oder das Gegenstandssymbol im Würfelfenster: der Tooltip zeigt zusätzlich, wer was gewählt hat (Würfe sortiert, Gewinner). Quelle sind die Chat-Zeilen; abschaltbar in den Einstellungen. **Im Client nicht verifiziert.**

## Banner, Würfel-Feed und Verlauf (seit 0.5.0)
- **Erfolgs-Banner:** Einblendung beim Freischalten (Sound separat abschaltbar). **Live-Würfel-Feed:** eigenes Fenster mit den Wahlen bei Bedarf/Gier. Beide verschiebbar: Einstellungen › „Banner & Würfel“ › „Anzeigen verschieben“ oder `/gh hud`.
- **Reiter „Würfel“:** Verlauf abgeschlossener Würfe (lokal, bis 300, löschbar) mit Gewinner, Datum und Tooltip. **Übersicht:** „Fast geschafft“ zeigt die drei nächsten Erfolge. Alles im Client **nicht verifiziert**.

## Installation
1. Ordner `GuildHorizon/` nach `<WoW>/_forever_/Interface/AddOns/` kopieren (Linux: im Wine-/Proton-Prefix).
2. **WoW komplett beenden und neu starten** – neue Addons erkennt der Client nur beim Start (`/reload` oder Charakterwechsel genügen nicht). Unter „AddOns“ muss *GuildHorizon* erscheinen und aktiviert sein.
3. Beim Einloggen steht im Chat „GuildHorizon: … geladen“; ca. 6 s später entsteht der erste Snapshot.
4. Companion einrichten (GUI oder CLI), der die Datei `…/WTF/Account/<ACCOUNT>/SavedVariables/GuildHorizon.lua` hochlädt.

## Zusatz-Addon RaidCoverage (seit 0.21.0)
**GuildHorizon_RaidCoverage** ist ein Raid-Planer (Classic/WoW Forever) als eigenes, **nachladbares** Addon im selben Repo (Ordner `GuildHorizon_RaidCoverage/`, eigene Version 0.1.0). **Pflicht-Abhängigkeit ist GuildHorizon** (`## Dependencies: GuildHorizon`, zusätzlich eine Laufzeitprüfung): Mitglieder und Klassen kommen ausschließlich über die Schnittstelle `GuildHorizonAPI` (`Api.lua`), ohne Notizen und GUIDs; ohne Gildenaddon bleibt RaidCoverage inaktiv.
- **Installation:** Ordner `GuildHorizon_RaidCoverage/` neben `GuildHorizon/` nach `Interface/AddOns/` kopieren, Client neu starten. **Starten:** Knopf **„RaidCoverage laden/öffnen“** in der Kopfzeile des GuildHorizon-Fensters oder `/gh raid` (auch `/ghrc`, `/raidcoverage` sobald geladen). Nach dem ersten Laden lädt GuildHorizon es beim Start mit (`/gh raid autoload off` schaltet das ab).
- **Funktion (Stufe 1):** Gruppen für 5/10/20/40 Spieler (bis 8 × 5 Plätze) mit Gildenmitgliedern oder Klassen-Platzhaltern und Skillung belegen; Auswertung der **Abdeckung** von Raid-Buffs (inkl. Paladin-Segen), Gruppen-Buffs (Auren, Totems, Schlachtruf …, je Gruppe), Debuffs (inkl. Flüche) und Hilfen (Fluch/Gift/Magie entfernen, Kampfwiederbelebung …) mit Wertung, „Fehlt“-Liste und Tooltips; Zusammensetzung (Klassen, Tanks/Heiler/Schaden gegen Richtwerte). Pools (ein Paladin = ein Segen, ein Schamane = ein Totem je Element, ein Hexer = ein Fluch) werden berücksichtigt. Der Plan wird in `GuildHorizonRaidCoverageDB` gespeichert. **Gruppe einlesen (0.2.0):** Knopf in der Kopfzeile oder `/ghrc scan` übernimmt die aktuelle 5er-Gruppe bzw. den Raid (Name, Klasse, Gruppe) in den Plan und ersetzt ihn nach Rückfrage; Skillungen bleiben offen (nicht auslesbar). Folgt später: Instanz-Empfehlungen („welche Klassen passen zu Instanz X“).
- **Daten:** `GuildHorizon_RaidCoverage/Data.lua` ist eine Ausgangsbasis nach Classic-Wissen; **WoW Forever (1.60.1) ist nicht exakt Classic** und die Daten sind dafür **nicht geprüft** (vorhandene Buffs/Totems/Auren, Talente, Stapelregeln, deutsche Namen, Raidgrößen). Es gibt keine Fraktionsregeln (Paladine auch bei der Horde). Logo: `Media/logo.tga` (`tools/make_raidcoverage_logo.py` aus `assets/img/raidcoverage/logo_raidcoverage.png`). Vorschau aus dem Mock: `lua5.1 tests/dump_rc.lua > rc.json && python3 tests/render_ui.py rc.json out.png`.

## Zusatz-Addon RaidGuide (seit 0.22.0)
**GuildHorizon_RaidGuide** ist ein Guide, getrennt in **Raids** und **Dungeons** (Knöpfe in der Kopfzeile; `/ghrg raids`, `/ghrg dungeons`), als zweites **nachladbares** Zusatz-Addon im selben Repo (Ordner `GuildHorizon_RaidGuide/`, eigene Version 0.1.0). **Pflicht-Abhängigkeit ist GuildHorizon** (`## Dependencies: GuildHorizon` plus Laufzeitprüfung); Mitglieder und Klassen kommen nur über `GuildHorizonAPI`.
- **Starten:** Knopf **„RaidGuide laden/öffnen“** in der Kopfzeile des GuildHorizon-Fensters oder `/gh guide` (auch `/ghrg`, `/raidguide`; `/ghrg magier` wählt gleich eine Klasse). Nach dem ersten Laden lädt GuildHorizon es beim Start mit (`/gh guide autoload off`).
- **Onyxia (erster Boss):** animierte Draufsicht auf die Karte von Onyxias Hort (Kartenbild `Media/lair.tga`, `tools/make_raidguide_map.py`; Motiv Blizzard Entertainment, aus dem Bildmaterial von classicwowforever.com) (Abspielen, Pause, „Von vorn“, Tempo 0,5×/1×/2×, Zeitleiste zum Ziehen, Sprung zu Pull/Phase 1–3). Figuren für Main-Tank, Whelp-Tanks, Nahkampf, Fernkampf, Heiler und Whelps bewegen sich weich durch die Phasen; Gefahrenflächen (Flame Breath, Tail Sweep, Deep Breath, Eruption), Feuerball-Ring, Furcht beim Bellowing Roar und eine Ereigniseinblendung. **Du** bist als Ring in Klassenfarbe markiert.
- **Dein Job je Klasse:** Reiter **„Mein Job“** (Klasse und Rolle wählen, Aufgabe in jeder Phase, „Das tötet dich“ – Klick spielt die Szene), **„Klassen“** (Matrix: welche Klasse welchen Job übernehmen kann, dazu wie viele Mitglieder deiner Gilde je Job und Fear Ward/Tremor Totem), **„Gilde“** (Mitglied anklicken → dessen Klasse und mögliche Jobs). „Mein Charakter“ übernimmt deine Klasse aus der Gilde.
- **Dungeons (seit 0.23.0):** links die sieben Dungeons der Quelle (Maraudon bis Düsterbruch, Stufenbereiche), rechts je Dungeon die Kapitel **Eingang** (Anreise Allianz/Horde, Lage, Vorbereitung), **Bosse** (Art, Taktik, Rollenhinweise, Beute, „Bis hier: X Drops“), **Quests** (Filter Allianz/Horde, alle Schritte mit Orten, Belohnungen, Ruf), **Loot** (komplette Tabelle mit Klassenfilter; echter Blizzard-Tooltip des Gegenstands mit Symbol, dazu die Zahl der Gildenmitglieder, die ihn tragen können; Shift-Klick fügt den Link in den Chat ein) und **Hinweise** (was sich ändern kann, Questgeber, Quellen). Übernommen ist bisher **Scholomance** ([classicwowforever.com/de/dungeons/scholomance](https://classicwowforever.com/de/dungeons/scholomance/), Stand 8.11.2026, CC BY 4.0, Bildnachweis © Blizzard Entertainment); die anderen sechs stehen mit Stufenbereich in der Liste („noch ohne Daten“). Weitere Dungeons: `curl -sL https://classicwowforever.com/de/dungeons/<id>/ -o seite.html && python3 -I tools/make_dungeon_data.py seite.html <id>`, dann Datei in die `.toc` eintragen. Die Kämpfe sind laut Quelle die aus Classic und in Forever noch nicht auf Stufe 60 geprüft.
- **Quelle und Stand (Onyxia):** Inhalte frei ins Deutsche übertragen aus [classicwowforever.com/boss-guides/onyxia](https://classicwowforever.com/boss-guides/onyxia/) (Stand der Seite 17.11.2026, Raid ab 9.12.2026; **CC BY 4.0**, Namensnennung im Fenster und hier). Die Klassen→Rollen-Zuordnung stammt aus der Klassenauswahl dieser Seite; dass jede Tank-Klasse sowohl Main- als auch Whelp-Tank sein kann, ist daraus abgeleitet. Die **Zeitleiste (30 s) ist wie auf der Seite komprimiert**; die Phasengrenzen in Sekunden und die Laufwege sind eine eigene, schematische Darstellung (nur Fireball 0:15, Deep Breath 0:17 und Eruption 0:25 nennt die Seite). **Im Spiel nicht geprüft** (Taktik, Raumform, Darstellung).
- Weitere Bosse: Eintrag in `RG.BOSSES` (`Data.lua`) und Laufwege in `Scene.lua`. Logo: `Media/logo.tga` (`tools/make_raidguide_logo.py`, Platzhalter-Logo; eigenes Bild über `--from-png`). Vorschau aus dem Mock: `T=17 lua5.1 tests/dump_rg.lua > rg.json && python3 tests/render_ui.py rg.json out.png`.

## Ingame-Fenster
`/gh` (oder Klick auf das **Minimap-Symbol**) öffnet das Fenster im Aufbau des „Forever Guide“: **Seitenleiste** (Übersicht, Gildenruhm, Würfel, Einstellungen, Spiele, Makros, Mitglieder, Info – je mit Symbol und Statuszeile, unten die Gildenkarte) und rechts der Inhalt. Im **Gildenruhm** steht zusätzlich der Kategorie-Baum (Gemeinsam/Persönlich mit Unterkategorien) neben der Erfolgsliste mit Symbolen, Fortschrittsbalken und Stufenfarben; Mausrad oder Pfeile blättern; **Klick auf einen Erfolg** öffnet die Detailansicht (inkl. „Errungen am“ mit Datum/Uhrzeit), Filter Alle/Errungen/Offen. **Einstellungen:** Schalter (Minimap, Erfolgs-Meldungen, Position sammeln, öffentliche Notizen, Position mit Gilden-Addons teilen – Opt-in, Gilden-Sync), stufenloser Regler für die Fenstergröße (60–160 %) und **Faction Theme**: **Horde** (düster, Rot/Bronze, Standard), **Allianz** (königlich, Blau/Gold) oder **Auto** (nach Spielerfraktion). Beide Themes haben dieselben Komponenten (Metall-Buttons mit Hover/Gedrückt/Aktiv/Deaktiviert, Schalter, Slider, Reiter), goldenen 2-px-Rahmen, Zierecken und Trennlinien; nur Farben, Zierecken-Form und Kartenrahmen unterscheiden sich. Das Hintergrundbild (`Media/bg_*.tga`) bleibt unverändert. Die Kartenfläche ist dunkles, leicht transparentes Rauchgrau (`Media/roll_frame_*.tga`, `tools/make_roll.py`; Zierecken `tools/make_ornament.py`). Die früheren Schemata Gold, Smaragd und Arkan entfallen und werden zu Auto; „Stonefield“/„Allianz (Blau)“ wurden zu Horde/Allianz. Aufbau und Farbrollen: [docs/ui-design.md](docs/ui-design.md). **Spiele** (`/gh spiele`): **Tetris** mit klassischer Steuerung (Pfeil links/rechts bewegen (gehalten = gleiten), hoch drehen, runter schneller, **Leertaste lässt den Stein sofort fallen**, Esc/P pausiert; Vorschau der nächsten 3 Steine), **Snake** (Pfeiltasten, Durchfahren der Wände an/aus, Sonderfutter selten/grün +2, rar/blau +3, episch/lila +6 mit Gegenstands-Symbol) und die **Gilden-Bestenliste** (je Spiel wählbar). Während des Spiels gehören alle Tasten dem Spiel (W A S D steuern mit); mit „WASD frei lassen“ sind nur Pfeiltasten, Leertaste, P und Esc gesperrt. Bei Pause, Spielende oder Reiterwechsel sind alle Tasten wieder frei. Jedes Gildenmitglied mit dem Addon erscheint in der Liste, sobald seine Bestleistung eingetroffen ist (Addon-Nachricht im Gildenkanal, nur Name, Punkte, Zeilen bzw. Länge, Stufe; abschaltbar über „Gilden-Sync“; die Werte meldet jeder selbst, sie sind nicht fälschungssicher; **im Forever-Client NICHT verifiziert**, ohne die API zeigt die Liste nur eigene Werte). **Makros** (`/gh makros`, auch ohne Gilde): klassenspezifische und allgemeine Makros als markierbare, schreibgeschützte Textfelder zum Kopieren; alle neun Klassen, jeweils Klassenweit plus die drei Skillungen (PvE-Reiter der Quelle Classic WoW Forever, CC BY 4.0): zusammen rund 400 Einträge, mit Zauber-Symbol und deutschen Namen über `[known:...]` (bei langen Texten, `castsequence` und Gegenständen getrennte Fassungen „– Englisch/– Deutsch“); PvP-Reiter folgen später; Sammlung in `GuildHorizon/Macros.lua` erweiterbar. Die **Sprache der Makros** (Deutsch/English) stellst du in den Einstellungen ein. **Mitglieder:** welche Gildenmitglieder GuildHorizon nutzen (Stufe, Version, Ort und Koordinaten, zuletzt gehört); Koordinaten nur von Mitgliedern, die „Position mit Gilden-Addons teilen“ eingeschaltet haben (Opt-in), nur im Arbeitsspeicher, optional als Punkt in Klassenfarbe auf der Weltkarte (Schalter im Reiter), Austausch per Addon-Nachricht `GHMEM` (abschaltbar über „Gilden-Sync“). **Info:** Verfügbarkeit der APIs, Kampf-Diagnose, Befehle. Fenster ziehen = verschieben (wird gemerkt), `ESC` schließt.
Gestaltung: Stil der Website (warmes Schwarz, Rot, Glow-Kante), Schriften **Cinzel** (Überschriften) und **Barlow** (Text) – Latin-Teilmengen unter SIL OFL 1.1, siehe `Media/OFL-Fonts.txt`; abgerundete Flächen aus `Media/r2–r15.tga` (Füllung) und `e2–e15.tga` (Rand) (`tools/make_round.py`), Hintergrundbild `Media/bg.tga` (`tools/make_bg.py`, in den Einstellungen abschaltbar). Keine Blizzard-Vorlagen, Erzeugung beim ersten Öffnen, fehlergeschützt. **Im echten Client noch nicht gesehen** – Vorschau aus dem Mock: `TAB=2 lua5.1 tests/dump_ui.lua > ui.json && python3 tests/render_ui.py ui.json out.png` (grob: Frame-Ebenen, Rundungen und Glow werden nicht dargestellt).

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
`Tetris.lua`/`Snake.lua` (Spiellogik) · `Games.lua` (Bestwerte, Bestenliste, Gilden-Sync) · `Members.lua`/`MembersUI.lua` (Mitglieder, Reiter) · `MapPins.lua` (Weltkarte) · `GamesUI.lua` (Reiter „Spiele“) · `Macros.lua` (Makro-Sammlung) · `MacrosUI.lua` (Reiter „Makros“) · `Util.lua` (Hilfen, Limits) · `Character.lua` · `Position.lua` · `Guild.lua` (Roster per fester Indexposition) · `Snapshot.lua` · `Core.lua` (Events, 1-s-Ticker, Drosselung: Roster-Anfrage ≥ 15 s, ungefragte Events ≥ 60 s, Auto-Refresh alle 5 Min.) · `Theme.lua` (Farbschemata) · `Achievements.lua` (Katalog) · `Progress.lua` (Zähler) · `UI.lua` (Fenster mit Reitern, Minimap-Symbol) · `SlashCommands.lua` · `Probe.lua` · `Media/` (Logo als TGA). Alle API-Aufrufe sind `pcall`-geschützt; fehlende Felder werden weggelassen, nie erfunden. Format der Datei: [Companion-Doku](https://github.com/ITWebSystems/wow-stonefield-companion/blob/main/docs/savedvariables-format.md); Datenvertrag v1 im API-Repo.

## Tests
```bash
lua5.1 tests/test_addon.lua     # WoW nutzt Lua 5.1; auch luajit und lua5.4+ möglich
```
Mock-Umgebung (`tests/harness.lua`, inkl. Fake-Widgets für die GUI) prüft u. a.: Migration, kompletter Ablauf, Offiziersnotiz nie in den Daten, Drosselung/Event-Sturm, Datenschutzschalter, fehlende/fehlerhafte APIs, Vertragslimits (UTF-8-sicheres Kürzen, Roster ≤ 1000), Slash-Befehle, GUI (Öffnen, Status-Ampel, Schalter, Buttons, Minimap-Symbol, Fehlerfall). **Kein Ersatz für den Test im Spiel.** luacheck (`.luacheckrc`) ist nicht installiert und wurde nicht ausgeführt.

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

Die Mitwirkenden stehen in `GuildHorizon/Credits.lua` (Anzeige: Info › Credits). Namen einfach in die Listen eintragen oder eine Gruppe `{ title = "...", names = { "..." } }` anhängen, mehr ist nicht nötig.


Das Vorgehen zum Ersetzen des Blizzard-Würfelfensters (Ereignisse, `GetLootRollItemInfo`, `RollOnLoot`, `GroupLootContainer_RemoveFrame`, Zuordnung zum Beuteverlauf) folgt dem Addon **BetterGroupLoot** von Karl-Heinz Schneider (MIT-Lizenz, https://github.com/Karl-HeinzSchneider/WoW-BetterGroupLoot). Es wird kein Code daraus ausgeliefert.
