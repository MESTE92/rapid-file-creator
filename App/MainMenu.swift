import Cocoa

/// The app has no menu bar, but AppKit finds the usual key commands only through a main
/// menu. Without it ⌘V would do nothing in a text field.
@MainActor
enum MainMenu {
    /// With a Dock icon the app also needs the commands to quit and hide it. Without one they
    /// are left out, so that ⌘Q in a naming window does not end the app.
    static func make(forDockApp: Bool) -> NSMenu {
        let main = NSMenu()
        // The first menu is always the application menu.
        main.addItem(submenu("", forDockApp ? applicationItems() : []))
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
        if forDockApp {
            let window = submenu(
                String(localized: "Window"),
                [
                    item(String(localized: "Minimize"), #selector(NSWindow.performMiniaturize(_:)), "m"),
                    item(String(localized: "Zoom"), #selector(NSWindow.performZoom(_:)), ""),
                    .separator(),
                    item(
                        String(localized: "Bring All to Front"),
                        #selector(NSApplication.arrangeInFront(_:)), ""),
                ])
            main.addItem(window)
            NSApp.windowsMenu = window.submenu
        }
        return main
    }

    private static func applicationItems() -> [NSMenuItem] {
        let others = item(
            String(localized: "Hide Others"), #selector(NSApplication.hideOtherApplications(_:)), "h")
        others.keyEquivalentModifierMask = [.command, .option]
        return [
            item(
                String(localized: "About Rapid File Creator"),
                #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""),
            .separator(),
            item(String(localized: "Settings …"), #selector(AppDelegate.showSettings(_:)), ","),
            .separator(),
            item(String(localized: "Hide Rapid File Creator"), #selector(NSApplication.hide(_:)), "h"),
            others,
            item(String(localized: "Show All"), #selector(NSApplication.unhideAllApplications(_:)), ""),
            .separator(),
            item(String(localized: "Quit Rapid File Creator"), #selector(NSApplication.terminate(_:)), "q"),
        ]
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
