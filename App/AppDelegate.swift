import Cocoa
import RapidFileCore

/// The app runs without Dock icon and window and works when the extension wakes it.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let messages = MessagePresenter()
    private lazy var access = FolderAccess(messages: messages)
    private var handler: RequestHandler?

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make()
        // Before any wake-up can be delivered.
        access.restore()
        if let directory = AppGroup.directory {
            handler = RequestHandler(directory: directory, access: access, messages: messages)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard handler != nil else {
            messages.show(
                String(localized: "Rapid File Creator cannot work"),
                String(localized: "The folder shared with the Finder extension is not available."))
            return
        }
        processPending()
    }

    /// Every link of our scheme only means: look into the queue. The link carries no data
    /// and is not read, so other apps and web pages cannot have anything created.
    func application(_ application: NSApplication, open urls: [URL]) {
        // The user clicked again: a panel that waits for an answer may be out of sight.
        access.raisePanel()
        processPending()
    }

    /// ⌘W. A folder panel has to be cancelled, not just closed: only then it answers, and
    /// the requests behind it go on.
    @objc func closeWindow(_ sender: Any?) {
        if let panel = NSApp.keyWindow as? NSSavePanel {
            panel.cancel(sender)
        } else {
            NSApp.keyWindow?.performClose(sender)
        }
    }

    private func processPending() {
        guard let handler else { return }
        Task { await handler.processPending() }
    }
}
