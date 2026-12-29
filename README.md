# Rapid File Creator

English | [Deutsch](README.de.md)

Rapid File Creator is a very small Mac app. It adds "New File" to the right-click menu of Finder. It creates an empty file, and nothing else.

**Status:** in development. There is no release yet.

## Installation

Installation with Homebrew comes with version 1.0. Until then you can [build the app from source](#build-from-source).

## Switch it on

1. Open the app once. A note appears. Click "Finder Extensions …".
2. Switch on "Rapid File Creator" in System Settings.

You can find the switch again in System Settings under General > Login Items & Extensions, in the section for extensions. There, view by category. The app is listed in the row "File Providers", not "Finder"; the switch is in the window that this row opens. This is the place on macOS 27. It can be different on older versions. macOS 15.0 and 15.1 have no switch for Finder extensions: update to the latest version of macOS 15.

## Use

Right-click the free area of a folder window, the desktop, or one folder. Choose "New File" and one of five types:

| Type | The new file contains |
|---|---|
| Text (.txt) | nothing |
| Markdown (.md) | nothing |
| JSON (.json) | `{}` |
| XML (.xml) | the XML declaration and an empty `<root/>` |
| YAML (.yaml) | nothing |

- The file is created at once. It is called "New File" with the extension of the type, for example "New File.txt".
- In a folder window the new file is selected. Press Return to rename it. On the desktop, and when you right-click a folder, the file is only created.
- An existing file is never overwritten. If the name is taken, a number is added: "New File 2.txt".

The first time, the app asks whether it may create files. The window already shows your home folder, so just click "Allow". After that it does not ask again for any folder in your home folder. On another drive, for example a USB stick, it asks once for that drive.

There are no settings. The app works in the background without a Dock icon and starts by itself when you use the menu.

## Good to know

- There is no "New File" menu in iCloud Drive, OneDrive, Google Drive and similar folders. This includes Desktop and Documents if iCloud syncs them. This is a limit of macOS and there is no way around it.
- In a list view that is full, only a narrow free strip below the last entry can be right-clicked.
- In column view, the preview of a selected file can take up the free area.
- The menu also appears in open and save dialogs of other apps.
- External drives may show another symbol in the Finder sidebar while the extension is on.

## Privacy

- The app has no network access.
- It collects no usage data.
- Websites and links from other apps cannot make it create files.

## Remove

1. Open the app and click "Quit".
2. Switch off "Rapid File Creator" in System Settings.
3. Move the app to the Trash.

The files you created stay. The app's folder grants also stay on your Mac. If you want to delete them, choose Go > Go to Folder in Finder and delete:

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
