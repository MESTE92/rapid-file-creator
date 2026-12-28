# Rapid File Creator

English | [Deutsch](README.de.md)

Rapid File Creator is a small Mac app. It lets you create a new file with a right click in Finder.

**Status:** in development. There is no release yet.

## Installation

Installation with Homebrew comes with version 1.0. Until then you can [build the app from source](#build-from-source).

## Switch it on

Open the app. The window "Set Up Rapid File Creator" shows two steps.

1. **Switch on the Finder extension.** Click "Open System Settings…" and switch on "Rapid File Creator".
2. **Grant a folder.** Click "Choose Folder…", choose a folder and click "Allow". Your home folder is the easiest choice. The window that opens already shows it, so you can just click "Allow".

Click "Done" when both steps are done. If you click "Later", the window comes back the next time you open the app.

You can find the switch again in System Settings under General > Login Items & Extensions, in the section for extensions. There, view by category. The app is listed in the row "File Providers", not "Finder"; the switch is in the window that this row opens. This is the place on macOS 27. It can be different on older versions. macOS 15.0 and 15.1 have no switch for Finder extensions: update to the latest version of macOS 15. The button "Open System Settings…" in the app's settings, pane "General", takes you there.

## Use

Right-click the free area of a folder window, the desktop, or one folder. Then choose "New File" and a file type.

- The file is created at once. It is called "New File" with the extension of the type, for example "New File.txt".
- In a folder window the new file is selected. Press Return to rename it. On the desktop, and when you right-click a folder, the file is only created.
- An existing file is never overwritten. If the name is taken, a number is added: "New File 2.txt".
- Some types have a fixed name, such as ".env". If such a file is already there, a message tells you and nothing is changed.

The menu also has these entries:

- **From Clipboard:** creates a file with the text you copied. A window shows the beginning of the text and lets you change the name. It works with text only. macOS may ask whether the app may read the clipboard.
- **Other Name…:** a window where you type any name with any extension. If the app knows the extension, the file gets the start content of that type.
- **Manage File Types…:** opens the settings.

"From Clipboard" suggests a free name, for example "New File 2.txt". A name that you type is never changed: if it is taken, the window tells you and you can type another one.

The app works in the background. Its icon appears in the Dock with the setup or settings window and stays until the last window of the app is closed. It starts by itself when you use the menu. To open its settings, open the app again.

## File types

Seven types are in the menu from the start: Text (.txt), Markdown (.md), Log (.log), YAML (.yaml), JSON (.json), .env and CSV (.csv).

More types are ready to be switched on: TOML, INI, Config (.conf), XML, Property List (.plist), .gitignore, Dockerfile, docker-compose.yml, Shell (.sh), Python, JavaScript, TypeScript, HTML, CSS, SQL and Swift.

In the settings, pane "File Types", you can:

- check the types that the menu shows,
- change their order by dragging,
- add your own types with the "+" button, with any extension or a fixed name,
- change the "Start content" of a type. Every new file of this type starts with it.

"Reset" brings back the original start content of a built-in type. The "−" button deletes a type that you added yourself. Both ask before they do it.

## Folders

The app creates files only in folders that you granted, and in everything inside them. The easiest way is to grant your home folder.

If you use the menu somewhere else, for example on a USB stick, the app first shows a window to choose a folder. It already shows the folder, so just click "Allow". Then the file is created.

The pane "Folders" lists the granted folders. You can add and remove folders there. Removing a folder does not delete any file.

## Good to know

- There is no "New File" menu in iCloud Drive, OneDrive, Google Drive and similar folders. This includes Desktop and Documents if iCloud syncs them. This is a limit of macOS and there is no way around it.
- In a list view that is full, only a narrow free strip below the last entry can be right-clicked.
- In column view, the preview of a selected file can take up the free area.
- The menu also appears in open and save dialogs of other apps.
- External drives may show another symbol in the Finder sidebar while the extension is on.
- Finder hides files whose names start with a dot, such as ".env". Press ⌘⇧. to show them. The app tells you this after creating such a file, until you click "Don’t Show Again".

## Privacy

- The app has no network access.
- It collects no usage data.
- It reads the clipboard only when you choose "From Clipboard".
- Websites and links from other apps cannot make it create files.

## Remove

1. Open the app and press ⌘Q.
2. Switch off "Rapid File Creator" in System Settings.
3. Move the app to the Trash.

The files you created stay. The app's settings and folder grants also stay on your Mac. If you want to delete them, choose Go > Go to Folder in Finder and delete:

- in `~/Library/Group Containers/`, the folder whose name ends in `.de.mst-labs.rapidfilecreator`,
- in `~/Library/Containers/`, the folders `de.mst-labs.rapidfilecreator` and `de.mst-labs.rapidfilecreator.finder`. Finder may show them under the name of the app,
- in `~/Library/Application Scripts/`, the folders whose names contain `de.mst-labs.rapidfilecreator`.

## Requirements

macOS 14 or newer. The app is tested on macOS 27 with an Apple chip. The build also supports macOS 14 to 26 and Intel Macs, but they are untested.

## Licence

[MIT](LICENSE)

## Build from source

You need Xcode (tested with Xcode 27.2), [XcodeGen](https://github.com/yonaskolb/XcodeGen), an Apple developer team for signing and an "Apple Development" certificate (Xcode > Settings > Accounts).

1. Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and enter your team ID as `DEVELOPMENT_TEAM`.
2. Run:

```bash
xcodegen generate && xcodebuild -project RapidFileCreator.xcodeproj -scheme RapidFileCreator -configuration Debug -derivedDataPath build/dd build
```

The app is then in `build/dd/Build/Products/Debug/`. It is best to move it to the Applications folder before you open it.

Tests: `swift test --package-path Core`
