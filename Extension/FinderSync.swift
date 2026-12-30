import Cocoa
import FinderSync
import RapidFileCore
import os

/// Shows "New File" in Finder's context menu and passes the choice on to the app. It creates
/// no files itself: only the app has the user's permission for folders.
final class FinderSync: FIFinderSync {
    private static let logger = Logger(subsystem: "io.github.meste92.rapidfilecreator", category: "extension")
    private static let wakeURL = URL(string: "rapidfilecreator://wake")!
    /// Where the latest free space menu was opened; by the click the pointer has moved on.
    private var isMenuOutsideFinder = false

    override init() {
        super.init()
        updateDirectories()
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification] {
            center.addObserver(self, selector: #selector(volumesChanged(_:)), name: name, object: nil)
        }
    }

    @objc private func volumesChanged(_ notification: Notification) {
        updateDirectories()
    }

    /// "/" covers only the startup volume, so every other volume is listed too.
    private func updateDirectories() {
        var directories: Set<URL> = [URL(fileURLWithPath: "/", isDirectory: true)]
        let volumes = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes])
        directories.formUnion(volumes ?? [])
        FIFinderSyncController.default().directoryURLs = directories
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        // Finder copies the menu: only title, tag and action of an item survive. The two
        // places therefore differ by their action.
        let action: Selector
        switch menuKind {
        case .contextualMenuForContainer:
            guard FIFinderSyncController.default().targetedURL() != nil else { return nil }
            action = #selector(createOnFreeSpace(_:))
            isMenuOutsideFinder = pointerIsOutsideFinder()
        case .contextualMenuForItems:
            guard selectedFolder() != nil else { return nil }
            action = #selector(createInSelectedFolder(_:))
        default:
            return nil
        }
        let submenu = NSMenu(title: "")
        for (index, kind) in FileKind.allCases.enumerated() {
            let item = NSMenuItem(title: kind.menuTitle, action: action, keyEquivalent: "")
            item.tag = index
            submenu.addItem(item)
        }
        let root = NSMenuItem(title: String(localized: "New File"), action: nil, keyEquivalent: "")
        root.submenu = submenu
        let menu = NSMenu(title: "")
        menu.addItem(root)
        return menu
    }

    @objc private func createOnFreeSpace(_ sender: NSMenuItem) {
        guard let folder = FIFinderSyncController.default().targetedURL() else { return }
        // Selecting the file stays in the same window only here. On the desktop itself and
        // from another app's open dialog, Finder would open a new window for it.
        let isDesktop = folder.resolvingSymlinksInPath().path == Self.home + "/Desktop"
        send(sender, folder: folder, selects: !isDesktop && !isMenuOutsideFinder)
    }

    @objc private func createInSelectedFolder(_ sender: NSMenuItem) {
        guard let folder = selectedFolder() else { return }
        send(sender, folder: folder, selects: false)
    }

    /// The one selected item if it is a folder. A package such as an app is not.
    private func selectedFolder() -> URL? {
        guard let items = FIFinderSyncController.default().selectedItemURLs(), items.count == 1 else {
            return nil
        }
        let target = items[0].resolvingSymlinksInPath()
        guard let values = try? target.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey]),
            values.isDirectory == true, values.isPackage == false
        else { return nil }
        return target
    }

    /// The home folder of the user; inside the sandbox the usual APIs name the container.
    private static let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()

    /// Whether the menu was opened in another app's window, such as an open dialog. The
    /// front app says nothing: Finder is not it after a right-click in a background window.
    private func pointerIsOutsideFinder() -> Bool {
        // The main screen's top edge turns AppKit's coordinates into the window server's.
        guard let top = NSScreen.screens.first?.frame.maxY,
            let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first,
            let windows = CGWindowListCopyWindowInfo(
                [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return false }
        let pointer = CGPoint(x: NSEvent.mouseLocation.x, y: top - NSEvent.mouseLocation.y)
        // Front to back. Only normal windows and panels count: Dock, menu bar and menus lie higher.
        for window in windows {
            guard let level = window[kCGWindowLayer as String] as? Int, (0..<20).contains(level),
                let alpha = window[kCGWindowAlpha as String] as? Double, alpha > 0,
                let frame = window[kCGWindowBounds as String] as? NSDictionary,
                let bounds = CGRect(dictionaryRepresentation: frame), bounds.contains(pointer),
                let owner = window[kCGWindowOwnerPID as String] as? Int32
            else { continue }
            return owner != finder.processIdentifier
        }
        return false
    }

    private func send(_ item: NSMenuItem, folder: URL, selects: Bool) {
        guard FileKind.allCases.indices.contains(item.tag), let directory = AppGroup.directory else {
            Self.logger.error("No file kind or no shared folder")
            return
        }
        let request = Request(kind: FileKind.allCases[item.tag], folder: folder.path, selects: selects)
        do {
            try RequestQueue(directory: directory).enqueue(request)
        } catch {
            Self.logger.error("Request not saved: \(error, privacy: .private)")
            return
        }
        wake()
    }

    /// The link carries no data. It only tells the app to look into the queue.
    private func wake() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        configuration.addsToRecentItems = false
        // The app this extension is part of, in Contents/PlugIns, and no other copy of it.
        configuration.allowsRunningApplicationSubstitution = false
        let app = Bundle.main.bundleURL
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        NSWorkspace.shared.open([Self.wakeURL], withApplicationAt: app, configuration: configuration) {
            _, error in
            if let error {
                Self.logger.error("Waking the app failed: \(error, privacy: .private)")
            }
        }
    }
}
