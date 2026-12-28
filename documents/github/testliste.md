# Testliste vor jeder Veröffentlichung

Ein Mensch geht die Liste vor jeder neuen Version durch. Jeder Schritt hat ein Kästchen und beschreibt, was passieren muss. Weicht etwas ab, den Schritt nicht abhaken und das Beobachtete notieren.

**Vorbereitung**

- Die App testen, die ausgeliefert wird. Nur die Abschnitte 1 bis 9 dürfen auch mit einem eigenen Bau geprüft werden.
- Einen leeren Testordner anlegen. Nie in Ordnern mit wichtigen Dateien testen.
- Bereitlegen: zwei USB-Sticks (einer mit FAT32 oder exFAT, beide mit demselben Namen umbenennbar), ein Netzlaufwerk, ein fast volles Laufwerk oder ein kleines Disk-Image.
- Zum erneuten Prüfen des Einrichtungsfensters gibt es im Debug-Bau die Startoption `--show-onboarding` (App vorher beenden, dann `open "<Pfad zur App>" --args --show-onboarding`). Sie ersetzt den echten ersten Start in Abschnitt 1 nicht.

## 1. Echter erster Start

Auf einem Mac oder mit einem Benutzerkonto, auf dem die App noch nie war.

- [ ] 1.1 App öffnen. Muss: Das Fenster „Rapid File Creator einrichten“ erscheint, Schritt 1 ist offen. Vorher lag noch keine `settings.json` der App auf dem Mac.
- [ ] 1.2 „Systemeinstellungen öffnen …“ klicken oder Return drücken. Muss: Die Systemeinstellungen zeigen die Stelle, an der sich die Erweiterung einschalten lässt.
- [ ] 1.3 Erweiterung einschalten, Fenster sichtbar lassen. Muss: Schritt 1 wird innerhalb von etwa einer Sekunde abgehakt.
- [ ] 1.4 „Ordner auswählen …“. Muss: Das Auswahlfenster zeigt den Benutzerordner. „Abbrechen“ ändert nichts.
- [ ] 1.5 „Später“ klicken (Schritt 2 ist noch offen), dann die App noch einmal öffnen. Muss: Die Einrichtung kommt wieder, Schritt 1 ist abgehakt, Schritt 2 offen.
- [ ] 1.6 „Ordner auswählen …“, dann „Erlauben“. Muss: Schritt 2 ist abgehakt, „Fertig“ ist blau, macOS fragt nichts Weiteres.
- [ ] 1.7 „Fertig“, Mac neu starten, App öffnen. Muss: Die Einstellungen erscheinen, nicht mehr die Einrichtung.

## 2. Menü an allen Orten

- [ ] 2.1 Rechtsklick auf die freie Stelle in einem Ordner. Muss: „Neue Datei“ mit den eingeschalteten Typen, „Aus Zwischenablage“, „Anderer Name …“, „Dateitypen verwalten …“, in dieser Reihenfolge mit zwei Trennlinien.
- [ ] 2.2 Rechtsklick auf den Schreibtisch. Muss: Dasselbe Menü. Die Datei entsteht, es öffnet sich kein zusätzliches Fenster.
- [ ] 2.3 Rechtsklick auf genau einen markierten Ordner. Muss: Die Datei entsteht in diesem Ordner.
- [ ] 2.4 Rechtsklick auf eine Datei und auf zwei markierte Ordner. Muss: Kein „Neue Datei“.
- [ ] 2.5 Rechtsklick auf die freie Stelle eines USB-Sticks. Muss: Das Menü ist da.
- [ ] 2.6 In Symbol-, Listen- und Spaltendarstellung je eine Datei anlegen. Muss: Im Ordnerfenster ist die neue Datei markiert, Return benennt um, kein neues Fenster.
- [ ] 2.7 Öffnen-Dialog einer anderen App, Rechtsklick. Muss: Das Menü erscheint, die Datei entsteht.
- [ ] 2.8 In iCloud Drive. Muss: Kein Menü (bekannte Grenze), nichts stürzt ab.
- [ ] 2.9 „Dateitypen verwalten …“, auch wenn die App noch nicht läuft. Muss: Die Einstellungen öffnen sich im Bereich „Dateitypen“, kein Auswahlfenster, keine Datei.

## 3. Dateien anlegen

- [ ] 3.1 In einem neuen, leeren Ordner jeden Typ anlegen, der von Anfang an eingeschaltet ist. Muss: richtiger Name, `json` enthält `{}`, der Finder bleibt vorn. Ausnahme `.env`: Der Hinweis dazu holt die App nach vorn.
- [ ] 3.2 In einem neuen, leeren Ordner denselben Typ dreimal anlegen. Muss: „Neue Datei.txt“, „Neue Datei 2.txt“, „Neue Datei 3.txt“, die erste bleibt unverändert.
- [ ] 3.3 In einem neuen, leeren Ordner `.env` anlegen, etwas hineinschreiben, `.env` noch einmal anlegen. Muss: Meldung, dass es die Datei schon gibt, Inhalt unverändert.
- [ ] 3.4 Einen neuen, leeren Ordner anlegen. Im Terminal in diesen Ordner wechseln (`cd ` tippen, den Ordner in das Terminal-Fenster ziehen, Return). Dort `touch "neue datei.txt"` (klein geschrieben) und `ln -s fehlt "Neue Datei.md"` (Verknüpfung ins Leere) ausführen. Dann in diesem Ordner im Menü „Text“ und „Markdown“ wählen. Muss: Es entstehen „Neue Datei 2.txt“ und „Neue Datei 2.md“. Die beiden vorhandenen Einträge bleiben unverändert, eine Datei „fehlt“ entsteht nicht.
- [ ] 3.5 Hinweis nach `.env`. Muss: Er nennt ⌘⇧. ; „Nicht mehr anzeigen“ schaltet ihn ab.
- [ ] 3.6 In den Einstellungen den Typ „Shell (.sh)“ einschalten und in einem neuen, leeren Ordner anlegen. Im Terminal in den Ordner wechseln, mit `echo "echo ok" >> "Neue Datei.sh"` eine Zeile ergänzen und dann `./"Neue Datei.sh"` ausführen. Muss: Es erscheint `ok`, ohne weitere Schritte.
- [ ] 3.7 Zeit messen. Muss: unter 1 Sekunde vom Klick bis zur Datei.
- [ ] 3.8 Mac neu starten, erste Datei anlegen. Muss: Erweiterung noch eingeschaltet, Freigabe noch gültig, höchstens 3 Sekunden, danach unter 1 Sekunde.
- [ ] 3.9 Im Terminal `open rapidfilecreator://wake` aufrufen. Muss: Es entsteht keine Datei und kein Fenster.

## 4. Namensfenster

- [ ] 4.1 „Anderer Name …“. Muss: Fenster ist vorn und hat die Tastatur; `notizen.md` und Return legt an.
- [ ] 4.2 Vorhandenen Namen eingeben. Muss: Meldung im Fenster, die Eingabe bleibt, nichts wird überschrieben.
- [ ] 4.3 `a/b`, `a:b`, leeres Feld. Muss: verständlicher Grund bzw. „Anlegen“ grau.
- [ ] 4.4 In einem neuen, leeren Ordner „Aus Zwischenablage“ mit kopiertem Text. Muss: Vorschau, Vorschlag „Neue Datei.txt“, Inhalt der Datei gleich dem kopierten Text.
- [ ] 4.5 „Aus Zwischenablage“ mit einem Bild bzw. leerer Zwischenablage. Muss: Hinweis, „Anlegen“ grau.
- [ ] 4.6 Fragt macOS nach dem Zugriff auf die Zwischenablage, einmal ablehnen. Muss: Das Fenster erklärt, wo man es ändert.
- [ ] 4.7 Esc und ⌘W in beiden Fenstern. Muss: Fenster zu, keine Datei, der Finder ist vorn.
- [ ] 4.8 Zwei Fenster nacheinander öffnen. Muss: beide sichtbar und versetzt.

## 5. Namen und Sonderfälle

- [ ] 5.1 Ordner mit Umlauten, Leerzeichen, `%` und Emoji im Namen. Muss: Die Datei landet im richtigen Ordner.
- [ ] 5.2 Dateinamen mit Umlauten, Leerzeichen, `%` und Emoji über „Anderer Name …“. Muss: genau dieser Name.
- [ ] 5.3 Den Typ „Config (.conf)“ einschalten und einen eigenen Typ mit der Eingabe `tar.gz` anlegen; außerdem bei einem neuen Typ `.conf` eintippen (Muss dabei: Hinweis, dass er schon in der Liste steht). Dann beide Typen in einem neuen, leeren Ordner im Menü wählen. Muss: „Neue Datei.conf“ und „Neue Datei.tar.gz“, keine doppelten Punkte.
- [ ] 5.4 Schreibgeschützter Ordner. Muss: verständliche Meldung, keine Datei.
- [ ] 5.5 Volles Laufwerk mit einem Typ, der Startinhalt hat. Muss: verständliche Meldung, keine halbe Datei.
- [ ] 5.6 Ordner umbenennen oder löschen, während das Menü offen ist. Im Terminal in den Testordner wechseln, `mkdir probe` ausführen und `probe` im Finder öffnen. Dann `sleep 5; mv probe probe-neu` mit Return starten, sofort auf die freie Stelle im Fenster rechtsklicken, 5 Sekunden warten und „Text“ wählen. Muss: eine Meldung und keine Datei, oder die Datei liegt in `probe-neu`. Sie entsteht nirgends sonst, und es entsteht kein neuer Ordner `probe`. Danach dasselbe mit einem neuen Ordner `probe2` und `sleep 5; rmdir probe2`. Muss: eine Meldung oder gar nichts, keine Datei, `probe2` entsteht nicht neu.

Für 5.7 und 5.8 die ausgelieferte App oder ein Testkonto benutzen. Die Einstellungsdatei `settings.json` liegt in `~/Library/Group Containers/`, in dem Ordner, dessen Name auf `.de.mst-labs.rapidfilecreator` endet. Vor beiden Schritten eine Sicherungskopie der Datei an einem anderen Ort ablegen und sie danach zurücklegen. Die App beenden heißt hier: App öffnen und ⌘Q drücken.

- [ ] 5.7 Beschädigte Einstellungsdatei: App beenden. Den ganzen Inhalt von `settings.json` durch das Wort `kaputt` ersetzen und sichern. Im Finder-Menü eine Datei anlegen, dann die App öffnen. Muss: Das Menü zeigt die Standardtypen, die Datei entsteht, beim Öffnen erscheint das Einrichtungsfenster (seine Schritte können schon abgehakt sein), und neben `settings.json` liegt `settings.broken.json` mit dem Inhalt `kaputt`. Danach App beenden und erst dann die Sicherungskopie zurücklegen.
- [ ] 5.8 Nicht lesbare Einstellungsdatei: App beenden. Im Terminal in den Ordner mit `settings.json` wechseln und `chmod 000 settings.json` ausführen. Im Finder-Menü eine Datei anlegen, dann die App öffnen. Muss: Das Menü zeigt die Standardtypen, die Datei entsteht, die Einstellungen zeigen „Die Einstellungen können nicht gelesen werden und lassen sich deshalb hier nicht ändern.“ Danach App beenden und `chmod 644 settings.json` ausführen. Muss: Der Inhalt der Datei ist unverändert.

## 6. Ordnerfreigaben und Laufwerke

- [ ] 6.1 Datei in einem Ordner anlegen, den keine Freigabe abdeckt, auch nicht die für den Benutzerordner (zum Beispiel auf einem Stick). Muss: Auswahlfenster; „Erlauben“ legt die Datei an, „Abbrechen“ legt nichts an.
- [ ] 6.2 Im Auswahlfenster einen Ordner wählen, der das Ziel nicht enthält. Muss: Meldung, keine Datei.
- [ ] 6.3 Freigabe im Bereich „Ordner“ mit „−“ entfernen. Muss: Keine Datei wird gelöscht. Deckt keine andere Freigabe den Ort ab (auch nicht die für den Benutzerordner), wird beim nächsten Anlegen gefragt.
- [ ] 6.4 Stick freigeben, auswerfen. Muss: „Zurzeit nicht erreichbar“, lässt sich entfernen. Wieder einstecken: ohne neue Frage nutzbar.
- [ ] 6.5 Zwei Laufwerke mit demselben Namen nacheinander freigeben. Muss: Beide bleiben erhalten, „−“ beim einen entfernt nicht das andere. Auch beide gleichzeitig einstecken.
- [ ] 6.6 FAT32- oder exFAT-Stick. Muss: Anlegen, Hochzählen und Freigabe wie oben.
- [ ] 6.7 Netzlaufwerk: Datei mit Umlauten im Namen und im Ordner anlegen, ein zweites Mal. Muss: Menü da, richtiger Name, Hochzählen, nichts überschrieben.
- [ ] 6.8 Laufwerk während des offenen Namensfensters abziehen. Muss: Meldung, kein Absturz.

## 7. Einstellungen

- [ ] 7.1 Typ an- und abhaken, verschieben (Ziehen und Kontextmenü). Muss: Das Menü im Finder folgt. „Nach oben“ in der ersten und „Nach unten“ in der letzten Zeile sind grau.
- [ ] 7.2 Eigenen Typ anlegen, ändern, löschen. Muss: Löschen fragt nach.
- [ ] 7.3 Bezeichnung leeren und das Feld verlassen. Muss: Die vorherige Bezeichnung steht wieder da.
- [ ] 7.4 Startinhalt mit `"` und `--` eingeben, sofort eine Datei anlegen. Muss: Zeichen unverändert, Inhalt gleich.
- [ ] 7.5 „Zurücksetzen“ bei einem geänderten mitgelieferten Typ. Muss: fragt nach, stellt wieder her.
- [ ] 7.6 ⌘Q bei offenem Blatt „Neuer Dateityp“. Muss: Die App endet.

## 8. Fenster und Tastatur

- [ ] 8.1 Return auf „OK“ einer Meldung 2 Sekunden halten, während darunter ein Auswahlfenster oder Namensfenster liegt. Muss: Nur die Meldung schließt sich.
- [ ] 8.2 Return auf „Erlauben“ und auf den blauen Knopf der Einrichtung halten. Muss: Es wird nichts Weiteres ausgelöst, kein zweites Auswahlfenster.
- [ ] 8.3 ⌘W und Esc halten. Muss: Immer nur ein Fenster schließt sich.
- [ ] 8.4 Einstellungen öffnen, dazu ein Namensfenster, Einstellungen schließen. Muss: Das Namensfenster bleibt, das Dock-Symbol auch, bis das letzte Fenster zu ist.
- [ ] 8.5 Klick auf das Dock-Symbol bei offenen Fenstern. Muss: Sie kommen nach vorn, nichts Neues öffnet sich.
- [ ] 8.6 Nur mit der Tastatur: Einrichtung, Einstellungen und beide Namensfenster bedienen. Muss: alles Nötige erreichbar, auch mit „Tastaturnavigation“ in den Systemeinstellungen.
- [ ] 8.7 VoiceOver: Menü im Finder, Einrichtung (Schritte „erledigt“ und „noch offen“, nicht „ausgewählt“), Typenliste mit „Nach oben“ und „Nach unten“, Knöpfe „+“ und „−“, Namensfenster mit Fehlermeldung. Muss: alles wird verständlich vorgelesen.

## 9. Aussehen und Sprachen

- [ ] 9.1 Alle Fenster im hellen und im dunklen Erscheinungsbild. Muss: alles lesbar, nichts abgeschnitten.
- [ ] 9.2 App-Symbol im Finder, im Dock, in „Über“, in Meldungen und in der Liste der Erweiterungen, hell und dunkel. Muss: überall das blaue Blatt mit Plus.
- [ ] 9.3 Laufwerkssymbol in der Seitenleiste, auf normalem und auf Retina-Bildschirm, hell, dunkel und in der ausgewählten Zeile. Muss: graues Laufwerkszeichen (unter älteren macOS-Versionen notieren, was erscheint).
- [ ] 9.4 Deutsch: alle Fenster und das Menü. Muss: nichts Englisches.
- [ ] 9.5 Systemsprache Englisch. Muss: nichts Deutsches, die neue Datei heißt „New File.txt“.
- [ ] 9.6 Eine dritte Sprache als Systemsprache. Muss: Englisch.

## 10. Ausgelieferte App: Installieren, Aktualisieren, Entfernen

- [ ] 10.1 Über Homebrew installieren. Muss: App liegt unter „Programme“.
- [ ] 10.2 Zum ersten Mal öffnen. Muss: keine Warnung vor einem unbekannten Entwickler, höchstens die übliche Rückfrage zu Apps aus dem Internet.
- [ ] 10.3 Von der vorigen Version aktualisieren. Muss: Einstellungen, eigene Typen und Freigaben bleiben, die Erweiterung bleibt eingeschaltet, das Menü zeigt den neuen Stand.
- [ ] 10.4 Entfernen wie in der README beschrieben. Muss: Kein „Neue Datei“ mehr im Menü, angelegte Dateien bleiben.
- [ ] 10.5 Netzwerkzugriff prüfen (zum Beispiel mit der Aktivitätsanzeige). Muss: keiner.

## Ergebnis

Während der Entwicklung wurde nur macOS 27.2 auf einem Mac mit Apple-Chip getestet.

| macOS | Chip | Datum | Ergebnis |
|---|---|---|---|
| 27.2 | Apple |  |  |
| 14 | Apple |  | ungetestet |
| 14 | Intel |  | ungetestet |
| 15 | Apple |  | ungetestet |
| 15 | Intel |  | ungetestet |
| 26 | Apple |  | ungetestet |
| 26 | Intel |  | ungetestet |
