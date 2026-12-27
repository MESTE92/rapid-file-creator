import RapidFileCore
import Testing

private func next(
    isActive: Bool = true, key: Int? = nil, frontToBack: [Int] = [1, 2, 3], open: Set<Int> = [2, 3]
) -> Int? {
    KeyboardHandover.next(isActive: isActive, key: key, closed: 1, frontToBack: frontToBack, open: open)
}

@Test func theFrontMostOpenWindowTakesTheKeyboard() {
    // 1 is the closed window, still on screen for a moment.
    #expect(next() == 2)
    #expect(next(frontToBack: [9, 3, 2]) == 3)
}

@Test func aClosedWindowThatIsStillKeyDoesNotKeepTheKeyboard() {
    #expect(next(key: 1) == 2)
}

@Test func aWindowThatAlreadyHasTheKeyboardKeepsIt() {
    #expect(next(key: 3) == nil)
    #expect(next(key: 9) == nil)
}

@Test func nothingHappensWhileTheAppIsNotActive() {
    #expect(next(isActive: false) == nil)
}

@Test func withoutAnOpenWindowOnScreenNobodyTakesIt() {
    #expect(next(open: []) == nil)
    #expect(next(frontToBack: []) == nil)
}
