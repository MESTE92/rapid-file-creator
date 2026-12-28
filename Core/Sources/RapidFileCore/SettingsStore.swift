import Foundation

/// Reads and writes `settings.json` in a directory shared by the app and the extension.
public struct SettingsStore: Sendable {
    private let directory: URL
    private let backupDirectory: URL?
    private var file: URL { directory.appendingPathComponent("settings.json", isDirectory: false) }

    /// `backupDirectory` receives the copy of a damaged file. It must be a folder that only
    /// the app can reach, never the shared one: another program writes there, and whatever
    /// it made the app read must not come back to it. The extension passes none.
    public init(directory: URL, backupDirectory: URL? = nil) {
        self.directory = directory
        self.backupDirectory = backupDirectory
    }

    /// For the extension: never throws and writes nothing. Without a readable file the
    /// standard settings apply. Built-in types the file does not know yet are appended,
    /// switched off.
    public func load() -> AppSettings {
        (try? load(keepingCopy: false)) ?? .standard
    }

    /// For the app, which saves afterwards: like `load()`, but only a missing file counts as
    /// no settings. Throws if the file cannot be read, or if it is damaged and no copy of it
    /// could be kept. The app must not save after this threw, or the user's settings are lost.
    public func loadForEditing() throws -> AppSettings {
        try load(keepingCopy: true)
    }

    private func load(keepingCopy: Bool) throws -> AppSettings {
        let data: Data
        do {
            data = try PlainFile.read(file)
        } catch CocoaError.fileReadNoSuchFile {
            return .standard
        }

        let damage = DecodingDamage()
        let decoder = JSONDecoder()
        decoder.userInfo[DecodingDamage.key] = damage
        var decoded = try? decoder.decode(AppSettings.self, from: data)
        // The id is the identity of a type in menus and lists: the first entry wins.
        if let types = decoded?.types {
            var seen = Set<String>()
            let unique = types.filter { seen.insert($0.id).inserted }
            if unique.count < types.count {
                decoded?.types = unique
                damage.found = true
            }
        }
        if keepingCopy, decoded == nil || damage.found {
            try keepCopy(of: data)
        }

        guard var settings = decoded else { return .standard }
        let known = Set(settings.types.map(\.id))
        for var type in FileTypeCatalog.builtIn where !known.contains(type.id) {
            type.isEnabled = false
            settings.types.append(type)
        }
        return settings
    }

    /// Copies a damaged file for the user. The file itself is not moved, because the app may
    /// just have saved a new one. Nothing is written for empty data, which would only replace
    /// a useful older copy, or if the copy is already there.
    private func keepCopy(of data: Data) throws {
        guard !data.isEmpty else { return }
        guard let backupDirectory else { throw CocoaError(.fileWriteUnknown) }
        let copy = backupDirectory.appendingPathComponent("settings.broken.json", isDirectory: false)
        guard (try? PlainFile.read(copy)) != data else { return }
        try FileManager.default.createDirectory(at: backupDirectory, withIntermediateDirectories: true)
        try data.write(to: copy, options: .atomic)
    }

    /// Saves nothing if the settings cannot be loaded for editing.
    public func turnOffHiddenFileHint() throws {
        var settings = try loadForEditing()
        settings.showsHiddenFileHint = false
        try save(settings)
    }

    public func save(_ settings: AppSettings) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(settings).write(to: file, options: .atomic)
    }
}
