import Foundation

/// Reads a file in the shared folder. Another program can write there and could put a link to
/// a file of the user in its place, which the app would then copy where that program reads it.
enum PlainFile {
    static let sizeLimit = 16 * 1024 * 1024

    struct NotPlain: Error {}

    /// Only a regular file with no second name and of a sane size, never through a link.
    static func read(_ url: URL) throws -> Data {
        try read(url.path, in: AT_FDCWD)
    }

    /// Like `read(_:)`, with `path` relative to the open folder `directory`.
    static func read(_ path: String, in directory: Int32) throws -> Data {
        // Non-blocking, so that a pipe cannot stop the app.
        let descriptor = openat(directory, path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard descriptor >= 0 else {
            if errno == ENOENT { throw CocoaError(.fileReadNoSuchFile) }
            throw NotPlain()
        }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        // Asked of the open file, which cannot be swapped any more.
        var info = stat()
        guard fstat(descriptor, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_nlink == 1 else {
            throw NotPlain()
        }
        let data = try handle.read(upToCount: sizeLimit + 1) ?? Data()
        guard data.count <= sizeLimit else { throw NotPlain() }
        return data
    }
}
