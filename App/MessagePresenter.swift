import Cocoa

/// Shows short messages without a modal session, so that new requests are still taken from
/// the queue while a message is on screen.
@MainActor
final class MessagePresenter: NSObject {
    private var alerts: [NSAlert] = []

    var isShowingMessage: Bool { !alerts.isEmpty }

    /// Unhides the app and brings it to the front.
    static func comeForward() {
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func show(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        let button = alert.addButton(withTitle: String(localized: "OK"))
        button.target = self
        button.action = #selector(dismiss(_:))
        alerts.append(alert)
        alert.layout()
        alert.window.level = .floating
        alert.window.hidesOnDeactivate = false
        alert.window.center()
        Self.comeForward()
        alert.window.makeKeyAndOrderFront(nil)
    }

    @objc private func dismiss(_ sender: NSButton) {
        guard let index = alerts.firstIndex(where: { $0.window == sender.window }) else { return }
        alerts.remove(at: index).window.orderOut(nil)
        // Hiding would also hide an open panel that is still waiting for an answer.
        if alerts.isEmpty && !NSApp.windows.contains(where: { $0 is NSOpenPanel && $0.isVisible }) {
            NSApp.hide(nil)
        }
    }
}
