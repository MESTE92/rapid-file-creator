import Cocoa
import RapidFileCore
import os

/// The folders the user has allowed the app to write in, kept as security-scoped bookmarks
/// in the app's own preferences.
@MainActor
final class FolderAccess: NSObject, ObservableObject {
    /// The folders that can be used right now.
    @Published private(set) var roots: [URL] = []
    /// Every granted folder, also those that cannot be reached right now.
    @Published private(set) var folders: [GrantedFolder] = []

    private static let bookmarkKey = "folderBookmarks"
    private static let logger = Logger(subsystem: "de.mst-labs.rapidfilecreator", category: "access")

    private let messages: MessagePresenter
    /// Whether the user cancelled the last request for access.
    private(set) var wasCancelled = false
    /// The panel that is waiting for an answer.
    private var openPanel: NSOpenPanel?
    /// Requests that wait until a panel opened from a window is answered.
    private var panelWaiters: [CheckedContinuation<Void, Never>] = []
    /// Bookmarked folders whose security scope is started.
    private var scoped: [URL] = []
    /// Chosen in the panel during this run, in case their bookmark cannot be used.
    private var chosen: [URL] = []

    /// The home folder of the user; inside the sandbox the usual APIs name the container.
    static let home = URL(
        fileURLWithPath: getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory(),
        isDirectory: true)

    init(messages: MessagePresenter) {
        self.messages = messages
        super.init()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(
            self, selector: #selector(volumeMounted(_:)), name: NSWorkspace.didMountNotification,
            object: nil)
        center.addObserver(
            self, selector: #selector(volumeUnmounted(_:)), name: NSWorkspace.didUnmountNotification,
            object: nil)
    }

    @objc private func volumeMounted(_ notification: Notification) {
        restore()
    }

    /// Access from the panel ends with the drive, so a folder without bookmark is forgotten.
    @objc private func volumeUnmounted(_ notification: Notification) {
        if let volume = notification.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL {
            chosen.removeAll { entry(for: $0).isOnVolume(volume) }
        }
        restore()
    }

    private var bookmarks: [Data] {
        get { UserDefaults.standard.array(forKey: Self.bookmarkKey) as? [Data] ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: Self.bookmarkKey) }
    }

    /// Starts access to every bookmarked folder that can be reached now. An unreachable one,
    /// for example on a removed drive, keeps its bookmark and is tried again later.
    func restore() {
        var started: [URL] = []
        var entries: [GrantedFolder] = []
        bookmarks = bookmarks.map { data in
            guard let (url, isStale) = resolve(data), url.startAccessingSecurityScopedResource() else {
                entries.append(unreachableEntry(for: data))
                return data
            }
            started.append(url)
            entries.append(entry(for: url, bookmark: data))
            guard isStale else { return data }
            return (try? url.bookmarkData(options: .withSecurityScope)) ?? data
        }
        // Stopped only now, so that a folder in use never loses access in between.
        scoped.forEach { $0.stopAccessingSecurityScopedResource() }
        scoped = started
        chosen.removeAll { FileCreatorError.problem(with: $0, isCovered: true) == .folderMissing }
        // Only real changes are published.
        let usable = started + chosen
        if roots != usable { roots = usable }
        let list = GrantedFolder.unique(entries + chosen.map { entry(for: $0) })
        if folders != list { folders = list }
    }

    /// The volume is the one the bookmark was made on; without a bookmark, the present one.
    private func entry(for url: URL, bookmark: Data? = nil) -> GrantedFolder {
        let volume =
            if let bookmark {
                URL.resourceValues(forKeys: [.volumeUUIDStringKey], fromBookmarkData: bookmark)?
                    .volumeUUIDString
            } else {
                (try? url.resourceValues(forKeys: [.volumeUUIDStringKey]))?.volumeUUIDString
            }
        return GrantedFolder(
            id: (volume ?? "") + url.path, path: url.path, name: displayName(of: url), isReachable: true,
            volume: volume)
    }

    /// What the bookmark itself remembers; nothing is resolved or mounted.
    private func unreachableEntry(for data: Data) -> GrantedFolder {
        let values = URL.resourceValues(
            forKeys: [.pathKey, .localizedNameKey, .nameKey, .volumeUUIDStringKey],
            fromBookmarkData: data)
        let path = values?.path
        let name =
            values?.localizedName ?? values?.name ?? path.map { URL(fileURLWithPath: $0).lastPathComponent }
        let volume = values?.volumeUUIDString
        // Without a volume the path says too little, so such an entry stands for itself only.
        let id = if let volume, let path { volume + path } else { data.base64EncodedString() }
        return GrantedFolder(
            id: id, path: path, name: name ?? String(localized: "Unknown Folder"), isReachable: false,
            volume: volume)
    }

    /// The bookmarks that do not stand for `folder`.
    private func bookmarks(without folder: GrantedFolder) -> [Data] {
        bookmarks.filter { data in
            // Also the row of a bookmark that resolves but gives no access, which `restore`
            // lists as unreachable.
            let unreachable = unreachableEntry(for: data)
            if unreachable.id == folder.id { return false }
            let other = resolve(data).map { entry(for: $0.url, bookmark: data) } ?? unreachable
            return !other.isSameGrant(as: folder)
        }
    }

    func covers(_ folder: URL) -> Bool {
        restore()
        return roots.contains { FolderCoverage.covers(folder, root: $0) }
    }

    /// Asks for access to `folder` or one above it. Returns false if no file should be
    /// created: the user cancelled, or chose a folder that does not include it.
    func requestAccess(suggesting folder: URL) async -> Bool {
        // Never two panels: the one from a window is answered first, and may be enough.
        while openPanel != nil {
            raisePanel()
            await withCheckedContinuation { panelWaiters.append($0) }
        }
        if covers(folder) { return true }
        let panel = makePanel(suggesting: folder)
        panel.message = String(
            localized: "Allow Rapid File Creator to create files in “\(displayName(of: folder))” or a folder above it."
        )
        let response = await run(panel)
        wasCancelled = response != .OK
        guard response == .OK, let url = panel.url else { return false }
        guard FolderCoverage.covers(folder, root: url) else {
            messages.show(
                String(localized: "No file was created"),
                String(
                    localized:
                        "The chosen folder does not include “\(displayName(of: folder))”. Choose this folder or one above it."
                ))
            return false
        }
        add(url)
        return true
    }

    /// Grants any folder, from the onboarding or the settings window.
    func chooseFolder() async {
        guard openPanel == nil else {
            raisePanel()
            return
        }
        let panel = makePanel(suggesting: Self.home)
        panel.message = String(localized: "Choose a folder in which Rapid File Creator may create files.")
        guard await run(panel) == .OK, let url = panel.url else { return }
        add(url)
    }

    private func makePanel(suggesting folder: URL) -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = folder
        panel.prompt = String(localized: "Allow")
        // Above the Finder windows: without Dock icon a covered panel could not be found again.
        panel.level = AppWindows.panelLevel
        panel.hidesOnDeactivate = false
        return panel
    }

    private func run(_ panel: NSOpenPanel) async -> NSApplication.ModalResponse {
        openPanel = panel
        AppWindows.opened(panel)
        AppWindows.comeForward()
        let response = await withCheckedContinuation { continuation in
            panel.begin { response in
                // Cleared before resuming: a wake-up must not bring an answered panel back.
                self.openPanel = nil
                continuation.resume(returning: response)
            }
            raisePanel()
        }
        AppWindows.closed(panel)
        // They run only after the caller has stored the folder.
        panelWaiters.forEach { $0.resume() }
        panelWaiters = []
        return response
    }

    /// Brings a waiting panel to the front again. Does nothing if there is none.
    func raisePanel() {
        guard let openPanel else { return }
        AppWindows.comeForward()
        openPanel.level = AppWindows.panelLevel
        openPanel.makeKeyAndOrderFront(nil)
        openPanel.orderFrontRegardless()
    }

    /// The name Finder shows, for example the German one of "Desktop".
    private func displayName(of folder: URL) -> String {
        FileManager.default.displayName(atPath: folder.path)
    }

    /// Runs `body` if `folder` is there and the app may write in it.
    func withAccess<T>(
        to folder: URL, _ body: () throws(FileCreatorError) -> T
    ) throws(FileCreatorError) -> T {
        if let problem = FileCreatorError.problem(with: folder, isCovered: covers(folder)) {
            throw problem
        }
        return try body()
    }

    /// Takes back the grant. No file is touched.
    func remove(_ folder: GrantedFolder) {
        bookmarks = bookmarks(without: folder)
        chosen.removeAll { entry(for: $0).isSameGrant(as: folder) }
        restore()
    }

    private func add(_ url: URL) {
        do {
            let data = try url.bookmarkData(options: .withSecurityScope)
            bookmarks = bookmarks(without: entry(for: url, bookmark: data)) + [data]
        } catch {
            Self.logger.error("Folder access not saved: \(error, privacy: .private)")
        }
        restore()
        if !roots.contains(where: { FolderCoverage.covers(url, root: $0) }) {
            chosen.append(url)
            restore()
        }
    }

    private func resolve(_ data: Data) -> (url: URL, isStale: Bool)? {
        var isStale = false
        guard
            let url = try? URL(
                resolvingBookmarkData: data, options: [.withSecurityScope, .withoutUI, .withoutMounting],
                relativeTo: nil, bookmarkDataIsStale: &isStale)
        else { return nil }
        return (url, isStale)
    }
}
