# Testliste vor jeder Veröffentlichung

Ein Mensch geht die Liste vor jeder neuen Version durch. Weicht etwas ab, den Schritt nicht abhaken und das Beobachtete notieren.

**Vorbereitung:** Die App testen, die ausgeliefert wird. Vorher alle anderen Kopien der App vom Mac entfernen. In einem leeren Testordner testen. Einen USB-Stick bereitlegen.

## 1. Erster Start

Auf einem Mac oder mit einem Benutzerkonto, auf dem die App noch nie war.

- [ ] 1.1 App öffnen. Muss: Ein Hinweis nennt die Finder-Erweiterung, mit den Knöpfen „OK“, „Finder-Erweiterungen …“ und „Beenden“.
- [ ] 1.2 „Finder-Erweiterungen …“. Muss: Die Systemeinstellungen zeigen die Stelle, an der sich die Erweiterung einschalten lässt.
- [ ] 1.3 Erweiterung einschalten, im Finder „Neue Datei“ > „Text (.txt)“. Muss: Ein Fenster zeigt den Benutzerordner. Nach „Erlauben“ ist die Datei da.
- [ ] 1.4 Noch eine Datei in einem anderen Ordner des Benutzerordners. Muss: keine Frage mehr.

## 2. Menü und Dateien

- [ ] 2.1 Rechtsklick auf die freie Stelle in einem Ordner. Muss: „Neue Datei“ mit genau fünf Einträgen: Text (.txt), Markdown (.md), JSON (.json), XML (.xml), YAML (.yaml).
- [ ] 2.2 Jeden Typ einmal anlegen. Muss: Die Datei heißt „Neue Datei“ mit der Endung, ist im Fenster markiert und lässt sich mit der Eingabetaste umbenennen. JSON enthält `{}`, XML die Kopfzeile und `<root/>`, die anderen sind leer.
- [ ] 2.3 Denselben Typ noch zweimal. Muss: „Neue Datei 2“ und „Neue Datei 3“, die erste Datei ist unverändert.
- [ ] 2.4 Rechtsklick auf den Schreibtisch. Muss: Die Datei entsteht, es öffnet sich kein zusätzliches Fenster.
- [ ] 2.5 Rechtsklick auf genau einen markierten Ordner. Muss: Die Datei entsteht in diesem Ordner.
- [ ] 2.6 Rechtsklick auf eine Datei und auf zwei markierte Ordner. Muss: kein „Neue Datei“.
- [ ] 2.7 Im Öffnen-Fenster einer anderen App (zum Beispiel TextEdit) eine Datei anlegen. Muss: Die Datei entsteht, es öffnet sich kein Finder-Fenster.
- [ ] 2.8 Fünfmal schnell hintereinander anlegen. Muss: genau fünf Dateien.

## 3. Laufwerke und Fehler

- [ ] 3.1 Auf dem USB-Stick anlegen. Muss: einmal die Frage für das Laufwerk, danach die Datei. Beim zweiten Mal keine Frage.
- [ ] 3.2 Die Frage mit „Abbrechen“ beantworten. Muss: keine Datei, keine Meldung.
- [ ] 3.3 In einem schreibgeschützten Ordner anlegen. Muss: Meldung „Es wurde keine Datei angelegt“ mit Grund.
- [ ] 3.4 Im Terminal `open rapidfilecreator://wake` ausführen. Muss: Es passiert nichts.

## 4. Dauerbetrieb

- [ ] 4.1 Mac neu starten, ohne die App zu öffnen eine Datei anlegen. Muss: Die Datei ist nach höchstens 3 Sekunden da.
- [ ] 4.2 App öffnen, „Beenden“, danach wieder eine Datei anlegen. Muss: Die App startet von selbst, kein Fenster, kein Symbol im Dock.
- [ ] 4.3 Oberfläche einmal auf Englisch prüfen: Menü „New File“, Datei „New File.txt“.

## 5. Ungetestet, wenn nicht eigens geprüft

macOS 14 bis 26, Intel-Macs, Netzlaufwerke.
