/// Handles items one after another, also while more are being added.
@MainActor
public final class SerialBacklog<Item: Sendable> {
    private var waiting: [Item] = []
    private var isRunning = false

    public init() {}

    /// Forgets the waiting items that match. The one being handled is not affected.
    public func drop(where matches: (Item) -> Bool) {
        waiting.removeAll(where: matches)
    }

    /// Takes the items at once. Only one call at a time works through the backlog; a call
    /// that arrives meanwhile leaves its items to the running one and returns.
    public func process(adding items: [Item], with handle: @MainActor (Item) async -> Void) async {
        waiting += items
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        while !waiting.isEmpty {
            await handle(waiting.removeFirst())
        }
    }
}
