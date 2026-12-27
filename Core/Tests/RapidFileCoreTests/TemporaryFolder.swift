import Foundation

/// Runs `body` with a new empty folder and removes it afterwards.
func withTemporaryFolder(_ body: (URL) throws -> Void) throws {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("RapidFileCoreTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(folder)
}

/// Sets the POSIX rights of `url` while `body` runs and restores them afterwards.
func withRights(_ rights: Int, on url: URL, _ body: () throws -> Void) throws {
    let manager = FileManager.default
    let previous = try manager.attributesOfItem(atPath: url.path)[.posixPermissions] ?? 0o755
    try manager.setAttributes([.posixPermissions: rights], ofItemAtPath: url.path)
    defer { try? manager.setAttributes([.posixPermissions: previous], ofItemAtPath: url.path) }
    try body()
}
