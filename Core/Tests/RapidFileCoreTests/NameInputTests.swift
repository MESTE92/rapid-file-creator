import Foundation
import RapidFileCore
import Testing

private let types = FileTypeCatalog.builtIn

@Test func knownExtensionGivesTheTypeEvenIfSwitchedOff() throws {
    let result = try NameInput(name: "deploy.sh").resolved(types: types)
    #expect(result.name == "deploy.sh")
    #expect(result.type?.id == "sh")
}

@Test func surroundingSpaceIsRemoved() throws {
    #expect(try NameInput(name: " notes.md ").resolved(types: types).name == "notes.md")
    #expect(try NameInput(name: "notes.md\n").resolved(types: types).name == "notes.md")
}

@Test func nameWithoutExtensionHasNoType() throws {
    let result = try NameInput(name: "Makefile").resolved(types: types)
    #expect(result.name == "Makefile")
    #expect(result.type == nil)
}

@Test(arguments: [
    ("", FileNaming.NameError.empty), ("   ", .empty), ("a/b", .invalidCharacter), ("..", .reserved),
])
func invalidInputThrows(name: String, error: FileNaming.NameError) {
    #expect(throws: error) { try NameInput(name: name).resolved(types: types) }
    #expect(throws: error) { try NameInput(name: name).file(types: types) }
}

@Test func typedNameGetsTemplateAndRightsOfItsType() throws {
    let script = try NameInput(name: "deploy.sh").file(types: types)
    #expect(script == NewFile(name: "deploy.sh", contents: Data("#!/bin/bash\n".utf8), isExecutable: true))
    let unknown = try NameInput(name: "a.unknown").file(types: types)
    #expect(unknown == NewFile(name: "a.unknown", contents: Data(), isExecutable: false))
}

@Test func textIsTakenByteForByteInsteadOfTheTemplate() throws {
    let text = "\u{FEFF}  Grüße 📄\r\n\tend"
    let script = try NameInput(name: "a.sh").file(types: types, text: text)
    #expect(Array(script.contents) == Array(text.utf8))
    #expect(script.isExecutable)
    let page = try NameInput(name: "a.html").file(types: types, text: "")
    #expect(page.contents.isEmpty)
    #expect(!page.isExecutable)
}

@Test(arguments: [
    ("Neue Datei.txt", "Neue Datei"),
    ("Größe 📄 2.txt", "Größe 📄 2"),
    ("archive.tar.gz", "archive.tar"),
    ("Makefile", "Makefile"),
    (".env", ".env"),
    ("", ""),
])
func selectionCoversThePartBeforeTheExtension(name: String, stem: String) {
    #expect(NameInput(name: name).stemLength == stem.utf16.count)
}

@Test func shortTextIsShownCompletely() {
    let preview = TextPreview("a\nb", maxLines: 3, maxCharacters: 100)
    #expect(preview.text == "a\nb")
    #expect(!preview.isShortened)
}

@Test func previewIsLimitedInLines() {
    let preview = TextPreview("1\r\n2\n3\n4", maxLines: 2, maxCharacters: 100)
    #expect(preview.text == "1\n2")
    #expect(preview.isShortened)
}

@Test func previewIsLimitedInCharacters() {
    let preview = TextPreview(String(repeating: "x", count: 1_000_000), maxLines: 8, maxCharacters: 10)
    #expect(preview.text == String(repeating: "x", count: 10))
    #expect(preview.isShortened)
    // One visible character can consist of any number of code points.
    let stacked = "a" + String(repeating: "\u{301}", count: 100_000)
    #expect(TextPreview(stacked, maxLines: 8, maxCharacters: 10).text.unicodeScalars.count == 10)
}
