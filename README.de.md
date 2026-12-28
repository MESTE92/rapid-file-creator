# Rapid File Creator

[English](README.md) | Deutsch

Rapid File Creator ist eine kleine Mac-App. Damit legst du im Finder per Rechtsklick eine neue Datei an.

**Status:** in Entwicklung. Es gibt noch keine fertige Version.

## Installation

Die Installation über Homebrew kommt mit Version 1.0. Bis dahin kannst du [die App aus dem Quellcode bauen](#aus-dem-quellcode-bauen).

## Einschalten

Öffne die App. Das Fenster „Rapid File Creator einrichten“ zeigt zwei Schritte.

1. **Finder-Erweiterung einschalten.** Klicke auf „Systemeinstellungen öffnen …“ und schalte „Rapid File Creator“ ein.
2. **Ordner freigeben.** Klicke auf „Ordner auswählen …“, wähle einen Ordner und klicke auf „Erlauben“. Am einfachsten ist dein Benutzerordner. Das Fenster, das sich öffnet, zeigt ihn schon, du kannst also einfach auf „Erlauben“ klicken.

Klicke auf „Fertig“, wenn beide Schritte erledigt sind. Wenn du auf „Später“ klickst, kommt das Fenster beim nächsten Öffnen der App wieder.

Den Schalter findest du später in den Systemeinstellungen unter Allgemein > Anmeldeobjekte & Erweiterungen, im Abschnitt für Erweiterungen. Wähle dort die Ansicht „Nach Kategorie“. Die App steht in der Zeile „Dateianbieter“, nicht „Finder“; der Schalter ist in dem Fenster, das diese Zeile öffnet. Das ist der Ort unter macOS 27. Unter älteren Versionen kann er woanders sein. macOS 15.0 und 15.1 haben keinen Schalter für Finder-Erweiterungen: Aktualisiere auf die neueste Version von macOS 15. Der Knopf „Systemeinstellungen öffnen …“ in den Einstellungen der App, Bereich „Allgemein“, führt dich dorthin.

## Benutzen

Klicke mit der rechten Maustaste auf eine freie Stelle in einem Ordnerfenster, auf den Schreibtisch oder auf einen Ordner. Wähle dann „Neue Datei“ und einen Dateityp.

- Die Datei entsteht sofort. Sie heißt „Neue Datei“ mit der Endung des Typs, zum Beispiel „Neue Datei.txt“.
- In einem Ordnerfenster ist die neue Datei danach markiert. Mit der Eingabetaste benennst du sie um. Auf dem Schreibtisch und beim Rechtsklick auf einen Ordner wird die Datei nur angelegt.
- Eine vorhandene Datei wird nie überschrieben. Ist der Name vergeben, wird eine Zahl angehängt: „Neue Datei 2.txt“.
- Manche Typen haben einen festen Namen, zum Beispiel „.env“. Gibt es so eine Datei schon, sagt dir das eine Meldung und nichts wird verändert.

Das Menü hat außerdem diese Einträge:

- **Aus Zwischenablage:** legt eine Datei mit dem Text an, den du kopiert hast. Ein Fenster zeigt den Anfang des Textes, den Namen kannst du ändern. Es geht nur mit Text. macOS fragt vielleicht, ob die App die Zwischenablage lesen darf.
- **Anderer Name …:** ein Fenster, in das du einen beliebigen Namen mit beliebiger Endung tippst. Kennt die App die Endung, bekommt die Datei den Startinhalt dieses Typs.
- **Dateitypen verwalten …:** öffnet die Einstellungen.

„Aus Zwischenablage“ schlägt einen freien Namen vor, zum Beispiel „Neue Datei 2.txt“. Einen Namen, den du eintippst, ändert die App nicht: Ist er vergeben, sagt dir das Fenster das und du kannst einen anderen eingeben.

Die App arbeitet im Hintergrund. Ihr Symbol erscheint im Dock mit dem Einrichtungs- oder Einstellungsfenster und bleibt, bis das letzte Fenster der App geschlossen ist. Sie startet von selbst, wenn du das Menü benutzt. Die Einstellungen öffnest du, indem du die App noch einmal öffnest.

## Dateitypen

Sieben Typen stehen von Anfang an im Menü: Text (.txt), Markdown (.md), Log (.log), YAML (.yaml), JSON (.json), .env und CSV (.csv).

Weitere Typen kannst du einschalten: TOML, INI, Config (.conf), XML, Property List (.plist), .gitignore, Dockerfile, docker-compose.yml, Shell (.sh), Python, JavaScript, TypeScript, HTML, CSS, SQL und Swift.

In den Einstellungen, Bereich „Dateitypen“, kannst du:

- die Typen anhaken, die im Menü stehen sollen,
- ihre Reihenfolge durch Ziehen ändern,
- mit „+“ eigene Typen anlegen, mit beliebiger Endung oder mit festem Namen,
- den „Startinhalt“ eines Typs ändern. Er steht in jeder neuen Datei dieses Typs.

„Zurücksetzen“ holt bei einem mitgelieferten Typ den ursprünglichen Startinhalt zurück. Mit „−“ löschst du einen Typ, den du selbst angelegt hast. Beide fragen vorher nach.

## Ordner

Die App legt nur in Ordnern Dateien an, die du freigegeben hast, und in allem darin. Am einfachsten gibst du deinen Benutzerordner frei.

Benutzt du das Menü anderswo, zum Beispiel auf einem USB-Stick, zeigt die App zuerst ein Fenster zur Ordnerwahl. Es zeigt den Ordner schon, du musst nur auf „Erlauben“ klicken. Dann wird die Datei angelegt.

Der Bereich „Ordner“ zeigt die freigegebenen Ordner. Dort kannst du Ordner hinzufügen und entfernen. Beim Entfernen wird keine Datei gelöscht.

## Gut zu wissen

- In iCloud Drive, OneDrive, Google Drive und ähnlichen Ordnern gibt es das Menü „Neue Datei“ nicht. Das gilt auch für Schreibtisch und Dokumente, wenn iCloud sie synchronisiert. Das ist eine Grenze von macOS, dafür gibt es keine Abhilfe.
- In einer vollen Listendarstellung bleibt nur ein schmaler freier Streifen unter dem letzten Eintrag für den Rechtsklick.
- In der Spaltendarstellung kann die Vorschau einer markierten Datei die freie Stelle belegen.
- Das Menü erscheint auch in Öffnen- und Sichern-Dialogen anderer Apps.
- Externe Laufwerke haben in der Seitenleiste des Finders vielleicht ein anderes Symbol, solange die Erweiterung eingeschaltet ist.
- Der Finder blendet Dateien mit Punkt am Anfang aus, zum Beispiel „.env“. Mit ⌘⇧. machst du sie sichtbar. Die App sagt dir das nach dem Anlegen so einer Datei, bis du auf „Nicht mehr anzeigen“ klickst.

## Datenschutz

- Die App hat keinen Netzwerkzugriff.
- Sie erhebt keine Nutzungsdaten.
- Sie liest die Zwischenablage nur, wenn du „Aus Zwischenablage“ wählst.
- Webseiten und Links aus anderen Apps können sie keine Dateien anlegen lassen.

## Entfernen

1. Öffne die App und drücke ⌘Q.
2. Schalte „Rapid File Creator“ in den Systemeinstellungen aus.
3. Lege die App in den Papierkorb.

Deine angelegten Dateien bleiben. Auch die Einstellungen und Ordnerfreigaben der App bleiben auf deinem Mac. Willst du sie löschen, wähle im Finder „Gehe zu“ > „Gehe zum Ordner“ und lösche:

- in `~/Library/Group Containers/` den Ordner, dessen Name auf `.de.mst-labs.rapidfilecreator` endet,
- in `~/Library/Containers/` die Ordner `de.mst-labs.rapidfilecreator` und `de.mst-labs.rapidfilecreator.finder`. Der Finder zeigt sie vielleicht unter dem Namen der App,
- in `~/Library/Application Scripts/` die Ordner, deren Name `de.mst-labs.rapidfilecreator` enthält.

## Voraussetzungen

macOS 14 oder neuer. Getestet ist die App unter macOS 27 auf einem Mac mit Apple-Chip. Der Bau unterstützt auch macOS 14 bis 26 und Intel-Macs, diese sind aber ungetestet.

## Lizenz

[MIT](LICENSE)

## Aus dem Quellcode bauen

Du brauchst Xcode (getestet mit Xcode 27.2), [XcodeGen](https://github.com/yonaskolb/XcodeGen), ein Apple-Entwicklerteam zum Signieren und ein Zertifikat „Apple Development“ (Xcode > Settings > Accounts).

1. Kopiere `Config/Local.xcconfig.example` nach `Config/Local.xcconfig` und trage deine Team-ID als `DEVELOPMENT_TEAM` ein.
2. Führe aus:

```bash
xcodegen generate && xcodebuild -project RapidFileCreator.xcodeproj -scheme RapidFileCreator -configuration Debug -derivedDataPath build/dd build
```

Die App liegt danach in `build/dd/Build/Products/Debug/`. Am besten verschiebst du sie in den Programme-Ordner, bevor du sie öffnest.

Tests: `swift test --package-path Core`
