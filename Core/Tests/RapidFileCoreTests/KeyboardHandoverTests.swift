import RapidFileCore
import Testing

private typealias Window = KeyboardHandover.Window<String>

private func window(_ id: String, level: Int = 3, isVisible: Bool = true) -> Window {
    Window(id: id, level: level, isVisible: isVisible, isMessage: false)
}

private func message(_ id: String) -> Window {
    Window(id: id, level: 9, isVisible: true, isMessage: true)
}

/// `windows` are given in the order of their last use, the latest one last.
private func next(
    _ windows: [Window], closed: String = "closed", key: String? = nil, isActive: Bool = true
) -> String? {
    KeyboardHandover.next(isActive: isActive, key: key, closed: closed, windows: windows)
}

@Test func theHighestLevelWinsOverLaterUse() {
    #expect(next([message("message"), window("panel", level: 8), window("name")]) == "message")
    #expect(next([window("panel", level: 8), window("name")]) == "panel")
}

@Test func amongEqualLevelsTheOneUsedLastWins() {
    #expect(next([window("a"), window("b")]) == "b")
    #expect(next([window("b"), window("a")]) == "a")
}

@Test func threeMessagesClosedOneAfterAnother() {
    var windows = [message("first"), message("second"), message("third")]
    for (closed, expected) in [("third", "second"), ("second", "first")] {
        windows.removeLast()
        #expect(next(windows, closed: closed) == expected)
    }
}

@Test func aMessageTakesTheKeyboardFromAWindowBelowIt() {
    let windows = [window("a"), message("message"), window("b")]
    #expect(next(windows, key: "b") == "message")
    #expect(next(windows, key: "a") == "message")
}

@Test func aClipboardWindowWithTwoMessages() {
    let windows = [window("clipboard"), message("lower"), message("upper")]
    #expect(next(windows, key: "clipboard") == "upper")
    // AppKit already chose a message: it keeps the keyboard.
    #expect(next(windows, key: "lower") == nil)
}

@Test func aWindowThatIsNoMessageLeavesTheKeyboardWhereItIs() {
    #expect(next([window("a"), window("b")], key: "a") == nil)
}

@Test func aClosedWindowThatIsStillKeyDoesNotKeepTheKeyboard() {
    #expect(next([window("a"), window("closed")], key: "closed") == "a")
}

@Test func hiddenWindowsAreSkipped() {
    #expect(next([window("a"), window("b", isVisible: false)]) == "a")
}

@Test func nothingHappensWhileTheAppIsNotActive() {
    #expect(next([message("message")], isActive: false) == nil)
}

@Test func nothingIsLeftButTheClosedWindow() {
    #expect(next([]) == nil)
    #expect(next([window("closed")]) == nil)
}
