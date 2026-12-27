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
    private static var sheetObserver: NSObjectProtocol?
    private static var heldKeys = HeldKeys()
    /// Called when the last open window has been closed and none followed it.
    static var lastClosed: (() -> Void)?

    static var hasOpenWindows: Bool { !open.isEmpty }

    /// Unhides the app and brings it to the front.
    static func comeForward() {
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    static func opened(_ window: NSWindow) {
        ignoreHeldKeys()
        noteUse()
        open.removeAll { $0 === window }
        open.append(window)
    }

    static func closed(_ window: NSWindow) {
        open.removeAll { $0 === window }
        heldKeys.windowClosed()
        let openAtClose = open
        // Decided a moment later: the next window may open in the same turn.
        Task {
            if open.isEmpty {
                lastClosed?()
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

    /// The release of such a key; ⌘ may have been let go before the letter.
    private static func isAnswerRelease(_ event: NSEvent) -> Bool {
        [36, 76, 53].contains(event.keyCode) || ["w", "."].contains(event.charactersIgnoringModifiers)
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

    /// Drops keys still held from a window that was closed, in every window and in sheets.
    /// Messages and naming windows drop more of them; a folder panel cannot do that itself.
    private static func ignoreHeldKeys() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { event in
            drops(event) ? nil : event
        }
        // Sheets are not tracked, but a key held on one must not reach the window below.
        sheetObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didEndSheetNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { heldKeys.windowClosed() }
        }
    }

    private static func drops(_ event: NSEvent) -> Bool {
        if event.type == .keyUp {
            return heldKeys.drops(.up, isAnswer: isAnswerRelease(event))
        }
        let isAnswer = isAnswer(event)
        if heldKeys.drops(event.isARepeat ? .repeated : .down, isAnswer: isAnswer) { return true }
        return event.isARepeat && event.window is NSSavePanel && isAnswer
    }
}
