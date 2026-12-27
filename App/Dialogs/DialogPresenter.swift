import RapidFileCore
import SwiftUI

/// Opens the naming windows. They are not modal, so further requests are still handled.
@MainActor
final class DialogPresenter: NSObject, NSWindowDelegate {
    private static let cascade: CGFloat = 24
    /// Height kept free below a clipboard window: its preview appears after it is placed.
    private static let previewRoom: CGFloat = 300

    private var windows: [NSWindow] = []
    private var keyMonitor: Any?

    func show(_ model: FileDialogModel, title: String) {
        ignoreHeldKeys()
        let window = Self.makeWindow(model, title: title)
        if case .unread = model.content {
            place(window, keepingFree: Self.previewRoom)
        } else {
            place(window, keepingFree: 0)
        }
        AppWindows.opened(window)
        AppWindows.comeForward()
        window.makeKeyAndOrderFront(nil)
        // Only now, so that the clipboard is never read without a visible window.
        model.readText(from: .general)
    }

    /// Puts a new window next to the one opened last, completely on that screen.
    private func place(_ window: NSWindow, keepingFree room: CGFloat) {
        window.delegate = self
        window.center()
        let previous = windows.last
        windows.append(window)
        guard let screen = previous?.screen ?? window.screen ?? NSScreen.main else { return }
        move(
            window, after: previous.map(Self.topLeft(of:)), start: Self.topLeft(of: window),
            keepingFree: room, on: screen)
    }

    private func move(
        _ window: NSWindow, after previous: CGPoint?, start: CGPoint, keepingFree room: CGFloat,
        on screen: NSScreen
    ) {
        let size = CGSize(width: window.frame.width, height: window.frame.height + room)
        let point = WindowCascade.topLeft(
            after: previous, start: start, size: size, visible: screen.visibleFrame, step: Self.cascade)
        if point != Self.topLeft(of: window) {
            window.setFrameTopLeftPoint(point)
        }
    }

    private static func topLeft(of window: NSWindow) -> CGPoint {
        CGPoint(x: window.frame.minX, y: window.frame.maxY)
    }

    /// A preview or a message can make a window taller than the room below it.
    func windowDidResize(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, let screen = window.screen ?? NSScreen.main
        else { return }
        move(window, after: nil, start: Self.topLeft(of: window), keepingFree: 0, on: screen)
    }

    /// A key still held from the message or window before must not answer the next window.
    private func ignoreHeldKeys() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.isARepeat, windows.contains(where: { $0 === event.window }) else {
                return event
            }
            // Return, Enter on the number pad, Esc; typing may still repeat.
            let isAnswer = [36, 76, 53].contains(event.keyCode)
            let isClose =
                event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "w"
            return isAnswer || isClose ? nil : event
        }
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
        // SwiftUI would size the window only later, too late for placing it.
        window.setContentSize(controller.view.fittingSize)
        model.close = { [weak window] in window?.close() }
        return window
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        windows.removeAll { $0 === window }
        AppWindows.closed(window)
    }
}
