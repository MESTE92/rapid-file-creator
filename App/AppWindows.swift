import Cocoa
import RapidFileCore

/// Keeps track of the windows the app has on screen. The app comes forward for them, hands
/// the keyboard on when one closes, and gives the front back to Finder with the last one.
@MainActor
enum AppWindows {
    /// Messages lie above everything else, also above an open panel that appears later.
    static let messageLevel = NSWindow.Level(rawValue: NSWindow.Level.modalPanel.rawValue + 1)

    /// In the order of their last use, the latest one last. AppKit cannot be asked for it:
    /// its window lists leave out the panels of messages.
    private static var open: [NSWindow] = []
    private static var keyMonitor: Any?
    private static var useObserver: NSObjectProtocol?

    /// Unhides the app and brings it to the front.
    static func comeForward() {
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    static func opened(_ window: NSWindow) {
        ignoreHeldKeysInPanels()
        noteUse()
        open.removeAll { $0 === window }
        open.append(window)
    }

    static func closed(_ window: NSWindow) {
        open.removeAll { $0 === window }
        let openAtClose = open
        // Decided a moment later: the next window may open in the same turn.
        Task {
            if open.isEmpty {
                NSApp.hide(nil)
            } else {
                handOverKeyboard(from: window, openAtClose: openAtClose)
            }
        }
    }

    /// Return, Enter on the number pad, Esc, ⌘. or ⌘W: the keys that answer or close a window.
    static func isAnswer(_ event: NSEvent) -> Bool {
        [36, 76, 53].contains(event.keyCode)
            || event.modifierFlags.contains(.command)
                && ["w", "."].contains(event.charactersIgnoringModifiers)
    }

    /// AppKit does not always pass the keyboard on, for example not to a message.
    private static func handOverKeyboard(from closed: NSWindow, openAtClose: [NSWindow]) {
        let windows = open.map {
            KeyboardHandover.Window(
                id: ObjectIdentifier($0), level: $0.level.rawValue,
                isVisible: $0.isVisible && $0.isOnActiveSpace,
                isMessage: $0.level == messageLevel)
        }
        let next = KeyboardHandover.next(
            isActive: NSApp.isActive, key: NSApp.keyWindow.map(ObjectIdentifier.init),
            closed: ObjectIdentifier(closed), openAtClose: Set(openAtClose.map(ObjectIdentifier.init)),
            windows: windows)
        // Never activates the app: Finder may just be coming forward to show a new file.
        open.first { ObjectIdentifier($0) == next }?.makeKey()
    }

    /// A window that gets the keyboard moves to the end of the list.
    private static func noteUse() {
        guard useObserver == nil else { return }
        useObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main
        ) { notification in
            let used = (notification.object as? NSWindow).map(ObjectIdentifier.init)
            MainActor.assumeIsolated {
                guard let index = open.firstIndex(where: { ObjectIdentifier($0) == used }) else { return }
                open.append(open.remove(at: index))
            }
        }
    }

    /// Messages and naming windows filter held keys themselves; a folder panel cannot.
    private static func ignoreHeldKeysInPanels() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            event.isARepeat && event.window is NSSavePanel && isAnswer(event) ? nil : event
        }
    }
}
