import Foundation

/// Hands requests from the extension to the app, one JSON file per request in `Requests/`.
/// Several extension processes may enqueue at once; only the app drains.
public struct RequestQueue: Sendable {
    // An older request, or one dated further in the future, is no longer what the user wants.
    private static let maximumAge: TimeInterval = 30
    // Against the real time: how long a claim or an atomic write can possibly still run.
    private static let abandonedAge: TimeInterval = 60

    private let requests: URL

    public init(directory: URL) {
        requests = directory.appendingPathComponent("Requests", isDirectory: true)
    }

    public func enqueue(_ request: CreateRequest) throws {
        try FileManager.default.createDirectory(at: requests, withIntermediateDirectories: true)
        let file = requests.appendingPathComponent("\(request.id.uuidString).json", isDirectory: false)
        try JSONEncoder().encode(request).write(to: file, options: .atomic)
    }

    /// Takes all waiting requests out of the queue, oldest first. Unreadable and stale
    /// requests are deleted without being returned. Drains may overlap: each request is
    /// returned by at most one of them.
    public func drain(now: Date) -> [CreateRequest] {
        // Only a real folder: through a link, files elsewhere would be taken and removed.
        var folder = stat()
        guard lstat(requests.path, &folder) == 0, folder.st_mode & S_IFMT == S_IFDIR else { return [] }
        let files =
            (try? FileManager.default.contentsOfDirectory(at: requests, includingPropertiesForKeys: nil)) ?? []
        var waiting: [CreateRequest] = []
        for file in files {
            // Only regular files: never follow a link or remove a directory.
            var info = stat()
            guard lstat(file.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { continue }

            if file.pathExtension != "json" {
                removeIfAbandoned(file, modified: info.st_mtimespec)
            } else if let data = claim(file),
                let request = try? JSONDecoder().decode(CreateRequest.self, from: data),
                abs(now.timeIntervalSince(request.createdAt)) <= Self.maximumAge
            {
                waiting.append(request)
            }
        }
        return waiting.sorted {
            ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString)
        }
    }

    /// Takes a request file for this call alone and removes it. Returns nil if another drain
    /// was first, or if the file cannot be removed and would be carried out again and again.
    private func claim(_ file: URL) -> Data? {
        // Renaming succeeds for one caller only. Unlinking does not prove that: on APFS two
        // simultaneous calls for the same path can both succeed.
        let claimed = requests.appendingPathComponent("\(UUID().uuidString).claimed", isDirectory: false)
        guard rename(file.path, claimed.path) == 0 else { return nil }
        let data = try? Data(contentsOf: claimed)
        return unlink(claimed.path) == 0 ? data : nil
    }

    /// Removes what a crashed claim or an interrupted write left behind. Young files stay,
    /// because they may be in use right now.
    private func removeIfAbandoned(_ file: URL, modified: timespec) {
        if Date().timeIntervalSince1970 - TimeInterval(modified.tv_sec) > Self.abandonedAge {
            unlink(file.path)
        }
    }
}
