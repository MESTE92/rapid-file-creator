import Foundation

/// Creates new files. An existing file is never opened, changed or replaced: `O_EXCL` makes
/// the file system itself refuse a name that is already taken.
public enum NewFile {
    /// The `errno` value of what went wrong.
    public struct Failure: Error, Equatable {
        public let code: Int32
    }

    /// Creates "<baseName>.<ext>" in `folder`. If that name is taken, it counts up:
    /// "<baseName> 2.<ext>" and so on.
    public static func create(_ kind: FileKind, baseName: String, in folder: URL) throws(Failure) -> URL {
        for attempt in 1...1000 {
            let name = (attempt == 1 ? baseName : "\(baseName) \(attempt)") + "." + kind.rawValue
            let path = folder.path + "/" + name
            var descriptor: Int32
            repeat {
                descriptor = open(path, O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW, 0o644)
            } while descriptor < 0 && errno == EINTR
            if descriptor < 0 {
                if errno == EEXIST { continue }
                throw Failure(code: errno)
            }
            let code = write(kind.template, to: descriptor)
            var created = stat()
            let isKnown = fstat(descriptor, &created) == 0
            close(descriptor)
            if code != 0 {
                // Remove the unfinished file, but only if the name still belongs to it.
                var present = stat()
                if isKnown, lstat(path, &present) == 0, present.st_dev == created.st_dev,
                    present.st_ino == created.st_ino
                {
                    unlink(path)
                }
                throw Failure(code: code)
            }
            return folder.appendingPathComponent(name, isDirectory: false)
        }
        throw Failure(code: EEXIST)
    }

    /// Returns 0, or the `errno` value if not everything could be written.
    private static func write(_ text: String, to descriptor: Int32) -> Int32 {
        let bytes = Array(text.utf8)
        var offset = 0
        while offset < bytes.count {
            let written = bytes[offset...].withUnsafeBytes { Darwin.write(descriptor, $0.baseAddress, $0.count) }
            if written > 0 {
                offset += written
            } else if written == 0 {
                return EIO
            } else if errno != EINTR {
                return errno
            }
        }
        return 0
    }
}
