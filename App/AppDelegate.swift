import Cocoa
import RapidFileCore

/// The app runs without Dock icon and window and works when the extension wakes it. Only
/// when the user starts it does it show the onboarding or the settings.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let messages = MessagePresenter()
    private lazy var access = FolderAccess(messages: messages)
    private var handler: RequestHandler?
    private var windows: SetupWindows?
    /// Set if a link reached the app, which then was not started by the user.
    private var openedLink = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make(forDockApp: false)
        // Taken over from AppKit: its handler for links brings an app that has a window
        // forward, although the extension opens them in the background.
        NSAppleEventManager.shared().setEventHandler(
            self, andSelector: #selector(openLink(_:reply:)),
            forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
        // Before any wake-up can be delivered.
        access.restore()
        if let directory = AppGroup.directory {
            // In the app's own container, which other programs cannot read.
            let backup = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
                .first?.appendingPathComponent("de.mst-labs.rapidfilecreator", isDirectory: true)
            let model = SettingsModel(store: SettingsStore(directory: directory, backupDirectory: backup))
            let windows = SetupWindows(model: model, access: access, messages: messages)
            self.windows = windows
            handler = RequestHandler(
                directory: directory, model: model, access: access, messages: messages
            ) {
                windows.showSettings(.types)
            }
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard handler != nil else {
            reportUnusable()
            return
        }
        // False if the app was started to open something, such as our wake-up link.
        let isDefaultLaunch =
            notification.userInfo?[NSApplication.launchIsDefaultUserInfoKey] as? Bool ?? false
        if isDefaultLaunch && !openedLink {
            windows?.showForUserStart()
        }
        processPending()
    }

    /// Files opened with the app ("Open With", `open -a`) are ignored. Without this method
    /// AppKit shows a modal alert that the file could not be opened. Links do not end up
    /// here, they have their own handler.
    func application(_ application: NSApplication, open urls: [URL]) {}

    /// The user opened the app while it was already running, or clicked its Dock icon.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if sender.activationPolicy() == .regular && AppWindows.hasOpenWindows {
            AppWindows.bringForward()
        } else if let windows {
            windows.showForUserStart()
        } else {
            reportUnusable()
        }
        return false
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        windows?.refresh()
    }

    @objc func showSettings(_ sender: Any?) {
        windows?.showSettings()
    }

    private func reportUnusable() {
        messages.show(
            String(localized: "Rapid File Creator cannot work"),
            String(localized: "The folder shared with the Finder extension is not available."))
    }

    /// Every link of our scheme only means: look into the queue. The link carries no data
    /// and is not read, so other apps and web pages cannot have anything created.
    @objc private func openLink(_ event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
        openedLink = true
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
