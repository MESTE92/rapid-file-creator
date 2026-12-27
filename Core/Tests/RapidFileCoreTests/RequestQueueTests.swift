import Foundation
import RapidFileCore
import Testing

@Suite struct RequestQueueTests {
    let now = Date(timeIntervalSinceReferenceDate: 800_000_000.25)

    private func request(
        age: TimeInterval = 0, id: UUID = UUID(), action: CreateRequest.Action = .create(typeID: "txt"),
        folder: URL? = nil
    ) -> CreateRequest {
        CreateRequest(
            id: id, action: action, folder: folder, revealsFile: true,
            createdAt: now.addingTimeInterval(-age))
    }

    private func requests(_ directory: URL) -> URL {
        directory.appendingPathComponent("Requests", isDirectory: true)
    }

    private func files(_ directory: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: requests(directory).path).sorted()
    }

    @Test func drainReturnsOldestFirstAndEmpties() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            let low = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
            let high = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
            let newest = request(age: 1, action: .manageTypes)
            let second = request(age: 5, id: high, action: .clipboard)
            let first = request(age: 5, id: low, action: .otherName)
            let oldest = request(age: 9)
            for item in [newest, second, oldest, first] { try queue.enqueue(item) }
            #expect(try files(directory).contains("\(low.uuidString).json"))

            #expect(queue.drain(now: now) == [oldest, first, second, newest])
            #expect(queue.drain(now: now).isEmpty)
            let left = try files(directory)
            #expect(left.isEmpty)
        }
    }

    @Test func missingDirectoryGivesNothing() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory.appendingPathComponent("missing"))
            #expect(queue.drain(now: now).isEmpty)
        }
    }

    @Test func dropsStaleRequests() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            let fresh = request(age: 29)
            let early = request(age: -29)
            for item in [request(age: 31), fresh, early, request(age: -31)] { try queue.enqueue(item) }
            #expect(queue.drain(now: now) == [fresh, early])
            let left = try files(directory)
            #expect(left.isEmpty)
        }
    }

    @Test func skipsUnreadableRequest() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            let good = request()
            try queue.enqueue(good)
            try Data("{kaputt".utf8).write(to: requests(directory).appendingPathComponent("broken.json"))
            try Data("keep".utf8).write(to: requests(directory).appendingPathComponent("other.tmp"))
            try FileManager.default.createDirectory(
                at: requests(directory).appendingPathComponent("folder.json/inside"),
                withIntermediateDirectories: true)

            #expect(queue.drain(now: now) == [good])
            #expect(try files(directory) == ["folder.json", "other.tmp"])
        }
    }

    @Test func requestThatCannotBeDeletedIsNotDelivered() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            let item = request()
            try queue.enqueue(item)
            try withRights(0o555, on: requests(directory)) {
                #expect(queue.drain(now: now).isEmpty)
            }
            #expect(queue.drain(now: now) == [item])
        }
    }

    @Test func specialFolderNames() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            let folder = directory.appendingPathComponent("Größe 100% 📁/a b", isDirectory: true)
            try queue.enqueue(request(folder: folder))
            let delivered = try #require(queue.drain(now: now).first)
            #expect(delivered.folder?.path == folder.path)
            #expect(delivered.folder?.isFileURL == true)
        }
    }
}
