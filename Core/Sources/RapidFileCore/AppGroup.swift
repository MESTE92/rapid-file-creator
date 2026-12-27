import Foundation

/// The directory the app and the Finder extension share.
public enum AppGroup {
    /// The group id from the Info.plist key `AppGroupID`, or nil if the build had no team.
    public static func identifier(from value: Any?) -> String? {
        guard let identifier = value as? String, !identifier.isEmpty, !identifier.hasPrefix(".") else {
            return nil
        }
        return identifier
    }

    /// Where the shared directory of the running app or extension should be. macOS returns a
    /// location even if the group is not usable, so this alone says nothing about access.
    public static var location: URL? {
        identifier(from: Bundle.main.object(forInfoDictionaryKey: "AppGroupID"))
            .flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }
    }

    /// The shared directory, only if it can really be read and written.
    public static var directory: URL? {
        // macOS normally creates it, but does not promise to.
        if let location {
            try? FileManager.default.createDirectory(at: location, withIntermediateDirectories: true)
        }
        return usable(location)
    }

    /// `directory` if listing it and creating a file in it work, otherwise nil.
    public static func usable(_ directory: URL?) -> URL? {
        guard let directory else { return nil }
        let manager = FileManager.default
        let probe = directory.appendingPathComponent(".probe-\(UUID().uuidString)", isDirectory: false)
        do {
            _ = try manager.contentsOfDirectory(atPath: directory.path)
            try Data().write(to: probe)
            try manager.removeItem(at: probe)
        } catch {
            return nil
        }
        return directory
    }
}
