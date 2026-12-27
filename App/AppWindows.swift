import Cocoa
import RapidFileCore

/// Keeps track of the windows the app has on screen. The app comes forward for them, hands
/// the keyboard on when one closes, and gives the front back to Finder with the last one.
@MainActor
enum AppWindows {
    /// Messages lie above everything else, also above an open panel that appears later.
    static let messageLevel = NSWindow.Level(rawValue: NSWindow.Level.modalPanel.rawValue + 1)

    private static var open: [ObjectIdentifier: NSWindow] = [:]
    private static var keyMonitor: Any?

    /// Unhides the app and brings it to the front.
    static func comeForward() {
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    static func opened(_ window: NSWindow) {
        ignoreHeldKeysInPanels()
        open[ObjectIdentifier(window)] = window
    }

    static func closed(_ window: NSWindow) {
        open[ObjectIdentifier(window)] = nil
        // Decided a moment later: the next window may open in the same turn.
        Task {
            if open.isEmpty {
                NSApp.hide(nil)
            } else {
                handOverKeyboard(from: window)
            }
        }
    }

    /// Return, Enter on the number pad, Esc or ⌘W: the keys that answer or close a window.
    static func isAnswer(_ event: NSEvent) -> Bool {
        [36, 76, 53].contains(event.keyCode)
            || event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "w"
    }

    /// AppKit does not always pass the keyboard on, for example not to a message.
    private static func handOverKeyboard(from closed: NSWindow) {
        // Only this app's windows on the current space, front to back. Panels are included.
        let ordered = (NSWindow.windowNumbers(options: []) ?? [])
            .compactMap { NSApp.window(withWindowNumber: $0.intValue) }
        let next = KeyboardHandover.next(
            isActive: NSApp.isActive, key: NSApp.keyWindow.map(ObjectIdentifier.init),
            closed: ObjectIdentifier(closed), frontToBack: ordered.map(ObjectIdentifier.init),
            open: Set(open.keys))
        // Never activates the app: Finder may just be coming forward to show a new file.
        next.flatMap { open[$0] }?.makeKey()
    }

    /// Messages and naming windows filter held keys themselves; a folder panel cannot.
    private static func ignoreHeldKeysInPanels() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            event.isARepeat && event.window is NSSavePanel && isAnswer(event) ? nil : event
        }
    }
}
