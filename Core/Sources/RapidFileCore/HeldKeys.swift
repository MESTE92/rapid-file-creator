/// A key still held when one of the app's windows closes must not answer the window that gets
/// the keyboard next. From a close until that key is released, repeats of the answer keys are
/// dropped. Repeats of a key pressed after that pass: holding Return in a text is typing.
public struct HeldKeys: Sendable {
    public enum Press: Sendable {
        case down, repeated, up
    }

    private var isWaiting = false

    public init() {}

    public mutating func windowClosed() {
        isWaiting = true
    }

    /// Whether to drop the key event. `isAnswer`: one of the keys that answer or close a window.
    public mutating func drops(_ press: Press, isAnswer: Bool) -> Bool {
        switch press {
        case .repeated:
            return isWaiting && isAnswer
        case .down:
            // The release may have gone elsewhere; a new press shows the old key is up.
            isWaiting = false
        case .up:
            if isAnswer { isWaiting = false }
        }
        return false
    }
}
