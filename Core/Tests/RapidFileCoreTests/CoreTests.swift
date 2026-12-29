import Foundation
import Testing

@testable import RapidFileCore

/// A fresh empty folder, removed after the test.
private func withFolder(_ body: (URL) throws -> Void) throws {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("rfc-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(folder)
}

private func names(in folder: URL) throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
}

@Suite struct NewFileTests {
    @Test func createsEachKindWithItsTemplate() throws {
        try withFolder { folder in
            for kind in FileKind.allCases {
                let url = try NewFile.create(kind, baseName: "Neue Datei", in: folder)
                #expect(url.lastPathComponent == "Neue Datei.\(kind.rawValue)")
                #expect(try String(contentsOf: url, encoding: .utf8) == kind.template)
            }
            #expect(FileKind.allCases.map(\.rawValue) == ["txt", "md", "json", "xml", "yaml"])
        }
    }

    @Test func countsUpAndNeverTouchesAnExistingFile() throws {
        try withFolder { folder in
            let first = folder.appendingPathComponent("New File.json")
            try "mine".write(to: first, atomically: false, encoding: .utf8)
            let second = try NewFile.create(.json, baseName: "New File", in: folder)
            let third = try NewFile.create(.json, baseName: "New File", in: folder)
            #expect(second.lastPathComponent == "New File 2.json")
            #expect(third.lastPathComponent == "New File 3.json")
            #expect(try String(contentsOf: first, encoding: .utf8) == "mine")
        }
    }

    @Test func aDanglingLinkCountsAsTaken() throws {
        try withFolder { folder in
            let target = folder.appendingPathComponent("elsewhere.txt").path
            try FileManager.default.createSymbolicLink(
                atPath: folder.appendingPathComponent("New File.txt").path, withDestinationPath: target)
            let url = try NewFile.create(.txt, baseName: "New File", in: folder)
            #expect(url.lastPathComponent == "New File 2.txt")
            #expect(!FileManager.default.fileExists(atPath: target))
        }
    }

    @Test func reportsAMissingFolder() throws {
        try withFolder { folder in
            let missing = folder.appendingPathComponent("gone", isDirectory: true)
            #expect(throws: NewFile.Failure(code: ENOENT)) {
                try NewFile.create(.txt, baseName: "New File", in: missing)
            }
        }
    }
}

@Suite struct RequestQueueTests {
    @Test func deliversEachRequestOnceOldestFirst() throws {
        try withFolder { folder in
            let queue = RequestQueue(directory: folder)
            let now = Date()
            let later = Request(kind: .md, folder: "/b", selects: false, createdAt: now)
            let earlier = Request(kind: .txt, folder: "/a", selects: true, createdAt: now.addingTimeInterval(-5))
            try queue.enqueue(later)
            try queue.enqueue(earlier)
            #expect(queue.drain(now: now) == [earlier, later])
            #expect(queue.drain(now: now).isEmpty)
            #expect(try names(in: folder.appendingPathComponent("Requests")).isEmpty)
        }
    }

    @Test func dropsOldAndUnreadableRequests() throws {
        try withFolder { folder in
            let queue = RequestQueue(directory: folder)
            let now = Date()
            try queue.enqueue(Request(kind: .txt, folder: "/a", selects: true, createdAt: now.addingTimeInterval(-31)))
            let requests = folder.appendingPathComponent("Requests")
            try "no json".write(to: requests.appendingPathComponent("x.json"), atomically: false, encoding: .utf8)
            try #"{"kind":"sh","folder":"/a","selects":true,"createdAt":0}"#
                .write(to: requests.appendingPathComponent("y.json"), atomically: false, encoding: .utf8)
            #expect(queue.drain(now: now).isEmpty)
            #expect(try names(in: requests).isEmpty)
        }
    }

    @Test func neverReadsOrDeletesThroughALink() throws {
        try withFolder { folder in
            let queue = RequestQueue(directory: folder)
            let request = Request(kind: .txt, folder: "/a", selects: true)
            try queue.enqueue(request)
            let requests = folder.appendingPathComponent("Requests")
            let name = try #require(try names(in: requests).first)
            // A request file replaced by a link to a file of the user.
            let private_ = folder.appendingPathComponent("private.json")
            try FileManager.default.moveItem(at: requests.appendingPathComponent(name), to: private_)
            try FileManager.default.createSymbolicLink(
                at: requests.appendingPathComponent(name), withDestinationURL: private_)
            #expect(queue.drain().isEmpty)
            #expect(FileManager.default.fileExists(atPath: private_.path))

            // The whole folder replaced by a link.
            let other = folder.appendingPathComponent("other", isDirectory: true)
            try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
            try FileManager.default.moveItem(at: private_, to: other.appendingPathComponent("z.json"))
            try FileManager.default.removeItem(at: requests)
            try FileManager.default.createSymbolicLink(at: requests, withDestinationURL: other)
            #expect(queue.drain().isEmpty)
            #expect(try names(in: other) == ["z.json"])
        }
    }
}
