import Cocoa

/// Keeps count of the windows the app has on screen. The app comes forward for them, and
/// gives the front back to Finder when the last one is gone.
@MainActor
enum AppWindows {
    /// Messages lie above everything else, also above an open panel that appears later.
    static let messageLevel = NSWindow.Level(rawValue: NSWindow.Level.modalPanel.rawValue + 1)

    private static var open: Set<ObjectIdentifier> = []

    /// Unhides the app and brings it to the front.
    static func comeForward() {
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    static func opened(_ window: NSWindow) {
        open.insert(ObjectIdentifier(window))
    }

    static func closed(_ window: NSWindow) {
        open.remove(ObjectIdentifier(window))
        // Decided a moment later: the next window may open in the same turn.
        Task {
            if open.isEmpty {
                NSApp.hide(nil)
            }
        }
    }
}
