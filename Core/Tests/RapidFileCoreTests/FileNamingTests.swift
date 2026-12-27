import RapidFileCore
import Testing

@Test func counting() {
    #expect(FileNaming.fileName(base: "Neue Datei", ext: "txt", attempt: 1) == "Neue Datei.txt")
    #expect(FileNaming.fileName(base: "Neue Datei", ext: "txt", attempt: 2) == "Neue Datei 2.txt")
}

@Test func countingWithoutExtension() {
    #expect(FileNaming.fileName(base: "Makefile", ext: "", attempt: 1) == "Makefile")
    #expect(FileNaming.fileName(base: "Makefile", ext: "", attempt: 2) == "Makefile 2")
}

@Test func extensionInput() {
    #expect(FileNaming.normalizedExtension(" .conf ") == "conf")
    #expect(FileNaming.normalizedExtension("tar.gz") == "tar.gz")
}

@Test(arguments: [
    ("", FileNaming.NameError.empty),
    ("  ", .empty),
    ("a/b", .invalidCharacter),
    ("a:b", .invalidCharacter),
    ("a\0b", .invalidCharacter),
    ("a/\u{301}b", .invalidCharacter),  // combining mark must not hide the slash
    (".", .reserved),
    ("..", .reserved),
    (String(repeating: "a", count: 256), .tooLong),
    (String(repeating: "ä", count: 128), .tooLong),  // 128 characters, 256 bytes
])
func invalidNames(name: String, error: FileNaming.NameError) {
    #expect(throws: error) { try FileNaming.validate(name) }
}

@Test(arguments: ["Größe 📄.txt", ".env", "...", String(repeating: "a", count: 255)])
func validNames(name: String) {
    #expect(throws: Never.self) { try FileNaming.validate(name) }
}
