import RapidFileCore
import Testing

@Suite struct HeldKeysTests {
    /// A tracker after one of the app's windows was closed.
    private func closed() -> HeldKeys {
        var keys = HeldKeys()
        keys.windowClosed()
        return keys
    }

    private func drops(
        _ keys: inout HeldKeys, _ press: HeldKeys.Press, answer: Bool = true, cancel: Bool = false
    ) -> Bool {
        keys.drops(press, isAnswer: answer, isCancel: cancel)
    }

    @Test func repeatsPassWhileNoWindowWasClosed() {
        var keys = HeldKeys()
        let dropped = drops(&keys, .repeated)
        #expect(!dropped)
    }

    /// Also in a window that is not tracked, such as "About".
    @Test func repeatedCancelKeysAreAlwaysDropped() {
        var keys = HeldKeys()
        let untouched = drops(&keys, .repeated, cancel: true)
        _ = drops(&keys, .down, cancel: true)
        let afterPress = drops(&keys, .repeated, cancel: true)
        #expect(untouched && afterPress)
    }

    @Test func repeatedAnswersAreDroppedAfterAClose() {
        var keys = closed()
        let first = drops(&keys, .repeated)
        let second = drops(&keys, .repeated)
        #expect(first && second)
    }

    /// ⌘ let go before W: the "w" still repeating must not be typed.
    @Test func everyRepeatIsDroppedAfterAClose() {
        var keys = closed()
        let letter = drops(&keys, .repeated, answer: false)
        #expect(letter)
    }

    @Test func releasingAnAnswerKeyEndsIt() {
        var keys = closed()
        let up = drops(&keys, .up)
        let repeated = drops(&keys, .repeated)
        #expect(!up && !repeated)
    }

    @Test func releasingAnotherKeyDoesNotEndIt() {
        var keys = closed()
        _ = drops(&keys, .up, answer: false)
        let repeated = drops(&keys, .repeated)
        #expect(repeated)
    }

    /// The release may go to another app; a new press shows the old key is up.
    @Test func aNewPressEndsItAndItsOwnRepeatsPass() {
        for answer in [true, false] {
            var keys = closed()
            let down = drops(&keys, .down, answer: answer)
            let repeated = drops(&keys, .repeated)
            #expect(!down && !repeated)
        }
    }

    @Test func everyCloseStartsAgain() {
        var keys = closed()
        _ = drops(&keys, .down)
        keys.windowClosed()
        let repeated = drops(&keys, .repeated)
        #expect(repeated)
    }
}
