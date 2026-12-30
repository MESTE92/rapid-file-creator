# Rapid File Creator

English | [Deutsch](README.de.md)

A very small Mac app that adds "New File" to the right-click menu of Finder. It creates an empty file and selects it, nothing else.

## Install

```bash
brew trust --cask MESTE92/tap/rapid-file-creator
brew install --cask MESTE92/tap/rapid-file-creator
```

The first line is needed because Homebrew installs from third-party taps only after you trust them. If your Homebrew does not know `brew trust`, leave it out.

Requires macOS 14 or newer.

## Switch it on

1. Open the app once and click "Finder Extensions …".
2. Switch on "Rapid File Creator" in System Settings.

On macOS 27 the switch is under General > Login Items & Extensions, in the row "File Providers".

If "New File" does not appear in Finder afterwards, restart Finder: hold the Option key, right-click the Finder icon in the Dock and choose "Relaunch".

## Use

Right-click the free area of a folder window, the desktop, or a folder. Choose "New File" and a type:

| Type | The new file contains |
|---|---|
| Text (.txt) | nothing |
| Markdown (.md) | nothing |
| JSON (.json) | `{}` |
| XML (.xml) | the XML declaration and an empty `<root/>` |
| YAML (.yaml) | nothing |

- The file is called "New File" with the extension of the type. If the name is taken, a number is added. An existing file is never overwritten.
- In a folder window the new file is selected: press Return to rename it.
- The first time, the app asks whether it may create files in your home folder. Click "Allow". On another drive it asks once for that drive.

## Limits

- There is no "New File" menu in iCloud Drive, OneDrive, Google Drive and similar synced folders. This is a limit of macOS.
- On the desktop, and when you right-click a folder, the file is created but not selected.

## Privacy

The app has no network access and collects no usage data.

## Remove

```bash
brew uninstall --zap --cask rapid-file-creator
```

The files you created stay. Without `--zap` the app's folder permissions also stay on your Mac.

## Licence

[MIT](LICENSE). To build the app yourself, see [build.md](documents/github/build.md).
