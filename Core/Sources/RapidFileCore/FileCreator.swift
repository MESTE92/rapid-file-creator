import Foundation

public enum FileCreatorError: Error, Equatable {
    case alreadyExists(String)
    case invalidName(FileNaming.NameError)
    case noPermission, diskFull, folderMissing
    case other(Int32)

    /// Translates an `errno` value from creating or writing the file `name`.
    init(code: Int32, name: String) {
        switch code {
        case EEXIST: self = .alreadyExists(name)
        case EACCES, EPERM, EROFS: self = .noPermission
        case ENOSPC, EDQUOT: self = .diskFull
        case ENOENT, ENOTDIR: self = .folderMissing
        case ENAMETOOLONG: self = .invalidName(.tooLong)
        default: self = .other(code)
        }
    }
}

/// Creates new files. An existing file is never opened, changed or replaced: every file is
/// opened with `O_EXCL`, so the file system itself refuses a name that is already taken.
public struct FileCreator: Sendable {
    /// How many numbered names are tried before giving up.
    var attemptLimit = 10_000
    // Replaceable so that tests can simulate failing writes.
    var writeBytes: @Sendable (Int32, UnsafeRawPointer?, Int) -> Int = { Darwin.write($0, $1, $2) }
    var closeFile: @Sendable (Int32) -> Int32 = { Darwin.close($0) }

    // macOS rejects a single write of more than INT_MAX bytes.
    private static let largestWrite = 1 << 30

    public init() {}

    /// Creates a file of the given type with its template as content. Types with an
    /// extension count up ("name 2.txt") and need a base name that is not blank; types with
    /// a fixed name ignore the base name and throw `alreadyExists`.
    public func create(type: FileType, baseName: String, in folder: URL) throws(FileCreatorError) -> URL {
        if case .ext = type.naming, baseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw .invalidName(.empty)
        }
        let contents = Data(type.template.utf8)
        var taken = FileCreatorError.alreadyExists(baseName)
        for name in candidateNames(type: type, baseName: baseName) {
            do {
                return try create(name: name, contents: contents, executable: type.isExecutable, in: folder)
            } catch .alreadyExists(let existing) {
                taken = .alreadyExists(existing)
            }
        }
        throw taken
    }

    /// Creates exactly this file and never counts up. The returned URL may spell the name in
    /// another Unicode form than the disk does, so callers must not compare name bytes.
    public func create(
        name: String, contents: Data, executable: Bool, in folder: URL
    ) throws(FileCreatorError) -> URL {
        do {
            try FileNaming.validate(name)
        } catch {
            throw .invalidName(error)
        }

        let path = Self.path(of: name, in: folder)
        let mode: mode_t = executable ? 0o755 : 0o644
        var descriptor: Int32
        repeat {
            descriptor = open(path, O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW, mode)
        } while descriptor < 0 && errno == EINTR
        guard descriptor >= 0 else {
            throw FileCreatorError(code: errno, name: name)
        }

        // Undo the umask. Some volumes do not support modes; the file is fine without it.
        _ = fchmod(descriptor, mode)

        if let code = write(contents, to: descriptor) {
            remove(path, ifStillTheFile: identity(of: descriptor))
            _ = closeFile(descriptor)
            throw FileCreatorError(code: code, name: name)
        }

        let created = identity(of: descriptor)
        // Not retried: after a failed close the descriptor must not be used again.
        if closeFile(descriptor) != 0 {
            let code = errno
            remove(path, ifStillTheFile: created)
            throw FileCreatorError(code: code, name: name)
        }
        return folder.appendingPathComponent(name, isDirectory: false)
    }

    /// The name `create(type:baseName:in:)` would probably use. Only a suggestion for the
    /// user interface: the folder can change at any time, so it protects nothing.
    public func suggestedName(type: FileType, baseName: String, in folder: URL) -> String {
        var suggestion = baseName
        for name in candidateNames(type: type, baseName: baseName) {
            suggestion = name
            var info = stat()
            // lstat, so that a dangling symbolic link counts as taken.
            if lstat(Self.path(of: name, in: folder), &info) != 0 { break }
        }
        return suggestion
    }

    // MARK: - Helpers

    private func candidateNames(type: FileType, baseName: String) -> some Sequence<String> {
        let limit: Int
        if case .fixed = type.naming { limit = 1 } else { limit = attemptLimit }
        return (1...limit).lazy.map { attempt in
            switch type.naming {
            case .ext(let ext): FileNaming.fileName(base: baseName, ext: ext, attempt: attempt)
            case .fixed(let name): name
            }
        }
    }

    // Plain concatenation keeps the bytes of the name as they are.
    private static func path(of name: String, in folder: URL) -> String {
        folder.path + "/" + name
    }

    /// Writes all of `contents` and returns the `errno` value if that fails.
    private func write(_ contents: Data, to descriptor: Int32) -> Int32? {
        contents.withUnsafeBytes { buffer -> Int32? in
            var offset = 0
            while offset < buffer.count {
                let size = min(buffer.count - offset, Self.largestWrite)
                let written = writeBytes(descriptor, buffer.baseAddress! + offset, size)
                if written > 0 {
                    offset += written
                } else if written == 0 {
                    return EIO
                } else if errno != EINTR {
                    return errno
                }
            }
            return nil
        }
    }

    private func identity(of descriptor: Int32) -> (device: dev_t, inode: ino_t)? {
        var info = stat()
        return fstat(descriptor, &info) == 0 ? (info.st_dev, info.st_ino) : nil
    }

    /// Removes the entry at `path` only if it is still the file this call created.
    /// Comparing and unlinking is not atomic, and a failing `unlink` is ignored: the caller
    /// already reports the error that led here.
    private func remove(_ path: String, ifStillTheFile created: (device: dev_t, inode: ino_t)?) {
        var info = stat()
        guard let created, lstat(path, &info) == 0,
            info.st_dev == created.device, info.st_ino == created.inode
        else { return }
        unlink(path)
    }
}
