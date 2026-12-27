/// Which window gets the keyboard after one of the app's windows was closed.
public enum KeyboardHandover {
    public struct Window<ID: Hashable> {
        public let id: ID
        let level: Int
        let isVisible: Bool
        let isMessage: Bool

        public init(id: ID, level: Int, isVisible: Bool, isMessage: Bool) {
            self.id = id
            self.level = level
            self.isVisible = isVisible
            self.isMessage = isMessage
        }
    }

    /// `windows` are the open ones in the order of their last use, the latest one last.
    /// Returns the highest visible one, among equals the one used last, or nil if the
    /// keyboard stays where it is: the app is not active, or another window than the closed
    /// one has it. A message still takes it from a window that is none, so that a key meant
    /// for the message does not answer that window. A key window that was opened after the
    /// close, so is not in `openAtClose`, always keeps it: the user is about to type there.
    public static func next<ID>(
        isActive: Bool, key: ID?, closed: ID, openAtClose: Set<ID>, windows: [Window<ID>]
    ) -> ID? {
        // `max` takes the first of equals, so the latest comes first.
        let candidates = windows.reversed().filter { $0.isVisible && $0.id != closed }
        guard isActive, let next = candidates.max(by: { $0.level < $1.level }) else { return nil }
        if key == nil || key == closed { return next.id }
        if windows.contains(where: { $0.id == key && !openAtClose.contains($0.id) }) { return nil }
        let isKeyMessage = windows.contains { $0.id == key && $0.isMessage }
        return next.isMessage && !isKeyMessage ? next.id : nil
    }
}
