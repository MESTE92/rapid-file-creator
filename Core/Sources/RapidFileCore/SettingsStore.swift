import Foundation

/// Reads and writes `settings.json` in a directory shared by the app and the extension.
public struct SettingsStore: Sendable {
    private let directory: URL
    private var file: URL { directory.appendingPathComponent("settings.json", isDirectory: false) }
    private var brokenCopy: URL { directory.appendingPathComponent("settings.broken.json", isDirectory: false) }

    public init(directory: URL) {
        self.directory = directory
    }

    /// Never throws and needs no write access. Without a readable file the standard settings
    /// apply. Built-in types the file does not know yet are appended, switched off.
    public func load() -> AppSettings {
        guard let data = try? Data(contentsOf: file) else { return .standard }
        guard var settings = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            // Keep a copy for the user. The file itself is not moved, because the app may
            // just have saved a new one. Without write access there is no copy.
            try? data.write(to: brokenCopy, options: .atomic)
            return .standard
        }
        let known = Set(settings.types.map(\.id))
        for var type in FileTypeCatalog.builtIn where !known.contains(type.id) {
            type.isEnabled = false
            settings.types.append(type)
        }
        return settings
    }

    public func save(_ settings: AppSettings) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(settings).write(to: file, options: .atomic)
    }
}
