import Foundation

/// The decisions behind the Finder menu.
public enum MenuRules {
    /// The types the menu shows, in stored order. A menu entry's tag is its index here.
    public static func types(in settings: AppSettings) -> [FileType] {
        settings.types.filter(\.isEnabled)
    }

    /// The type of a clicked menu entry. The settings are read again for the click and may
    /// have changed since the menu was built, so the title must still fit the tag.
    public static func chosenType(tag: Int, title: String, in settings: AppSettings) -> FileType? {
        let types = types(in: settings)
        if types.indices.contains(tag), types[tag].menuTitle == title {
            return types[tag]
        }
        return types.first { $0.menuTitle == title }
    }

    // Menu tags of the entries below the types, far above any index.
    public static let clipboardTag = 1_000_000
    public static let otherNameTag = 1_000_001

    /// What a clicked menu entry asks for, or nil if its type no longer exists.
    public static func action(tag: Int, title: String, in settings: AppSettings) -> CreateRequest.Action? {
        switch tag {
        case clipboardTag: .clipboard
        case otherNameTag: .otherName
        default: chosenType(tag: tag, title: title, in: settings).map { .create(typeID: $0.id) }
        }
    }

    /// Selecting the new file only stays in the same window when the menu was opened on free
    /// space, and not on the desktop itself. Elsewhere Finder would open another window.
    public static func revealsFile(onFreeSpace: Bool, folder: URL, desktop: URL) -> Bool {
        let isDesktop =
            FolderCoverage.covers(folder, root: desktop) && FolderCoverage.covers(desktop, root: folder)
        return onFreeSpace && !isDesktop
    }

    /// A window on screen, as the window server lists it. `bounds` count from the top left.
    public struct ScreenWindow {
        let owner: Int32
        let bounds: CGRect
        let level: Int
        let alpha: Double

        public init(owner: Int32, bounds: CGRect, level: Int, alpha: Double) {
            self.owner = owner
            self.bounds = bounds
            self.level = level
            self.alpha = alpha
        }
    }

    /// Whether the menu was opened in another app's window, such as an open dialog. `windows`
    /// are in front to back order. Only the levels of normal windows and panels count: the
    /// Dock, the menu bar and menus lie higher. False if unclear.
    public static func isOutsideFinder(_ point: CGPoint, windows: [ScreenWindow], finder: Int32?) -> Bool {
        let front = windows.first {
            (0..<20).contains($0.level) && $0.alpha > 0 && $0.bounds.contains(point)
        }
        guard let front, let finder else { return false }
        return front.owner != finder
    }

    /// The folder to create in when exactly this item is selected, or nil if it is not a
    /// folder. A symbolic link counts as what it points to; a package is not a folder, and
    /// neither is an item whose properties cannot be read.
    public static func folder(forSelected item: URL) -> URL? {
        let target = item.resolvingSymlinksInPath()
        guard let values = try? target.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey]),
            values.isDirectory == true, values.isPackage == false
        else { return nil }
        return target
    }
}
