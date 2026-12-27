import Foundation

/// Hands requests from the extension to the app, one JSON file per request in `Requests/`.
/// Several extension processes may enqueue at once; only the app drains.
public struct RequestQueue: Sendable {
    // An older request, or one dated further in the future, is no longer what the user wants.
    private static let maximumAge: TimeInterval = 30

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
    /// requests are deleted without being returned.
    public func drain(now: Date) -> [CreateRequest] {
        let files =
            (try? FileManager.default.contentsOfDirectory(at: requests, includingPropertiesForKeys: nil)) ?? []
        var waiting: [CreateRequest] = []
        for file in files where file.pathExtension == "json" {
            let data = try? Data(contentsOf: file)
            // A request that stays in the queue would be carried out again and again.
            // unlink, unlike FileManager, never removes a directory with its content.
            guard unlink(file.path) == 0,
                let data,
                let request = try? JSONDecoder().decode(CreateRequest.self, from: data),
                abs(now.timeIntervalSince(request.createdAt)) <= Self.maximumAge
            else { continue }
            waiting.append(request)
        }
        return waiting.sorted {
            ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString)
        }
    }
}
