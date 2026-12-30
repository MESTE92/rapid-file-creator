# Rapid File Creator

[English](README.md) | Deutsch

Eine sehr kleine Mac-App, die das Rechtsklick-Menü im Finder um „Neue Datei“ ergänzt. Sie legt eine leere Datei an und markiert sie, sonst nichts.

## Installieren

```bash
brew install --cask mst-labs/tap/rapid-file-creator
```

Voraussetzung ist macOS 14 oder neuer.

## Einschalten

1. Öffne die App einmal und klicke auf „Finder-Erweiterungen …“.
2. Schalte in den Systemeinstellungen „Rapid File Creator“ ein.

Unter macOS 27 liegt der Schalter unter Allgemein > Anmeldeobjekte & Erweiterungen, in der Zeile „Dateianbieter“.

## Benutzen

Klicke mit der rechten Maustaste auf die freie Fläche eines Ordnerfensters, auf den Schreibtisch oder auf einen Ordner. Wähle „Neue Datei“ und einen Typ:

| Typ | Die neue Datei enthält |
|---|---|
| Text (.txt) | nichts |
| Markdown (.md) | nichts |
| JSON (.json) | `{}` |
| XML (.xml) | die XML-Kopfzeile und ein leeres `<root/>` |
| YAML (.yaml) | nichts |

- Die Datei heißt „Neue Datei“ mit der Endung des Typs. Ist der Name vergeben, kommt eine Zahl dazu. Eine vorhandene Datei wird nie überschrieben.
- In einem Ordnerfenster ist die neue Datei markiert: Mit der Eingabetaste benennst du sie um.
- Beim ersten Mal fragt die App, ob sie in deinem Benutzerordner Dateien anlegen darf. Klicke auf „Erlauben“. Auf einem anderen Laufwerk fragt sie einmal für dieses Laufwerk.

## Grenzen

- In iCloud Drive, OneDrive, Google Drive und ähnlichen synchronisierten Ordnern gibt es kein Menü „Neue Datei“. Das ist eine Grenze von macOS.
- Auf dem Schreibtisch und beim Rechtsklick auf einen Ordner wird die Datei angelegt, aber nicht markiert.

## Datenschutz

Die App hat keinen Netzwerkzugriff und sammelt keine Nutzungsdaten.

## Entfernen

```bash
brew uninstall --zap --cask rapid-file-creator
```

Die angelegten Dateien bleiben. Ohne `--zap` bleiben auch die Ordnerfreigaben der App auf deinem Mac.

## Lizenz

[MIT](LICENSE). Wie du die App selbst baust, steht in [build.md](documents/github/build.md).
