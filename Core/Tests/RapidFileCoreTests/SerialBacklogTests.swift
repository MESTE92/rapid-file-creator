import RapidFileCore
import Testing

@MainActor
private final class Gate {
    private var waiting: CheckedContinuation<Void, Never>?

    var isClosedOn: Bool { waiting != nil }

    func wait() async {
        await withCheckedContinuation { waiting = $0 }
    }

    func open() {
        waiting?.resume()
        waiting = nil
    }
}

@MainActor
@Test func itemsAddedDuringARunAreHandledByThatRun() async {
    let backlog = SerialBacklog<Int>()
    let gate = Gate()
    var events: [String] = []

    let handle: @MainActor (Int) async -> Void = { item in
        events.append("start \(item)")
        if item == 1 { await gate.wait() }
        events.append("end \(item)")
    }
    let first = Task { await backlog.process(adding: [1, 2], with: handle) }
    while !gate.isClosedOn { await Task.yield() }

    // Returns at once; the running call takes the item over.
    await backlog.process(adding: [3], with: handle)
    #expect(events == ["start 1"])

    gate.open()
    await first.value
    #expect(events == ["start 1", "end 1", "start 2", "end 2", "start 3", "end 3"])

    await backlog.process(adding: [4], with: handle)
    #expect(events.last == "end 4")
}

@MainActor
@Test func waitingItemsCanBeDroppedDuringARun() async {
    let backlog = SerialBacklog<Int>()
    var handled: [Int] = []

    await backlog.process(adding: [1, 2, 3, 4, 5]) { item in
        handled.append(item)
        if item == 1 { backlog.drop { $0 % 2 == 0 } }
    }
    #expect(handled == [1, 3, 5])
}
