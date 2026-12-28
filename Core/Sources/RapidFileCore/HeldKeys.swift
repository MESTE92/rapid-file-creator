/// A key still held when one of the app's windows closes must not answer the window that gets
/// the keyboard next. From a close until that key is released, every repeat is dropped, since
/// the "w" of ⌘W goes on repeating when ⌘ is let go first. Repeats of a key pressed after
/// that pass: holding Return in a text is typing. A repeated key never closes or cancels
/// anything, also not in a window whose closing is not noticed.
public struct HeldKeys: Sendable {
    public enum Press: Sendable {
        case down, repeated, up
    }

    private var isWaiting = false

    public init() {}

    public mutating func windowClosed() {
        isWaiting = true
    }

    /// Whether to drop the key event. `isCancel`: a key that closes or cancels a window;
    /// `isAnswer`: one of those or Return.
    public mutating func drops(_ press: Press, isAnswer: Bool, isCancel: Bool = false) -> Bool {
        switch press {
        case .repeated:
            return isCancel || isWaiting
        case .down:
            // The release may have gone elsewhere; a new press shows the old key is up.
            isWaiting = false
        case .up:
            if isAnswer { isWaiting = false }
        }
        return false
    }
}
