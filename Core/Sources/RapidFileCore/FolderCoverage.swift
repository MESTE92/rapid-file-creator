import Foundation

/// Whether access to one folder includes another one.
public enum FolderCoverage {
    /// Compares path components of the real locations: symbolic links are followed, because
    /// the sandbox follows them too.
    public static func covers(_ folder: URL, root: URL) -> Bool {
        components(of: folder).starts(with: components(of: root))
    }

    private static func components(of url: URL) -> [String] {
        url.standardizedFileURL.resolvingSymlinksInPath().pathComponents
    }
}
