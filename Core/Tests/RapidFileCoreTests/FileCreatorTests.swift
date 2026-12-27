import Foundation
import Testing

@testable import RapidFileCore

@Suite struct FileCreatorTests {
    let creator = FileCreator()
    let base = "Neue Datei"

    // MARK: - Helpers

    private func withFolder(_ body: (URL) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("RapidFileCoreTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        try body(folder)
    }

    private func type(_ id: String) throws -> FileType {
        try #require(FileTypeCatalog.builtIn.first { $0.id == id })
    }

    private func path(_ name: String, in folder: URL) -> String {
        folder.path + "/" + name
    }

    private func put(_ text: String, _ name: String, in folder: URL) throws {
        try Data(text.utf8).write(to: URL(fileURLWithPath: path(name, in: folder)))
    }

    private func text(_ name: String, in folder: URL) throws -> String {
        try String(contentsOfFile: path(name, in: folder), encoding: .utf8)
    }

    private func names(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    private func mode(_ url: URL) throws -> Int {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        return try #require(attributes[.posixPermissions] as? Int)
    }

    // MARK: - Counting and existing files

    @Test func countsUp() throws {
        try withFolder { folder in
            let txt = try type("txt")
            let created = try (1...3).map { _ in try creator.create(type: txt, baseName: base, in: folder) }
            #expect(created.map(\.lastPathComponent) == ["Neue Datei.txt", "Neue Datei 2.txt", "Neue Datei 3.txt"])
            #expect(try names(in: folder).count == 3)
        }
    }

    @Test func neverOverwrites() throws {
        try withFolder { folder in
            try put("wichtig", "Neue Datei.txt", in: folder)
            let url = try creator.create(type: try type("txt"), baseName: base, in: folder)
            #expect(url.lastPathComponent == "Neue Datei 2.txt")
            #expect(try text("Neue Datei.txt", in: folder) == "wichtig")
        }
    }

    @Test func explicitNameNeverOverwritesNorCounts() throws {
        try withFolder { folder in
            try put("wichtig", "a.txt", in: folder)
            #expect(throws: FileCreatorError.alreadyExists("a.txt")) {
                try creator.create(name: "a.txt", contents: Data("neu".utf8), executable: true, in: folder)
            }
            let kept = try text("a.txt", in: folder)
            #expect(kept == "wichtig")
            #expect(try names(in: folder) == ["a.txt"])
            #expect(try mode(URL(fileURLWithPath: path("a.txt", in: folder))) & 0o111 == 0)
        }
    }

    @Test func fixedNameExists() throws {
        try withFolder { folder in
            let env = try type(".env")
            _ = try creator.create(type: env, baseName: base, in: folder)
            try put("KEY=1", ".env", in: folder)
            #expect(throws: FileCreatorError.alreadyExists(".env")) {
                try creator.create(type: env, baseName: base, in: folder)
            }
            #expect(try text(".env", in: folder) == "KEY=1")
            #expect(try names(in: folder) == [".env"])
        }
    }

    @Test func danglingSymlinkCountsAsExisting() throws {
        try withFolder { folder in
            let target = path("target", in: folder)
            try FileManager.default.createSymbolicLink(
                atPath: path("Neue Datei.txt", in: folder), withDestinationPath: target)
            let txt = try type("txt")
            #expect(creator.suggestedName(type: txt, baseName: base, in: folder) == "Neue Datei 2.txt")
            let url = try creator.create(type: txt, baseName: base, in: folder)
            #expect(url.lastPathComponent == "Neue Datei 2.txt")
            #expect(!FileManager.default.fileExists(atPath: target))
        }
    }

    @Test func symlinkToFileIsNotWrittenThrough() throws {
        try withFolder { folder in
            try put("wichtig", "target", in: folder)
            try FileManager.default.createSymbolicLink(
                atPath: path(".env", in: folder), withDestinationPath: path("target", in: folder))
            #expect(throws: FileCreatorError.alreadyExists(".env")) {
                try creator.create(name: ".env", contents: Data("neu".utf8), executable: false, in: folder)
            }
            #expect(try text("target", in: folder) == "wichtig")
        }
    }

    @Test func caseInsensitiveCollision() throws {
        try withFolder { folder in
            try put("wichtig", "neue datei.txt", in: folder)
            let url = try creator.create(type: try type("txt"), baseName: base, in: folder)
            #expect(try text("neue datei.txt", in: folder) == "wichtig")
            let values = try folder.resourceValues(forKeys: [.volumeSupportsCaseSensitiveNamesKey])
            if values.volumeSupportsCaseSensitiveNames == false {
                #expect(url.lastPathComponent == "Neue Datei 2.txt")
            }
        }
    }

    @Test func countingStopsAtTheLimit() throws {
        try withFolder { folder in
            var limited = FileCreator()
            limited.attemptLimit = 2
            let txt = try type("txt")
            _ = try limited.create(type: txt, baseName: base, in: folder)
            _ = try limited.create(type: txt, baseName: base, in: folder)
            #expect(throws: FileCreatorError.alreadyExists("Neue Datei 2.txt")) {
                try limited.create(type: txt, baseName: base, in: folder)
            }
            #expect(try names(in: folder).count == 2)
        }
    }

    @Test func suggestedNameCreatesNothing() throws {
        try withFolder { folder in
            let txt = try type("txt")
            let env = try type(".env")
            #expect(creator.suggestedName(type: txt, baseName: base, in: folder) == "Neue Datei.txt")
            #expect(creator.suggestedName(type: env, baseName: base, in: folder) == ".env")
            let left = try names(in: folder)
            #expect(left.isEmpty)
            try put("", "Neue Datei.txt", in: folder)
            #expect(creator.suggestedName(type: txt, baseName: base, in: folder) == "Neue Datei 2.txt")
        }
    }

    // MARK: - Content and mode

    @Test func writesTemplateAndContents() throws {
        try withFolder { folder in
            _ = try creator.create(type: try type("json"), baseName: base, in: folder)
            #expect(try text("Neue Datei.json", in: folder) == "{}\n")
            let data = Data((0..<3_000_000).map { UInt8(truncatingIfNeeded: $0) })
            let url = try creator.create(name: "big.bin", contents: data, executable: false, in: folder)
            #expect(try Data(contentsOf: url) == data)
        }
    }

    @Test func shellIsExecutable() throws {
        // A strict umask shows that the mode does not depend on the caller's umask.
        let previous = umask(0o077)
        defer { umask(previous) }
        try withFolder { folder in
            let script = try creator.create(type: try type("sh"), baseName: base, in: folder)
            let plain = try creator.create(type: try type("txt"), baseName: base, in: folder)
            #expect(try mode(script) == 0o755)
            #expect(try mode(plain) == 0o644)
        }
    }

    // MARK: - Errors

    @Test func readOnlyFolder() throws {
        try withFolder { folder in
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
            defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path) }
            let txt = try type("txt")
            #expect(throws: FileCreatorError.noPermission) {
                try creator.create(type: txt, baseName: base, in: folder)
            }
            let left = try names(in: folder)
            #expect(left.isEmpty)
        }
    }

    @Test func missingFolder() throws {
        try withFolder { folder in
            let missing = folder.appendingPathComponent("missing", isDirectory: true)
            let txt = try type("txt")
            #expect(throws: FileCreatorError.folderMissing) {
                try creator.create(type: txt, baseName: base, in: missing)
            }
            try put("", "file", in: folder)
            #expect(throws: FileCreatorError.folderMissing) {
                try creator.create(
                    name: "a.txt", contents: Data(), executable: false,
                    in: folder.appendingPathComponent("file"))
            }
            #expect(try names(in: folder) == ["file"])
        }
    }

    @Test(arguments: [
        ("../escape.txt", FileNaming.NameError.invalidCharacter),
        ("", .empty),
        ("..", .reserved),
        (String(repeating: "a", count: 256), .tooLong),
    ])
    func invalidNameCreatesNothing(name: String, error: FileNaming.NameError) throws {
        try withFolder { folder in
            #expect(throws: FileCreatorError.invalidName(error)) {
                try creator.create(name: name, contents: Data(), executable: false, in: folder)
            }
            let left = try names(in: folder)
            #expect(left.isEmpty)
        }
    }

    @Test(arguments: [
        (EACCES, FileCreatorError.noPermission), (EPERM, .noPermission), (EROFS, .noPermission),
        (ENOSPC, .diskFull), (EDQUOT, .diskFull),
        (ENOENT, .folderMissing), (ENOTDIR, .folderMissing),
        (ENAMETOOLONG, .invalidName(.tooLong)), (EEXIST, .alreadyExists("x")), (EIO, .other(EIO)),
    ])
    func errorMapping(code: Int32, expected: FileCreatorError) {
        #expect(FileCreatorError(code: code, name: "x") == expected)
    }

    // MARK: - Failed writes (simulated through the write and close calls)

    @Test func shortAndInterruptedWritesAreCompleted() throws {
        try withFolder { folder in
            var slow = FileCreator()
            let calls = Counter()
            slow.writeBytes = { descriptor, pointer, count in
                if calls.next() % 2 == 1 {
                    errno = EINTR
                    return -1
                }
                return Darwin.write(descriptor, pointer, min(count, 3))
            }
            let url = try slow.create(
                name: "a.txt", contents: Data("0123456789".utf8), executable: false, in: folder)
            #expect(try String(contentsOf: url, encoding: .utf8) == "0123456789")
        }
    }

    @Test func failedWriteRemovesTheNewFile() throws {
        try withFolder { folder in
            var failing = FileCreator()
            failing.writeBytes = { _, _, _ in
                errno = ENOSPC
                return -1
            }
            try put("wichtig", "other.txt", in: folder)
            #expect(throws: FileCreatorError.diskFull) {
                try failing.create(name: "a.txt", contents: Data("x".utf8), executable: false, in: folder)
            }
            #expect(try names(in: folder) == ["other.txt"])
        }
    }

    @Test func failedCloseRemovesTheNewFile() throws {
        try withFolder { folder in
            var failing = FileCreator()
            failing.closeFile = { descriptor in
                _ = Darwin.close(descriptor)
                errno = EDQUOT
                return -1
            }
            #expect(throws: FileCreatorError.diskFull) {
                try failing.create(name: "a.txt", contents: Data("x".utf8), executable: false, in: folder)
            }
            let left = try names(in: folder)
            #expect(left.isEmpty)
        }
    }

    @Test func failedWriteKeepsAFileThatReplacedTheNewOne() throws {
        try withFolder { folder in
            let target = path("a.txt", in: folder)
            var failing = FileCreator()
            // Someone else swaps the file while it is being written.
            failing.writeBytes = { _, _, _ in
                unlink(target)
                FileManager.default.createFile(atPath: target, contents: Data("wichtig".utf8))
                errno = EIO
                return -1
            }
            #expect(throws: FileCreatorError.other(EIO)) {
                try failing.create(name: "a.txt", contents: Data("x".utf8), executable: false, in: folder)
            }
            let kept = try text("a.txt", in: folder)
            #expect(kept == "wichtig")
        }
    }

    @Test func failedWriteClosesTheDescriptorOnce() throws {
        try withFolder { folder in
            var failing = FileCreator()
            let closes = Counter()
            failing.writeBytes = { _, _, _ in
                errno = EIO
                return -1
            }
            failing.closeFile = { descriptor in
                _ = closes.next()
                return Darwin.close(descriptor)
            }
            #expect(throws: FileCreatorError.other(EIO)) {
                try failing.create(name: "a.txt", contents: Data("x".utf8), executable: false, in: folder)
            }
            #expect(closes.next() == 2)  // exactly one close before this call
        }
    }

    @Test func oneWriteCallAsksForAtMostOneGibibyte() throws {
        try withFolder { folder in
            var recording = FileCreator()
            let largest = 1 << 30
            let oversized = Counter()
            let calls = Counter()
            // Nothing is read or written: the zeroed pages are never touched.
            recording.writeBytes = { _, _, count in
                _ = calls.next()
                if count > largest { _ = oversized.next() }
                return count
            }
            _ = try recording.create(
                name: "a.bin", contents: Data(count: largest + 1), executable: false, in: folder)
            #expect(calls.next() == 3)  // two calls before this one
            #expect(oversized.next() == 1)  // none before this one
        }
    }

    // MARK: - Base names

    @Test(arguments: ["", "   ", " \n\t "])
    func blankBaseNameCreatesNothing(blank: String) throws {
        try withFolder { folder in
            let txt = try type("txt")
            #expect(throws: FileCreatorError.invalidName(.empty)) {
                try creator.create(type: txt, baseName: blank, in: folder)
            }
            let left = try names(in: folder)
            #expect(left.isEmpty)
        }
    }

    @Test func fixedNamesIgnoreTheBaseName() throws {
        try withFolder { folder in
            let url = try creator.create(type: try type(".env"), baseName: "", in: folder)
            #expect(url.lastPathComponent == ".env")
        }
    }

    // MARK: - Concurrency

    @Test func parallelCreation() async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("RapidFileCoreTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let txt = try type("txt")

        let created = try await withThrowingTaskGroup(of: String.self) { group in
            for _ in 0..<20 {
                group.addTask { [creator, base] in
                    try creator.create(type: txt, baseName: base, in: folder).lastPathComponent
                }
            }
            return try await group.reduce(into: Set<String>()) { $0.insert($1) }
        }
        #expect(created.count == 20)
        #expect(try names(in: folder).count == 20)
    }
}

private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func next() -> Int {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return value
    }
}
