import Cocoa
import RapidFileCore

/// Shows short messages without a modal session, so that new requests are still taken from
/// the queue while a message is on screen.
@MainActor
final class MessagePresenter: NSObject {
    private static let cascade: CGFloat = 24

    private var alerts: [(alert: NSAlert, action: (() -> Void)?)] = []

    private var keyMonitor: Any?

    /// "OK" is the default, also chosen by Esc and ⌘W; `button` adds a second one that also runs `action`.
    func show(_ title: String, _ text: String, button extra: String? = nil, action: (() -> Void)? = nil) {
        if keyMonitor == nil {
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                return self.filter(event)
            }
        }
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        let button = alert.addButton(withTitle: String(localized: "OK"))
        button.target = self
        button.action = #selector(dismiss(_:))
        if let extra {
            let second = alert.addButton(withTitle: extra)
            second.target = self
            second.action = #selector(dismiss(_:))
        }
        let previous = alerts.last?.alert.window
        alerts.append((alert, action))
        alert.layout()
        alert.window.level = AppWindows.messageLevel
        alert.window.hidesOnDeactivate = false
        place(alert.window, over: previous)
        AppWindows.opened(alert.window)
        AppWindows.comeForward()
        alert.window.makeKeyAndOrderFront(nil)
    }

    /// Centered, or visibly apart from the message opened last.
    private func place(_ window: NSWindow, over previous: NSWindow?) {
        window.center()
        guard let previous, let screen = previous.screen ?? window.screen ?? NSScreen.main else { return }
        window.setFrameTopLeftPoint(
            WindowCascade.topLeft(
                over: previous.frame, size: window.frame.size, visible: screen.visibleFrame,
                step: Self.cascade))
    }

    private func filter(_ event: NSEvent) -> NSEvent? {
        guard let alert = alerts.first(where: { $0.alert.window == event.window })?.alert else { return event }
        // A key still held from the window before must not answer a message unread.
        if event.isARepeat { return nil }
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        let isClose = modifiers == .command && event.charactersIgnoringModifiers == "w"
        let isEscape = event.keyCode == 53
        guard isEscape || isClose else { return event }
        alert.buttons.first?.performClick(nil)
        return nil
    }

    @objc private func dismiss(_ sender: NSButton) {
        guard let index = alerts.firstIndex(where: { $0.alert.window == sender.window }) else { return }
        let (alert, action) = alerts.remove(at: index)
        // First, so that a message the action shows is not closed with this one.
        let chosen = alert.buttons.firstIndex(of: sender) == 1
        alert.window.orderOut(nil)
        if chosen { action?() }
        AppWindows.closed(alert.window)
    }
}
