# Rapid File Creator

## Zweck

Sehr kleine macOS-App mit Finder-Erweiterung: Rechtsklick in einem Ordner oder auf dem Schreibtisch, „Neue Datei“, Typ wählen, und die Datei ist da und markiert. Es gibt genau fünf Typen: txt, md, json, xml, yaml. Sie macht nur das: keine Einstellungen, keine Zwischenablage, keine eigenen Typen. Die frühere große Fassung liegt im Git-Zweig `version-1`.

## Technik

- Swift und AppKit, ab macOS 14, für Apple-Chips und Intel
- App (`App/AppDelegate.swift`): ohne Fenster und Dock-Symbol, hält die Ordnerfreigaben und legt die Dateien an
- Finder-Erweiterung (`Extension/FinderSync.swift`): zeigt nur das Menü und schreibt selbst keine Dateien. Sie legt einen Auftrag in den gemeinsamen Ordner und weckt die App mit `rapidfilecreator://wake`
- Kern (`Core/`): Swift-Paket ohne Oberfläche mit Dateitypen, Anlegen und Auftragsliste, mit automatischen Tests
- App-Kennung: `io.github.meste92.rapidfilecreator`

## Oberfläche

Nur das Finder-Menü, ein Hinweis beim Öffnen der App und die Ordnerfrage von macOS. Deutsch und Englisch. Bewusst schlank halten: neue Funktionen nur auf ausdrücklichen Wunsch.

## Befehle

Einmalig zum Signieren: `Config/Local.xcconfig.example` nach `Config/Local.xcconfig` kopieren und dort `DEVELOPMENT_TEAM` eintragen. Ohne Team schlägt der Bau beim Signieren fehl. Die Datei wird nicht committet.

```bash
# Testen
swift test --package-path Core

# Bauen (erzeugt vorher das Xcode-Projekt aus project.yml)
xcodegen generate && xcodebuild -project RapidFileCreator.xcodeproj -scheme RapidFileCreator -configuration Debug -derivedDataPath build/dd build
```

## Ablage

- `documents/github/` darf veröffentlicht werden.
- `documents/privat/` und `CLAUDE.local.md` bleiben lokal: nicht committen und nicht in veröffentlichte Dateien übernehmen.
- `.env` enthält echte Werte und wird nie gelesen oder committet. Neue Variablen ohne Wert in `.env.example` eintragen.
- `graphify-out/` bleibt lokal und wird nicht committet.

## Konventionen

- Git: Jedes Vorhaben auf einem eigenen Branch von `dev` mit englischem Namen (`feature/…`, `fix/…`). Funktioniert es, in `dev` mergen. In `main` wird nur `dev` gemergt.
- Nie eine vorhandene Datei überschreiben.
- App und Erweiterung laufen in der Sandbox, damit dieselbe App für Homebrew und App Store taugt.
- Nur die eigene Erweiterung darf Dateien anlegen lassen. Anfragen anderer Apps oder von Webseiten ignorieren.
- Kein Netzwerkzugriff, keine Nutzungsdaten.
- Im Finder-Menü steht „Neue Datei“, der Homebrew- und Repo-Name ist `rapid-file-creator`.
- Lizenz: MIT.

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

Rules:
- When graphify-out/graph.json exists, run `graphify query "<question>"` before your first grep, search or source-file read for a codebase question, and put this rule in every subagent prompt that explores code. Read raw files only for lines the graph or an earlier read already located. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. When the answer is under a Markdown heading, `graphify section "<heading>"` prints that section's text, so the .md need not be opened. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.
