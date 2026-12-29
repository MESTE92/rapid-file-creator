# Rapid File Creator

[English](README.md) | Deutsch

Rapid File Creator ist eine sehr kleine Mac-App. Sie ergänzt das Rechtsklick-Menü im Finder um „Neue Datei“. Sie legt eine leere Datei an, sonst nichts.

**Stand:** in Entwicklung. Es gibt noch keine Veröffentlichung.

## Installation

Die Installation mit Homebrew kommt mit Version 1.0. Bis dahin kannst du die App [selbst bauen](#selbst-bauen).

## Einschalten

1. Öffne die App einmal. Es erscheint ein Hinweis. Klicke auf „Finder-Erweiterungen …“.
2. Schalte in den Systemeinstellungen „Rapid File Creator“ ein.

Den Schalter findest du später wieder in den Systemeinstellungen unter Allgemein > Anmeldeobjekte & Erweiterungen, im Abschnitt für Erweiterungen. Wähle dort die Ansicht nach Kategorie. Die App steht in der Zeile „Dateianbieter“, nicht bei „Finder“; der Schalter ist in dem Fenster, das diese Zeile öffnet. So ist es unter macOS 27. Unter älteren Versionen kann die Stelle anders sein. macOS 15.0 und 15.1 haben keinen Schalter für Finder-Erweiterungen: Aktualisiere auf die neueste Version von macOS 15.

## Benutzen

Klicke mit der rechten Maustaste auf die freie Fläche eines Ordnerfensters, auf den Schreibtisch oder auf einen Ordner. Wähle „Neue Datei“ und einen von fünf Typen:

| Typ | Die neue Datei enthält |
|---|---|
| Text (.txt) | nichts |
| Markdown (.md) | nichts |
| JSON (.json) | `{}` |
| XML (.xml) | die XML-Kopfzeile und ein leeres `<root/>` |
| YAML (.yaml) | nichts |

- Die Datei ist sofort da. Sie heißt „Neue Datei“ mit der Endung des Typs, zum Beispiel „Neue Datei.txt“.
- In einem Ordnerfenster ist die neue Datei markiert. Mit der Eingabetaste benennst du sie um. Auf dem Schreibtisch und beim Rechtsklick auf einen Ordner wird die Datei nur angelegt.
- Eine vorhandene Datei wird nie überschrieben. Ist der Name vergeben, kommt eine Zahl dazu: „Neue Datei 2.txt“.

Beim ersten Mal fragt die App, ob sie Dateien anlegen darf. Das Fenster zeigt schon deinen Benutzerordner, klicke einfach auf „Erlauben“. Danach fragt sie für keinen Ordner in deinem Benutzerordner mehr. Auf einem anderen Laufwerk, zum Beispiel einem USB-Stick, fragt sie einmal für dieses Laufwerk.

Es gibt keine Einstellungen. Die App arbeitet im Hintergrund ohne Symbol im Dock und startet von selbst, wenn du das Menü benutzt.

## Gut zu wissen

- In iCloud Drive, OneDrive, Google Drive und ähnlichen Ordnern gibt es kein Menü „Neue Datei“. Das gilt auch für Schreibtisch und Dokumente, wenn iCloud sie synchronisiert. Das ist eine Grenze von macOS, die sich nicht umgehen lässt.
- In einer vollen Listenansicht lässt sich nur ein schmaler freier Streifen unter dem letzten Eintrag anklicken.
- In der Spaltenansicht kann die Vorschau einer markierten Datei die freie Fläche belegen.
- Das Menü erscheint auch in den Öffnen- und Sichern-Fenstern anderer Apps.
- Externe Laufwerke können in der Seitenleiste des Finders ein anderes Symbol zeigen, solange die Erweiterung eingeschaltet ist.

## Datenschutz

- Die App hat keinen Netzwerkzugriff.
- Sie sammelt keine Nutzungsdaten.
- Webseiten und Links aus anderen Apps können sie nicht dazu bringen, Dateien anzulegen.

## Entfernen

1. Öffne die App und klicke auf „Beenden“.
2. Schalte „Rapid File Creator“ in den Systemeinstellungen aus.
3. Lege die App in den Papierkorb.

Die angelegten Dateien bleiben. Auch die Ordnerfreigaben der App bleiben auf deinem Mac. Wenn du sie löschen willst, wähle im Finder Gehe zu > Gehe zum Ordner und lösche:

- in `~/Library/Group Containers/` den Ordner, dessen Name auf `.de.mst-labs.rapidfilecreator` endet,
- in `~/Library/Containers/` die Ordner `de.mst-labs.rapidfilecreator` und `de.mst-labs.rapidfilecreator.finder`. Der Finder zeigt sie eventuell unter dem Namen der App,
- in `~/Library/Application Scripts/` die Ordner, deren Name `de.mst-labs.rapidfilecreator` enthält.

## Voraussetzungen

macOS 14 oder neuer. Getestet ist die App unter macOS 27 mit Apple-Chip. Der Bau unterstützt auch macOS 14 bis 26 und Intel-Macs, sie sind aber ungetestet.

## Lizenz

[MIT](LICENSE)

## Selbst bauen

Du brauchst Xcode (getestet mit Xcode 27.2), [XcodeGen](https://github.com/yonaskolb/XcodeGen), ein Apple-Entwicklerteam zum Signieren und ein Zertifikat „Apple Development“ (Xcode > Settings > Accounts).

1. Kopiere `Config/Local.xcconfig.example` nach `Config/Local.xcconfig` und trage dort deine Team-ID als `DEVELOPMENT_TEAM` ein.
2. Führe aus:

```bash
xcodegen generate && xcodebuild -project RapidFileCreator.xcodeproj -scheme RapidFileCreator -configuration Debug -derivedDataPath build/dd build
```

Die App liegt danach in `build/dd/Build/Products/Debug/`. Verschiebe sie am besten in den Ordner „Programme“, bevor du sie öffnest.

Tests: `swift test --package-path Core`
