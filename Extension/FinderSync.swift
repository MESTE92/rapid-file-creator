import Cocoa
import FinderSync
import RapidFileCore
import os

/// Shows the menu in Finder and passes the choice on to the app. It creates no files.
final class FinderSync: FIFinderSync {
    private static let logger = Logger(subsystem: "de.mst-labs.rapidfilecreator", category: "extension")
    private static let wakeURL = URL(string: "rapidfilecreator://wake")!
    /// Where the latest free space menu was opened; by the click the pointer has moved on.
    private var isMenuOutsideFinder = false

    override init() {
        super.init()
        updateDirectories()
        let center = NSWorkspace.shared.notificationCenter
        for name in [
            NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification,
            NSWorkspace.didRenameVolumeNotification,
        ] {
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

    // MARK: - Menu

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        // Finder copies the menu: only title, image, tag and action of an item survive.
        // The two places therefore differ by their action.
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

        let types = MenuRules.types(in: settings())
        let submenu = NSMenu(title: "")
        for (index, type) in types.enumerated() {
            let item = NSMenuItem(title: type.menuTitle, action: action, keyEquivalent: "")
            item.tag = index
            submenu.addItem(item)
        }
        if !types.isEmpty {
            submenu.addItem(.separator())
        }
        for (title, tag) in [
            (String(localized: "From Clipboard"), MenuRules.clipboardTag),
            (String(localized: "Other Name …"), MenuRules.otherNameTag),
        ] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.tag = tag
            submenu.addItem(item)
        }
        submenu.addItem(.separator())
        submenu.addItem(
            NSMenuItem(
                title: String(localized: "Manage File Types …"), action: #selector(manageTypes(_:)),
                keyEquivalent: ""))
        let root = NSMenuItem(title: String(localized: "New File"), action: nil, keyEquivalent: "")
        root.submenu = submenu
        let menu = NSMenu(title: "")
        menu.addItem(root)
        return menu
    }

    private func settings() -> AppSettings {
        // load() falls back to the standard types if the directory cannot be read.
        AppGroup.location.map { SettingsStore(directory: $0).load() } ?? .standard
    }

    /// Open and save dialogs show this menu too, and selecting the file would open a Finder
    /// window behind them. The front app says nothing: Finder is not it after a right-click in
    /// one of its windows in the background. Owner and frame need no permission.
    private func pointerIsOutsideFinder() -> Bool {
        // The main screen's top edge turns AppKit's coordinates into the window server's.
        guard let top = NSScreen.screens.first?.frame.maxY,
            let list = CGWindowListCopyWindowInfo(
                [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return false }
        let windows = list.compactMap { info -> MenuRules.ScreenWindow? in
            guard let owner = info[kCGWindowOwnerPID as String] as? Int32,
                let frame = info[kCGWindowBounds as String] as? NSDictionary,
                let bounds = CGRect(dictionaryRepresentation: frame),
                let level = info[kCGWindowLayer as String] as? Int,
                let alpha = info[kCGWindowAlpha as String] as? Double
            else { return nil }
            return MenuRules.ScreenWindow(owner: owner, bounds: bounds, level: level, alpha: alpha)
        }
        let pointer = NSEvent.mouseLocation
        let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first
        return MenuRules.isOutsideFinder(
            CGPoint(x: pointer.x, y: top - pointer.y), windows: windows, finder: finder?.processIdentifier)
    }

    private func selectedFolder() -> URL? {
        guard let items = FIFinderSyncController.default().selectedItemURLs(), items.count == 1 else {
            return nil
        }
        return MenuRules.folder(forSelected: items[0])
    }

    // MARK: - Actions

    @objc private func createOnFreeSpace(_ sender: NSMenuItem) {
        guard let folder = FIFinderSyncController.default().targetedURL() else {
            Self.logger.error("No folder for the free space menu")
            return
        }
        let reveals = MenuRules.revealsFile(onFreeSpace: true, folder: folder, desktop: desktop())
        send(sender, folder: folder, revealsFile: reveals && !isMenuOutsideFinder)
    }

    @objc private func createInSelectedFolder(_ sender: NSMenuItem) {
        guard let folder = selectedFolder() else { return }
        send(sender, folder: folder, revealsFile: false)
    }

    /// Only asks the app for its window; no folder is involved.
    @objc private func manageTypes(_ sender: NSMenuItem) {
        send(CreateRequest(action: .manageTypes, folder: nil, revealsFile: false))
    }

    /// The home folder of the user; inside the sandbox the usual APIs name the container.
    private func desktop() -> URL {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home, isDirectory: true)
            .appendingPathComponent("Desktop", isDirectory: true)
    }

    private func send(_ item: NSMenuItem, folder: URL, revealsFile: Bool) {
        guard let action = MenuRules.action(tag: item.tag, title: item.title, in: settings()) else {
            Self.logger.error("The chosen menu entry no longer exists")
            return
        }
        send(CreateRequest(action: action, folder: folder, revealsFile: revealsFile))
    }

    private func send(_ request: CreateRequest) {
        // If it cannot be written, enqueueing fails and is logged below.
        guard let directory = AppGroup.location else {
            Self.logger.error("No app group directory")
            return
        }
        do {
            try RequestQueue(directory: directory).enqueue(request)
        } catch {
            Self.logger.error("Request not saved: \(error, privacy: .private)")
            return
        }
        wake()
    }

    private func wake() {
        // The app this extension is part of, in Contents/PlugIns. Left to the link alone,
        // another copy of the app could be woken, which may read another shared folder.
        let app = Bundle.main.bundleURL
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        guard app.pathExtension == "app" else {
            Self.wakeByLink()
            return
        }
        let configuration = Self.wakeConfiguration()
        // Also not a copy that happens to be running.
        configuration.allowsRunningApplicationSubstitution = false
        NSWorkspace.shared.open(
            [Self.wakeURL], withApplicationAt: app, configuration: configuration
        ) { _, error in
            guard let error else { return }
            Self.logger.error("Waking the containing app failed: \(error, privacy: .private)")
            // It may have been moved while the extension runs; the link still finds it.
            Self.wakeByLink()
        }
    }

    /// Whichever app macOS takes for the link; tried once, without a further fallback.
    private static func wakeByLink() {
        NSWorkspace.shared.open(wakeURL, configuration: wakeConfiguration()) { _, error in
            if let error {
                logger.error("Waking the app failed: \(error, privacy: .private)")
            }
        }
    }

    private static func wakeConfiguration() -> NSWorkspace.OpenConfiguration {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        configuration.addsToRecentItems = false
        return configuration
    }
}
