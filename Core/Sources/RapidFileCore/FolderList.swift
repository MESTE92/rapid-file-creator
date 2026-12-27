import Foundation

/// A folder the user has granted, as the list of folders shows it.
public struct GrantedFolder: Identifiable, Equatable, Sendable {
    public enum Kind: Sendable {
        case home, volume, folder
    }

    public let id: String
    /// Nil if not even the stored bookmark says where the folder was.
    public let path: String?
    public let name: String
    public let isReachable: Bool

    public init(id: String, path: String?, name: String, isReachable: Bool) {
        self.id = id
        self.path = path
        self.name = name
        self.isReachable = isReachable
    }

    /// The same folder only once, at its first place; a reachable entry wins.
    public static func unique(_ folders: [GrantedFolder]) -> [GrantedFolder] {
        var list: [GrantedFolder] = []
        for folder in folders {
            if let index = list.firstIndex(where: { $0.isSameFolder(as: folder.path) }) {
                if folder.isReachable && !list[index].isReachable { list[index] = folder }
            } else {
                list.append(folder)
            }
        }
        return list
    }

    public func isSameFolder(as other: String?) -> Bool {
        guard let path, let other else { return false }
        return Self.standardized(path) == Self.standardized(other)
    }

    /// Whether the folder lies on `volume`, for example on one that was just removed.
    public func isOnVolume(_ volume: URL) -> Bool {
        guard let path else { return false }
        return URL(fileURLWithPath: path).standardizedFileURL.pathComponents
            .starts(with: volume.standardizedFileURL.pathComponents)
    }

    public func kind(home: String) -> Kind {
        guard let path else { return .folder }
        if isSameFolder(as: home) { return .home }
        let components = URL(fileURLWithPath: path).pathComponents
        let isVolume = components == ["/"] || components.count == 3 && components[1] == "Volumes"
        return isVolume ? .volume : .folder
    }

    /// Text only, without looking at the disk: an unreachable folder must not be touched.
    private static func standardized(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.pathComponents.joined(separator: "/")
    }
}
