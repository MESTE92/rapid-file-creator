import Cocoa
import RapidFileCore

/// Keeps track of the windows the app has on screen. The app comes forward for them, hands
/// the keyboard on when one closes, and gives the front back to Finder with the last one.
@MainActor
enum AppWindows {
    /// Messages lie above the app's other windows, except a folder panel that appears later.
    static let messageLevel = NSWindow.Level(rawValue: NSWindow.Level.modalPanel.rawValue + 1)
    /// A folder panel that opens or is raised lies above messages, as it has the keyboard then.
    /// Its level differs from theirs, by which `KeyboardHandover` knows messages.
    static let panelLevel = NSWindow.Level(rawValue: messageLevel.rawValue + 1)

    /// In the order of their last use, the latest one last. AppKit cannot be asked for it:
    /// its window lists leave out the panels of messages.
    private static var open: [NSWindow] = []
    private static var keyMonitor: Any?
    private static var useObserver: NSObjectProtocol?
    private static var windowObservers: [NSObjectProtocol] = []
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
        watchKeysAndWindows()
        noteUse()
        open.removeAll { $0 === window }
        open.append(window)
    }

    /// All open windows to the front, the one used last with the keyboard.
    static func bringForward() {
        let windows = open
        comeForward()
        windows.forEach { $0.orderFront(nil) }
        windows.last?.makeKeyAndOrderFront(nil)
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
        [36, 76].contains(event.keyCode) || isCancel(event)
    }

    /// Esc, ⌘. or ⌘W, also as a non-Latin keyboard layout produces them with ⌘.
    private static func isCancel(_ event: NSEvent) -> Bool {
        if event.keyCode == 53 { return true }
        guard event.modifierFlags.contains(.command) else { return false }
        let keys: [String?] = [
            event.charactersIgnoringModifiers, event.characters(byApplyingModifiers: .command),
        ]
        return keys.contains { $0 == "w" || $0 == "." }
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

    /// A window that gets the keyboard moves to the end of the list. A message or naming window
    /// also comes above a waiting folder panel; the settings stay below it, at their normal level.
    private static func noteUse() {
        guard useObserver == nil else { return }
        useObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main
        ) { notification in
            let used = (notification.object as? NSWindow).map(ObjectIdentifier.init)
            MainActor.assumeIsolated {
                guard let index = open.firstIndex(where: { ObjectIdentifier($0) == used }) else { return }
                let window = open.remove(at: index)
                open.append(window)
                guard !(window is NSSavePanel) else { return }
                for case let panel as NSSavePanel in open {
                    panel.level = .floating
                }
                // Does not change the key window, so this is not observed again.
                window.orderFront(nil)
            }
        }
    }

    /// Drops keys still held from a window that was closed, in every window and in sheets.
    /// Messages and naming windows drop more of them; a folder panel cannot do that itself.
    /// Also lets the app quit while a sheet is open.
    private static func watchKeysAndWindows() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { event in
            drops(event) ? nil : event
        }
        let center = NotificationCenter.default
        // Sheets and windows such as "About" are not tracked, but a key held on one must not
        // reach the window below.
        windowObservers = [NSWindow.didEndSheetNotification, NSWindow.willCloseNotification].map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { notification in
                let window = notification.object as? NSWindow
                MainActor.assumeIsolated {
                    // Not for the helper windows that come and go while the user types.
                    if name == NSWindow.willCloseNotification && window?.styleMask.contains(.titled) != true {
                        return
                    }
                    heldKeys.windowClosed()
                }
            }
        }
        // A sheet holds back ⌘Q unless told otherwise; quitting only loses what was typed in it.
        windowObservers.append(
            center.addObserver(forName: NSWindow.willBeginSheetNotification, object: nil, queue: .main) {
                notification in
                let parent = notification.object as? NSWindow
                MainActor.assumeIsolated {
                    // The sheet is attached only after this notification.
                    _ = Task { parent?.attachedSheet?.preventsApplicationTerminationWhenModal = false }
                }
            })
    }

    private static func drops(_ event: NSEvent) -> Bool {
        if event.type == .keyUp {
            return heldKeys.drops(.up, isAnswer: isAnswerRelease(event))
        }
        let isAnswer = isAnswer(event)
        if heldKeys.drops(
            event.isARepeat ? .repeated : .down, isAnswer: isAnswer, isCancel: isCancel(event))
        {
            return true
        }
        return event.isARepeat && event.window is NSSavePanel && isAnswer
    }
}
