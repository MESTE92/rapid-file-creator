import RapidFileCore
import SwiftUI

/// Opens the naming windows. They are not modal, so further requests are still handled.
@MainActor
final class DialogPresenter: NSObject, NSWindowDelegate {
    private static let cascade: CGFloat = 24

    private var windows: [NSWindow] = []

    func show(_ model: FileDialogModel, title: String) {
        let window = Self.makeWindow(model, title: title)
        window.delegate = self
        window.center()
        if let visible = (windows.last?.screen ?? window.screen ?? NSScreen.main)?.visibleFrame {
            window.setFrameOrigin(
                WindowCascade.origin(
                    after: windows.last?.frame.origin, start: window.frame.origin,
                    size: window.frame.size, visible: visible, step: Self.cascade))
        }
        windows.append(window)
        AppWindows.opened(window)
        AppWindows.comeForward()
        window.makeKeyAndOrderFront(nil)
        // Only now, so that the clipboard is never read without a visible window.
        model.readText(from: .general)
    }

    static func makeWindow(_ model: FileDialogModel, title: String) -> NSWindow {
        let controller = NSHostingController(rootView: FileDialogView(model: model))
        // The window grows when a message or the preview appears.
        controller.sizingOptions = .preferredContentSize
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable]
        window.title = title
        // Above the Finder windows, below messages.
        window.level = .floating
        window.hidesOnDeactivate = false
        window.isReleasedWhenClosed = false
        window.layoutIfNeeded()
        model.close = { [weak window] in window?.close() }
        return window
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        windows.removeAll { $0 === window }
        AppWindows.closed(window)
    }
}
