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

    /// Enough names that listing them reads more than one entry's buffer holds.
    @Test func manyWaitingRequestsAreAllReturned() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            let waiting = (0..<60).map { _ in request(age: 1) }
            for item in waiting { try queue.enqueue(item) }

            #expect(Set(queue.drain(now: now).map(\.id)) == Set(waiting.map(\.id)))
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

    @Test func overlappingDrainsDeliverEveryRequestOnce() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            for _ in 0..<3 {
                let sent = (0..<300).map { _ in request() }
                for item in sent { try queue.enqueue(item) }
                let delivered = Collected<UUID>()
                let drainTime = now
                DispatchQueue.concurrentPerform(iterations: 8) { _ in
                    delivered.append(queue.drain(now: drainTime).map(\.id))
                }
                #expect(delivered.values.count == sent.count)
                #expect(Set(delivered.values) == Set(sent.map(\.id)))
            }
        }
    }

    @Test func parallelWritersAndOneDrainerLoseNothing() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            let sent = (0..<400).map { _ in request() }
            let failures = Collected<String>()
            let writers = DispatchGroup()
            for writer in 0..<4 {
                DispatchQueue.global().async(group: writers) {
                    for item in sent[(writer * 100)..<((writer + 1) * 100)] {
                        do { try queue.enqueue(item) } catch { failures.append(["\(error)"]) }
                    }
                }
            }
            var delivered: [UUID] = []
            while writers.wait(timeout: .now()) == .timedOut {
                delivered += queue.drain(now: now).map(\.id)
            }
            delivered += queue.drain(now: now).map(\.id)
            #expect(failures.values.isEmpty)
            #expect(delivered.count == sent.count)
            #expect(Set(delivered) == Set(sent.map(\.id)))
        }
    }

    @Test func oldLeftoversAreRemovedAndYoungOnesKept() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            try queue.enqueue(request())
            let leftovers = ["old.claimed", "old.json.sb-1234", "young.claimed", "young.json.sb-1234"]
            for name in leftovers {
                let file = requests(directory).appendingPathComponent(name)
                try Data("x".utf8).write(to: file)
                // Measured against the real time, not the time passed to drain.
                let age: TimeInterval = name.hasPrefix("old") ? 90 : 30
                try FileManager.default.setAttributes(
                    [.modificationDate: Date(timeIntervalSinceNow: -age)], ofItemAtPath: file.path)
            }
            #expect(queue.drain(now: now).count == 1)
            #expect(try files(directory) == ["young.claimed", "young.json.sb-1234"])
        }
    }

    @Test func onlyRegularFilesAreTouched() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            try queue.enqueue(request())
            _ = queue.drain(now: now)
            let target = directory.appendingPathComponent("target")
            try Data("keep".utf8).write(to: target)
            try FileManager.default.createSymbolicLink(
                at: requests(directory).appendingPathComponent("link.json"), withDestinationURL: target)
            #expect(queue.drain(now: now).isEmpty)
            #expect(try files(directory) == ["link.json"])
        }
    }

    @Test func aLinkedRequestsFolderIsNotTouched() throws {
        try withTemporaryFolder { folder in
            let elsewhere = folder.appendingPathComponent("elsewhere", isDirectory: true)
            let shared = folder.appendingPathComponent("shared", isDirectory: true)
            try FileManager.default.createDirectory(at: shared, withIntermediateDirectories: false)
            let request = CreateRequest(action: .manageTypes, folder: nil, revealsFile: false)
            try RequestQueue(directory: elsewhere).enqueue(request)
            let target = elsewhere.appendingPathComponent("Requests", isDirectory: true)
            try FileManager.default.createSymbolicLink(
                at: shared.appendingPathComponent("Requests"), withDestinationURL: target)

            #expect(RequestQueue(directory: shared).drain(now: Date()).isEmpty)
            #expect(try FileManager.default.contentsOfDirectory(atPath: target.path).count == 1)
        }
    }

    @Test func aLinkAsTheSharedFolderIsNotFollowed() throws {
        try withTemporaryFolder { folder in
            let elsewhere = folder.appendingPathComponent("elsewhere", isDirectory: true)
            try RequestQueue(directory: elsewhere).enqueue(request())
            let shared = folder.appendingPathComponent("shared")
            try FileManager.default.createSymbolicLink(at: shared, withDestinationURL: elsewhere)

            #expect(RequestQueue(directory: shared).drain(now: now).isEmpty)
            #expect(try files(elsewhere).count == 1)
        }
    }

    @Test func linksInsideRequestsAreNeverRead() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            try FileManager.default.createDirectory(at: requests(directory), withIntermediateDirectories: false)
            // Valid requests, so that reading through either link would deliver one.
            let encoded = try JSONEncoder().encode(request())
            let symbolic = directory.appendingPathComponent("first")
            let hard = directory.appendingPathComponent("second")
            try encoded.write(to: symbolic)
            try encoded.write(to: hard)
            try FileManager.default.createSymbolicLink(
                at: requests(directory).appendingPathComponent("symbolic.json"), withDestinationURL: symbolic)
            try FileManager.default.linkItem(at: hard, to: requests(directory).appendingPathComponent("hard.json"))

            #expect(queue.drain(now: now).isEmpty)
            // The second name is removed, the file under its other name is not.
            #expect(try files(directory) == ["symbolic.json"])
            #expect(try Data(contentsOf: symbolic) == encoded)
            #expect(try Data(contentsOf: hard) == encoded)
        }
    }

    /// Swaps the folder for a link while it is drained. No test can stop `drain` halfway, so
    /// this relies on many tries: it cannot fail by chance, but could miss a mistake.
    @Test func aFolderSwappedForALinkIsNotTouched() throws {
        try withTemporaryFolder { folder in
            let manager = FileManager.default
            let shared = folder.appendingPathComponent("shared", isDirectory: true)
            let elsewhere = folder.appendingPathComponent("elsewhere", isDirectory: true)
            try manager.createDirectory(at: requests(shared), withIntermediateDirectories: true)
            try manager.createDirectory(at: elsewhere, withIntermediateDirectories: false)
            let names = (0..<20).flatMap { ["\($0).json", "\($0).claimed"] }.sorted()
            for name in names {
                let file = elsewhere.appendingPathComponent(name)
                try Data("keep".utf8).write(to: file)
                try manager.setAttributes(
                    [.modificationDate: Date(timeIntervalSinceNow: -90)], ofItemAtPath: file.path)
            }
            let link = folder.appendingPathComponent("link")
            try manager.createSymbolicLink(at: link, withDestinationURL: elsewhere)

            let queue = RequestQueue(directory: shared)
            let path = requests(shared).path
            let stop = Collected<Bool>()
            let swapper = DispatchGroup()
            DispatchQueue.global().async(group: swapper) {
                // Exchanges the folder and the link in one step, again and again.
                while stop.values.isEmpty { _ = renamex_np(path, link.path, UInt32(RENAME_SWAP)) }
            }
            for _ in 0..<3000 { _ = queue.drain(now: now) }
            stop.append([true])
            swapper.wait()

            #expect(try manager.contentsOfDirectory(atPath: elsewhere.path).sorted() == names)
        }
    }

    @Test func enqueueWritesAtomically() throws {
        try withTemporaryFolder { directory in
            let queue = RequestQueue(directory: directory)
            let item = request()
            try queue.enqueue(item)
            let file = requests(directory).appendingPathComponent("\(item.id.uuidString).json")
            // A second link keeps the first inode in use, so it cannot be handed out again.
            let first = directory.appendingPathComponent("first")
            try FileManager.default.linkItem(at: file, to: first)
            try queue.enqueue(item)
            let manager = FileManager.default
            let old = try manager.attributesOfItem(atPath: first.path)[.systemFileNumber] as? Int
            let new = try manager.attributesOfItem(atPath: file.path)[.systemFileNumber] as? Int
            #expect(old != new)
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

private final class Collected<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [Value] = []

    var values: [Value] {
        lock.lock()
        defer { lock.unlock() }
        return stored
    }

    func append(_ new: [Value]) {
        lock.lock()
        defer { lock.unlock() }
        stored += new
    }
}
