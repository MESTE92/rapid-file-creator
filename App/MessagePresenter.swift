import Cocoa

/// Shows short messages without a modal session, so that new requests are still taken from
/// the queue while a message is on screen.
@MainActor
final class MessagePresenter: NSObject {
    private var alerts: [(alert: NSAlert, action: (() -> Void)?)] = []

    /// "OK" is the default; `button` adds a second one that also runs `action`.
    func show(_ title: String, _ text: String, button extra: String? = nil, action: (() -> Void)? = nil) {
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
        alerts.append((alert, action))
        alert.layout()
        alert.window.level = AppWindows.messageLevel
        alert.window.hidesOnDeactivate = false
        alert.window.center()
        AppWindows.opened(alert.window)
        AppWindows.comeForward()
        alert.window.makeKeyAndOrderFront(nil)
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
