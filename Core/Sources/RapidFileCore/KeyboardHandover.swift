/// Which window gets the keyboard after one of the app's windows was closed.
public enum KeyboardHandover {
    /// The front-most window that is still open, or nil if the keyboard stays where it is:
    /// the app is not active, or another window than the closed one already has it.
    public static func next<ID: Hashable>(
        isActive: Bool, key: ID?, closed: ID, frontToBack: [ID], open: Set<ID>
    ) -> ID? {
        guard isActive, key == nil || key == closed else { return nil }
        return frontToBack.first { $0 != closed && open.contains($0) }
    }
}
