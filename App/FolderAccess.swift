import Cocoa
import RapidFileCore
import os

/// The folders the user has allowed the app to write in, kept as security-scoped bookmarks
/// in the app's own preferences.
@MainActor
final class FolderAccess: ObservableObject {
    /// The folders that can be used right now.
    @Published private(set) var roots: [URL] = []

    private static let bookmarkKey = "folderBookmarks"
    private static let logger = Logger(subsystem: "de.mst-labs.rapidfilecreator", category: "access")

    private let messages: MessagePresenter
    /// Whether the user cancelled the last request for access.
    private(set) var wasCancelled = false
    /// The panel that is waiting for an answer.
    private var openPanel: NSOpenPanel?
    /// Bookmarked folders whose security scope is started.
    private var scoped: [URL] = []
    /// Chosen in the panel during this run, in case their bookmark cannot be used.
    private var chosen: [URL] = []

    init(messages: MessagePresenter) {
        self.messages = messages
    }

    private var bookmarks: [Data] {
        get { UserDefaults.standard.array(forKey: Self.bookmarkKey) as? [Data] ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: Self.bookmarkKey) }
    }

    /// Starts access to every bookmarked folder that can be reached now. An unreachable one,
    /// for example on a removed drive, keeps its bookmark and is tried again later.
    func restore() {
        var started: [URL] = []
        bookmarks = bookmarks.map { data in
            guard let (url, isStale) = resolve(data), url.startAccessingSecurityScopedResource() else {
                return data
            }
            started.append(url)
            guard isStale else { return data }
            return (try? url.bookmarkData(options: .withSecurityScope)) ?? data
        }
        // Stopped only now, so that a folder in use never loses access in between.
        scoped.forEach { $0.stopAccessingSecurityScopedResource() }
        scoped = started
        roots = started + chosen
    }

    func covers(_ folder: URL) -> Bool {
        restore()
        return roots.contains { FolderCoverage.covers(folder, root: $0) }
    }

    /// Asks for access to `folder` or one above it. Returns false if no file should be
    /// created: the user cancelled, or chose a folder that does not include it.
    func requestAccess(suggesting folder: URL) async -> Bool {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = folder
        panel.message = String(
            localized: "Allow Rapid File Creator to create files in “\(displayName(of: folder))” or a folder above it."
        )
        panel.prompt = String(localized: "Allow")
        // Above the Finder windows: without Dock icon a covered panel could not be found again.
        panel.level = .floating
        panel.hidesOnDeactivate = false
        openPanel = panel
        MessagePresenter.comeForward()
        let response = await withCheckedContinuation { continuation in
            panel.begin { response in
                // Cleared before resuming: a wake-up must not bring an answered panel back.
                self.openPanel = nil
                continuation.resume(returning: response)
            }
            raisePanel()
        }
        wasCancelled = response != .OK
        // Give the front back to Finder; a message would bring the app forward again.
        defer {
            if !messages.isShowingMessage {
                NSApp.hide(nil)
            }
        }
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

    /// Brings a waiting panel to the front again. Does nothing if there is none.
    func raisePanel() {
        guard let openPanel else { return }
        MessagePresenter.comeForward()
        openPanel.level = .floating
        openPanel.makeKeyAndOrderFront(nil)
        openPanel.orderFrontRegardless()
    }

    /// The name Finder shows, for example the German one of "Desktop".
    private func displayName(of folder: URL) -> String {
        FileManager.default.displayName(atPath: folder.path)
    }

    /// Runs `body` if the app may write in `folder`, and throws `noPermission` otherwise.
    func withAccess<T>(to folder: URL, _ body: () throws -> T) throws -> T {
        guard covers(folder) else { throw FileCreatorError.noPermission }
        return try body()
    }

    func remove(_ root: URL) {
        bookmarks = bookmarks.filter { resolve($0)?.url.path != root.path }
        chosen.removeAll { $0.path == root.path }
        restore()
    }

    private func add(_ url: URL) {
        do {
            let data = try url.bookmarkData(options: .withSecurityScope)
            bookmarks = bookmarks.filter { resolve($0)?.url.path != url.path } + [data]
        } catch {
            Self.logger.error("Folder access not saved: \(error, privacy: .private)")
        }
        restore()
        if !roots.contains(where: { FolderCoverage.covers(url, root: $0) }) {
            chosen.append(url)
            roots.append(url)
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
