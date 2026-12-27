import Cocoa

/// Shows short messages without a modal session, so that new requests are still taken from
/// the queue while a message is on screen.
@MainActor
final class MessagePresenter: NSObject {
    private var alerts: [NSAlert] = []

    func show(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        let button = alert.addButton(withTitle: String(localized: "OK"))
        button.target = self
        button.action = #selector(dismiss(_:))
        alerts.append(alert)
        alert.layout()
        alert.window.level = AppWindows.messageLevel
        alert.window.hidesOnDeactivate = false
        alert.window.center()
        AppWindows.opened(alert.window)
        AppWindows.comeForward()
        alert.window.makeKeyAndOrderFront(nil)
    }

    @objc private func dismiss(_ sender: NSButton) {
        guard let index = alerts.firstIndex(where: { $0.window == sender.window }) else { return }
        let window = alerts.remove(at: index).window
        window.orderOut(nil)
        AppWindows.closed(window)
    }
}
