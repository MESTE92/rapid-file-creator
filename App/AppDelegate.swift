import Cocoa
import FinderSync
import RapidFileCore

/// The app has no Dock icon and no window. The Finder extension wakes it with a link, and it
/// then creates the files that wait in the queue.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let bookmarkKey = "folderBookmarks"
    /// The home folder of the user; inside the sandbox the usual APIs name the container.
    private static let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()

    private var queue: RequestQueue?
    /// The folders the user has allowed, with their access started.
    private var roots: [URL] = []
    /// Set if a link reached the app, which then was not started by the user.
    private var openedLink = false
    private var isProcessing = false
    private var isShowingInfo = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Every link of our scheme only means: look into the queue. The link is not read, so
        // other apps and web pages cannot have anything created.
        NSAppleEventManager.shared().setEventHandler(
            self, andSelector: #selector(openLink(_:reply:)),
            forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
        queue = AppGroup.directory.map { RequestQueue(directory: $0) }
        restoreAccess()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // False if the app was started to open something, such as our wake-up link.
        let isDefaultLaunch =
            notification.userInfo?[NSApplication.launchIsDefaultUserInfoKey] as? Bool ?? false
        if isDefaultLaunch && !openedLink { showInfo() }
        processPending()
    }

    /// The user opened the app while it was already running.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showInfo()
        return false
    }

    /// Files opened with the app are ignored; without this AppKit shows an error.
    func application(_ application: NSApplication, open urls: [URL]) {}

    @objc private func openLink(_ event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
        openedLink = true
        processPending()
    }

    // MARK: - Creating

    private func processPending() {
        // A click that arrives while a panel is open is picked up by the loop below.
        guard !isProcessing, let queue else { return }
        isProcessing = true
        defer { isProcessing = false }
        while true {
            let requests = queue.drain()
            if requests.isEmpty { return }
            for request in requests where !handle(request) {
                // The user said no: do not ask again for the clicks that wait behind it.
                break
            }
        }
    }

    /// Returns false if the user did not allow the folder.
    private func handle(_ request: Request) -> Bool {
        guard request.folder.hasPrefix("/") else { return true }
        let folder = URL(fileURLWithPath: request.folder, isDirectory: true)
        if !covers(folder) {
            // A drive may have come back since the last look.
            restoreAccess()
            if !covers(folder) && !askForAccess(to: folder) { return false }
        }
        do {
            let url = try NewFile.create(request.kind, baseName: String(localized: "New File"), in: folder)
            if request.selects {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } catch {
            let reason =
                switch error.code {
                case EACCES, EPERM, EROFS: String(localized: "Files cannot be created in this folder.")
                case ENOSPC, EDQUOT: String(localized: "The disk is full.")
                case ENOENT, ENOTDIR: String(localized: "The folder no longer exists.")
                default: String(localized: "Error \(Int(error.code))")
                }
            show(String(localized: "No file was created"), reason)
        }
        return true
    }

    // MARK: - Folder access

    private func covers(_ folder: URL) -> Bool {
        let path = folder.resolvingSymlinksInPath().path
        return roots.contains { root in
            let rootPath = root.resolvingSymlinksInPath().path
            return path == rootPath || path.hasPrefix(rootPath == "/" ? "/" : rootPath + "/")
        }
    }

    /// Starts access to every allowed folder that can be reached now. One on a removed drive
    /// keeps its bookmark and is tried again later.
    private func restoreAccess() {
        let bookmarks = UserDefaults.standard.array(forKey: Self.bookmarkKey) as? [Data] ?? []
        let started = bookmarks.compactMap { data -> URL? in
            var isStale = false
            guard
                let url = try? URL(
                    resolvingBookmarkData: data, options: [.withSecurityScope, .withoutUI, .withoutMounting],
                    relativeTo: nil, bookmarkDataIsStale: &isStale),
                url.startAccessingSecurityScopedResource()
            else { return nil }
            return url
        }
        // Stopped only now, so that a folder never loses access in between.
        roots.forEach { $0.stopAccessingSecurityScopedResource() }
        roots = started
    }

    /// Asks once for the whole home folder or the whole drive, so that the question does not
    /// come back for every folder.
    private func askForAccess(to folder: URL) -> Bool {
        let path = folder.path
        let parts = path.split(separator: "/")
        let suggestion =
            if path == Self.home || path.hasPrefix(Self.home + "/") {
                URL(fileURLWithPath: Self.home, isDirectory: true)
            } else if parts.count >= 2, parts[0] == "Volumes" {
                URL(fileURLWithPath: "/Volumes/\(parts[1])", isDirectory: true)
            } else {
                folder
            }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.directoryURL = suggestion
        panel.message = String(
            localized: "Allow Rapid File Creator to create files in this folder and the folders inside it.")
        panel.prompt = String(localized: "Allow")
        comeForward(panel)
        guard panel.runModal() == .OK, let url = panel.url else { return false }
        if let bookmark = try? url.bookmarkData(options: .withSecurityScope) {
            let bookmarks = UserDefaults.standard.array(forKey: Self.bookmarkKey) as? [Data] ?? []
            UserDefaults.standard.set(bookmarks + [bookmark], forKey: Self.bookmarkKey)
        }
        restoreAccess()
        // Without a usable bookmark the choice still holds until the app ends.
        if !covers(url) { roots.append(url) }
        if covers(folder) { return true }
        show(
            String(localized: "No file was created"),
            String(localized: "The chosen folder does not include the folder you clicked in."))
        return false
    }

    // MARK: - Windows

    /// Above the Finder windows: without a Dock icon a covered window could not be found again.
    private func comeForward(_ window: NSWindow) {
        window.level = .modalPanel
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func show(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        comeForward(alert.window)
        alert.runModal()
    }

    /// What the user sees when they open the app themselves. There are no settings.
    private func showInfo() {
        guard !isShowingInfo else { return }
        isShowingInfo = true
        defer { isShowingInfo = false }
        let alert = NSAlert()
        alert.messageText = "Rapid File Creator"
        alert.informativeText =
            if queue == nil {
                String(localized: "The folder shared with the Finder extension is not available.")
            } else if FIFinderSyncController.isExtensionEnabled {
                String(localized: "Right-click an empty spot in a Finder folder and choose “New File”.")
            } else {
                String(
                    localized:
                        "Switch on the Finder extension “Rapid File Creator” first. Then right-click an empty spot in a Finder folder and choose “New File”."
                )
            }
        alert.addButton(withTitle: String(localized: "OK"))
        alert.addButton(withTitle: String(localized: "Finder Extensions …"))
        alert.addButton(withTitle: String(localized: "Quit"))
        comeForward(alert.window)
        switch alert.runModal() {
        case .alertSecondButtonReturn: FIFinderSyncController.showExtensionManagementInterface()
        case .alertThirdButtonReturn: NSApp.terminate(nil)
        default: break
        }
    }
}
