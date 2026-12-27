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

    /// The shared directory of the running app or extension.
    public static var directory: URL? {
        identifier(from: Bundle.main.object(forInfoDictionaryKey: "AppGroupID"))
            .flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }
    }
}
