# Changelog

Format nach [Keep a Changelog](https://keepachangelog.com/de/), Versionierung nach SemVer.

## [0.39.3] – 2026-12-18
### Behoben
- Bank: Charaktere erschienen doppelt in der Liste („Mila“ und „Mila Kuhhnis“). Der Client meldet kurz nach dem Login nur den Vornamen; solche Einträge werden jetzt in den vollen Namen (gleicher Realm) zusammengeführt, der neuere Stand gewinnt, und neue Scans landen direkt beim vollen Namen.

## [0.39.2] – 2026-12-16
### Behoben
- Einstellungen: Überlappende Texte in der Spalte „Daten & Zählung“ behoben (Gilden-Sync/Berufe teilen/Sprache der Makros).
### Geändert
- Texte angepasst und gekürzt; Hinweise wie „im Forever-Client noch nicht geprüft“ aus der Oberfläche entfernt.

## [0.39.1] – 2026-12-15
### Geändert
- Berufe: „Gifte“ (Schurke) steht nicht mehr unter Hauptberufen, sondern in der neuen letzten Rubrik „Charakterspezifisch“ (Reihenfolge: Haupt-, Sammel-, Nebenberufe, Charakterspezifisch).

## [0.39.0] – 2026-12-15
### Hinzugefügt
- Berufe: Abklingzeiten (CD), z. B. „Transmutieren: Arkanit“. Beim Öffnen des Berufsfensters wird die Restzeit je Rezept gelesen; in Suche und Stöbern steht hinter dem Rezept „CD: Charakter 20 Std 5 Min“. Andere GuildHorizon-Nutzer teilen ihre laufenden CDs per Addon-Nachricht `C1` (gleicher Schalter „Berufe teilen“). Lokal in `cooldowns` (UNVERIFIED: `C_TradeSkillUI.GetRecipeCooldown`).
- `/gh berufdebug` zeigt, wie viele Rezepte eine Kategorie haben und welche Felder der Client dazu meldet.

## [0.38.0] – 2026-12-14
### Hinzugefügt
- Berufe: Neue Rubrik „Sammelberufe“ (Kürschnerei, Bergbau, Kräuterkunde); Reihenfolge Hauptberufe, Sammelberufe, Nebenberufe.
- Berufe: Oben links erscheint der Knopf „‹ Alle Berufe“, sobald man in einem Beruf stöbert oder sucht – ein Klick setzt Suche, Beruf und Seite zurück (kein Zurückblättern mehr nötig).

## [0.37.2] – 2026-12-14
### Hinzugefügt
- Berufe: Beim Stöbern sind die Rezepte wie im Berufsfenster nach Kategorien gegliedert (z. B. Teile, Sprengstoff, Lager aufschlagen); ein Klick auf die Kategorie klappt sie zu oder auf. Die Kategorie wird beim Lesen der eigenen Berufsfenster gemerkt; Rezepte ohne bekannte Kategorie stehen unter „Sonstige“ (UNVERIFIED im Client).

## [0.37.1] – 2026-12-14
### Hinzugefügt
- Berufe: Das Mausrad blättert durch die Seiten der Liste.

## [0.37.0] – 2026-12-14
### Behoben
- Berufe: Doppelter Eintrag des eigenen Charakters („Kritisch“ neben „Kritisch Karli“). Der Client meldet kurz nach dem Login nur den Vornamen; das Addon wartet jetzt auf den vollen Namen aus dem Roster und führt vorhandene Einträge unter dem Namensanfang automatisch zusammen.
### Hinzugefügt
- Berufe: Übersicht in „Hauptberufe“ und „Nebenberufe“ (Angeln, Kochkunst, Erste Hilfe) gegliedert.
- Berufe: Stöbern – Klick auf einen Beruf zeigt alle Rezepte dieses Berufs, jedes nur einmal, mit allen, die es können; Klick auf ein Rezept zeigt wie bisher Materialien und Fundort. „< Alle Berufe“ führt zurück.

## [0.36.1] – 2026-12-14
### Behoben
- Berufe: Die Aufklapp-Pfeile ▼/▲ fehlten in der Schrift des Clients (Kästchen); jetzt `[+]`/`[-]`.
### Hinzugefügt
- Materialien sind eingefärbt: grün = genug vorhanden, orange = zu wenig, rot = fehlt; dazu „(vorhanden: N)“ über alle gespeicherten Banken/Taschen und die Gildenbank.
- Mouseover auf Materialien und Rezepten zeigt den Gegenstands- bzw. Zauber-Tooltip (UNVERIFIED im Client).

## [0.36.0] – 2026-12-14
### Hinzugefügt
- Berufe: Rezepte zeigen ihr Symbol. Ein Klick auf ein Rezept klappt die Materialien auf (Symbol, Menge) und nennt, bei welchem Charakter sie in Bank/Taschen oder in der Gildenbank liegen (nach gespeichertem Bankstand, Bank dazu einmal öffnen).
- Rezept-Symbole und Materialien werden beim Lesen der eigenen Berufsfenster lokal gemerkt (`recipe_info`, nicht im Snapshot, nicht gesendet); fremde Rezepte nur, wenn der Client die Materialien dazu nennt (unverified).

## [0.35.3] – 2026-12-14
### Behoben
- Berufe: Meldet das Berufsfenster weder Name noch ID des Berufs (Befund aus dem Client: ID 0), wird der Name jetzt aus der Skill-Linie des ersten gelernten Rezepts, aus dessen Wurzel-Kategorie oder aus dem Fenstertitel gelesen. Ohne Namen zeigt `/gh berufdebug` die gemeldeten Felder an.

## [0.35.2] – 2026-12-14
### Behoben
- Berufe: Kamen im Forever-Client keine Berufsfenster-Ereignisse an (`/gh berufdebug`: „Ereignisse: keine“), wurde nie gelesen. Jetzt prüft das Addon alle 4 s, ob ein Berufsfenster offen ist, und liest dann selbst.
- `/gh berufdebug` zeigt zusätzlich Registrierung der Ereignisse und ob ein Fenster erkannt wurde.

## [0.35.1] – 2026-12-14
### Behoben
- Berufe: Das Berufsfenster des Forever-Clients meldet oft nur die Beruf-ID, keinen Namen – dann wurde nichts gespeichert. Der Name kommt jetzt aus mehreren Quellen (Fenster, Beruf-Info zur ID, englischer Notnagel).
- Berufe: zusätzliches Ereignis `TRADE_SKILL_DATA_SOURCE_CHANGED`; beim Datenquellen-Wechsel wird kurz später erneut gelesen.
### Hinzugefügt
- `/gh berufdebug`: zeigt gesehene Ereignisse, letzten Lesebefund und Zähler (zur Fehlersuche; im Client NOT VERIFIED).

## [0.35.0] – 2026-12-14 (Berufe)

### Hinzugefügt
- Neues Modul **Berufe** (`Professions.lua`, `ProfessionsUI.lua`): Beim Öffnen deiner Berufsfenster werden die **gelernten Rezepte** gelesen (`C_TradeSkillUI`, ersatzweise die alte Handwerks-API) und lokal in `GuildHorizonDB.profs` gespeichert, auch für Zweitcharaktere. Es zählen nur Rezept-IDs, die der Client selbst als „gelernt“ meldet; es gibt keine mitgelieferten Rezepttabellen.
- Austausch in der Gilde über Addon-Nachrichten (Präfix `GHPRO`, nur Rezept-IDs und Stufen, gedrosselt eine Nachricht je Sekunde). Schalter **„Berufe mit der Gilde teilen“** (Standard an; Sync-Schalter wirkt zusätzlich).
- **`/ghs NAME`** (auch `/gh berufe NAME`): zeigt im Chat, wer das Rezept kann (z. B. `/ghs kreuzfahrer`) bzw. wer den Beruf hat (z. B. `/ghs alchemie`) – mit Berufsstufe, nicht Online-Mitglieder mit `*`. Umlaute und Groß-/Kleinschreibung egal.
- Neuer Reiter **„Berufe“** (Suche nach Rezept oder Beruf, Übersicht je Beruf, Klick auf einen Beruf zeigt die Mitglieder). Info ist jetzt der zehnte Reiter; die Seitenleiste ist enger gesetzt.
- Alles im Client NICHT verifiziert (siehe `docs/api-compatibility.md`, Prüfpunkte in der Checkliste); ProfessionMaster dient nur als Anregung, es wird weder Code noch Datentabelle übernommen.

## [0.34.0] – 2026-12-13 (Sounds)

### Hinzugefügt
- **Erfolgs-Sound** spielt jetzt die Sounddatei 558132 (`PlaySoundFile`, Kanal „Master“); der bisherige Ton über `PlaySound` bleibt als Rückfall. Schalter „Erfolgs-Sound“ (zuvor „Banner-Sound“) in den Einstellungen.
- **Würfel-Sound bei einer 1** (zufällig eine von 568873, 560229, 568302) und **bei einer 100** (569593), jeweils einzeln abschaltbar (Einstellungen › Erfolgs-Banner & Fenster, Standard an). Gespielt wird nur für den **eigenen** Wurf und je Gegenstand einmal.
- Die Datei-Kennungen stammen vom Nutzer; ob der Forever-Client sie abspielt, ist NICHT verifiziert.

## [0.33.7] – 2026-12-13 (Fix: Position des Würfelfensters)

### Behoben
- Das **Würfelfenster** (Feed) wurde nach dem Neustart immer auf die Standardposition gesetzt, Erfolgs- und Beute-Fenster dagegen nicht. Ursache: Der Feed braucht den Anker `BOTTOMRIGHT` (Stapel wächst nach oben), `Hud.Place` verwarf aber jede gespeicherte Position mit anderem Anker, und nach dem Ziehen meldet der Client meist einen anderen (z. B. `RIGHT`). Jetzt wird die Position nach dem Ziehen aus Rand rechts/unten auf `BOTTOMRIGHT` umgerechnet und gespeichert. Im Client NICHT verifiziert; einmal neu verschieben nötig (alter Eintrag wird ignoriert).

## [0.33.6] – 2026-12-13 (Diagnose: Fensterposition)

### Hinzugefügt
- `/gh posdebug` zeigt die gespeicherte Fensterposition, die aktuelle und die letzten Protokollzeilen (`GuildHorizonDB.ui_log`, 24 Zeilen: Wiederherstellen, Sichern beim Ziehen/Schließen/Abmelden mit Anker, Abstand und Skalierung). Damit lässt sich klären, ob die Position nicht gespeichert oder beim Laden nicht angewandt wird.

### Geändert
- Die Position wird 0,4 s nach dem Öffnen noch einmal gesetzt (falls der Client das Fenster nach dem Zeigen verschiebt), nicht während des Ziehens.

## [0.33.5] – 2026-12-13 (Fix: `/gh hud` zeigt das Würfelfenster)

### Behoben
- `/gh hud` zeigte nur den Hinweis „Ziehen zum Verschieben“, aber keine Karte: Die Karten-Fenster behielten die Durchsichtigkeit aus dem letzten Ein-/Ausblenden (Alpha 0), und das Einblenden läuft im Verschiebe-Modus nicht. Die Vorschau-Karte wird jetzt mit voller Deckkraft gezeichnet und bleibt auch bei einem Neuzeichnen erhalten. Im Client NICHT verifiziert.

## [0.33.4] – 2026-12-13 (Fix: Fensterposition beim Öffnen)

### Behoben
- Die gespeicherte Fensterposition wird jetzt bei **jedem Öffnen** neu gesetzt (`OnShow`), nicht nur beim einmaligen Erzeugen – wie es das Addon PaladinForever macht, dessen Fenster nach dem Neustart an Ort und Stelle bleiben. Bisher konnte eine spätere Neuanordnung durch den Client (z. B. nach dem Laden der Oberfläche) die Position auf die Mitte zurücksetzen. Im Client NICHT verifiziert.

## [0.33.3] – 2026-12-12 (Fix: Fensterposition)

### Behoben
- Die **Fensterposition** wurde nur beim Loslassen nach dem Ziehen gesichert und beim Erzeugen ohne Gültigkeitsprüfung gesetzt. Jetzt wird sie zusätzlich beim Schließen (auch per ESC) und beim Abmelden gesichert, beim Laden **nach** der Skalierung gesetzt (`ClearAllPoints` + `SetPoint`, ungültige Werte → Mitte) und nach einer Größenänderung erneut angewandt. Ursache des Berichts „Fenster springt auf die Standardposition“ nicht eindeutig geklärt; im Client NICHT verifiziert.

## [0.33.2] – 2026-12-11 (Fix: viele Drops gleichzeitig)

### Behoben
- Bei vielen gleichzeitigen Drops (ab etwa 8 Karten) ragten die obersten Karten oben aus dem Bildschirm; Blizzards Fenster war aber schon ersetzt, sodass ein Wurf nicht bedienbar war. Die Verkleinerung (`FitFeed`) rechnet jetzt den Abstand des Ankers zum unteren Rand mit ein. Vermutete Ursache des Berichts „einer konnte nicht würfeln“ (aus dem Layout abgeleitet, im Client NICHT verifiziert).

### Hinzugefügt
- Kleines **Würfel-Protokoll** `GuildHorizonDB.roll_log` (letzte 80 Zeilen, Unix-Zeit): Wurf-Start, Klick mit Ergebnis von `RollOnLoot`, Wurf-Ende, Kartenzahl/Skala, Archivfehler. Keine Spielernamen. Damit lässt sich ein solcher Fehler künftig aus der SavedVariables-Datei nachvollziehen.

## [0.33.1] – 2026-12-11 (Fix: Würfel-Stapel)

### Behoben
- Beim Test-Würfelfeed mit 3 Karten verschob sich der Stapel gegenüber der Verschiebe-Ansicht nach unten (die Karten wuchsen nicht nur nach oben). Ursache: Die Höhe des Feed-Rahmens änderte sich mit der Kartenzahl; je nach Ankerpunkt, den der Client nach dem Ziehen speichert, wanderte damit der Unterrand. Der Rahmen hat jetzt eine **feste Größe (= erste Karte)** und ist der Anker unten rechts; alle weiteren Karten ragen nach oben darüber hinaus. Der Hinweis „Ziehen zum Verschieben“ sitzt über der obersten Karte. Nur mit Mock-Tests geprüft, NICHT im Client verifiziert.

## [0.33.0] – 2026-12-11 (Würfel-Fenster kompakt)

### Geändert
- Würfel-Karten deutlich kleiner (272 × 78 statt 400 × 112+): Symbol links, Name und Zeitbalken daneben, darunter die drei Knöpfe Bedarf/Gier/Passen mit Zähler, rechts oben das ×. Die Karte wächst nur noch, wenn eine Statuszeile (Gewinner/eigener Wurf) bzw. mit der Option „Namen“ die Namensliste dazukommt. Wer was gewählt hat, steht weiter im Tooltip von Symbol und Knöpfen.
- **Anker unten rechts:** Der erste Drop steht fest unten rechts, weitere Drops werden **darüber** gestapelt (vorher von oben nach unten). Neue Standardposition `BOTTOMRIGHT`; eine alte gespeicherte Position mit anderem Anker wird einmalig durch die neue Standardposition ersetzt (Verschieben speichert wieder). Nur mit Mock-Tests geprüft, das Aussehen im Client ist NICHT verifiziert.

## [0.32.3] – 2026-12-08 (Gildenbank: leer gespeichert)

### Behoben
- `/gh bankdebug` zeigte „Stonefield Crusade [1=0]“: das Fach war **leer gespeichert**, obwohl der Client einen Gegenstand liefert. Vermutung: Das Fach wurde gelesen, bevor die Daten da waren. Jetzt wird das angezeigte Fach bei **jedem** `GUILDBANKBAGSLOTS_CHANGED` neu gelesen (vorher nur bei Fachwechsel), und eine leere Lesung wird bis zu 3-mal im Abstand von 2 s mit erneuter Abfrage wiederholt. NICHT im Client verifiziert.

## [0.32.2] – 2026-12-08 (Fix: geheime Chat-Werte)

### Behoben
- Meldung „GuildHorizon: Blockiert: UNKNOWN()“ (auch bei anderen Spielern, meist nach `CHAT_MSG_ADDON`). Laut `taint.log` sind Chat-Texte in der neuen Engine teils **geheime Werte**; jede Zeichenkettenoperation (`gsub` u. a.) darauf aus Addon-Code wird geblockt und taintet die Ausführung. Chat-Ereignisse mit geheimen Werten (`issecretvalue`) werden jetzt vor jeder Auswertung verworfen (Zähler in `ns.state.secretSkipped`). `issecretvalue` ist im Forever-Client NICHT verifiziert.

### Geändert
- `/gh bankdebug` zeigt zusätzlich den gespeicherten Stand der Gildenbank (Fächer mit Anzahl Gegenstände) und die zuletzt bekannte Gilde, um eine leere Bank-Ansicht einzugrenzen.

## [0.32.1] – 2026-12-08 (Fix: Gildenbank leer)

### Behoben
- Die Ansicht der **Gildenbank** blieb nach Update/Login leer, obwohl der Inhalt lokal gespeichert war. Ursache: Der Gildenname ist kurz nach dem Login oft noch nicht lesbar; die gespeicherte Bank wird unter dem Gildennamen abgelegt und wurde deshalb nicht gefunden. Es gilt jetzt der zuletzt bekannte Gildenname (`bank.lastGuild`), solange der Charakter in einer Gilde ist.
- Ein Gildenbank-Fach, das der Client beim Abfragen noch leer meldet, überschreibt den gespeicherten Inhalt nicht mehr sofort; erst zwei leere Lesungen hintereinander gelten als „Fach wirklich geleert“.

## [0.32.0] – 2026-12-07 (Mitglieder sortierbar)

### Hinzugefügt
- Reiter „Mitglieder“: Knopf **Sortierung** wechselt zwischen *Online zuerst* (Standard; danach Stufe absteigend), *Nach Stufe*, *Nach Name* und *Zuletzt gehört*. Du selbst stehst immer oben.
- Online-Mitglieder zeigen in der Spalte „Zuletzt“ **online** und sind nicht mehr abgedunkelt. Der Online-Status stammt aus dem Gilden-Roster (`observed_online`, im Client NICHT verifiziert) bzw. aus kürzlich empfangenen Addon-Nachrichten.

## [Unveröffentlicht]
### Geändert
- `.pkgmeta`: `manual-changelog` auf `CHANGELOG.md`; das Changelog (neueste Version oben) liegt jetzt im Release-Paket. Der Release-Workflow packt es ebenfalls mit.

## [0.31.1] – 2026-12-07 (Fix: Würfel-Ablauf ohne Wurf)

### Behoben
- Looten ein Gruppenmitglied etwas (z. B. einen grünen Gegenstand) **ohne Wurf**, blitzte kurz eine Würfel-Karte auf und landete im Verlauf. Ursache: Die Chat-Zeile „X bekommt Beute: [Gegenstand]“ gilt für **jedes** Looten, wurde aber als Wurf-Gewinn gewertet. Sie beendet jetzt nur noch einen bereits laufenden Wurf desselben Gegenstands und legt nie eine Karte an.
- Ebenso: Ein bereits entschiedener Drop im Beuteverlauf des Clients, in dem niemand Bedarf, Gier oder Passen gewählt hat, wird ignoriert.
- Mock-Tests: 3444 Prüfungen, 0 Fehler. Im Client nicht geprüft (Wortlaut der Meldung und Inhalt des Beuteverlaufs sind `unverified`).

## [0.31.0] – 2026-12-07 (Weltkarte entfernt)

### Entfernt
- **Mitglieder-Punkte auf der Weltkarte** (`MapPins.lua`, Schalter „Auf der Weltkarte zeigen“, Einstellung `map_pins`) und die Weltkarten-Prüfung in `/gh probe` (`meta.map_present`). Alte Einstellungen werden beim Laden entfernt.

### Unverändert
- **Koordinaten der Gildenmitglieder** werden weiter empfangen und in der Mitgliederliste gezeigt (Opt-in „Position mit Gilden-Addons teilen“, Austausch per `GHMEM`, derzeit nur im Arbeitsspeicher). Eine spätere Bereitstellung für die Website über den Companion ist nicht Teil dieser Version und würde das Speichern in `GuildHorizonDB` und eine Vertragsänderung brauchen.
- Mock-Tests: 3439 Prüfungen, 0 Fehler. Im Client nicht geprüft.

## [0.30.0] – 2026-12-07 (Würfel-Verlauf in Sitzungen)

### Hinzugefügt
- **Würfel-Verlauf je Sitzung:** Beim **Betreten einer Instanz** und beim **Beitritt zu einer Gruppe** beginnt ein neuer Verlauf („Sitzung“, Name der Instanz bzw. „Gruppe“ mit Datum). Der Reiter „Würfel“ zeigt nur den Verlauf der **aktiven** Sitzung. Wechsel in eine andere Instanz = neue Sitzung; Instanz verlassen bei bleibender Gruppe = gleiche Sitzung; Gruppe verlassen (ohne Instanz) = Sitzung beendet.
- **Ohne aktive Sitzung** (nicht in Gruppe/Instanz) ist der Verlauf ausgeblendet („Kein aktiver Verlauf …“); der Knopf **„Veralteten Verlauf anzeigen“** zeigt die neueste Sitzung mit Würfen.
- **Aufklappliste im Kopf des Reiters:** aktive Sitzung, die **letzten 5 Sitzungen** und „Älterer Verlauf“ (Einträge von vor 0.30.0). Kennzahlen (Würfe, Gewinne …) gelten für die gewählte Sitzung. Es werden höchstens 5 Sitzungen gespeichert; ältere fallen samt ihren Würfen weg (weiterhin max. 300 Einträge). „Verlauf löschen“ leert alles, die aktive Sitzung bleibt.
- Würfe ohne erkannte Gruppe/Instanz landen in einer Sitzung „Unterwegs“, damit nichts verloren geht. Ist der Gruppenstatus per API nicht ermittelbar, wird keine Sitzung beendet.
- Neu gespeichert in `GuildHorizonDB` (nicht im Snapshot): `roll_sessions`, `roll_session_cur`, je Eintrag `session`. Neu beobachtete Ereignisse: `GROUP_ROSTER_UPDATE`, `GROUP_JOINED`, `GROUP_LEFT`, zusätzlich Prüfung bei `PLAYER_ENTERING_WORLD`/`ZONE_CHANGED_NEW_AREA`.
- **Nicht im Client geprüft:** `IsInGroup`, `IsInInstance`, `GetInstanceInfo` und die `GROUP_*`-Ereignisse sind `unverified` (Fallbacks `GetNumGroupMembers`/`GetNumRaidMembers`/`GetNumPartyMembers`). Mock-Tests: 3458 Prüfungen, 0 Fehler.

## [0.29.5] – 2026-12-07 (Fix: „GuildHorizon wurde geblockt“)

### Behoben
- **Ursache der Blockier-Meldung gefunden** (`Logs/taint.log` + Stacktrace): Beim Aktivieren (Gilde erkannt) hat das Addon `COMBAT_LOG_EVENT_UNFILTERED` per `RegisterEvent` angemeldet. Der Forever-Client sperrt das für Addons (`ADDON_ACTION_FORBIDDEN … 'UNKNOWN()'`, Stack endet in `setCombatEvent()`). Das Ereignis wird jetzt **nicht mehr registriert**. Kills zählen wie bisher über die Chat-Zeilen („Euer Charakter besiegt …“; das Kampflog-Ereignis kam im Client ohnehin nie an). Der Handler bleibt im Code für Clients, die es liefern.
- Taint-Diagnose benennt bei einer Blockierung beim Anmelden jetzt das betroffene Ereignis („Registrierung <EVENT>“). Bleibt danach noch eine Meldung, zeigt sie, welche Registrierung es ist.
- **Nicht im Client geprüft** (Mock-Tests: 3425 Prüfungen, 0 Fehler; der Test „Kampflog registriert“ erwartet jetzt „nicht registriert“). Ob die Meldung damit verschwindet, muss im Spiel bestätigt werden.

## [0.29.4] – 2026-12-07 (.toc an der Repo-Wurzel)

### Geändert
- **Die `.toc` und alle Addon-Dateien liegen jetzt direkt an der Repo-Wurzel** (kein Unterordner `GuildHorizon/` mehr): Repo = Addon, wie es Packer erwarten. Verschoben mit `git mv`, Historie bleibt.
- Release-Workflow packt die Wurzel in einen Ordner `GuildHorizon/` in der ZIP und lässt README, CHANGELOG, VERSION, `docs/` und `.github` weg; `.pkgmeta` (`package-as: GuildHorizon`) für andere Packer ergänzt.
- Keine Änderung am Addon-Code; Version angehoben. Mock-Tests (jetzt über das Tools-Repo, Staging-Ordner): 3425 Prüfungen, 0 Fehler. ZIP-Aufbau lokal geprüft (Ordner `GuildHorizon/`, 77 Dateien); der Workflow selbst lief auf GitHub noch nicht.

## [0.29.3] – 2026-12-07 (Repo nur noch Addon)

### Geändert
- **Repo enthält nur noch das Addon** (`GuildHorizon/`, README, CHANGELOG, VERSION, Release-Workflow), damit der automatische Packer nichts Fremdes einsammelt. `tests/`, `tools/`, `docs/*.md` und `.luacheckrc` liegen jetzt im neuen Repo [wow-guildhorizon-tools](https://github.com/ITWebSystems/wow-guildhorizon-tools) (Ordner `addon/`); sie stehen hier in `.gitignore`. Die Historie bleibt in diesem Repo einsehbar (bis 0.29.2).
- Release-Workflow führt keine Tests mehr aus (Tests laufen lokal über das Tools-Repo: `./run-tests.sh`).
- Keine Änderung am Addon-Code; nur Versionsnummer angehoben. Mock-Tests: 3425 Prüfungen, 0 Fehler.

## [0.29.2] – 2026-12-07 (Diagnose für „GuildHorizon wurde geblockt“)

### Hinzugefügt
- **Taint-Diagnose:** Meldet der Client `ADDON_ACTION_FORBIDDEN`/`ADDON_ACTION_BLOCKED` für GuildHorizon („Die angeforderte Funktion ist der Blizzard-UI vorbehalten“), merkt sich das Addon die Funktion, das gerade behandelte Ereignis und die letzten 8 Ereignisse (`GuildHorizonDB.meta.forbidden`), zeigt einmal eine Chat-Zeile und listet es in `/gh status` („Letzte Blockierung (Taint)“). Ursache der Meldung ist noch **nicht gefunden**: Bei einem Nutzer lief sie mit `UNKNOWN()` und Stacktrace nur bis `Core.lua:265` (Ereignis-Wrapper); Verdächtige sind das Schließen von Blizzards Würfelfenster (`Rolls.lua`) und das Umhängen der Alert-Rahmen (`Alerts.lua`). Keine Verhaltensänderung sonst. Mock-Tests: 3425 Prüfungen, 0 Fehler; im Client NOT VERIFIED.

## [0.29.1] – 2026-12-07 (Repo-Umbenennung)

### Geändert
- GitHub-Repo und lokaler Ordner heißen jetzt `wow-guildhorizon-addon` (zuvor `wow-stonefield-addon`); Verweise in README, Doku und Konfiguration angepasst.
- Keine Funktionsänderung. Mock-Tests: 3421 Prüfungen, 0 Fehler.

## [0.29.0] – 2026-12-06 (Repo-Aufteilung: Zusatz-Addons in eigene Repositories)

### Geändert
- **Repo umbenannt/aufgeteilt:** Das Repository heißt auf GitHub jetzt `ITWebSystems/wow-guildhorizon-addon` und enthält nur noch das Hauptaddon `GuildHorizon`. Die Zusatz-Addons liegen in eigenen Repos mit erhaltener Historie: [`wow-guildhorizon-raidcoverage`](https://github.com/ITWebSystems/wow-guildhorizon-raidcoverage) (RaidCoverage 0.2.0) und [`wow-guildhorizon-raidguide`](https://github.com/ITWebSystems/wow-guildhorizon-raidguide) (RaidGuide 0.2.2). Ordner, Werkzeuge (`tools/make_raidcoverage_logo.py`, `make_raidguide_*`, `make_dungeon_data.py`) und Dump-Skripte wurden entfernt.
- Start-Knöpfe, `/gh raid`, `/gh guide`, `Api.lua` und `Modules.lua` bleiben unverändert; ohne installiertes Zusatz-Addon zeigt der Knopf „… fehlt“.
- Tests: Die Integrationstests der Zusatz-Addons (RaidCoverage Planer/Scan, RaidGuide) sind in deren Repos umgezogen und laden das Hauptaddon aus einem Checkout (`GH_MAIN`). Hier prüft ein Test weiter `GuildHorizonAPI`, Modul-Status und Knöpfe (3421 Prüfungen, 0 Fehler).

### Hinzugefügt
- **Release-Workflow** `.github/workflows/release.yml`: bei einem Tag `vX.Y.Z` laufen die Tests, dann wird `GuildHorizon-vX.Y.Z.zip` (Ordner `GuildHorizon/` an der Wurzel) gebaut und als **Entwurf/Vorabversion** an ein GitHub-Release gehängt (Veröffentlichung erst nach echten In-Game-Tests). Noch nicht ausgeführt, daher NOT VERIFIED.

## [0.28.0] – 2026-12-06 (Bank auch für Zweitcharaktere ohne Gilde, Dropdown im Vordergrund)

### Geändert
- **Eigene Bank wird auch ohne Gilde gespeichert** (Zweitcharaktere/Twinks, die in keiner Gilde sind). **Ausdrückliche Ausnahme** von der Regel „Addon ruht ohne Gilde“, auf Wunsch des Nutzers: Nur das Öffnen der eigenen Bank wird gelesen und lokal in `GuildHorizonDB.bank` gespeichert (nicht im Snapshot, nie hochgeladen). Alles andere (Ruhm, Würfel, Spiele, Gildenbank, Scans, Snapshot) ruht weiter ohne Gilde. Der Reiter „Bank“ hat dafür keine Hinweiskarte „Keine Gilde“ mehr; die Gildenbank bleibt leer, solange der Charakter in keiner Gilde ist.

### Behoben
- **Aufklappliste lag hinter den Taschenknöpfen:** Liste und Einträge liegen jetzt in der Ebene „DIALOG“ mit hoher Rahmenstufe (im Spiel NOT VERIFIED).
- **Klassenfarbe fehlte** bei Charakteren, deren Bank vor 0.27.1 gespeichert wurde: Die Klasse des eingeloggten Charakters wird nachgetragen (andere Charaktere erhalten sie beim nächsten Öffnen ihrer Bank).

Mock-Tests: 4099 Prüfungen, 0 Fehler.

## [0.27.1] – 2026-12-06 (Bank: Taschengrößen, Klassenfarben, Quadrat-Fehler)

### Hinzugefügt
- **Taschengrößen:** Beim Bank-Scan wird die Größe jeder Bank-Tasche gespeichert. Der Taschenknopf zeigt sie („10er Tuchta…“), die Infozeile nennt „Plätze belegt/gesamt“ und „Taschen 18er 16er …“. Gilt für bereits gespeicherte Banken erst nach dem nächsten Öffnen der Bank.
- **Klassenfarben:** Charaktername in der Aufklappliste, im Auswahlknopf, im Titel und in der Ansicht „Alle Charaktere“ (Knöpfe) erscheint in Klassenfarbe; die Klasse wird beim Scan mitgespeichert (bis zum nächsten Öffnen der Bank bleibt die Farbe weiß/neutral).

### Behoben
- Der Pfeil „▾“ im Auswahlknopf erschien im Spiel als Quadrat (Zeichen nicht in der Schrift) → ersetzt durch ein „v“.

Im echten Client NOT VERIFIED (Mock-Tests: 4097 Prüfungen).

## [0.27.0] – 2026-12-06 (Bank: Charakter-Aufklappliste, charakterweite Suche)

### Geändert
- **Bank-Reiter:** Der Charakterwechsel ist jetzt eine **Aufklappliste** (alphabetisch) mit dem Eintrag **„Alle Charaktere“** und je einem gespeicherten Charakter, statt eines Durchschalt-Knopfs. „Alle Charaktere“ zeigt die Gegenstände aller gespeicherten Banken; die Fachknöpfe sind dann die Charaktere, der Tooltip nennt „Charakter – Fach“.
- **Suche gilt charakterweit:** Mit Suchtext werden immer **alle gespeicherten Charaktere** durchsucht (Infozeile: „… in allen Charakteren“), unabhängig vom gewählten Eintrag. Ohne Suchtext gilt wieder die Auswahl. Die Gildenbank-Suche bleibt auf die Gildenbank beschränkt.
- Charakterliste ist nach Namen sortiert (zuvor nach Stand).

Im echten Client NOT VERIFIED (nur Mock-Tests: 4092 Prüfungen); Aussehen der Aufklappliste nicht im Spiel gesehen.

## [0.26.1] – 2026-12-06 (Gildenbank-Erkennung robuster, Diagnose `/gh bankdebug`)

### Behoben
- **Gildenbank wurde im Client nicht gespeichert** (eigene Bank funktionierte). Mögliche Ursachen sind abgefangen, **im echten Client NOT VERIFIED**: (1) Der Client meldet die Fachzahl beim Öffnen noch als 0 → es wird bis zu 6 s nachgefasst; (2) `GUILDBANKFRAME_OPENED` kommt nicht → `GUILDBANKBAGSLOTS_CHANGED` und das Sichtbarwerden von `GuildBankFrame` gelten ebenfalls als „geöffnet“; (3) neuere Clients → zusätzlich `PLAYER_INTERACTION_MANAGER_FRAME_SHOW/HIDE` (Typ 10).

### Hinzugefügt
- **`/gh bankdebug`**: zeigt, welche Gildenbank-Funktionen es im Client gibt (mit Rückgabewerten) und wie oft welches Bank-Ereignis seit dem Login kam.

## [0.26.0] – 2026-12-06 (Bank-Reiter: Inhalt von Bank und Gildenbank unterwegs nachsehen)

### Hinzugefügt
- **Neuer Reiter „Bank“** (Seitenleiste, vor „Info“) und Befehl **`/gh bank`** (öffnet zuerst „Meine Bank“) bzw. **`/gh bank gilde`**. Zwei Knöpfe wechseln zwischen **Meine Bank** und **Gildenbank**; darunter Fachknöpfe („Alle“, je Bankfach/Tasche bzw. Gildenbank-Fach), eine **Suche** nach Namen, Symbole mit Anzahl und Qualitätsrand, Gegenstands-Tooltip, **Shift-Klick** fügt den Link in den Chat ein, Seitenwechsel (98 Symbole je Seite). Titel zeigt den **Stand** („vor 3 Std.“), bei der Gildenbank auch das Gildengold. Bei mehreren Charakteren schaltet ein Knopf zwischen deren gespeicherten Banken um.
- **Scan beim Öffnen** (neue Datei `Bank.lua`): Beim Öffnen der **eigenen Bank** werden Bankfach und alle Banktaschen gelesen (sofort und nach 1,5 s noch einmal, danach bei Änderungen entprellt, solange die Bank offen ist); beim Öffnen der **Gildenbank** werden alle für dich sichtbaren Fächer nacheinander abgefragt (je ca. 2 s) und gelesen, zusätzlich das jeweils angezeigte Fach sofort. Der Stand bleibt bis zum nächsten Öffnen gespeichert (`GuildHorizonDB.bank`) und ist auch ohne Bankbesuch einsehbar. Ist die Bank nicht lesbar (z. B. beim Schließen), wird der gespeicherte Stand **nie mit Leere überschrieben**.
- **Datenschutz:** Die Bankdaten stehen **außerhalb des Snapshots** (`GuildHorizonDB.bank`) und werden vom Companion nicht hochgeladen; nur lokal. Es werden keine Gegenstände bewegt. Wie alles im Addon nur aktiv, solange der Charakter in einer Gilde ist.

### Geändert
- Seitenleiste: neun statt acht Einträge, daher etwas engeres Raster (Höhe 48, Abstand 52). „Info“ ist jetzt Reiter 9 (`UI.TAB_INFO`), neu `UI.TAB_BANK = 8`.

### Tests
- 4081 Prüfungen, 0 Fehler (Lua 5.1 und LuaJIT); neu: Scan von Bankfach und Tasche, Änderung bei offener Bank, Stand bleibt nach dem Schließen, nur sichtbare Gildenbank-Fächer, Gildengold, Qualitätsfarbe, Suche, nichts im Snapshot, Reiter/Quellenwechsel/Fachwahl/Suche, `/gh bank [gilde]`, ohne Gilde ruht die Bank. luacheck nicht ausgeführt (nicht installiert).

### Nicht verifiziert
- **Alles im Forever-Client:** Ereignisse `BANKFRAME_OPENED/CLOSED`, `BAG_UPDATE`, `PLAYERBANKSLOTS_CHANGED`, `GUILDBANKFRAME_OPENED/CLOSED`, `GUILDBANKBAGSLOTS_CHANGED`; Funktionen `GetContainerNumSlots`/`GetContainerItemInfo`/`-Link` (auch `C_Container.*`), `GetBagName`, `GetNumGuildBankTabs`, `GetGuildBankTabInfo`, `QueryGuildBankTab`, `GetGuildBankItemInfo/-Link`, `GetCurrentGuildBankTab`, `GetGuildBankMoney`. Fehlt etwas, bleibt der Reiter einfach leer, ohne Absturz. Ob die Gildenbank-Fächer nach `QueryGuildBankTab` wirklich nacheinander geliefert werden (Wartezeit 2 s), ist offen.
- Darstellung im Client (Raster, Symbolränder, Seitenleiste mit neun Einträgen).

## [0.25.0] – 2026-12-06 (RaidCoverage 0.2.0: aktuelle Gruppe/Raid einlesen)

### Hinzugefügt
- **RaidCoverage: Knopf „Gruppe einlesen“** (Kopfzeile) und `/ghrc scan`: übernimmt alle Spieler der aktuellen 5er-Gruppe oder des Raids (Name, Klasse, Gruppennummer) in den Plan. Gruppe *g* des Raids wird zu Gruppe *g* im Plan; die Plangröße (5/10/20/40) passt sich an. Skillungen sind nicht auslesbar und bleiben offen, außer sie sind dem Planer von früher bekannt. Ist der Plan nicht leer, fragt der erste Klick nach („Plan ersetzen?“, 4 s gültig). Neue Datei `Scan.lua` (Logik ohne Oberfläche); nur lokales Lesen, nichts wird gesendet.

### Tests
- 4042 Prüfungen, 0 Fehler (Lua 5.1; LuaJIT wie zuvor). Neu: Raid mit Realm-Zusatz, unbekannte Klasse, Gruppenplätze, Plangröße, 5er-Gruppe über Einheiten, „allein = keine Gruppe“, Bestätigung und Ersetzen im Fenster. luacheck nicht ausgeführt (nicht installiert).

### Nicht verifiziert
- Im Forever-Client sind `GetRaidRosterInfo` (Rückgabe: Name, Rang, Untergruppe, Stufe, Klasse, Klassen-Token) und `UnitName/UnitClass` für `raidN`/`partyN` **nicht geprüft**; fehlt etwas, meldet das Addon „Keine Gruppe gefunden“, ohne abzustürzen.

## [0.24.0] – 2026-12-05 (Warcraft-Oberfläche: zwei Fraktions-Themes, Metall-Komponenten, Zierecken; RaidCoverage 0.1.2, RaidGuide 0.2.2)

### Geändert
- **Optik im Warcraft-Stil statt „Web-App“:** dunkle Metallflächen, goldene Rahmenlinien, **2-px-Fensterrahmen in abgetöntem Gold** mit feiner Innenlinie, **Zierecken** und eine **goldene Trennlinie** unter der Kopfzeile. Flächen sind eckiger (Fenster 6, Karten 5, Reiter 4, Schaltflächen/Schalter 3 statt 8–14). Das vorhandene **Hintergrundbild bleibt unverändert** (`Media/bg_horde`/`bg_allianz`, wird nicht ersetzt oder überlagert).
- **Zwei Themes mit identischer Komponentenstruktur:** **Allianz** (königlich, Blau/Gold) und **Horde** (düster, Rot/Bronze); die Paletten entsprechen exakt der Vorgabe (Hex-Werte in `Theme.lua`, Test prüft sie). Nur Farben, Zierecken-Form und Kartenrahmen unterscheiden sich. „Hellrot“ der Horde ist abgeleitet (die Vorgabe nennt nur Rot und Dunkelrot).
- **Zierecken je Fraktion:** Allianz schlank mit Doppelschiene, Bogen und Raute; Horde kantig mit Zacken und Nietenbuckel (`Media/orn_allianz.tga`, `orn_horde.tga`, erzeugt mit `tools/make_ornament.py`; weiß mit Alpha, per Vertexfarbe in das Theme-Gold eingefärbt).
- **Komponenten** (`UI.lua`): **Button** mit Prägekante und den Zuständen normal, hover (Rand in heller Fraktionsfarbe, Schimmer), pressed (dunkler, Schrift 1 px tiefer), aktiv (Gold, Unterstrich), deaktiviert (`SetDisabled`, gedämpft, Klick ignoriert); **Schalter** als kompakter Fantasy-Schalter (dunkle Mulde, Metallknopf, an = Fraktionsfarbe mit Goldrand und Goldknopf); neu **`UI.Checkbox`** (Metallrahmen, dunkle Fläche, goldener Haken `Media/check.tga`; noch auf keiner Seite verwendet); **Slider** mit dunkler Schiene, Fraktionsfüllung und goldenem Regler (bei Interaktion heller); **Reiter** mit Fraktions-Leiste, goldenem Unterstrich und feinen Trennlinien; **Textfeld** der Makros eingelassen mit Fokusrand.
- **Farbrollen vereinheitlicht:** neue Rollen `gold`, `goldHi`, `accentLight`, `accentDark`, `goldDim`, `dim`; `accentHi` ist jetzt Hellgold (Überschriften und aktive Markierungen in Gold), `muted` der Nebentext (lesbarer als „gedämpft“). Komponenten holen Farben ausschließlich über diese Rollen; übrig sind nur Klassen-, Qualitäts-, Status- und Spielfeldfarben sowie neutrale Prägekanten (Weiß/Schwarz mit Alpha).
- **Einstellung „Faction Theme“:** Allianz, Horde oder Auto (nach Spielerfraktion), drei Knöpfe mit Fraktionsmarke statt der bisherigen Farbfelder. Wirkt sofort auf Fenster, Zierecken, Würfel-Karten und Zusatz-Addons und bleibt über SavedVariables erhalten (`settings.theme`).
- **Entfallen:** die Schemata Gold, Smaragd und Arkan. Gespeicherte Werte werden zu **Auto** umgeleitet (`gold`/`emerald`/`violet`), die Einstellung selbst bleibt unverändert gespeichert; `stonefield` → Horde, `alliance` → Allianz wie bisher. Würfel-Rahmen `roll_frame_neutral` wird damit nicht mehr verwendet (Datei bleibt).
- **Zusatz-Addons** (RaidCoverage 0.1.2, RaidGuide 0.2.2): Trennlinie unter der Kopfzeile wie im Hauptfenster; Karten, Schaltflächen und Schalter folgen automatisch.
- Kopfzeile: Logo, Titel und Schließen-Knopf etwas eingerückt, damit die Zierecken nichts verdecken.

### Behoben
- Der Slider-Zustand `dragging` wird jetzt initialisiert (war vorher `nil`).

### Tests
- 4016 Prüfungen, 0 Fehler (Lua 5.1 und LuaJIT); neu: Paletten Hex für Hex, gleiche Rollen in beiden Themes, Altwerte → Auto, Theme-Auswahl und Speicherung, alle Button-Zustände, Schalter, Checkbox, Slider, Fensterrahmen, Zierecken (Textur je Theme, Spiegelung, Theme-Wechsel sofort), Reiter. luacheck nicht ausgeführt (nicht installiert).

### Nicht verifiziert
- **Darstellung im echten Forever-Client:** Die Vorschau stammt aus dem Mock-Renderer und einer eigenen Bildmontage mit dem echten Hintergrundbild, nicht aus dem Spiel. Offen sind die Wirkung der Zierecken (Größe 68 Einheiten, Überdeckung von Logo, Schließen-Knopf, Gildenkarte), Lesbarkeit der Nebentexte, Schimmer/Prägekanten bei krummer Fenstergröße und die Textur-Kanten bei Skalierung.
- Hover-/Gedrückt-Verhalten (`OnMouseDown`/`OnMouseUp` an Buttons) im Client.
- Würfel-Karten (`roll_frame_<art>`), Spiele-, Makro- und Mitglieder-Seiten wurden nur über die gemeinsamen Komponenten angepasst, nicht einzeln neu gestaltet.

## [0.23.3] – 2026-12-05 (Fix: laufender Wurf wurde durch alten Drop gleichen Namens „beendet“)

### Behoben
- **Karte flackert kurz auf, danach kein Würfeln mehr** (Praxisfall mit wiederholt fallenden Gegenständen wie „Dunkelrune“ und „Geißelstein des Verderbers“): Der sekündliche Abgleich mit dem Beuteverlauf (`C_LootHistory`) ordnete einem **laufenden** Wurf einen **alten, schon entschiedenen** Drop mit gleichem Gegenstandsnamen zu. Der Wurf galt dadurch sofort als beendet (Gewinner vom alten Drop), die Knöpfe waren tot, und die Karte verschwand nach der Anzeigedauer. Belegt durch den Würfel-Verlauf des Spielers: Einträge mit Erfassung = Abschluss in derselben Sekunde und eigener Wahl „offen“. Der Fehler bestand schon vor 0.23.2 und trat bei 4–5 gleichen Drops am deutlichsten auf.
  - Ein neuer Bezug darf nur noch auf einen **unentschiedenen** Drop zeigen; alte Drops mit Gewinner werden ignoriert, solange für den Gegenstand ein Wurf läuft.
  - Solange der Client einen Wurf noch als laufend meldet (`CANCEL_LOOT_ROLL` fehlt), beendet ihn der Verlauf nie; der Gewinner wird erst danach übernommen.
  - Drops ohne laufenden Wurf (z. B. nach `/reload`) werden weiter angezeigt.

### Tests
- Neuer Mock-Test mit altem entschiedenem und neuem offenem Drop gleichen Namens (schlug vor dem Fix in 4 Prüfungen fehl). Gesamt 3917 Prüfungen, 0 Fehler (Lua 5.1 und LuaJIT). luacheck nicht ausgeführt (nicht installiert).

### Nicht verifiziert
- Im Client nicht erneut geprüft; die Zuordnung der Drops (`lootListKey`) hängt von den Daten von `C_LootHistory` im Forever-Client ab.

## [0.23.2] – 2026-12-05 (Würfelfenster: viele gleichzeitige Drops bleiben bedienbar)

### Behoben
Praxisfall: Bei 4–5 gleichzeitigen Drops ließ sich nicht mehr würfeln. Nach Durchsicht des Codes gab es vier Ursachen:
- **Feste 4 Karten:** Der 5. Drop bekam keine Karte, Blizzards Würfelfenster wurde aber trotzdem unterdrückt – der Wurf war nicht bedienbar. Jetzt hat jeder laufende Wurf eine Karte (bis 10). Blizzards Rahmen wird nur noch geschlossen, wenn der Wurf im Addon eine **sichtbare Karte** hat (`Hud.Shows`); wer keine hat, behält Blizzards Fenster als Rückfall. Die Karte wird vor dem Schließen gezeichnet.
- **× auf laufenden Würfen:** Das × blendete auch einen noch nicht entschiedenen, laufenden Wurf dauerhaft aus. Jetzt ist das × bei offenen laufenden Würfen nicht sichtbar (und `Hud.Dismiss` ignoriert sie); nach deiner Wahl lässt sich die Karte wegklicken.
- **Neueste Karte oben:** Jeder neue Drop schob alle Knöpfe nach unten, während man klickte (Fehlklick auf den falschen Gegenstand). Jetzt in Ankunftsreihenfolge: älteste oben, neue hängen unten an. Bei mehr als 10 laufenden Würfen behalten die ältesten (am nächsten am Ablauf) ihre Karte.
- **Zu hoher Stapel:** Mit Namenslisten wurden vier Karten höher als der Bildschirm, untere Knöpfe lagen außerhalb. Ab 4 Karten entfallen die Namenslisten (stehen weiter im Tooltip der Knöpfe), und ein zu hoher Stapel wird automatisch verkleinert (bis 50 %, `Hud.FitFeed`; die eingestellte Größe bleibt Obergrenze).
- **Speicher:** Die Drop-Liste (`feedItems`, `Rolls.MAX_ITEMS`) verwarf bei Überlauf den ältesten Eintrag – auch wenn dessen Wurf noch lief. Jetzt werden nur abgeschlossene Einträge verworfen.

### Geändert
- **Standardposition des Würfel-Feeds** verankert oben (`TOPRIGHT`), damit der Stapel beim Wachsen nicht in der Mitte springt. Bereits gespeicherte Positionen bleiben; wer Sprünge sieht: Einstellungen › „Positionen zurücksetzen“.

### Tests
- Neuer Mock-Test „Viele Drops gleichzeitig“ (6 und 12 Drops: Karten, Reihenfolge, Rückfall auf Blizzards Rahmen, Klick sendet `RollOnLoot` mit der richtigen Wurf-Nr., ×-Schutz, Verkleinerung). Gesamt 3910 Prüfungen, 0 Fehler (Lua 5.1 und LuaJIT). luacheck nicht ausgeführt (nicht installiert).

### Nicht verifiziert
- **Im Forever-Client nicht geprüft:** Verhalten mit echten 4–5+ Drops, `UIParent:GetHeight()` für die Verkleinerung, das Nachrücken eines 5. Blizzard-Rahmens (Haken `GroupLootContainer_OpenNewFrame`). Die Ursachen stammen aus der Codeanalyse, nicht aus einem Protokoll eines echten Vorfalls.

## [0.23.1] – 2026-12-02 (RaidGuide 0.2.1: lesbarer, echte Gegenstands-Tooltips)

### Geändert
- **RaidGuide Dungeons – Lesbarkeit:** Schrift durchgehend größer (Fließtext 13, nichts unter 12), helle statt gedämpfter Farben, größere Zeilen und Abstände. Dafür sind Eingang („Anreise“ | „Vorbereitung“) und Hinweise („Hinweise“ | „Quellen“) in Unterreiter geteilt, Beutelisten zeigen 6 (Boss), 11 (Loot) bzw. 3 Schritte (Quest) je Seite. Auch im Raid-Bereich sind die kleinsten Schriften größer (Fähigkeiten, Legende, Aufgabenkarten, Quellenzeile).
- **Gegenstände:** Der Tooltip ist jetzt der **echte Blizzard-Tooltip** (`GameTooltip:SetHyperlink("item:<id>")`) mit einer zusätzlichen Gildenzeile („Gilde: N Mitglieder können das tragen“); nur wenn der Client ihn nicht zeigt, erscheint der bisherige Ersatz aus den Daten der Quelle. Jede Zeile hat jetzt das **Gegenstandssymbol** (aus den Client-Daten, sonst aus dem Symbolnamen der Quelle) mit Qualitätsrahmen, der Name kommt aus dem Client (Sprache des Spiels), sonst aus der Quelle. **Shift-Klick** fügt den Gegenstandslink in den Chat ein.
- **GuildHorizon (`GuildHorizonAPI`):** neue Funktionen `GetItemInfo`, `ItemTooltip` und `InsertChatLink` (Schnittstellenversion bleibt 1, rein additiv).
- `tools/make_dungeon_data.py` übernimmt den Symbolnamen je Gegenstand.

### Nicht verifiziert
- Echter Tooltip, Symbole (`Interface\Icons\<Name>`) und Shift-Klick im Forever-Client ungeprüft; unbekannte Gegenstände zeigt der Client evtl. erst nach kurzem Nachladen.

## [0.23.0] – 2026-12-02 (RaidGuide 0.2.0: Raids und Dungeons, Scholomance)

### Hinzugefügt
- **RaidGuide ist jetzt sauber in „Raids“ und „Dungeons“ getrennt** (zwei Knöpfe in der Kopfzeile; die Auswahl wird gemerkt, `/ghrg raids` bzw. `/ghrg dungeons`). **Raids:** bisheriger Inhalt (Onyxia-Animation, Job je Klasse), oben die Raid-Liste (Onyxia verfügbar, Barrow Deeps und Hyjal Summit als „folgt“ markiert). **Dungeons:** links die Liste aller sieben Dungeons der Quelle (Maraudon, Versunkener Tempel, Blackrocktiefen, Blackrockspitze, Scholomance, Stratholme, Düsterbruch) mit Stufenbereich; „noch ohne Daten“, wo nichts übernommen ist.
- **Dungeon Scholomance (komplett aus [classicwowforever.com/de/dungeons/scholomance](https://classicwowforever.com/de/dungeons/scholomance/), CC BY 4.0, Stand 8. November 2026):**
  - **Eingang:** Einleitung, Anreise für Allianz (Chillwind-Lager) und Horde (Undercity), Lage auf der Karte der Westlichen Pestländer, vier Hinweise vor dem Losziehen (Skelettschlüssel, Viewing Room, sechs Lehrer, Flüche/Bannen).
  - **Bosse:** alle 14 mit Art (Optional/Beschworen/Boss/Lehrer/Endboss), Taktik, Rollenhinweisen (Heiler/Gruppe) und Beute; „Bis hier: X Drops“ zählt die Drops bis zum gewählten Boss, mit Klassenfilter auch die für deine Klasse.
  - **Quests:** alle 8 (Beide Seiten/Allianz/Horde, Filter), Stufe und Mindeststufe, Hinweis, Geber mit Gebiet und Koordinaten, jeder Schritt (Zuerst …, Annehmen, Abgeben) mit Ort, Boss und Questgegenstand, Belohnungen (Wahl) und Ruf.
  - **Loot:** die komplette Loot-Tabelle (72 Drops: je Boss und „Überall im Dungeon“) mit Klassenfilter und den Zahlen der Quelle je Klasse (Druide 43, Jäger 13, Magier 29, Paladin 64, Priester 29, Schurke 21, Schamane 51, Hexer 29, Krieger 40 – ein Test prüft, dass die Daten diese Zahlen ergeben); Tooltip je Gegenstand mit Bindung, Slot/Typ, Rüstung bzw. Schaden, Werten, Voraussetzungen, Effekten, nutzbaren Klassen und **wie viele Gildenmitglieder** ihn tragen können.
  - **Hinweise:** „Was sich ändern kann“ (Kämpfe sind Classic, in Forever noch nicht auf Stufe 60 gespielt; Teile der Loot-Tabelle noch nicht in der Forever-Datenbank; Beschwörungen für Klassen/Tier 0.5 fehlen), Questgeber je Gebiet, Quellen (Wowhead Forever) und Bildnachweis (© Blizzard Entertainment).
- Werkzeug `tools/make_dungeon_data.py`: erzeugt `Dungeons/<id>.lua` aus einer gespeicherten Dungeon-Seite (Datenmodell der Seite + deutsche Texte); weitere Dungeons brauchen nur einen Lauf des Skripts und einen Eintrag in der `.toc`. `tests/dump_rg.lua` kennt `MODE=dungeons CH=…`.

### Geändert
- Kopfzeile des RaidGuide: Titel „Raids und Dungeons“; der einzelne Onyxia-Knopf ist durch die Raid-Liste in der linken Karte ersetzt, Raid-Informationen (Ort, Spielerzahl, Eröffnung) stehen in der Karten-Spalte rechts.
- Test-Harness: `.toc`-Pfade mit Rückwärtsschrägstrich (`Dungeons\scholomance.lua`) werden unter Linux unterstützt.

### Nicht verifiziert
- Alles nur mit Mock-Tests und Layout-Vorschau; Darstellung, Tooltips und Farbcodes (`|cff…`) der Klassenkürzel im Forever-Client ungeprüft.
- **Inhalt:** Texte, Taktiken und Daten stammen unverändert von der Quelle (Classic-Kämpfe, in Forever nicht auf Stufe 60 geprüft); Boss-Positionen auf einer Dungeon-Karte fehlen in den Daten der Quelle, ein Kartenbild der Scholomance ist (noch) nicht eingebaut. Werte und Voraussetzungen der Gegenstände liegen nur englisch vor (Bezeichnungen übersetzt, Effekttexte englisch); Gegenstandsnamen deutsch, soweit die Seite sie übersetzt. Quest- und Bossnamen bleiben englisch wie in der Quelle.

## [0.22.1] – 2026-12-02 (RaidGuide 0.1.1: Karte von Onyxias Hort)

### Geändert
- **RaidGuide:** Die Bühne zeigt jetzt die Karte von Onyxias Hort statt eines schwarzen Hintergrunds (Ausschnitt der Kammer mit beiden Seitengängen und dem Eingangsgang, abgedunkelt: `Media/lair.tga`, erzeugt mit `tools/make_raidguide_map.py` aus `assets/img/raidguide/onyxias-lair-248.webp`). Die Karte steht im Spielfeld in der Mitte; links stehen Phase und die Fähigkeiten der Phase mit Regel, rechts die Legende. Figuren sind etwas kleiner (10 px), Wege und Flächen werden auf den Kammerboden der Karte abgebildet.
- Kartenmotiv: Blizzard Entertainment (die Datei stammt aus dem Bildmaterial von classicwowforever.com).

### Nicht verifiziert
- Lage der Laufwege auf der Karte ist schematisch (Kammerboden, Seitengänge West/Ost, Eingang unten) und im Spiel nicht geprüft; Darstellung der TGA (512×512, gestreckt, im Fenster auf 290:330 zurückgestreckt) im Client ungeprüft.

## [0.22.0] – 2026-12-02 (Zusatz-Addon RaidGuide)

### Hinzugefügt
- **Neues Zusatz-Addon `GuildHorizon_RaidGuide` 0.1.0** (Ordner im selben Repo): Boss-Guide mit animierter Karte, erster Boss **Onyxia**. **Pflicht-Abhängigkeit GuildHorizon** (`## Dependencies`, `## LoadOnDemand: 1`, Laufzeitprüfung wie bei RaidCoverage).
  - **Animation:** Draufsicht auf den Raum, Abspielen/Pause/„Von vorn“, Tempo 0,5×/1×/2×, Zeitleiste zum Ziehen und Klicken, Sprung zu Pull/Phase 1–3. Weiche Bewegung (Interpolation zwischen Schlüsselpunkten) für Main-Tank, 2 Whelp-Tanks, 6 Nahkämpfer, 8 Fernkämpfer, 4 Heiler, Whelps und Boss (am Boden, kreisend in der Luft, Deep Breath, Landung); Gefahrenflächen (Flame Breath vorn, Tail Sweep hinten, Deep-Breath-Linie, Eruptions-Risse), Feuerball-Ring um einen Fernkämpfer, Furcht (alle laufen ungeordnet) beim Bellowing Roar, Ereignisname oben im Bild, sanftes Einblenden des Fensters und weich überblendete Phasenkarten.
  - **Dein Job je Klasse:** Reiter „Mein Job“ (Klasse, Job, Aufgabe je Phase, „Das tötet dich“ mit Erklärung, Klick spielt die Szene), „Klassen“ (Matrix Klasse × Job mit Gildenzahlen je Klasse und Job, Fear Ward/Tremor Totem) und „Gilde“ (Mitglied anklicken). Die eigene Figur ist als „Du“-Ring in Klassenfarbe markiert; „Mein Charakter“ übernimmt die eigene Klasse.
  - Befehle `/ghrg`, `/raidguide` (`/ghrg <Klasse>`), Daten in `GuildHorizonRaidGuideDB` (letzte Auswahl, Tempo, Fensterposition).
  - Quelle: [classicwowforever.com/boss-guides/onyxia](https://classicwowforever.com/boss-guides/onyxia/) (CC BY 4.0, Namensnennung im Fenster und in der README), frei ins Deutsche übertragen; Fähigkeitsnamen bleiben englisch wie im Spiel.
- **GuildHorizon:** zweiter Knopf **„RaidGuide laden/öffnen/fehlt“** in der Kopfzeile, `/gh guide` (`autoload on|off`, Einstellung `rg_autoload`); `Modules.lua` verwaltet mehrere Module (`ButtonLabel` je Modul, feste Lade-Reihenfolge).
- Werkzeuge: `tools/make_raidguide_logo.py` (Platzhalter-Logo, PNG + TGA), `tests/dump_rg.lua` (Layout-Vorschau). 3675 Prüfungen auf Lua 5.1 und LuaJIT grün.

### Nicht verifiziert
- Alles nur mit Mock-Tests und Layout-Vorschau; Darstellung, Flüssigkeit der Animation (OnUpdate), Ziehen auf der Zeitleiste (`GetCursorPosition`/`IsMouseButtonDown`), Fenster-Einblenden per `SetAlpha` im Forever-Client ungeprüft.
- **Inhalt:** Die Taktik stammt von der Quellseite (Stand 17.11.2026) und nennt dort selbst Classic-Phasenwechsel bei 65 % und 40 %; ob sie im Forever-Raid (Eröffnung 9.12.2026) so gilt, ist offen. Die Klassen→Rollen-Zuordnung stammt aus der Klassenauswahl der Seite (Main- und Whelp-Tank für Tank-Klassen abgeleitet). Zeitleiste 30 s komprimiert wie auf der Seite; Phasengrenzen in Sekunden, Laufwege, Raumform (Höhlen West/Ost, Tür unten) und Gruppengrößen der Figuren sind eigene schematische Annahmen. Es wurden keine Skillungen berücksichtigt (die Seite zeigt nur Klasse und Rolle).

## [0.21.1] – 2026-12-01 (RaidCoverage 0.1.1: Bezug auf WoW Forever)

### Geändert
- **RaidCoverage:** Die Annahme „Paladin nur Allianz, Schamane nur Horde“ ist entfernt (Paladine gibt es in Forever auch bei der Horde, z. B. als Untote); der Hinweis in der Auswahl entfällt, es gibt keine Fraktionsregeln mehr.
- Datenbasis und Texte im Fenster nennen jetzt WoW Forever (1.60.1) als Ziel; die Einträge in `Data.lua` sind eine Classic-Ausgangsbasis, deren Abweichungen in Forever (vorhandene Buffs/Totems/Auren, Talente, Stapelregeln, Namen, Raidgrößen) noch nicht geprüft sind.

## [0.21.0] – 2026-11-30 (Zusatz-Addon RaidCoverage)

### Hinzugefügt
- **Neues Zusatz-Addon `GuildHorizon_RaidCoverage` 0.1.0** (Ordner im selben Repo): Raid-Planer für Classic/WoW Forever. **Pflicht-Abhängigkeit GuildHorizon** (`## Dependencies: GuildHorizon`, `## LoadOnDemand: 1`, dazu Laufzeitprüfung: ohne Gildenaddon oder mit zu alter Schnittstelle bleibt es inaktiv und meldet das im Chat).
  - Fenster im GuildHorizon-Stil (Farben, Flächen, Schrift über die Schnittstelle; folgt dem Farbschema), Logo `Media/logo.tga`.
  - **Gruppen:** 5, 10, 20 oder 40 Spieler (bis 8 Gruppen à 5 Plätze); Plätze per Klick mit Gildenmitglied (nach Klasse gefiltert, nach Stufe sortiert) oder Klassen-Platzhalter und Skillung belegen, Rechtsklick leert, „Plan leeren“; Skillung je Mitglied wird gemerkt; ein Mitglied steht nur an einem Platz.
  - **Abdeckung:** 4 Reiter – Raid (Mal der Wildnis, Seelenstärke, Arkane Intelligenz, Göttlicher Wille, Schattenschutz, Paladin-Segen), Gruppe (Schlachtruf, Anführer des Rudels, Mondkin-/Volltreffer-/Paladin-Auren, Totems je Element, Blutpakt; Anzeige je Gruppe), Debuffs (Rüstung, Flüche, Mal des Jägers, Versengen, Schattenwebung …), Hilfen (Fluch/Gift/Krankheit/Magie entfernen, Kampfwiederbelebung, Anregen …). Status grün/gelb (Skillung offen, teilweise, alle Plätze eines Pools belegt)/rot (Pflicht fehlt)/grau (optional); Wertung in Prozent über alle Pflicht-Effekte, „Fehlt“-Liste, Tooltips mit Anbietern.
  - **Pools:** ein Paladin liefert einen Segen und eine Aura, ein Schamane ein Totem je Element, ein Hexer einen Fluch; Talent-Effekte brauchen die passende Skillung (bei offener Skillung „gelb“).
  - **Zusammensetzung:** Klassenzähler, Tanks/Heiler/Schaden gegen Richtwerte je Raidgröße.
  - Befehle `/ghrc`, `/raidcoverage` (`reset` leert den Plan); Daten in `GuildHorizonRaidCoverageDB`.
- **GuildHorizon:** Schaltfläche **„RaidCoverage laden/öffnen/fehlt“** in der Kopfzeile des Fensters, `/gh raid` (`autoload on|off`; nach dem ersten Laden lädt GuildHorizon das Zusatz-Addon beim Start mit). Neue Dateien `Api.lua` (öffentliche Schnittstelle `GuildHorizonAPI`, Version 1: `GetRoster` ohne Notizen/GUID, `GetUI`, Modul-Register) und `Modules.lua` (Status/Laden/Öffnen per `C_AddOns.LoadAddOn`/`LoadAddOn`).
- Werkzeuge: `tools/make_raidcoverage_logo.py` (PNG → TGA), `tests/dump_rc.lua` (Layout-Vorschau), `H.load_module` im Test-Harness.

### Geändert
- `UI.glow` und `UI.StyleBgTexture` stehen Zusatz-Addons zur Verfügung (Hintergrundbild-Logik aus `UI.ApplyBackground` herausgezogen, Verhalten unverändert).

### Nicht verifiziert
- Alles nur mit Mock-Tests: `GetAddOnInfo`/`LoadAddOn`/`IsAddOnLoaded`-Verhalten für LoadOnDemand im Forever-Client, die Darstellung beider Fenster, TGA-Logo. **Datenstand Classic 1.12**: deutsche Zaubernamen, Talentabhängigkeiten, Auren/Totems (Reichweite nur Gruppe), Stapelregeln und Richtwerte der Rollen sind im Forever-Client nicht geprüft und in `Data.lua` anzupassen. (Die Fraktionsannahme zu Paladin/Schamane war falsch und ist seit 0.21.1 entfernt.)

## [0.20.1] – 2026-11-30 (Fix: Beute-Hinweis greift)

### Behoben
- **Beute-Hinweis blieb in Blizzard-Optik und am Standardort** (Praxistest 0.20.0): Blizzard übergibt `LootWonAlertFrame_SetUp` dem `LootAlertSystem` beim Laden als Referenz, ein späterer `hooksecurefunc` auf die globale Funktion feuert deshalb nicht. Das Addon fragt jetzt alle 0,2 s die aktiven Frames des Systems ab (`LootAlertSystem.alertFramePool:EnumerateActive`), ersatzweise sucht es unter `UIParent` nach Frames mit `Label`/`ItemName`/`RollValue`, und richtet neue Hinweise ein. Die Qualitätsfarbe kommt notfalls aus der Textfarbe des Gegenstandsnamens. Der alte Haken bleibt als Zusatzweg.

### Hinzugefügt
- `/gh beutestatus`: Diagnose (Schalter, Haken, `LootAlertSystem`, Frame-Pool, Quelle, gesehene/gestylte Frames, Neuanordnungen, letzter Fehler).

### Nicht verifiziert
- Feldname `alertFramePool` und `EnumerateActive` des Systems, `hyperlink` am Frame; weiterhin nur Mock-Tests.

## [0.20.0] – 2026-11-30 (Beute-Hinweis im Addon-Stil, verschiebbar)

### Hinzugefügt
- **Beute-Hinweis** („Ihr habt erhalten: …“, Blizzard-`LootWonAlertFrame`): bekommt die Optik des Addons (dunkle Fläche im Farbschema, Rand und Streifen in der Farbe der Gegenstandsqualität, Schrift und Farben des Addons) und lässt sich **verschieben**. Einstellungen › Banner & Würfel: Schalter „Beute-Hinweis im Addon-Stil“ (Standard an; aus = Blizzard-Optik) und Knopf „Test-Beute“, dazu `/gh beutetest`. Verschieben wie bei Banner und Würfel-Feed über „Anzeigen verschieben“ bzw. `/gh hud` (zeigt eine Vorschau am Anker; Position wird gemerkt, „Positionen zurücksetzen“ gilt auch hierfür). Mehrere gleichzeitige Hinweise stapeln sich am Anker (nach oben, steht er in der oberen Bildschirmhälfte nach unten).
- Neue Datei `Alerts.lua`; `UI.setFont` ist jetzt für andere Module erreichbar.

### Geändert
- Einstellungen › Banner & Würfel: Abstände der Schalter enger, damit der neue Schalter in die Karte passt.

### Technik
- Die Hinweise sind namenlose Frames aus Blizzards AlertFrame-Pool. Das Addon hängt sich per `hooksecurefunc` an `LootWonAlertFrame_SetUp`, blendet die Blizzard-Grafik aus (Alpha 0, Ursprungswert wird gemerkt), zeichnet eine eigene Fläche und überschreibt die Anker mit einem Hook auf `SetPoint` des jeweiligen Frames. Es werden keine Felder an Blizzard-Frames geschrieben. Fehlt etwas, bleibt die Standardoptik.

### Nicht verifiziert
- Alles nur mit Mock-Tests: Signatur von `LootWonAlertFrame_SetUp`, Feldnamen des Frames (`Background`, `glow`, `shine`, `Label`, `ItemName`, `RollValue` …), `hooksecurefunc` auf `frame.SetPoint`, ob Blizzard-Animationen die Grafik wieder einblenden, `LootAlertSystem:AddAlert` samt Argumenten für den Test. Andere Hinweise (Erfolge, Geld …) bleiben bei Blizzard und ordnen sich hinter den verschobenen Beute-Hinweisen an.

## [0.19.0] – 2026-11-29 (Tetris: Taste halten)

### Hinzugefügt
- **Tetris: Pfeiltaste halten = gleiten.** Links/Rechts und Runter wiederholen sich, solange die Taste gehalten wird (nach 0,17 s Verzögerung alle 0,05 s bzw. 0,045 s bei Runter). Drehen (Hoch) und Sofort-Fall (Leertaste) wiederholen sich bewusst nicht. Wiederholungen des Betriebssystems werden ignoriert, damit nichts doppelt zählt; ein einzelner Druck bewegt weiter genau ein Feld. Bei zwei gehaltenen Richtungen gilt die zuletzt gedrückte, nach dem Loslassen übernimmt die andere. Pause, Spielende und Verlassen des Reiters beenden das Gleiten. Snake ist unverändert.

### Technik
- Auswertung über `OnKeyDown`/`OnKeyUp` des Tastaturrahmens und den bestehenden `OnUpdate`-Takt; als Sicherung prüft das Addon (falls vorhanden) `IsKeyDown`, falls ein `OnKeyUp` ausbleibt (z. B. Fokusverlust).

### Nicht verifiziert
- Alles nur mit Mock-Tests: ob der Forever-Client `OnKeyUp` für den Tastaturrahmen zuverlässig liefert, ob `IsKeyDown` existiert und ob er `OnKeyDown` bei gehaltener Taste selbst wiederholt (das ist abgefangen); Verzögerung und Takt sind Schätzwerte.

## [0.18.0] – 2026-11-29 (Makros: Hexer – alle Klassen freigeschaltet)

### Hinzugefügt
- **Makros für den Hexer** (Klasse Hexer freigeschaltet) nach Classic WoW Forever (<https://classicwowforever.com/macros/warlock/>, CC BY 4.0), alle PvE-Reiter: **Klassenweit** (13), **Gebrechen** (9), **Dämonologie** (12), **Zerstörung** (9); 43 Vorlagen, dazu getrennte Sprachfassungen „– Englisch/– Deutsch“ bei Texten über 255 Bytes, bei `castsequence` und bei Gegenständen bzw. Chat-Texten (Gesundheits-/Seelensteine, Ritual-Ansage auf Deutsch).
- Damit sind **alle neun Klassen** im Reiter „Makros“ freigeschaltet (Druide, Hexer, Jäger, Krieger, Magier, Paladin, Priester, Schamane, Schurke), jeweils mit Klassenweit plus allen drei Skillungen der Quelle.

### Geändert
- Seelenstein-Makro: wegen der 255-Byte-Grenze in beiden Sprachen ohne `nodead` in den Bedingungen.

### Nicht übernommen
- PvP-Reiter der Quelle (folgen später).

### Nicht verifiziert
- Alle deutschen Namen (besonders unsicher: „Plage der Qual/des Verderbens/des Chaos“, „Zerrüttung“ für Wrack, „Blutsauger“, „Seelendieb“, „Dämonen unterwerfen“, „Teufelsbeherrschung“, Stein-Namen wie „Erhabener Gesundheitsstein“), Symbolnamen und Makro-Syntax (`#showtooltip 18`, `[@none]`, `/party` mit `%t`) im Forever-Client; nur Mock-Tests.

## [0.17.0] – 2026-11-29 (Makros: Schamane)

### Hinzugefügt
- **Makros für den Schamanen** (Klasse Schamane freigeschaltet) nach Classic WoW Forever (<https://classicwowforever.com/macros/shaman/>, CC BY 4.0), alle PvE-Reiter: **Klassenweit** (15), **Elementar** (8), **Verstärkung** (10), **Wiederherstellung** (11); 44 Vorlagen, dazu getrennte Sprachfassungen „– Englisch/– Deutsch“ bei Texten über 255 Bytes, bei `castsequence` und bei Gegenständen (Ruhestein). Passt der deutsche Text nur ohne Tooltip-Liste in 255 Bytes, steht nur `#showtooltip` (das Symbol folgt dann dem `/cast`).

### Nicht übernommen
- PvP-Reiter der Quelle (folgen später).

### Nicht verifiziert
- Alle deutschen Namen (besonders unsicher: alle Totemnamen, „Blitzbeherrschung“, „Wut des Weitsehers“, „Sengendes Totem“, „Totemruf/Totemrückruf“, „Ruf der Ahnen/Geister“, Volksfähigkeiten „Berserker“/„Kampfrausch“), Symbolnamen und Makro-Syntax im Forever-Client; nur Mock-Tests.

## [0.16.0] – 2026-11-29 (Makros: Schurke)

### Hinzugefügt
- **Makros für den Schurken** (Klasse Schurke freigeschaltet) nach Classic WoW Forever (<https://classicwowforever.com/macros/rogue/>, CC BY 4.0), alle PvE-Reiter: **Klassenweit** (14), **Meucheln** (10), **Kampf** (11), **Täuschung** (10); 45 Vorlagen, dazu getrennte Sprachfassungen „– Englisch/– Deutsch“ bei Texten über 255 Bytes, bei `castsequence` und bei Gegenständen (Gifte, Wetzsteine, Trank).

### Nicht übernommen
- PvP-Reiter der Quelle (folgen später).

### Nicht verifiziert
- Alle deutschen Namen (besonders unsicher: „Stich“ für Shank, „Vorbedacht“, „Zerhäckseln“, „Blutsturz“ sowie die Gegenstandsnamen „Sofort wirkendes Gift“, „Tödliches Gift“, „Schwerer Wetzstein/Gewichtsstein“, „Geringer Trank der Raserei“), Symbolnamen und Makro-Syntax (`/equipslot`, `/click StaticPopup1Button1`, `/targetenemy`, `stealth`-Bedingungen) im Forever-Client; nur Mock-Tests.

## [0.15.0] – 2026-11-29 (Makros: Priester)

### Hinzugefügt
- **Makros für den Priester** (Klasse Priester freigeschaltet) nach Classic WoW Forever (<https://classicwowforever.com/macros/priest/>, CC BY 4.0), alle PvE-Reiter: **Klassenweit** (11), **Disziplin** (12), **Heilig** (10), **Schatten** (10); 43 Vorlagen, dazu getrennte Sprachfassungen „– Englisch/– Deutsch“ bei Texten über 255 Bytes und bei `castsequence`.

### Nicht übernommen
- PvP-Reiter der Quelle (folgen später).

### Nicht verifiziert
- Alle deutschen Zaubernamen (besonders unsicher: „Seele der Macht“, „Gebet der Willensstärke“, „Notfallplan“, „Gedankenschlag“, „Sternensplitter“, „Verschlingende Seuche“), Symbolnamen und Makro-Syntax im Forever-Client; nur Mock-Tests.

## [0.14.0] – 2026-11-29 (Makros: Magier)

### Hinzugefügt
- **Makros für den Magier** (Klasse Magier freigeschaltet) nach Classic WoW Forever (<https://classicwowforever.com/macros/mage/>, CC BY 4.0), alle PvE-Reiter der Quelle: **Klassenweit** (17: Gegenzauber, Verwandlung aufs Mouseover/den Fokus, Mond+Fokus+Verwandlung, Arkane Intelligenz/Brillanz, Magie dämpfen/verstärken, Geringen Fluch aufheben, Wasser/Essen, Manaedelsteine, Rüstungen, Teleports und Portale für Allianz und Horde, Langsamer Fall, Fokus setzen), **Arkan** (10), **Feuer** (10) und **Frost** (10). Das sind 47 Vorlagen; wo Englisch und Deutsch zusammen über 255 Bytes kämen, bei `castsequence` und bei Gegenständen (Manaedelsteine, deren Namen sich nicht über `known:` auflösen lassen) gibt es getrennte Fassungen „– Englisch“/„– Deutsch“.
- Erzeugt mit demselben Übersetzungsverfahren wie beim Druiden (deutsche Zaubernamen, `[known:…]`-Fallback).

### Nicht übernommen
- PvP-Reiter der Quelle (folgen später).

### Nicht verifiziert
- Alle deutschen Namen (u. a. „Arkanschlag“, „Teleportieren: …“, „Manarubin“/„Manazitrin“/„Manajade“/„Manaachat“, „Geringen Fluch aufheben“, „Hervorrufung“, „Frostfeuerblitz“), Symbolnamen und Makro-Syntax (`@cursor`, `nochanneling:`, `/targetenemy`, `/castsequence` mit Bedingungen) im Forever-Client; nur Mock-Tests.

## [0.13.0] – 2026-11-29 (Makros: Druide)

### Hinzugefügt
- **Makros für den Druiden** (Reiter „Makros“, Klasse Druide freigeschaltet) nach Classic WoW Forever (<https://classicwowforever.com/macros/druid/>, CC BY 4.0), alle PvE-Reiter der Quelle: **Klassenweit** (13: Wiedergeburt/Fluch aufheben/Vergiftung heilen aufs Mouseover, Wiedergeburt im Kampf und Wiederbelebung außerhalb, Anregen, Mal der Wildnis/Dornen, Gabe der Wildnis, Katzen-/Bären-/Reisegestalt auf einer Taste, Heilen aus jeder Gestalt, Gestalt verlassen und absteigen, Baumrinde/Griff der Natur, Fokus setzen), **Gleichgewicht** (10: Mondfeuer, Sternenfeuer/Zorn, Insektenschwarm, Wurzeln, Winterschlaf, Feenfeuer, Hurrikan ohne Neustart u. a.), **Wilder Kampf** (13: Knurren, Herausforderndes Gebrüll, Powershift, Schleichen, Verheeren/Zerfetzen, Wilder Biss/Zerreißen, Aufschlitzen, Rasende Regeneration, Prankenhieb, Katzensprung, Totenschädel u. a.) und **Wiederherstellung** (10: Verjüngung, Wildwuchs, Nachwachsen, Heilende Berührung, Rasche Heilung, Schnelligkeit der Natur, Verjüngung nach Gruppenplatz, Gelassenheit u. a.). Das sind 46 Vorlagen; wo Englisch und Deutsch zusammen über 255 Bytes kämen (Mehrfach-Fassungen, `castsequence`), gibt es wie bei den anderen Klassen getrennte Fassungen „– Englisch“/„– Deutsch“.
- Deutsche Zaubernamen und `[known:…]`-Fallback wurden per Skript aus den englischen Vorlagen erzeugt (einheitliche Übersetzungstabelle), Titel und Beschreibungen sind deutsch und englisch.

### Nicht übernommen
- Die PvP-Reiter der Quelle (Klassenweit 10, Gleichgewicht 7, Wilder Kampf 7, Wiederherstellung 8) folgen auf Wunsch später; im Addon gibt es noch keine PvE/PvP-Umschaltung.

### Nicht verifiziert
- Alle deutschen Zaubernamen (insbesondere Forever-eigene wie „Urtümlicher Biss“, „Wildwuchs“, „Insektenschwarm“ sowie „Verheeren“, „Zerfetzen“, „Aufschlitzen“, „Zermalmen“), alle Symbolnamen und die Makro-Syntax im Forever-Client; nur Mock-Tests (Länge ≤ 255 Bytes je Fassung, Struktur, Klassenwahl).

## [0.12.0] – 2026-11-29 (Mitglieder auf der Weltkarte)

### Hinzugefügt
- **Markierungen auf der Weltkarte** (`MapPins.lua`): Gildenmitglieder, die „Position mit Gilden-Addons teilen“ eingeschaltet haben, erscheinen als Punkt in Klassenfarbe auf der geöffneten Karte; Tooltip mit Name, Stufe, Koordinaten und „vor X Min.“. Es zählen nur Positionen der letzten 15 Minuten, nur im Arbeitsspeicher; die eigene Position zeichnet der Client selbst. Liegt das Mitglied in einer anderen Zone als die angezeigte Karte (z. B. Kontinentkarte), wird mit `C_Map.GetWorldPosFromMapPos`/`GetMapPosFromWorldPos` umgerechnet; liegt das Ergebnis außerhalb der Karte oder schlägt die Umrechnung fehl, entfällt die Markierung. Punktgröße gleicht den Kartenzoom aus.
- **Schalter „Auf der Weltkarte zeigen“** im Reiter Mitglieder (Standard an, `settings.map_pins`). Ohne Gilde oder bei ausgeschaltetem Gilden-Sync wird nichts gezeichnet.

### Technik
- Anbindung über `WorldMapFrame:GetCanvas()`/`GetMapID()`/`ScrollContainer:GetCanvasScale()` (laut Probe vom 2026-11-29 alle vorhanden); der Rahmen wird bis zu 5-mal im 10-s-Abstand gesucht, ein 0,5-s-Takt läuft nur bei sichtbarer Karte. Keine Hooks auf Blizzard-Funktionen.

### Nicht verifiziert
- Alles nur mit Mock-Tests: Position und Größe der Punkte auf der echten Karte, Verhalten bei Zoom/Verschieben, Rahmenebene über der Karte, Umrechnung zwischen Karten (insbesondere Rückgabewerte und `CreateVector2D`), Tooltip.

## [0.11.1] – 2026-11-29 (Probe: Weltkarte)

### Hinzugefügt
- `/gh probe` prüft zusätzlich, ob `WorldMapFrame` samt `GetMapID`, `GetCanvas`, `ScrollContainer` (inkl. `GetCanvasScale`, `GetNormalizedCursorPosition`), `IsShown`, `OnMapChanged`, `SetMapID` sowie `EventRegistry` existieren, und gibt Typ (table/function) im Chat aus („Weltkarte: X von 11 vorhanden“, „Weltkarte fehlt“, „Weltkarte da“); Ergebnis in `GuildHorizonDB.meta.map_present`. Vorbereitung für Markierungen der Mitglieder auf der Weltkarte; es wird nichts auf der Karte verändert.

## [0.11.0] – 2026-11-29 (Reiter „Mitglieder“)

### Hinzugefügt
- **Neuer Reiter „Mitglieder“** (Seitenleiste, vor Info; `UI.TAB_MEMBERS = 7`, Info ist jetzt Reiter 8): zeigt, welche Gildenmitglieder GuildHorizon nutzen – Name in Klassenfarbe, Stufe, Addon-Version, **Ort und Koordinaten** (z. B. „Desolace 25,2 / 69,3“) und „zuletzt gehört“. Filter „Mit Addon“ / „Alle Mitglieder“ (Roster inkl. Mitgliedern ohne Addon), Seitenblättern, „Liste aktualisieren“, Zähler „X von Y Mitgliedern nutzen GuildHorizon“. Ruht ohne Gilde (Hinweiskarte).
- **Datenaustausch** (`Members.lua`, Addon-Nachrichten im Gildenkanal, Präfix `GHMEM`): `M1|Version|Stufe|Karte|x|y` (x/y in Promille) alle 90 s und beim Start, `MREQ` fragt die anderen an (gedrosselt). Abschaltbar über „Gilden-Sync“.
- **Datenschutz:** Die Position wird **nur gesendet, wenn „Position mit Gilden-Addons teilen“ (Opt-in, Standard aus) eingeschaltet ist**, und nur die des eigenen Charakters; sonst wird Karte 0 gesendet. Die eigene Position siehst du in der Liste immer („nur für dich“). Positionen anderer liegen nur im Arbeitsspeicher; in `GuildHorizonDB.members` stehen je Mitglied nur Version, Stufe und „zuletzt gehört“. Positionen älter als 10 Minuten erscheinen abgeblendet.
- `/gh probe` prüft zusätzlich `C_Map.GetWorldPosFromMapPos` und `C_Map.GetMapPosFromWorldPos` (Vorbereitung für Markierungen auf der Weltkarte).

### Nicht verifiziert
- Addon-Nachrichten (`SendAddonMessage`/`CHAT_MSG_ADDON`) wie bei den Spielen (dort hat der Sync laut Rückmeldung funktioniert), `C_Map.GetMapInfo(mapID).name` für den Ortsnamen, Symbol `INV_Misc_GroupNeedMore`, Layout der Seite.

## [0.10.0] – 2026-11-29 (Snake, Tetris überarbeitet, Bestenliste je Spiel)

### Hinzugefügt
- **Snake** im Reiter Spiele (Unterreiter neben Tetris): Raster 18 × 18, Pfeiltasten (und W A S D). **Durch Wände fahren** ist standardmäßig an (die Schlange kommt auf der anderen Seite wieder herein, abschaltbar, gilt ab dem nächsten Spiel; aus = die Wand beendet das Spiel). Drei **Sonderfutter** mit Gegenstands-Symbol: **selten/grün +2**, **rar/blau +3**, **episch/lila +6**; sie erscheinen zufällig nach dem Fressen (Gewichtung 60/30/10 %), höchstens eines gleichzeitig, blinken kurz vor dem Verschwinden. Punkte = Wert × Stufe, die Schlange wächst um den Wert; Stufe +1 je 5 Futter, schneller je Stufe. Eigener Bestwert, Sync (Nachricht `S1|Punkte|Länge|Stufe`, eigene Liste), Spielstand in `GuildHorizonDB.games.snake`.
- **Bestenliste je Spiel wählbar** (Tetris / Snake) mit passender Spalte (Zeilen bzw. Länge).
- **Tetris: Vorschau der nächsten 3 Steine** (`T.Next`), neue Zellen mit Rand, Farbfläche und Glanzkante (auch Geisterstein).
- **Einstellung „WASD frei lassen“** (Spiele, `games_wasd_free`): aus (Standard) = W A S D steuern das Spiel mit und alle Tasten gehören dem Spiel; an = nur Pfeiltasten, Leertaste, P und Esc sind gesperrt, W A S D bewegen weiter den Charakter.

### Geändert
- Tetris-Seite kompakter: Werte als 2 × 2-Raster, Steuerung als Tastenliste; der Hinweis „Tasten gehören dem Spiel“ steht jetzt in einer **Info-Box** (Maus über „?“).
- **Erfolge im Chat melden ist standardmäßig aus** (einmalige Umstellung auch bei bestehenden Einstellungen, da der alte Standard „an“ nie bewusst gewählt war).
- Spiele-Eintrag in der Seitenleiste nennt beide Bestwerte.

### Behoben
- Würfel-Verlauf: das Sonderzeichen „★“ vor „von dir gewonnen“ erschien als Viereck (fehlt in der Schrift); jetzt nur Text in Gold.

### Nicht verifiziert
- Alles nur mit Mock-Tests und Layout-Vorschau geprüft, nicht im echten Client: Tastenweitergabe (`SetPropagateKeyboardInput` je Taste), Tooltip der Info-Box, Gegenstands-Symbole `INV_Misc_Gem_Emerald_02`/`Sapphire_02`/`Amethyst_02`, Sync der Snake-Werte, Darstellung der neuen Zellen.

## [0.9.7] – 2026-11-28 (Makros: Sprachwahl)

### Hinzugefügt
- **Einstellung „Sprache der Makros“** (Einstellungen › Daten & Zählung, Deutsch / English; ohne Wahl nach Client-Sprache): gilt nur für den Reiter Makros, die Übersetzung des Addons folgt später. **Deutsch** blendet die englischen Fassungen („– Englisch“) aus und zeigt die zweisprachigen Makros mit deutschen Titeln; **English** blendet die deutschen Fassungen aus und zeigt Titel, Beschreibung und Text **rein englisch** (ohne `known:`-Doppelung).

### Geändert
- Makro-Daten (`Macros.lua`) neu erzeugt: je Makro `title_en`/`info_en`/`text_en`, getrennte Fassungen mit `lang = "en"|"de"`. Symbole der Quellseite, wo vorhanden, sonst aus dem Zauber bzw. Ersatzsymbol.

## [0.9.6] – 2026-11-28

### Behoben
- Makros: Beim Klassenwechsel bleibt die Unterkategorie nicht mehr hängen (z. B. „Schutz“ von Paladin zu Krieger), sondern beginnt wieder bei der ersten (Klassenweit). 0.9.5 wurde mit einem noch fehlschlagenden Test veröffentlicht, 0.9.6 behebt das.

## [0.9.5] – 2026-11-28 (Makros: Krieger)

### Hinzugefügt
- **Krieger** im Makroviewer freigeschaltet: **Klassenweit** (12 Vorlagen), **Waffen** (9), **Furor** (8), **Schutz** (12) nach Classic WoW Forever (CC BY 4.0), mit deutschen Titeln/Beschreibungen der Quellseite und deutschen Zaubernamen über `[known:...]` (Haltungen inkl. `stance:`-Bedingungen, `#show`, `/use Rage Potion` + `Wuttrank`). Zu lange Fassungen und `castsequence` getrennt für Englisch und Deutsch; im deutschen Teil `equipped:Schilde` statt `Shields`. Platzhalter wie „Two-Hander Name“ in `/equip` müssen durch eigene Gegenstandsnamen ersetzt werden (steht in der Beschreibung). Alle ≤ 255 Zeichen (Test).

### Hinweis
- Deutsche Namen aus den Titeln der Quellseite bzw. dem Gedächtnis; `equipped:Schilde` und die Item-Namen (Wuttrank) sind UNVERIFIED. PvP-Vorlagen fehlen noch.

## [0.9.4] – 2026-11-28 (Makros: Paladin)

### Hinzugefügt
- **Paladin** im Makroviewer freigeschaltet, mit den Unterkategorien **Klassenweit** (12 Vorlagen), **Heilig** (12), **Schutz** (11) und **Vergeltung** (9) nach Classic WoW Forever (CC BY 4.0), mit deutschen Titeln/Beschreibungen der Quellseite und deutschen Zaubernamen über `[known:...]` (auch in `#showtooltip` mit Bedingungen, `/cancelaura` doppelt, Ränge als „(Rang N)“). Zu lange Fassungen und `castsequence` stehen getrennt für Englisch und Deutsch (insgesamt 71 Einträge). Alle ≤ 255 Zeichen (Test).
- Beim Öffnen ist die **eigene Klasse** vorgewählt, sofern freigeschaltet.

### Hinweis
- Deutsche Zaubernamen aus den Titeln der Quellseite bzw. aus dem Gedächtnis (Auren, Segen) und die Forever-eigenen Zauber (Heiliger Stoß, Siegel des Furors, Bollwerk des Templers, Eid des Lichts …) sind UNVERIFIED. PvP-Vorlagen sind noch nicht übernommen.

## [0.9.3] – 2026-11-28 (Makros: Buttons in Klassenfarbe)

### Geändert
- **Makro-Buttons in Klassenfarbe** (Modus, Klassen, Skillungen): normal Schrift in Klassenfarbe auf der Theme-Fläche, Mouseover leicht getönt, gewählt kräftig getönt mit hellem Rand und **heller statt dunkler Schrift**. Deaktivierte Einträge bleiben grau. Farben wie im Spiel (Jäger grün, Druide orange, Magier hellblau …).

## [0.9.2] – 2026-11-28 (Makros: Unterkategorien, Tierherrschaft)

### Hinzugefügt
- **Unterkategorien je Klasse** (Skillungs-Reihe unter der Klassenwahl): beim Jäger **Klassenweit** und **Tierherrschaft**; Treffsicherheit und Überleben stehen als „deaktiviert (bald)“ da. Daten: `groups` in `Macros.lua`; Klassen ohne `groups` verhalten sich wie bisher.
- **14 Tierherrschafts-Makros** aus der Sammlung von Classic WoW Forever (CC BY 4.0), mit deutschen Titeln/Beschreibungen der deutschen Quellseite und deutschen Zaubernamen über `[known:...]`. Zu lange Fassungen (Falke/Arkaner Schuss) und `castsequence` (dort geht `known:` nicht) gibt es getrennt für Englisch und Deutsch. Begleiter-Fähigkeiten (Knurren, Spurt, Sturzflug, Sturmangriff) stehen nicht im Zauberbuch des Spielers, dort steht die deutsche Zeile statt `known:` zusätzlich darunter. Alle ≤ 255 Zeichen (Test).

### Hinweis
- Die Quellseite führt die Makros auch auf der deutschen Seite mit englischen Zaubernamen; ob der Forever-Client englische Namen auch im deutschen Client akzeptiert, ist offen. Deutsche Zaubernamen (u. a. „Augen des Wildtiers“) bleiben UNVERIFIED.

## [0.9.1] – 2026-11-28 (Jäger-Makros mit Symbolen)

### Hinzugefügt
- **16 Jäger-Makros** nach der Sammlung von Classic WoW Forever (https://classicwowforever.com/macros/hunter/, CC BY 4.0; Quelle im Reiter, in den Credits und in `Macros.lua`). Alle Zaubernamen sind **zusätzlich auf Deutsch** mit `[known:...]` umgesetzt, damit dasselbe Makro in beiden Clients funktioniert (nach dem Muster von Mal des Jägers). Das Tracking-Makro gibt es getrennt für Englisch und Deutsch, weil die zweisprachige Fassung über 255 Zeichen läge. Alle Makros bleiben ≤ 255 Zeichen (Test).
- **Symbol je Makro:** live aus dem Spielclient über den Zaubernamen (englisch oder deutsch), sonst ein Ersatzsymbol aus `Macros.lua` (`spell`/`icon`); ohne beides das allgemeine Ersatzsymbol.
- Kartenhöhe wächst mit dem Makrotext; so viele Karten pro Seite wie passen, dazu Blättern.

### Hinweis
- Deutsche Zaubernamen (aus dem Gedächtnis), Ersatz-Symbolnamen und `known:` sind im Forever-Client **UNVERIFIED**. Die Quellseite nennt ihre Makros selbst „noch nicht im Live-Client getestet“.

## [0.9.0] – 2026-11-28 (Makroviewer)

### Hinzugefügt
- **Neuer Reiter „Makros“** (vor „Info“, `/gh makros`), für alle sichtbar – auch ohne Gilde. Oben Wahl **Klassenspezifisch / Allgemein**, darunter die Klassenwahl mit allen neun Classic-Klassen; bis auf den **Jäger** sind alle „deaktiviert (bald)“. Makros stehen als markierbare Textfelder (Klick, Strg+A, Strg+C, dann unter /macro einfügen) mit kurzer Info und Zeichenzähler (Limit 255). Die Felder sind schreibgeschützt.
- Erstes Makro (Jäger): „Mal des Jägers“ mit `[known:Hunter's Mark]`, deutsch und englisch, mit `/petattack`. Die Sammlung steht in der neuen Datei `GuildHorizon/Macros.lua` und lässt sich dort erweitern (Makro anhängen, Klasse mit `ready = true` freischalten). Das Addon führt keine Makros aus. Die Makro-Syntax `known:` im Forever-Client ist UNVERIFIED.

### Geändert
- Info ist jetzt Reiter 7, Makros Reiter 6.

## [0.8.3] – 2026-11-28 (Ohne Gilde ruht alles, Credits)

### Geändert
- **Charakter ohne Gilde:** Übersicht, Gildenruhm, Würfel und Spiele (inkl. Bestenliste) werden von einer Hinweiskarte „Keine Gilde“ verdeckt; Einstellungen und Info bleiben nutzbar. Die Seitenleiste zeigt „ruht – keine Gilde“, die **veraltete Mitgliederzahl** („28 Mitglieder“) verschwindet. Tetris startet nicht, Spielstände werden weder gespeichert noch gesendet, die Bestenliste ist leer. Erfassung und Zähler (Gegner, Gold, Zonen …) liefen schon bisher nur in einer Gilde (Ereignisse sind ohne Gilde nicht registriert); die angezeigten Zahlen stammten aus früherer Gildenzeit und sind jetzt verdeckt.
- **Info-Reiter mit zwei Tabs:** „Info“ (bisherige Ansicht) und **„Credits“** (Mitwirkende). Die Namen stehen in der neuen Datei `GuildHorizon/Credits.lua` und lassen sich dort einfach erweitern; leere Gruppen zeigen „Namen folgen“.

## [0.8.2] – 2026-11-28 (Namens-Fix, Farbschema-Auswahl)

### Behoben
- **„Von dir gewonnen: 0 von 39“ stimmte nicht:** `UnitName("player")` liefert im Forever-Client nur den Vornamen („Glorius“), Beute-Meldungen und Beuteverlauf den vollen Namen („Glorius Gotteskeule“). Neu: `ns.MyName()` (voller Name aus dem Roster bzw. letztem Snapshot, sonst `UnitName`) für Würfel-Auswertung, Verlauf, Spiele und Test-Feed. Ältere Verlaufseinträge, die mit dem Kurznamen gespeichert wurden, zählen weiterhin. Funktioniert für jeden Spieler, auch ohne Leerzeichen im Namen, weil dann beide Namen gleich sind.
- **Doppelter Eintrag in der Bestenliste** („Glorius (du)“ und „Glorius Gotteskeule“): Die eigene Addon-Nachricht kam als Echo zurück und wurde unter dem vollen Namen als Fremder gespeichert. Der eigene Name wird nicht mehr als Fremder aufgenommen, vorhandene Doppel verschwinden automatisch.
- **Farbschema-Name sprang beim Überfahren zurück:** der 1-s-Refresh überschrieb den Namen unter der Maus. Er bleibt jetzt stehen.

### Geändert
- **Farbschema-Auswahl:** größere Felder (46) mit sauberem, gefülltem 2er-Rahmen (gewählt = hell, Mouseover = Akzent), **Beschriftung unter jedem Feld** (Auto, Horde, Allianz, Gold, Smaragd, Arkan); „Automatisch“ als zwei überlappende Scheiben.
- **Schieberegler:** runder Knopf mit Akzentring statt flacher Scheibe.

## [0.8.1] – 2026-11-28 (Würfel-Verlauf überarbeitet)

### Geändert
- **Zeilen mit Gegenstandssymbol:** jede Zeile zeigt das Symbol im Qualitätsring (Grün/Blau/Lila/Orange), den Namen, **Gewinner in Klassenfarbe** mit Wurf, die Zähler **mit den Symbolen Würfel/Münze/X** und das Datum; „★ von dir gewonnen“ bei eigenen Gewinnen.
- **Mouseover nur am Symbol und zeigt den Gegenstand** (Gegenstands-Tooltip) statt der Namensliste. Shift+Klick auf das Symbol setzt den Link in den Chat, Strg+Klick probiert an.
- **Klick auf eine Zeile wählt sie** (Akzentrand); der neueste Wurf ist vorgewählt. Rechts zeigt eine **Detailkarte** großes Symbol, Name, Zeit, Gewinner und **wer was gewählt hat** (Symbolzeilen mit Klassenfarben und Würfen).
- Der Verlauf speichert jetzt Gegenstands-Id, Symbol und Qualität. Ältere Einträge laden das Symbol beim Anzeigen aus dem Link nach (bis dahin Fragezeichen).

## [0.8.0] – 2026-11-28 (Rubrik „Spiele“: Tetris und Gilden-Bestenliste)

### Hinzugefügt
- **Neue Rubrik „Spiele“** in der Seitenleiste vor „Info“ (Übersicht, Gildenruhm, Würfel, Einstellungen, Spiele, Info). Befehl `/gh spiele` (auch `/gh tetris`).
- **Tetris** (`Tetris.lua`, reine Logik, `GamesUI.lua`, Oberfläche): Brett 10×20, 7 Steine im 7er-Beutel, Vorschau, Schatten des Landeplatzes, Stufe +1 je 10 Zeilen, Punkte 40/100/300/1200 × (Stufe+1), Schnellfall +1, Sofortfall +2 je Zeile. **Steuerung klassisch:** Pfeil links/rechts, Pfeil hoch dreht, Pfeil runter schneller, **Leertaste = sofort fallen**, Esc oder P = Pause.
- **Tastenblockade während des Spiels:** Das Spiel fängt die Tastatur ab (`EnableKeyboard` + `SetPropagateKeyboardInput(false)`), damit Charakter und Chat nicht reagieren. Bei Pause, Spielende, Reiterwechsel und Schließen des Fensters wird sie wieder freigegeben.
- **Gilden-Bestenliste** (Reiter „Bestenliste“): Rang, Name, Punkte, Zeilen, Stufe, „Zuletzt“; eigener Eintrag hervorgehoben, Zähler „N Mitglieder haben gespielt“. Gespeichert in `GuildHorizonDB.games` (nicht im Snapshot, geht nicht an den Companion).
- **Austausch zwischen Gilden-Addons** (`Games.lua`): Bestleistung per Addon-Nachricht (Praefix `GHGAMES`, Gildenkanal, `T1|Punkte|Zeilen|Stufe`); beim Anmelden und bei „Liste aktualisieren“ wird die Liste angefragt (gedrosselt). Eingaben werden geprüft (Kanal, Praefix, Zahlenbereiche, höchstens 200 Fremdeinträge). Schalter „Gilden-Sync“ aus = nichts senden, nichts speichern. **Im Forever-Client NICHT verifiziert:** die Probe fand globales `SendAddonMessage` nicht, `C_ChatInfo.SendAddonMessage` ist ungeprüft; ohne API zeigt die Liste nur eigene Werte (mit Hinweis).

### Geändert
- Info ist jetzt Reiter 6. Hilfe-Text und Hinweis zu „Gilden-Sync“ nennen die Spiele-Bestwerte.

## [0.7.1] – 2026-11-28 (Horde/Allianz ersetzen Rot/Blau, neue Kartenrahmen)

### Geändert
- **Schemata „Stonefield (Rot)“ und „Allianz (Blau)“ entfernt.** Sie gehen in **Horde** (Standard) und **Allianz** auf; gespeicherte Werte und „Automatisch“ werden umgeleitet. Namen jetzt „Horde“ und „Allianz“ (ohne „(Bild)“).
- **Neue Kartenrahmen** (farbig, transparente Mitte, nicht eingefärbt): `roll_frame_horde`, `roll_frame_allianz` und `roll_frame_neutral`. Horde und Allianz verwenden ihren eigenen Rahmen, **alle anderen Schemata (Gold, Smaragd, Arkan) den neutralen**. Kartenrahmen in Originalproportion (Enden 46 Einheiten).
- **Kartenfläche überall dunkles Rauchgrau**, leicht durchscheinend (RGB 0,07/0,07/0,085, 82 % deckend, nicht schwarz), unabhängig vom Schema, damit Würfe und Namen lesbar sind.
- Landschafts-Kartenbilder (`guild_bg_addon_mock_*`, `roll_horde/allianz.tga`) entfallen; das graue eingefärbte `roll_frame.tga` ist durch die drei Farbrahmen ersetzt. `tools/make_roll.py` erzeugt die Rahmen neu, `tools/make_faction.py` nur noch die Fenster-Hintergründe.
- Neue Texturen: **vollständiger Neustart des Spiels nötig**.

## [0.7.0] – 2026-11-28 (Farbschemata Horde und Allianz)

### Hinzugefügt
- **Zwei neue Farbschemata zur manuellen Wahl:** „Horde (Bild)“ und „Allianz (Bild)“ (Einstellungen › Farbschema). Sie setzen Farbtöne passend zur Fraktion und zeigen **farbige Bilder**: ein Fenster-Hintergrund (`Media/bg_horde.tga`, `bg_allianz.tga`, 1024², unverändert statt eingefärbt) und ein Hintergrund für jede Würfel-Karte (`Media/roll_horde.tga`, `roll_allianz.tga`, 1024×256, Mittelband des Motivs, 55 % deckend über der dunklen Kartenfläche). Bei diesen Schemata entfallen die grauen Rahmenstreifen der Karten. Die übrigen Schemata und „Automatisch“ bleiben unverändert.
- `tools/make_faction.py` erzeugt die vier Texturen aus `assets/img/horde|allianz/` (Workspace, nicht im Repo).

### Geändert
- Farbfelder in den Einstellungen etwas kleiner (40 px), damit acht nebeneinander passen.
- Neue Texturen: **vollständiger Neustart des Spiels nötig**, `/reload` genügt nicht.

## [0.6.9] – 2026-11-27 (Würfelfenster blendet weich aus, Anzeigedauer einstellbar)

### Geändert
- **Weiches Ein- und Ausblenden:** Karten blenden kurz ein und in den letzten 0,8 s der Anzeigedauer aus (statt zu verschwinden).
- **Anzeigedauer des Ergebnisses einstellbar** (Einstellungen › Banner & Würfel, − / +, 3–30 s, Standard **10 s** statt fest 20 s; `roll_show_secs`). Sie beginnt, sobald der Wurf abgeschlossen ist, also **wenn alle Gruppenmitglieder gewählt haben** und das Ergebnis feststeht; danach blendet die Karte aus. Laufende Würfe bleiben sichtbar. Feine Uhr über `GetTime`.
- Einstellungsseite enger gesetzt (Größe und Anzeigedauer als Regler-Zeilen).

## [0.6.8] – 2026-11-27 (Veraltete Drops verschwinden aus dem Feed)

### Behoben
- **Alte Drops blieben im Feed stehen** und erschienen beim nächsten Wurf wieder mit. Jetzt blendet der Feed **abgeschlossene Drops 20 s nach dem Ergebnis** aus (`Hud.DONE_SECONDS`), nicht mehr laufende, aber nie abgeschlossene nach 120 s. Ein späteres Update aus dem Beuteverlauf oder Chat bringt einen veralteten Drop nicht zurück; ist keine Karte mehr übrig, verschwindet der Feed. Laufende Würfe bleiben immer sichtbar. Regressionstest ergänzt.

## [0.6.7] – 2026-11-27 (Test-Drops tauchen im Livebetrieb nicht mehr auf)

### Behoben
- **Test-Karten blieben im Feed zurück** und erschienen beim nächsten echten Wurf wieder. Test-Würfe werden jetzt entfernt, sobald der Feed schließt, nach Ablauf des Feeds und sobald ein echter Wurf kommt (laufende Simulationen werden dann beendet). Test-Karten gibt es nur noch beim manuellen Test (`/gh wurftest`, Test-Button). Regressionstests ergänzt.

## [0.6.6] – 2026-11-27 (Entzaubern komplett entfernt)

### Entfernt
- **Entzaubern** gibt es im WoW-Forever-Client nicht: kein Entzaubern-Knopf mehr im Würfelfenster, kein Wurftyp 3, keine Auswertung der Entzaubern-Chatzeilen, kein Zähler/Symbol/Tooltip dafür. Meldet der Client trotzdem „Entzaubern erlaubt“, wird das ignoriert (ohne Fehler). Das behebt zugleich die Ursache des Fehlers aus 0.6.5 an der Wurzel.

## [0.6.5] – 2026-11-27 (Würfelfenster: Absturz bei Entzaubern-Knopf behoben, Fehler werden protokolliert)

### Behoben
- **Kein Würfelfenster bei einem Drop** („Würfelfenster-Fehler … Hud.lua:643: attempt to compare number with nil“): Bei Gegenständen, die man entzaubern darf, gibt es einen Entzaubern-Knopf, für den kein Zähler existierte (`nil > 0`). Dadurch scheiterte das Zeichnen der Karte, und das Blizzard-Fenster blieb aktiv. Regressionstest mit erlaubtem Entzaubern ergänzt (reproduziert den Fehler vor dem Fix).

### Geändert
- **Fehler im Würfelfenster werden protokolliert:** Sie landen in `/gh status` („FEHLER im Addon“) und in `GuildHorizonDB.meta.last_error` (SavedVariables, `WTF/…/SavedVariables/GuildHorizon.lua`, nach /reload oder Abmelden), nicht nur einmalig im Chat. Auch Fehler beim Aktualisieren aus dem Beuteverlauf werden nicht mehr verschluckt.

## [0.6.4] – 2026-11-27 (Würfel-Karten: Rahmen nicht mehr verdeckt)

### Behoben
- **Der schwarze Hintergrund der Karte verdeckte den Zierrahmen** (nur der äußerste Rand war sichtbar): Die dunkle Fläche war ein eigener Kind-Frame und lag dadurch über den Rahmen-Texturen. Jetzt sind Fläche und Rand Texturen der Karte selbst und liegen sicher unter dem Rahmen und allen Inhalten. Nur Mock-getestet, im Client NOT VERIFIED.

## [0.6.3] – 2026-11-27 (Würfel-Karten: Namen optional, sichtbarer Rand ohne Rahmentextur)

Auswertung des Screenshots: Die Rahmenornamente (Textur) fehlten komplett.

### Geändert
- **Namen im Fenster optional:** Standard jetzt nur das **Ergebnis** (Gewinner, „alle gepasst“, dein eigener Wurf). Einstellungen › Würfel › „Namen im Würfelfenster zeigen“ (`roll_names`, Standard aus) blendet während des Würfelns wieder die Liste je Wahl ein. **Die Namen bleiben standardmäßig per Maus über Würfel/Münze/X sichtbar** (Tooltip je Knopf). Karten sind dadurch standardmäßig niedriger (112 px).
- **Rand auch ohne Rahmentextur:** Die dunkle Fläche der Karte hat einen Rand im Schematon, sodass die Karte sauber aussieht, falls der Client `roll_frame.tga` nicht lädt. Die Ornamente erscheinen nur, wenn die Datei geladen wird; neue Textur-Dateien kennt der Client erst nach einem **vollständigen Neustart des Spiels** (nicht nach `/reload`). NOT VERIFIED.
- Einstellungsseite „Banner & Würfel“ enger gesetzt (fünf Schalter, kürzere Hinweise).

## [0.6.2] – 2026-11-27 (Rahmen als eine Textur, größeres X, Test mit 5 Spielern und 3 parallelen Drops)

Auswertung des Screenshots: Es war nur das linke Rahmenende zu sehen, Mitte und rechtes Ende fehlten.

### Geändert
- **Rahmen als eine Atlas-Textur** (`Media/roll_frame.tga`, 512×512: linkes Ende, rechtes Ende, Mittelstreifen) statt drei einzelner Dateien (`roll_l/m/r`, entfernt). Ursache des fehlenden Rests nicht eindeutig; vermutlich lud der Client die neuen Dateien nicht vollständig. **Nach dem Update das Spiel komplett neu starten** (ein `/reload` kennt neue Textur-Dateien nicht). Vorschau mit der Texturzuordnung geprüft, im Client NOT VERIFIED.
- **Gewählter Knopf (z. B. Gier):** wird jetzt über die Füllfarbe (Schematon) hervorgehoben statt über eine 1-px-Kante, die bei Skalierung wie 90 % unsauber aussah.
- **X größer und besser klickbar:** 28 px, mit größerem „×“, färbt sich beim Darüberfahren im Schematon.
- **Test-Würfelfeed:** 5 Spieler (du, zuerst „offen“, plus Arthas, Jaina, Thrall, Sylvanas) und **drei parallele Drops** (2291, 19019, 21839) mit unterschiedlichen Wahlen; `/gh wurftest` ohne Nummer startet alle drei, `/gh wurftest 2291 19019` genau diese. Selbst klicken möglich, nach 12 s endet jeder Wurf; wer nicht klickt, passt. Fertige Test-Karten bleiben stehen, bis der Feed schließt.

## [0.6.1] – 2026-11-27 (Rahmen folgt dem Farbschema, Hover nur am Symbol, X zuverlässiger)

### Geändert
- **Rahmen folgt dem Farbschema:** Das Rahmenbild wird zu Helligkeit (grau) umgerechnet (`tools/make_roll.py`) und per Vertexfarbe im Farbton des gewählten Schemas eingefärbt (wie das Hintergrundbild); Wechsel des Schemas wirkt sofort. Vorher blieb es immer rot.
- **Hover nur über dem Gegenstandssymbol:** Tooltip, Shift+Klick (Link in den Chat) und Strg+Klick gelten nur noch am Symbol. Das unsichtbare Klickfeld über der ganzen Karte ist entfernt; der Rest der Karte lässt die Maus frei.
- **X zum Schließen:** Das Klickfeld über der Karte, das den Klick auf das X abfangen konnte, entfällt; das X liegt zusätzlich eine Frame-Ebene höher. Nur Mock-getestet, im Client NOT VERIFIED.

## [0.6.0] – 2026-11-27 (Würfelfenster im Gildenstil: Würfeln direkt in der Karte, ersetzt das Blizzard-Fenster)

### Hinzugefügt
- **Würfeln im GuildHorizon-Fenster** statt in zwei Fenstern: Jede laufende Verteilung ist eine Karte mit den Knöpfen **Bedarf (Würfel), Gier bzw. Transmog (Münze), Entzaubern (nur wenn möglich) und Passen (rotes X)** wie im Blizzard-Fenster. Klick = `RollOnLoot(rollID, Art)`. Nicht erlaubte Wahlen sind abgedunkelt und tun nichts, der Grund steht im Tooltip (`LOOT_ROLL_INELIGIBLE_REASON…`). Die Zahl im Knopf = wie viele diese Wahl getroffen haben; Maus darüber listet die Namen in Klassenfarbe. Die gewählte Art ist hervorgehoben. Restzeit aus `GetLootRollTimeLeft`, eigener Bedarfswurf aus `MAIN_SPEC_NEED_ROLL` („Dein Wurf: 77“). Maus über die Karte: Gegenstands-Tooltip (`SetLootRollItem`), Shift+Klick Link in den Chat. Laufende Würfe nach Reload über `GetActiveLootRollIDs`.
- **Blizzards Würfelrahmen werden ersetzt** (Einstellungen › Würfel › „Blizzard-Würfelfenster ersetzen“, Standard an): Haken auf `GroupLootContainer_OpenNewFrame`, der den Rahmen über `GroupLootContainer_RemoveFrame` schließt (Vorgehen von BetterGroupLoot, MIT, Karl-Heinz Schneider; nur das Verfahren, kein Code übernommen). Ersetzt wird nur, wenn der Feed an und bereit ist; bei einem Fehler bleibt das Blizzard-Fenster. Das Bestätigungsfenster bei Beute, die beim Aufheben gebunden wird, bleibt das von Blizzard.
- **Neuer Kartenrahmen** aus `assets/img/guild_bg_addon_roll.png` (dreigeteilt: Media/roll_l/roll_m/roll_r.tga, erzeugt mit `tools/make_roll.py`), dunkle Fläche darunter. Karten bis 4 gleichzeitig; laufende Würfe haben Vorrang. Der Feed bleibt verschiebbar (Karte ziehen) und skalierbar (Standard jetzt 100 %).
- Test-Würfelfeed (`/gh wurftest`) ist jetzt bedienbar: Bedarf/Gier/Passen selbst klicken, die anderen antworten, nach 12 s endet der Wurf.

### Geändert
- Derselbe Gegenstand zweimal gleichzeitig bekommt zwei Karten (Zuordnung zum Beuteverlauf nach unbeanspruchten Einträgen).
- Alles nur Mock-getestet; im echten Client NOT VERIFIED (Knöpfe, Rahmen, Unterdrückung des Blizzard-Fensters, `GetLootRollItemInfo`-Rückgabefolge).

## [0.5.11] – 2026-11-26 (Würfel-Karten: X zum Wegklicken, neues Aussehen)

### Hinzugefügt
- **X an jeder Karte:** blendet die Karte aus; sie kommt auch bei weiteren Würfen nicht wieder. Schließt man alle, verschwindet der Feed.

### Geändert
- **Neues Kartenlayout:** Rand in der Qualitätsfarbe des Gegenstands, größeres Symbol, die drei Zähler als Pillen (Würfel / rotes X / Münze, leere Zähler gedimmt), dünner Zeitbalken mit **„noch 42 s“**, darunter nur noch die Spieler je Wahl in Klassenfarbe. Gewinner-Zeile in Gold. Kartenhöhe passt sich der Spielerzahl an. Etwas breiter (350 px). Nur Mock-getestet, Optik im Client nicht verifiziert.

## [0.5.10] – 2026-11-26 (Würfel-Feed: verschiebbar, keine Doppelkarten, kyrillische Namen)

Auswertung der Praxis-Screenshots (Gruppenwürfe in Zul'Farrak).

### Behoben
- **Feed ließ sich nicht verschieben:** Die Karten fingen die Maus ab und gaben den Zug nicht weiter. Jetzt zieht ein Zug über eine Karte den ganzen Feed (Einstellungen › „Anzeigen verschieben“).
- **Doppelte Karten für denselben Gegenstand** (eine leere „Gewonnen“-Karte aus dem Chat plus eine Karte aus dem Beuteverlauf): Sobald `C_LootHistory` Würfe liefert, wird der Chat nicht mehr zusätzlich ausgewertet; ein kurz zuvor per Chat abgeschlossener Eintrag wird vom Verlauf übernommen.
- **Kästchen statt kyrillischer Namen** („Сосед Караком“): Spielernamen nutzen jetzt die Blizzard-Schrift ARIALN (unsere Schrift hat keine kyrillischen Zeichen). Nicht im Client verifiziert.
- **Würfe wie „15392257“:** Der Client liefert für noch nicht gewürfelte Spieler Platzhalterwerte; gültig sind nur 1–100.
- Karten höher (Liste wurde unten abgeschnitten).

## [0.5.9] – 2026-11-25 (Würfel-Feed: Klassenfarben überall, größer und einstellbar)

### Geändert
- **Klassenfarben immer:** Spielernamen werden auch bei Chat-erkannten Würfen und im Test in Klassenfarbe gezeigt (Klasse über `UnitClass` für dich, `party1-4`, `raid1-40`; sonst aus `C_LootHistory`). Unbekannte Klasse = unverändert.
- **Würfel-Feed größer:** Standard jetzt 120 %. Einstellungen › Würfel › „Größe des Würfel-Feeds“ (− / +, 80–180 %, Schritt 10 %, `feed_scale`). Nur Mock-getestet.

## [0.5.8] – 2026-11-25 (Würfel-Karten: echter Name, Shift+Klick, Symbolliste)

### Geändert
- **Name „Gegenstand 17182“ behoben:** Der Name wurde nur nachgeladen, solange das Symbol fehlte; war das Symbol schon da (z. B. über die ID), blieb der Platzhalter für immer. Jetzt wird jede Sekunde nachgeladen, bis Name und Link bekannt sind. Titel zeigen Qualitätsfarbe und Namen ohne eckige Klammern.
- **Wahlen als Symbole statt Text:** Würfel = Bedarf, Goldmünze = Gier, rotes X = Gepasst, „?“ = noch offen, je Zeile mit den Namen (Klassenfarbe) und Würfen. Gilt auch im Tooltip. Symbole per Textur-Escape `|T…|t` (Blizzard-Pfade, im Client unverified).

### Hinzugefügt
- **Klick auf die Karte wie im Spiel:** Shift+Linksklick fügt den Gegenstandslink in die Chatzeile ein (`ChatEdit_InsertLink`, Rückfälle `ChatFrameUtil.InsertLink`/`ChatFrame_InsertLink`), Strg+Linksklick öffnet die Anprobe (`DressUpItemLink`). Nur Mock-getestet; der Link muss dem Client bekannt sein.

## [0.5.7] – 2026-11-25 (Würfel-Feed über den Beuteverlauf des Clients, Symbol über C_Item)

### Geändert
- **Symbol/Name/Qualität über `C_Item.GetItemInfo`** (Fallback `GetItemInfo`, `C_Item.GetItemIconByID`/`GetItemIcon`): Analyse des funktionierenden Test-Addons `test-calls/testfile_works.lua` – dort liefert `C_Item.GetItemInfo(2291)` im Forever-Client die Daten, das globale `GetItemInfo` nicht. Zentral in `Rolls.ItemInfo`.
- **Tooltip auf der ganzen Karte** (Overlay-Button über der Karte statt nur über dem Symbol), Gegenstandslink per `SetHyperlink`.

### Hinzugefügt
- **Beuteverlauf des Clients (`C_LootHistory`)** als Hauptquelle für Würfe: Ereignisse `LOOT_HISTORY_UPDATE_DROP`/`_ENCOUNTER`, `GetSortedInfoForDrop` mit Spielern, Wahl (Bedarf/Gier/Pass/**noch offen**), Wurf, Gewinner, „alle gepasst“. Die Karten zeigen damit auch, **wer noch nicht gewählt hat** (Zeile „Offen“), und Namen in **Klassenfarbe**. Offene Würfe werden zusätzlich jede Sekunde abgeglichen. Chat-Auswertung bleibt als Rückfall bestehen. Nur Mock-getestet; die API-Aufrufe stammen aus dem Test-Addon des Nutzers, im GuildHorizon-Addon noch nicht im Client verifiziert.

## [0.5.6] – 2026-11-25 (Würfel-Feed: Übersicht auf der Karte, Symbol nachladen)

### Geändert
- **Übersicht pro Karte:** Statuszeile plus je eine farbige Zeile für Bedarf, Gier und Gepasst mit Namen und Würfen – ein Blick genügt, ohne Mausklick. Karten höher, dafür maximal 3 Stück.
- **Symbol „?“ behoben (soweit möglich):** bei echten Würfen kommt das Symbol aus `GetLootRollItemInfo` (Wurffenster), sonst wird `GetItemInfo` jede Sekunde erneut versucht (der Client kennt unbekannte Gegenstände erst nach dem Laden). Der Test-Würfelfeed stößt das Laden per Tooltip-Abfrage an; Name, Link, Qualität und Symbol folgen dann automatisch.
- Fehler im Maus-Tooltip des Feeds werden einmalig im Chat gemeldet (Diagnose, weil der Hover im Client nicht erschien). Nicht im Client verifiziert.

## [0.5.5] – 2026-11-25 (Würfel-Feed als Karten, nur Grün bis Legendär)

### Geändert
- **Würfel-Feed neu gestaltet** wie das Spiel-Wurffenster, im Gildenstil: bis zu vier **Karten** (neueste oben), je mit Symbol im Qualitätsring, Name in Qualitätsfarbe, **Fortschrittsbalken**, Zählern für **Bedarf (Würfel) / Gepasst (X) / Gier (Münze)** und Statuszeile („Führt: …“, „Gewonnen: …“, „Alle haben gepasst“). Entzaubern zählt zu Gier. Maus über das Symbol zeigt weiter den Gegenstands-Tooltip plus Wahlen. Der Balken läuft über angenommene 60 s (`R.ROLL_SECONDS`, unverified) und ist bei abgeschlossenem Wurf voll (grün); laufende Würfe halten den Feed offen.
- **Nur Qualitäten Grün (#1eff00), Blau (#0070dd), Episch/Lila (#a335ee) und Legendär (#ff8000)** erscheinen im Feed und im Verlauf. Qualität aus der Linkfarbe, sonst `GetItemInfo`; unbekannte Qualität wird nicht ausgeblendet. Der Test-Würfelfeed ist ausgenommen.
- Beispielansicht beim Verschieben zeigt eine Karte mit Beispieldaten.
- Würfel-, X- und Münzsymbole nutzen die üblichen Blizzard-Pfade (`Interface\\Buttons\\UI-GroupLoot-*`), im Client nicht verifiziert.

## [0.5.4] – 2026-11-24 (Würfel-Feed mit Gegenstandssymbol und Tooltip)

### Geändert
- **Würfel-Feed zeigt den Gegenstand:** je Gegenstand ein Block mit Symbol (aus `GetItemIcon`/`GetItemInfo`, sonst Fragezeichen), Gegenstandslink in Qualitätsfarbe und den Wahlen darunter. **Maus über das Symbol** zeigt den Gegenstands-Tooltip (`SetHyperlink`, auch für `item:<Nr>`) plus „Wer hat gewählt?“. Feed etwas größer (zwei Blöcke). Gilt auch für den Test-Würfelfeed (`/gh wurftest`). Nicht im Client verifiziert (Symbol/Tooltip hängen davon ab, dass der Client den Gegenstand kennt).

## [0.5.3] – 2026-11-24 (Test-Würfelfeed)

### Hinzugefügt
- **Test-Würfelfeed:** Einstellungen › Banner & Würfel › „Test-Würfelfeed“ oder `/gh wurftest [Item-Nr.]` (Standard 2291) spielt einen Beispielwurf durch (Wahlen, Würfe, Gewinner nacheinander) im verschiebbaren Feed. Der Gegenstandsname kommt per `GetItemInfo`, sonst „Gegenstand <Nr>“. Rein simuliert: nichts im Verlauf, nichts im Chat; Schließen des Feeds bricht den Test ab. Nicht im Client verifiziert.

## [0.5.2] – 2026-11-24 (Gegner nur mit Erfahrung, Ruf oder Ehre)

### Geändert
- **Schalter „Nur Gegner mit Ruf, Ehre oder Erfahrung zählen“ entfernt:** Es zählen **immer nur** Gegner, bei denen Erfahrung, Ruf oder Ehre gemeldet wird. Graue Gegner ohne Belohnung lassen sich so nicht farmen.
- Auch der Rückfall „alle Kills zählen, wenn Ruf/Ehre-Ereignisse fehlen“ ist entfernt; fehlen die Meldungen, zählt nichts (Info-Reiter zeigt „noch keine gesehen“). Eine alte Einstellung `kills_need_reward` wird beim Laden gelöscht.
- Info-Reiter: Zeile heißt „Erfahrungs-/Ruf-/Ehre-Meldungen“.

## [0.5.1] – 2026-11-24 (Gegner über Erfahrungszeile robuster)

### Geändert
- **Gegner zählen über `CHAT_MSG_COMBAT_XP_GAIN`:** Es genügt jetzt „<Zahl> Erfahrung“ in der Zeile (wie im Vorschlag des Nutzers); der Gegnername wird nicht mehr vorausgesetzt (Wortlaut-Varianten, Gruppen-/Ruhebonus). Entdeckungs- und Quest-Erfahrung („entdeckt“, „Quest“, „abgeschlossen“) zählt nicht. Dieselbe Zeile über Ereignis und Chatfenster zählt einmal.
- Neu: **Erfahrung aus Gegnern** wird je Charakter summiert (`progress[...].xp`, Metrik `xp`).
- Neu: Einstellung **„Chat-Meldung bei Gegnern“** (Standard **aus**): eine Zeile pro gezähltem Gegner mit Anzahl und Erfahrung.
- Info-Diagnose zählt XP-Zeilen ohne erkannten Namen (`xpUnnamed`). Nicht im Client verifiziert.

## [0.5.0] – 2026-11-24 (Banner, Würfel-Feed und -Verlauf, „Fast geschafft“)

### Hinzugefügt
- **Erfolgs-Banner** (neue Datei `Hud.lua`): Einblendung mit Symbol, Stufe, Titel und Punkten beim Freischalten, Warteschlange (max. 4), Ausblenden nach ca. 5 s. Ein-/ausschaltbar, **Sound separat abschaltbar**, frei verschiebbar.
- **Live-Würfel-Feed:** eigenes Fenster mit den Wahlen der letzten zwei Gegenstände (Bedarf/Gier/Entzaubern/Passen, Würfe, Gewinner), blendet nach 25 s Ruhe aus, schließbar, ein-/ausschaltbar, verschiebbar.
- **Anzeigen verschieben:** Einstellungen › „Banner & Würfel“ (oder `/gh hud`) zeigt Banner und Feed zum Ziehen; Position wird in `GuildHorizonDB.hud` gemerkt, „Positionen zurücksetzen“ stellt die Standardorte her. „Test-Banner“ zeigt das Banner zur Probe.
- **Neuer Reiter „Würfel“:** Verlauf der abgeschlossenen Würfe (bis 300, `GuildHorizonDB.roll_history`, lokal, nicht im Snapshot): Gegenstand, Gewinner mit Wurf, Anzahl je Wahl, Datum/Uhrzeit; Tooltip mit allen Wahlen; Kennzahlen (Würfe, von dir gewonnen, meiste Gewinne, zuletzt); „Verlauf löschen“ mit Bestätigung; Speichern abschaltbar.
- **Fast geschafft** in der Übersicht: die drei begonnenen Erfolge mit dem größten Fortschritt, anklickbar (öffnet die Detailansicht).

### Geändert
- Einstellungen in zwei Seiten („Allgemein“, „Banner & Würfel“); Hintergrundbild- und Tooltip-Schalter wandern auf Seite 2 (behebt zugleich eine Textüberlappung aus 0.4.13).
- Reiterreihenfolge: Übersicht, Gildenruhm, **Würfel**, Einstellungen, Info.
- Nicht im Client verifiziert (Banner/Feed-Darstellung, Verschieben, `PlaySound`-Kennung, Würfel-Wortlaut).

## [0.4.14] – 2026-11-24 (Farbschema-treues, transparentes Fenster)

### Geändert
- **Gold-Schema war bläulich** (Flächen in Marineblau): jetzt warme Braun-/Goldtöne.
- **Hintergrundbild folgt dem Farbschema:** `bg.tga` ist jetzt ein graues Bild und wird per Vertexfarbe aus der Akzentfarbe des Schemas eingefärbt (Rot, Gold, Blau, Grün, Violett); Wechsel wirkt sofort.
- **Gruppierungen/Karten halbtransparent**, solange das Hintergrundbild an ist (Fläche 74–90 % deckend); ohne Bild wie bisher deckend. Dafür gibt es neue **Ring-Texturen** `Media/e2–e15.tga` (nur der 1-px-Rand, Mitte durchsichtig), damit die Randfarbe nicht durch die Füllung scheint (`tools/make_round.py`).
- Nicht im Client verifiziert (Transparenz, Einfärbung, Ringränder).

## [0.4.13] – 2026-11-24 (Hintergrundbild)

### Hinzugefügt
- **Hintergrundbild** im Fenster (`Media/bg.tga`, 1024×1024, 32 Bit, aus `guild_bg_addon.png`): rechtsbündig auf das Fensterverhältnis 17:11 zugeschnitten, Ecken passend zur Fensterrundung ausmaskiert, liegt hinter allen Karten. Neue Einstellung **„Hintergrundbild“** (Standard an).
- `tools/make_bg.py` erzeugt die Textur aus dem Quellbild (Workspace-Ordner `assets/img`).
- Nicht im Client verifiziert (Darstellung, Textur-Ladbarkeit, Lesbarkeit der Texte auf dem Bild).

## [0.4.12] – 2026-11-24 (Übersicht repariert)

### Behoben
- **Übersicht zeigte keine Werte** (Charakter, Gilde, Zähler leer): Das neue Detail-Panel aus 0.4.11 hieß `w.detail` und überschrieb das gleichnamige Textfeld der Übersicht; im Client brach dadurch das Aktualisieren der Übersicht ab. Panel heißt jetzt `w.detailPane`; ein Test prüft, dass `w.detail` ein Textfeld bleibt. Der Mock hatte den Fehler nicht gezeigt, weil unbekannte Widget-Methoden dort stillschweigend nichts tun.

## [0.4.11] – 2026-11-24 (Erfolge anklickbar, Detailansicht, Filter)

### Hinzugefügt
- **Erfolge sind anklickbar:** Klick auf eine Zeile öffnet eine Detailansicht (großes Symbol, Stufe und Kategorie, Beschreibung, Punkte, Fortschrittsbalken, bei Klassen-Erfolgen der Klassenstreifen mit „Fehlt noch: …“). Darin „Zurück/Weiter“ (oder Mausrad) zum vorherigen/nächsten Erfolg der Liste, „Zur Liste“ schließt.
- **Errungen am:** Erreichte Erfolge zeigen das Datum in der Liste (statt „Erreicht“) und Datum + Uhrzeit in der Detailansicht (Zeitstempel stand schon in `ach_local`, nur Anzeige neu; bei älteren Einträgen ist es der Zeitpunkt der ersten Erkennung).
- **Filter Alle / Errungen / Offen** im Kopf der Erfolgsliste (wirkt nur auf die Anzeige, nicht auf die Zählung).
- Zeilen reagieren auf die Maus (Hover: helle Fläche, Akzent-Rand).
- Nicht im Client verifiziert (nur Mock-Tests: 501 Prüfungen).

## [0.4.10] – 2026-11-24 (Berufe, Gegner über Erfahrung, Klassen-Meilensteine, Navigation)

### Behoben
- **Berufe:** Der Forever-Client hat das Berufe-Fenster der neueren Clients (Screenshot „Bergbau 259/300“). Das Addon liest jetzt `GetProfessions()` + `GetProfessionInfo()` (2 Hauptberufe, dann Archäologie/Angeln/Kochkunst/Erste Hilfe); `GetSkillLineInfo` bleibt als Rückfall. Zusätzliche Auslöser: `CHAT_MSG_SKILL`. Nicht verifiziert im Client.
- **Gegner zählen:** Zusätzlicher Beleg über die Erfahrungszeile „X stirbt, Ihr erhaltet N Erfahrung.“ (Kill + Belohnung zugleich; Chat-Ereignis `CHAT_MSG_COMBAT_XP_GAIN` und Chatfenster-Zeile, Doppelmeldungen werden entfernt, Kill-Zeile + Erfahrung = ein Kill). Kritter/graue Gegner ohne Erfahrung, Ruf und Ehre zählen mit der Standard-Einstellung weiterhin nicht; Schalter heißt jetzt „Nur Gegner mit Ruf, Ehre oder Erfahrung zählen“. `/gh log` protokolliert nun auch Zeilen aus den Chatfenstern ([Zeile]). Nicht verifiziert (Wortlaut der Erfahrungszeile).
- **Navigation links:** Der 1-px-Rahmen am gewählten Reiter wurde nicht sauber gezeichnet. Jetzt ohne Rahmen: dunkle Fläche plus Akzentleiste links, Symbolrahmen in Akzentfarbe.

### Geändert
- **Stufen & Klassen** stark erweitert: für **jede der 9 Klassen** Meilensteine bei **Level 25, 45 und 60** (27 Erfolge: Aufsteiger/Veteran/Meister) sowie „Alle Klassen“ bei 25/45/60 (Aufsteiger/Veteranen/Meister aller Klassen). „Dreierbund“ und „Vielseitig“ entfallen.
- Erfolge „Nimm n Mitglieder über das Spiel in die Gilde auf“ (Anwerber, Neuer Freund, Gildenwerber) entfernt. Jetzt 88 Erfolge. Der Aufnahme-Zähler bleibt in der Übersicht.

## [0.4.9] – 2026-11-21 (Berufs-Erfolge)

### Hinzugefügt
- Kategorie **Persönlich › Berufsfähigkeit** ist nicht mehr leer: 10 neue Erfolge (insgesamt 64): Erster Beruf, Zwei Berufe, Lehrling/Geselle/Experte/Meister (75/150/225/300 in einem Hauptberuf), Doppelmeister (zwei Hauptberufe auf 300, auch mit verschiedenen Charakteren), Hobby/Leidenschaft/Alleskönner (Nebenberuf 75/150/300). Punkte provisorisch.
- Das Addon liest die Berufsstufen per `GetNumSkillLines`/`GetSkillLineInfo` (beim Einloggen, bei Snapshots und bei `SKILL_LINES_CHANGED`, gedrosselt, nur Zunahmen). Erkannt werden deutsche und englische Berufsnamen; Daten je Charakter in `GuildHorizonDB.progress[...].skills` (nicht im Snapshot).
- Hinweis: „Berufsquests“ gibt es als Zähler noch nicht (kein Quest-Zähler); hier zählen Berufsstufen. **Nicht verifiziert im Client** (API, Ereignis, Namen; zugeklappte Fertigkeits-Überschriften könnten Einträge verbergen).

## [0.4.8] – 2026-11-21 (Kills aus dem Kampflog-Reiter)

Auslöser: Screenshot – „Euer Charakter besiegt Zenturio von Krol'dok.“ steht im **Kampflog-Reiter**, der Zähler stieg nicht.

### Behoben
- Der Kampflog-Reiter erzeugt diese Zeile vermutlich selbst aus dem Kampflog (kein Chat-Ereignis, das das Addon sah). Neuer dritter Weg: das Addon hakt `AddMessage` der Chatfenster 1–10 (`hooksecurefunc`) und erkennt die fertige Zeile (Farbcodes und Zeitstempel eines Chat-Addons werden entfernt). Derselbe Kill über mehrere Wege zählt weiter einmal. Info-Reiter: „Zeilen-Haken“ und per Zeile erkannte Kills.
- **Hinweis:** Mit „Nur Gegner mit Ruf oder Ehre zählen“ (Standard) zählen Gegner ohne Ruf/Ehre (z. B. Eichhörnchen, evtl. Quest-Gegner) bewusst nicht. **Nicht verifiziert im Client.**

## [0.4.7] – 2026-11-21 (sauberere Ränder, 54 Erfolge)

### Geändert
- **Ränder/Rundungen:** statt einer Textur (Ecke 24 px, dabei 3:1+ verkleinert, ohne Mipmaps ungleichmäßig) gibt es jetzt je Radius 2–15 eine eigene Textur `Media/r<R>.tga` (2 Texel je Einheit, 2:1-Verkleinerung); erzeugt mit `tools/make_round.py`. `round.tga` entfällt. Radien werden auf ganze Einheiten gerundet. **Im Client nicht bestätigt** – bei nicht ganzzahligem Interface-Maßstab bleibt ein 1-Einheiten-Rand physikalisch ungleich dick.
### Hinzugefügt
- **27 weitere Test-Erfolge (jetzt 54)** auf den vorhandenen Zählern, u. a. Gildengröße 30/75/100, Bank 10/5000 Gold, Gegner 500/5000/50.000, Aufnahmen 1/15, Spieltage 7/30/100, Level 10/30/50, 3/6 Klassen (Lv 25), Besitz 20.000/50.000 Gold, Ehrensiege 10/250/1000/5000, Zonen 30/50. Punkte weiter provisorisch.

## [0.4.6] – 2026-11-21 (Kategorie-Beschriftungen)

### Behoben
- Im Gildenruhm fehlten die Namen im Kategorie-Baum (nur die Zähler waren sichtbar) bis zu einer Größenänderung. Ursache vermutet: ein beim Erzeugen gesetzter Text wird bei identischem erneutem `SetText` nicht neu berechnet. Jetzt wird beim Anzeigen jeder Seite der Text erst geleert und dann neu gesetzt; der Baum setzt seine Namen nur noch beim Aktualisieren. **Im Client nicht bestätigt.**

## [0.4.5] – 2026-11-21 (Würfel-Übersicht: echter Wortlaut)

### Behoben
- Die Würfel-Zeilen wurden nicht erkannt: der Forever-Client schreibt „X hat für [Item] Gier **ausgewählt**“, „Ihr habt „Gier“ ausgewählt für: [Item]“, „Wurf für eigenen Bedarf: 57 für [Item] von X“, „Gewonnen von X: [Item]“ bzw. „X bekommt Beute: [Item].“ (Chat-Screenshot). Diese Muster sind jetzt eingebaut (Präfix „[Beute]:“ und Spieler-Links werden entfernt, Item-Namen ohne Link werden akzeptiert).
- `/gh wuerfel` listet nicht erkannte Beute-/Würfel-Zeilen (zur Fehlersuche). „Gepasst“-Zeilen sind geraten und nicht verifiziert.

## [0.4.4] – 2026-11-21 (Würfel-Übersicht Bedarf/Gier)

Wunsch: beim Bedarf/Gier-Würfeln auf einen Blick sehen, wer was gewählt hat – per Maus-Hover.

### Hinzugefügt
- **Würfel-Übersicht:** Das Addon liest die Loot-Roll-Zeilen aus dem Chat (Bedarf, Gier, Entzaubern, Gepasst, Würfe, Gewinner; Wortlaut aus den Spiel-Texten `LOOT_ROLL_*`, mit deutschem/englischem Fallback) und hängt im Tooltip des Würfelfensters (`GroupLootFrame1–4`: Maus über Bedarf, Gier, Entzaubern, Passen oder das Gegenstandssymbol) eine Übersicht an: je Wahl die Namen, Bedarf/Gier nach Wurf sortiert, Gewinner. Rein lokal, nichts wird gespeichert oder gesendet; nur in einer Gilde aktiv.
- Einstellung **„Würfel-Übersicht (Bedarf/Gier)“** (Standard an), Befehl `/gh wuerfel` (letzte Würfe im Chat, falls der Tooltip-Haken nicht greift), Info-Reiter zeigt Zeilen/Haken.
- Tests: Parser, Sortierung, Gewinner, erneuter Wurf desselben Gegenstands, Schalter, Tooltip-Haken (390 Prüfungen).

### Nicht verifiziert (Forever-Client)
Chat-Ereignis der Roll-Zeilen (`CHAT_MSG_LOOT`/`CHAT_MSG_SYSTEM` als Kandidaten), Wortlaut der `LOOT_ROLL_*`-Texte, Existenz von `GroupLootFrame1–4` samt Schaltflächen, `GetLootRollItemLink`, Ereignis `START_LOOT_ROLL`. Wer noch nicht gewählt hat, wird nicht angezeigt (Gruppenliste nicht verwendet).

## [0.4.3] – 2026-11-17 (Kills über Chat, lesbarer, stufenloser Skalierungsregler, mehr Erfolge)

Auslöser: Praxistest mit Chat-Screenshot – die Kampfzeile „Euer Charakter besiegt Salzsteinkristallhaut.“ erscheint im Chat, die Diagnose zeigte aber **0 Kampflog-Ereignisse**; die Schrift war schwer lesbar; Wunsch nach einheitlichen Größen und einem Skalierungsregler statt fester Größen sowie nach weiteren Test-Erfolgen.

### Behoben
- **Gegner zählen:** `COMBAT_LOG_EVENT_UNFILTERED` liefert im Forever-Client keine Ereignisse (auch `CombatLogGetCurrentEventInfo` fehlt). Kills werden jetzt aus den **Chat-Zeilen** erkannt („Euer Charakter besiegt …“, auch „Ihr habt … getötet“, englisch und die Spiel-Texte `SELFKILLOTHER`). Welches Chat-Ereignis die Zeile liefert, ist unbekannt: das Addon registriert ca. 24 Kandidaten, prüft den Text (Fehler bei geschütztem Text werden verschluckt) und merkt sich das liefernde Ereignis. Der Kampflog-Weg bleibt für andere Clients; dieselbe Meldung über beide Wege zählt einmal.
- Neue Einstellung **„Nur Gegner mit Ruf oder Ehre zählen“** (Standard an, wie gewünscht). Aus: jeder besiegte Gegner zählt. Ein Gegner ohne Ruf/Ehre (z. B. ein Elementar) zählt mit „an“ bewusst nicht.
- `/gh log` schreibt die nächsten 60 Kampf-/System-Chatzeilen mit Ereignisnamen in den Chat (zur Fehlersuche); der Info-Reiter zeigt gesehene Kill-Zeilen, gezählte Kills und die häufigsten Chat-Ereignisse.
- Interner Fehler: Texte wurden über eigene Widget-Felder gemerkt, die es nicht immer gibt; jetzt in Closures.

### Geändert
- **Lesbarkeit und Einheitsgrößen:** Schriftgrößen auf wenige Stufen vereinheitlicht (Text 13, Hinweise 12, Überschriften 14, Titel 24; nichts mehr unter 12), Text jetzt in **Barlow Medium** (kräftiger) mit erhaltenem Hinting, hellere gedämpfte Farben in allen Farbschemata, größere Abstände und Kartenhöhen (Fenster 1020×660).
- **Stufenloser Skalierungsregler** statt fester Größen (Einstellungen → Fenstergröße): Regler ziehen oder `-`/`+` (5-%-Schritte), 60–160 %; die Größe wird beim Loslassen gesetzt (sonst springt das Fenster unter dem Zeiger). Gespeichert als `settings.scale`.
- **Übersicht aufgeräumt:** Status, Gildenruhm und ein Zählerblock; die Kurzanleitung wanderte in den Info-Reiter.
- **27 Erfolge** (vorher 9), alle fünf Stufen vertreten: Gildengröße 5/10/20/50, Gildenbank 100/1000 Gold, gemeinsam gesammelt 1000/10.000/100.000 Gold (Legendär: „Drachenhort“), Gegner 100/1000/10.000, Spieltage 3/14, Level 20/40/60, Besitz bis 5000 Gold, Ehrensiege 1/50 (PvP), besuchte Zonen 5/15. Neue Metriken: höchste Stufe, Spieltage, besuchte Zonen (`ZONE_CHANGED*`), ehrenhafte Siege (Ehre-Meldungen). Zähler und Katalog bleiben provisorisch.
- Kategorie „Klassen“ heißt „Stufen & Klassen“; PvP und Abenteuer (persönlich) haben jetzt Erfolge, nur „Berufsfähigkeit“ zeigt noch den Hinweis.

### Tests
- `lua5.1 tests/test_addon.lua`: 377 Prüfungen bestanden (Lua 5.1, LuaJIT, 5.5), u. a. Kill-Zeilen über Chat (deutsch/englisch, Ruf/Ehre davor/danach, Schalter, Doppelmeldung, geschützter Text), `/gh log`, Spieltage/Zonen/Stufe/Ehre, Regler (Ziehen, Grenzen, +/-).
- **Nicht verifiziert:** welches Chat-Ereignis die Kill-Zeile im Forever-Client liefert (Kandidaten registriert), Ruf-/Ehre-Ereignisse, Darstellung der neuen Größen im Client; luacheck nicht ausgeführt.

## [0.4.2] – 2026-11-17 (Stonefield-Design, Seitenleiste, Farbschemata)

Auslöser: Screenshot neben dem „Forever Guide“ – Wunsch nach einem Design in diesem Stil, aber besser, im Look der Website (Stonefield Crusade, rot), mit wählbarer Farbe; außerdem waren die Kategorien im Gildenruhm erst nach einem Größenwechsel sichtbar.

### Geändert
- **Layout wie beim Forever Guide:** Seitenleiste mit Symbolen und Statuszeile je Eintrag (Übersicht, Gildenruhm, Einstellungen, Info) | Inhalt; im Gildenruhm zusätzlich der Kategorie-Baum als eigene Spalte. Gildenkarte unten in der Seitenleiste. Fenster 1000×640 (Größe Klein/Normal/Groß).
- **Stil der Website:** warmes Schwarz, Rot `#e0262c`, Knochenweiß, rote Glow-Kante (`Media/glow.tga`) unter dem Kopf und an den Karten, Überschriften in **Cinzel** (GROSSBUCHSTABEN, Umlaute inklusive) und Text in **Barlow** – dieselben Schriften wie die Website (Latin-Teilmengen, SIL OFL 1.1, `Media/OFL-Fonts.txt`; löst Noto Sans aus 0.4.1 ab). Rückfall: `FRIZQT__` bzw. `ARIALN`.
- **Farbschemata** (Einstellungen → Farbschema): Stonefield (Rot, Standard), Gold, Allianz (Blau), Smaragd (Grün), Arkan (Violett) und **Automatisch nach Fraktion** (Horde → Rot, Allianz → Blau). Wechsel wirkt sofort auf alles (Farbrollen und Registry in `Theme.lua`/`UI.lua`); gespeichert in `settings.theme`.
- Symbole der Seitenleiste und Erfolge sind Spiel-Icons per Pfad; Minimap-Symbol folgt dem Farbschema.

### Behoben
- **Kategorien im Gildenruhm erst nach Größenwechsel sichtbar:** Texte mit fester Breite, die beim Erzeugen (Seite noch versteckt) gesetzt wurden, erschienen nicht. Jetzt werden alle Texte beim Anzeigen jeder Seite neu gesetzt (`UI.Reflow`), und die Baum-Beschriftungen bei jeder Aktualisierung. **Ursache aus dem Screenshot abgeleitet, im Client noch nicht bestätigt.**

### Tests
- `lua5.1 tests/test_addon.lua`: 318 Prüfungen bestanden (Lua 5.1, LuaJIT, 5.5), neu u. a. Schemawechsel (auch „Automatisch“), gespeichertes Schema beim Start, Seitenleiste, Reflow (verlorener Text wird wiederhergestellt), Großschreibung mit Umlauten.
- **Nicht verifiziert:** Darstellung im echten Client (Schriften, `round.tga`, `glow.tga`, Symbole), ob der Reflow den Kategorie-Fehler behebt; luacheck nicht ausgeführt.

## [0.4.1] – 2026-11-17 (Oberfläche neu, Gegnerzähler, Kategorien)

Auslöser: Praxistest mit Screenshot – Oberfläche wirkte altmodisch, Schriften überlappten, der Monsterzähler zählte nicht, „Wir sind eine Gemeinschaft“ stand bei 21 Mitgliedern auf 0/10.

### Geändert
- **Oberfläche komplett neu** (880×620, dunkel, modern): abgerundete Flächen (`Media/round.tga` als 9-Teile-Textur), Schrift **Noto Sans** (`Media/font.ttf`, `font_medium.ttf`, Latin-Teilmenge, OFL 1.1, Lizenztext `Media/OFL-NotoSans.txt`) mit Rückfall auf `Fonts\ARIALN.TTF`; die Serifenschrift kam bisher von der Vorlage `GameFontNormal`. Schalter statt Häkchen, Tabs als Schaltflächen, Texte mit fester Breite (keine Überlappung mehr, zu lange Texte werden gekürzt), Mausrad blättert, **Fenstergröße** Klein/Normal/Groß (Einstellung `scale`).
- **Gildenruhm mit Kategorie-Baum** wie bei Blizzard: Gemeinsam (Gemeinschaft, Wirtschaft, Abenteuer) und Persönlich (Gemeinschaft, Klassen, Wirtschaft, Berufsfähigkeit, PvP, Abenteuer); je Kategorie Fortschritt n/m, Punkte und Fortschrittsbalken; leere Kategorien (Berufe, PvP, Dungeons/Raids) zeigen einen Hinweis. Neue Erfolge brauchen nur einen Katalogeintrag.
- **Gegner zählen nur mit Ruf oder Ehre:** Ein eigener Kill (`PARTY_KILL`) zählt nur, wenn innerhalb von 3 s (vor oder nach dem Kill) eine Ruf- oder Ehre-Meldung kommt. Fallen beide Events weg, zählen alle Kills (im Info-Reiter sichtbar).
- „Willkommen in der Gilde“ (5) und „Wir sind eine Gemeinschaft“ (10) zählen jetzt die **Gildengröße** aus dem Roster (gemeinsamer Erfolg). Bisher zählten nur über das Spiel eingeladene Mitglieder, die schon vorhandenen fehlten. Die eigenen Einladungen zählen im neuen persönlichen Erfolg **Anwerber** (5 Aufnahmen).
- „Erste Schritte“: Beschreibung angepasst („Gegner, die Ruf oder Ehre geben“).

### Behoben
- **Gegnerzähler:** `CombatLogGetCurrentEventInfo` fehlt im Forever-Client (Praxistest). Das Addon liest die Kampflog-Argumente jetzt direkt aus dem Event (Layout mit und ohne `hideCaster`) und nutzt die Funktion nur, wenn sie existiert.
- `/gh probe` gibt lange Listen in kurzen Zeilen aus (am Fensterrand abgeschnitten); neue Kampf-Diagnose (Ereignisse, Kills, Ruf/Ehre-Meldungen, gezählt) auch im Info-Reiter.

### Verifiziert (Nutzertest 2026-11-17)
- Gold besitzen (Kleingeld-Erfolg) und Gildenbank-Einzahlung funktionieren; Erfolgs-Symbole werden angezeigt.

### Tests
- `lua5.1 tests/test_addon.lua`: 298 Prüfungen bestanden (Lua 5.1, LuaJIT, 5.5), u. a. beide Kampflog-Layouts, Ruf/Ehre-Fenster (davor/danach/zu spät), Kategorie-Filter, Mausrad, Schrift-Rückfall, Fenstergröße.
- **Nicht verifiziert:** Darstellung der neuen Oberfläche, Schrift- und Textur-Laden (`round.tga`, `font*.ttf`), Kampflog-Argumentlayout, Ruf/Ehre-Events und Klassen-Symbole im echten Client; luacheck nicht ausgeführt.

## [0.4.0] – 2026-11-17 (Gildenruhm, neue Oberfläche) – Etappe 1

### Hinzugefügt
- **Nur mit Gilde:** Das Addon arbeitet ausschließlich, solange der Charakter in einer Gilde ist (Prüfung beim Login, bei `PLAYER_GUILD_UPDATE` und alle 5 s). Ohne Gilde: kein Scan, keine Zähler, kein Kampflog, kein Snapshot; `/gh scan` erklärt das.
- **Gildenruhm (Erfolge), lokal:** Katalog in `Achievements.lua` mit Stufen Leicht, Normal, Schwer, Episch, Legendär und **provisorischen** Punkten; Erfolge: Willkommen in der Gilde (5 Aufnahmen), Wir sind eine Gemeinschaft (10), Erste Schritte (100 Monster), Bank der Nr. 1 (100 Gold einzahlen), Goldhorter (1000 Gold sammeln), Meister aller Klassen (Level 25 mit jeder Klasse), Kleingeld/Erster Reichtum/Goldgräber (10/100/1000 Gold besitzen).
- **Zähler** (`Progress.lua`) je Charakter (GUID) in `GuildHorizonDB.progress`: Monster (PARTY_KILL), Gold gesammelt (nur Zunahmen) und Besitz-Maximum, bestätigte Gildenbank-Einzahlungen, aufgenommene Mitglieder (Einladung + Roster, einmal je Name), Klasse/Level. Alle wachsen nur. Mindeststufe `ns.ACH_MIN_LEVEL` (jetzt 1, zum Final-Release 60); `ns.PROGRESS_EPOCH` erhöhen setzt Zähler und Erfolge zurück.
- **Neue Oberfläche mit vier Reitern:** Übersicht, Gildenruhm (Liste mit Symbolen, Fortschrittsbalken, Stufenfarben, Klassenübersicht, Blättern), Einstellungen (Minimap, Erfolgs-Meldungen, Position sammeln, Notizen, **Position mit Gilden-Addons teilen** (Opt-in, aus), Gilden-Sync, Fensterposition zurücksetzen), Info (Verfügbarkeit der APIs, Befehle). Symbole sind Spiel-Icons per Pfad (Namen aus thewowdb.com/icons).
- `/gh ruhm`; `/gh status` zeigt den Fortschritt; `/gh probe` prüft zusätzlich Kampflog, Haken und Addon-Nachrichten (nur Existenz).
- Neue Einstellungen `notify`, `share_position`, `sync` (die letzten beiden wirken erst mit dem Gilden-Sync).

### Geändert
- Der Fortschritt steht **nicht** im Snapshot (Datenvertrag v1 unverändert); der Transport kommt mit Datenvertrag v2.
- Test-Werkzeuge: `tests/dump_ui.lua` (`TAB=1..4`) und `render_ui.py` zeigen pro Reiter nur sichtbare Elemente.

### Tests
- `lua5.1 tests/test_addon.lua`: 267 Prüfungen bestanden (Lua 5.1, LuaJIT, 5.5): Gilden-Regel, alle Zähler (inkl. Gegenproben), Mindeststufe, Epochen-Reset, Katalog, Reiter, Einstellungen.
- **Nicht verifiziert:** alle neuen APIs/Events/Haken und Symbol-Pfade im echten Client (siehe `docs/api-compatibility.md`, Checkliste 20–29); Darstellung; luacheck nicht ausgeführt.

## [0.3.2] – 2026-11-16

### Behoben
- Praxistest zu 0.3.1: Nach einer kurzen Sitzung (Einloggen, Abmelden ohne Roster-Event) stand wieder „Glorius“ statt „Glorius Gotteskeule“ in der Datei. Jetzt liest das Addon das Roster beim Abmelden einmal aus dem Client-Cache (ohne Serveranfrage).
- **Gildenmitglieder werden nur noch mit dem vollen Namen aus dem Roster gespeichert.** Lässt sich der Name nicht bestimmen, entsteht kein Snapshot (Grund `name-unvollstaendig`, in der Ampel „Voller Name nicht lesbar“), statt einen falschen Charakter hochzuladen.
- Nicht in einer Gilde: unverändert `UnitName` (der Nachname ist dort ohne Roster **nicht** ermittelbar; offen, siehe unten).

### Tests
- `tests/test_addon.lua`: 185 Prüfungen (Lua 5.1, LuaJIT, 5.5); zwei Tests an die neue Regel angepasst. **Nicht verifiziert:** echter Client; luacheck nicht ausgeführt.

## [0.3.1] – 2026-11-16

### Behoben
- **Snapshot ohne Nachnamen und Roster nach dem Abmelden:** Beim Abmelden (`PLAYER_LOGOUT`) wurde der Snapshot neu gebaut. War das Roster älter als 5 Minuten, fiel es weg, und der Name kam nur noch aus `UnitName` („Mila“ statt „Mila Kuhhnis“). Die Datei, die WoW beim Abmelden schreibt, enthielt dann einen Snapshot ohne Roster mit unvollständigem Namen; erst `/reload` (frisches Roster) schrieb alles korrekt. Jetzt:
  - Der volle Name wird einmal aus dem Roster gelernt (je GUID) und gemerkt; er fällt nie wieder auf `UnitName` zurück.
  - Bei Abmelden und fehlgeschlagenem Roster-Lesen wird ein vorhandener Snapshot **mit** Roster nicht überschrieben (`captured_at` bleibt ehrlich alt). Ein veraltetes Roster wird weiterhin nie als frisch exportiert.

### Tests
- `tests/test_addon.lua`: 182 Prüfungen bestanden (Lua 5.1, LuaJIT, Lua 5.5). **Nicht verifiziert:** Verhalten im echten Client (Ursache aus dem Code und der beobachteten Datei abgeleitet); luacheck nicht ausgeführt.

## [0.3.0] – 2026-11-15 (Ingame-GUI)

### Hinzugefügt
- **Ingame-Fenster** (`UI.lua`): Logo, Status-Ampel in Klartext, Charakter/Gilde/Roster/Position/Snapshot, Schaltflächen „Jetzt scannen“, „Status im Chat“, „Hilfe“, Datenschutz-Schalter (Position, öffentliche Notizen, Minimap-Symbol), Kurzanleitung; verschiebbar (Position wird gemerkt), `ESC` schließt, Aktualisierung nur solange sichtbar. Eigene Widgets ohne Blizzard-Vorlagen; lazy erzeugt, `pcall`-geschützt, Fallback auf Chat-Hilfe.
- **Minimap-Symbol** mit Logo (Linksklick Fenster, Rechtsklick scannen, ziehen = verschieben, Tooltip), `/gh minimap on|off`.
- **GuildHorizon-Logo** (aus `assets/img/logo_v1.png`, Hintergrundreste entfernt) als `Media/logo.tga` (256×256) und `logo_small.tga` (64×64), 32 Bit unkomprimiert (WoW kann nur TGA/BLP); `## IconTexture` in der `.toc` (Logo in der Addon-Liste).
- `/gh` ohne Argument öffnet jetzt das Fenster (vorher Hilfe), `/gh show|hide|toggle`.
- Test-Werkzeuge: Fake-Widget-Harness, `tests/dump_ui.lua` + `tests/render_ui.py` (Layout-Vorschau aus dem Mock).

### Tests
- `lua5.1 tests/test_addon.lua`: 177 Prüfungen bestanden (Lua 5.1, LuaJIT, Lua 5.5), darunter GUI-Öffnen, Ampel-Zustände, Schalter wirken auf Einstellungen/Snapshot, Buttons, Minimap-Symbol (Klick, Ziehen, Tooltip, ohne Minimap), UI-Fehler stören die Datenerfassung nicht, TGA-Header.
- **Nicht verifiziert:** Darstellung im echten Client (Texturpfad, Schrift, Skalierung, Minimap-Position), `TGA` im Forever-Client, luacheck nicht ausgeführt.

## [Unreleased]

### Doku
- README und Checkliste: **Nach dem Kopieren WoW komplett neu starten** – neue Addons werden nur beim Start des Clients erkannt (Praxistest: Addon wurde nie geladen, weil WoW seit Stunden lief; `AddOns.txt` enthielt es nicht, die Datei blieb `GuildHorizonDB = nil`). Kein Code geändert.

## [0.2.1] – 2026-11-15

### Behoben / Gehärtet
- Auslöser: Im ersten echten Lauf schrieb WoW nur `GuildHorizonDB = nil` – die Datenbank war beim Abmelden leer, die Ursache ließ sich ohne Fehlermeldung aus dem Spiel nicht bestimmen. Daher: Die DB-Tabelle wird beim `ADDON_LOADED` **sofort** zugewiesen (selbst bei späteren Fehlern wird eine Tabelle gespeichert), `math.randomseed`/`math.random` dürfen scheitern (Ersatz-Zufall), alle Event-, Ticker- und Slash-Handler sind `pcall`-geschützt.
- Fehler werden **sichtbar**: einmal im Chat („Fehler im Addon (…)“), in `GuildHorizonDB.meta.last_error` und bei `/gh status`.
- Beim Einloggen erscheint „GuildHorizon: v0.2.1 geladen – /gh help“, damit sofort erkennbar ist, ob das Addon läuft.

### Tests
- 124 Prüfungen bestanden (Lua 5.1, LuaJIT, Lua 5.5), darunter gesperrtes `math.random`, Fehler in InitDB/Eventhandler/Slash-Befehlen.
- **Ursache des leeren `nil` im echten Client weiter unbestätigt** – siehe Checkliste (Punkt 0).

## [0.2.0] – 2026-11-15 (Umbenennung)

### Geändert (BRUCHSTELLE)
- Neue Produktbezeichnung **GuildHorizon** („Your Guild. Connected.“). Technische Namen ändern sich mit: Addon-Ordner/-Name `WoWForever` → `GuildHorizon`, SavedVariable `WoWForeverDB` → `GuildHorizonDB` (Datei `GuildHorizon.lua`), Slash-Befehle `/wf`, `/wowforever` → `/gh`, `/guildhorizon`, Chat-Präfix. Das Repo `wow-stonefield-addon` behält vorerst seinen Namen.
- **Umstieg:** alten Ordner `WoWForever` aus `Interface/AddOns/` löschen, `GuildHorizon` hineinkopieren; die alte `WoWForever.lua` wird nicht übernommen (nie veröffentlicht).
- Die frühere Einträge unten nennen bewusst noch die alten Namen.

### Tests
- `lua5.1 tests/test_addon.lua`: 116 Prüfungen bestanden.

## [0.1.0] – 2026-11-15 (Phase 4)

### Hinzugefügt
- Echtes Addon statt Probe: Charakter-, Positions- und Gilden-Roster-Collector, Snapshot (`db_version` 1, ein aktueller Snapshot, steigende `revision`, `install_id`), Slash-Befehle `/wf status | scan | privacy | probe | help` (Alias `/wowforever`), Datenschutzschalter (Position, Notizen).
- Roster per fester, im Client verifizierter Indexposition (1, 2, 4, 6, 7, 9, 11, 17); **Index 8 (Offiziersnotiz) wird nie gelesen**. Roster nur aus der aktuellen Sitzung und ≤ 5 Min. alt; Limit 1000; UTF-8-sicheres Kürzen; Werte, die den Vertrag verletzen würden, entfallen.
- Drosselung: Roster-Anfrage ≥ 15 s, ungefragte `GUILD_ROSTER_UPDATE` ≥ 60 s, Auto-Refresh alle 5 Min., Fallback-Auslesen ohne Event nach 8 s. Unbekannte Events und fehlende APIs führen nicht zu Fehlern.
- Eigener Name wird per GUID aus dem Roster übernommen („Vorname Nachname“), falls `UnitName` kürzer ist.
- Migration von Probe-Daten (0.0.x); `/wf probe` für die verbleibenden API-Prüfungen im echten Client.
- Test-Harness mit Mock-WoW-Umgebung und SavedVariables-Serializer; erzeugte Datei wird im Companion-Repo als Kompatibilitäts-Fixture geprüft.

### Geändert
- `.toc`: Titel ohne „(Probe)“, neue Dateiliste; Checkliste und API-Doku auf Addon 0.1.0 aktualisiert.

### Tests
- `tests/test_addon.lua`: 116 Prüfungen bestanden unter **Lua 5.1**, LuaJIT und Lua 5.5 (Mock). Mutationsprobe (Notizindex auf Offiziersnotiz) lässt die Tests fehlschlagen.
- Ende-zu-Ende mit Mock-Ausgabe: Addon-Datei → Companion → API → MariaDB (Mitglieder, Notizen, Berufe `Alchi/Kräuter` → Alchemie + Kräuterkunde).
- **Nicht verifiziert:** alles im echten Client (siehe Checkliste), luacheck nicht ausgeführt.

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
