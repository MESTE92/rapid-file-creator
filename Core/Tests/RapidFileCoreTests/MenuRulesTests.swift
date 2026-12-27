import Foundation
import RapidFileCore
import Testing

private func type(_ id: String, _ label: String, enabled: Bool = true) -> FileType {
    FileType(id: id, label: label, naming: .ext(id), isEnabled: enabled)
}

private let types = [type("a", "A"), type("off", "Off", enabled: false), type("b", "B")]

@Test func menuShowsEnabledTypesInStoredOrder() {
    #expect(MenuRules.types(in: AppSettings(types: types)).map(\.id) == ["a", "b"])
}

@Test(arguments: [
    (1, "B (.b)", "b"),
    (0, "B (.b)", "b"),  // the order changed since the menu was built
    (9, "A (.a)", "a"),  // the list became shorter
    (-1, "A (.a)", "a"),
])
func chosenTypeIsFoundByTagAndTitle(tag: Int, title: String, id: String) {
    #expect(MenuRules.chosenType(tag: tag, title: title, in: AppSettings(types: types))?.id == id)
}

@Test func unknownTitleChoosesNothing() {
    let settings = AppSettings(types: types)
    #expect(MenuRules.chosenType(tag: 0, title: "Off (.off)", in: settings) == nil)
    #expect(MenuRules.chosenType(tag: 0, title: "gone", in: settings) == nil)
}

@Test func tagDecidesBetweenEqualTitles() {
    let settings = AppSettings(types: [
        FileType(id: "1", label: "Same", naming: .ext("x")),
        FileType(id: "2", label: "Same", naming: .ext("x")),
    ])
    #expect(MenuRules.chosenType(tag: 1, title: "Same (.x)", in: settings)?.id == "2")
}

@Test(arguments: [
    ("/Users/x/Documents", true, true),
    ("/Users/x", true, true),
    ("/Users/x/Desktop", true, false),
    ("/Users/x/Desktop/project", true, true),
    ("/Users/x/Desktop-old", true, true),
    ("/Users/x/Documents", false, false),
])
func fileIsRevealedFromFreeSpaceExceptOnTheDesktopItself(path: String, freeSpace: Bool, reveals: Bool) {
    let desktop = URL(fileURLWithPath: "/Users/x/Desktop", isDirectory: true)
    let folder = URL(fileURLWithPath: path, isDirectory: true)
    #expect(MenuRules.revealsFile(onFreeSpace: freeSpace, folder: folder, desktop: desktop) == reveals)
}

@Test func selectedItemMustBeAFolder() throws {
    try withTemporaryFolder { base in
        let manager = FileManager.default
        func item(_ name: String) -> URL { base.appendingPathComponent(name) }
        try manager.createDirectory(at: item("folder"), withIntermediateDirectories: false)
        try manager.createDirectory(at: item("App.app"), withIntermediateDirectories: false)
        try Data().write(to: item("file.txt"))
        try manager.createSymbolicLink(at: item("to-folder"), withDestinationURL: item("folder"))
        try manager.createSymbolicLink(at: item("to-app"), withDestinationURL: item("App.app"))
        try manager.createSymbolicLink(at: item("to-file"), withDestinationURL: item("file.txt"))
        try manager.createSymbolicLink(at: item("dangling"), withDestinationURL: item("gone"))

        let real = item("folder").resolvingSymlinksInPath().path
        #expect(MenuRules.folder(forSelected: item("folder"))?.path == real)
        #expect(MenuRules.folder(forSelected: item("to-folder"))?.path == real)
        for name in ["App.app", "file.txt", "to-app", "to-file", "dangling", "missing"] {
            #expect(MenuRules.folder(forSelected: item(name)) == nil, "\(name)")
        }
    }
}

@Test func menuEntriesMapToActions() {
    let settings = AppSettings(types: types)
    #expect(MenuRules.action(tag: 1, title: "B (.b)", in: settings) == .create(typeID: "b"))
    #expect(MenuRules.action(tag: MenuRules.clipboardTag, title: "any", in: settings) == .clipboard)
    #expect(MenuRules.action(tag: MenuRules.otherNameTag, title: "any", in: settings) == .otherName)
    #expect(MenuRules.action(tag: 0, title: "gone", in: settings) == nil)
    let nothingEnabled = AppSettings(types: [])
    #expect(MenuRules.action(tag: MenuRules.clipboardTag, title: "", in: nothingEnabled) == .clipboard)
}
