import Foundation

/// What the Finder extension asks the app to do.
public struct Request: Codable, Equatable, Sendable {
    public var kind: FileKind
    /// The path of the folder to create the file in.
    public var folder: String
    /// Whether Finder should select the new file.
    public var selects: Bool
    public var createdAt: Date

    public init(kind: FileKind, folder: String, selects: Bool, createdAt: Date = Date()) {
        self.kind = kind
        self.folder = folder
        self.selects = selects
        self.createdAt = createdAt
    }
}

/// The folder the app and the Finder extension share, from the Info.plist key `AppGroupID`.
public enum AppGroup {
    public static var directory: URL? {
        guard let identifier = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String,
            !identifier.isEmpty, !identifier.hasPrefix("."),  // a build without a team
            let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
        else { return nil }
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}

/// Hands requests from the extension to the app, one small JSON file per request in
/// `Requests/`. Only the app takes them out.
public struct RequestQueue: Sendable {
    // An older request is no longer what the user wants.
    private static let maximumAge: TimeInterval = 30
    private static let maximumSize = 4096

    private let shared: URL

    public init(directory: URL) {
        shared = directory
    }

    public func enqueue(_ request: Request) throws {
        let requests = shared.appendingPathComponent("Requests", isDirectory: true)
        try FileManager.default.createDirectory(at: requests, withIntermediateDirectories: true)
        // Written under another name first, so that the app never reads half a request.
        let name = UUID().uuidString
        let draft = requests.appendingPathComponent(name + ".draft", isDirectory: false)
        try JSONEncoder().encode(request).write(to: draft)
        try FileManager.default.moveItem(at: draft, to: requests.appendingPathComponent(name + ".json"))
    }

    /// Takes all waiting requests out of the queue, oldest first. Unreadable and old ones
    /// are deleted without being returned.
    public func drain(now: Date = Date()) -> [Request] {
        // On macOS 14 other programs can write into the shared folder. So nothing is read
        // or deleted through a link: the folders are opened once, without following links,
        // and everything else happens inside them.
        let flags = O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC
        let parent = open(shared.path, flags)
        guard parent >= 0 else { return [] }
        defer { close(parent) }
        let folder = openat(parent, "Requests", flags)
        guard folder >= 0 else { return [] }
        defer { close(folder) }

        var waiting: [Request] = []
        for name in names(in: folder) where name.hasSuffix(".json") {
            guard let data = take(name, in: folder),
                let request = try? JSONDecoder().decode(Request.self, from: data),
                abs(now.timeIntervalSince(request.createdAt)) <= Self.maximumAge
            else { continue }
            waiting.append(request)
        }
        return waiting.sorted { $0.createdAt < $1.createdAt }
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
            names.append(
                withUnsafeBytes(of: &entry.pointee.d_name) {
                    String(decoding: $0.prefix(length), as: UTF8.self)
                })
        }
        return names
    }

    /// Reads a request file and removes it. Returns nil for anything but a small regular
    /// file, and if it cannot be removed: it would be carried out again and again.
    private func take(_ name: String, in folder: Int32) -> Data? {
        // Non-blocking, so that a pipe cannot stop the app.
        let descriptor = openat(folder, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard descriptor >= 0 else { return nil }
        defer { close(descriptor) }
        var info = stat()
        guard fstat(descriptor, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { return nil }
        var buffer = [UInt8](repeating: 0, count: Self.maximumSize + 1)
        let count = read(descriptor, &buffer, buffer.count)
        guard unlinkat(folder, name, 0) == 0, count > 0, count <= Self.maximumSize else { return nil }
        return Data(buffer[..<count])
    }
}
