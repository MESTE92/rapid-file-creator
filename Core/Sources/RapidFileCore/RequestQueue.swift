import Foundation

/// Hands requests from the extension to the app, one JSON file per request in `Requests/`.
/// Several extension processes may enqueue at once; only the app drains.
public struct RequestQueue: Sendable {
    // An older request, or one dated further in the future, is no longer what the user wants.
    private static let maximumAge: TimeInterval = 30
    // Against the real time: how long a claim or an atomic write can possibly still run.
    private static let abandonedAge: TimeInterval = 60

    private let shared: URL
    private let requests: URL

    public init(directory: URL) {
        shared = directory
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
        // Only real folders: through a link, files elsewhere would be taken and removed.
        // Opened once, and everything happens inside what was opened: another program can
        // swap a folder for a link at any time.
        let flags = O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC
        let parent = open(shared.path, flags)
        guard parent >= 0 else { return [] }
        defer { close(parent) }
        let folder = openat(parent, requests.lastPathComponent, flags)
        guard folder >= 0 else { return [] }
        defer { close(folder) }
        var waiting: [CreateRequest] = []
        for name in names(in: folder) {
            // Only regular files: never follow a link or remove a directory.
            var info = stat()
            guard fstatat(folder, name, &info, AT_SYMLINK_NOFOLLOW) == 0, info.st_mode & S_IFMT == S_IFREG
            else { continue }

            if (name as NSString).pathExtension != "json" {
                removeIfAbandoned(name, in: folder, modified: info.st_mtimespec)
            } else if let data = claim(name, in: folder),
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

    private func names(in folder: Int32) -> [String] {
        // The stream closes the descriptor it is given, so it gets its own.
        let copy = fcntl(folder, F_DUPFD_CLOEXEC, 0)
        guard copy >= 0 else { return [] }
        guard let stream = fdopendir(copy) else {
            close(copy)
            return []
        }
        defer { closedir(stream) }
        var names: [String] = []
        while let entry = readdir(stream) {
            let length = Int(entry.pointee.d_namlen)
            let name = withUnsafeBytes(of: &entry.pointee.d_name) {
                String(decoding: $0.prefix(length), as: UTF8.self)
            }
            if name != "." && name != ".." { names.append(name) }
        }
        return names
    }

    /// Takes a request file for this call alone and removes it. Returns nil if another drain
    /// was first, or if the file cannot be removed and would be carried out again and again.
    private func claim(_ name: String, in folder: Int32) -> Data? {
        // Renaming succeeds for one caller only. Unlinking does not prove that: on APFS two
        // simultaneous calls for the same path can both succeed.
        let claimed = "\(UUID().uuidString).claimed"
        guard renameat(folder, name, folder, claimed) == 0 else { return nil }
        let data = try? PlainFile.read(claimed, in: folder)
        return unlinkat(folder, claimed, 0) == 0 ? data : nil
    }

    /// Removes what a crashed claim or an interrupted write left behind. Young files stay,
    /// because they may be in use right now.
    private func removeIfAbandoned(_ name: String, in folder: Int32, modified: timespec) {
        if Date().timeIntervalSince1970 - TimeInterval(modified.tv_sec) > Self.abandonedAge {
            unlinkat(folder, name, 0)
        }
    }
}
