import Cocoa

/// The app has no menu bar, but AppKit finds the usual key commands only through a main
/// menu. Without it ⌘V would do nothing in a text field.
@MainActor
enum MainMenu {
    static func make() -> NSMenu {
        let main = NSMenu()
        // The first menu is always the application menu.
        main.addItem(submenu("", []))
        main.addItem(
            submenu(
                String(localized: "File"),
                [item(String(localized: "Close Window"), #selector(AppDelegate.closeWindow(_:)), "w")]))

        let redo = item(String(localized: "Redo"), Selector(("redo:")), "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        main.addItem(
            submenu(
                String(localized: "Edit"),
                [
                    item(String(localized: "Undo"), Selector(("undo:")), "z"),
                    redo,
                    .separator(),
                    item(String(localized: "Cut"), #selector(NSText.cut(_:)), "x"),
                    item(String(localized: "Copy"), #selector(NSText.copy(_:)), "c"),
                    item(String(localized: "Paste"), #selector(NSText.paste(_:)), "v"),
                    item(String(localized: "Select All"), #selector(NSText.selectAll(_:)), "a"),
                ]))
        return main
    }

    // No target: the action goes to whatever has the keyboard focus.
    private static func item(_ title: String, _ action: Selector, _ key: String) -> NSMenuItem {
        NSMenuItem(title: title, action: action, keyEquivalent: key)
    }

    private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let menu = NSMenu(title: title)
        items.forEach(menu.addItem)
        let root = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        root.submenu = menu
        return root
    }
}
