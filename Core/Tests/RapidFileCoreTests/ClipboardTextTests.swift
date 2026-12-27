import Foundation
import RapidFileCore
import Testing

private func read(
    _ data: Data?, text: Bool, anything: Bool = true, access: ClipboardText.Access = .mayAsk
) -> ClipboardText {
    ClipboardText(data: data, offersText: text, offersAnything: anything, access: access)
}

@Test func readBytesAreTheTextIncludingAByteOrderMark() {
    let data = Data("\u{FEFF}a\r\n".utf8)
    #expect(read(data, text: true) == .text("\u{FEFF}a\r\n"))
    // A paste the system allows although access is switched off.
    #expect(read(data, text: true, access: .denied) == .text("\u{FEFF}a\r\n"))
    #expect(read(Data(), text: true) == .noText)
}

@Test func missingDataIsOnlyCalledNoTextWhenThatIsCertain() {
    // Something is there, but no text: an image for example.
    #expect(read(nil, text: false) == .noText)
    #expect(read(nil, text: false, anything: false, access: .allowed) == .noText)
    // Text is announced but was not handed out.
    #expect(read(nil, text: true) == .unreadable)
    #expect(read(nil, text: true, access: .allowed) == .unreadable)
    // A refusal may also hide what is there.
    #expect(read(nil, text: false, anything: false) == .unreadable)
    #expect(read(nil, text: false, access: .denied) == .unreadable)
}
