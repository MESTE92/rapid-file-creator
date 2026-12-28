import Foundation
import RapidFileCore
import Testing

@Suite struct SettingsStoreTests {
    // The settings file exactly as this version writes it, with sorted keys.
    static let currentFormat = #"""
        {"didFinishOnboarding":true,"showsHiddenFileHint":false,"types":[\#
        {"id":"txt","isBuiltIn":true,"isEnabled":false,"isExecutable":false,"label":"Notes",\#
        "naming":{"ext":{"_0":"txt"}},"template":"Hello\n"},\#
        {"id":"C0FFEE","isBuiltIn":false,"isEnabled":true,"isExecutable":true,"label":"Make",\#
        "naming":{"fixed":{"_0":"Makefile"}},"template":""}]}
        """#

    private func file(_ folder: URL, _ name: String = "settings.json") -> URL {
        folder.appendingPathComponent(name)
    }

    private func catalog(_ id: String) throws -> FileType {
        try #require(FileTypeCatalog.builtIn.first { $0.id == id })
    }

    private func inode(_ url: URL) throws -> Int {
        try #require(FileManager.default.attributesOfItem(atPath: url.path)[.systemFileNumber] as? Int)
    }

    private func hasBrokenCopy(_ folder: URL) -> Bool {
        FileManager.default.fileExists(atPath: file(folder, "settings.broken.json").path)
    }

    /// Stands for the app's own container, which keeps the copy of a damaged file.
    private func own(_ folder: URL) -> URL {
        folder.appendingPathComponent("own", isDirectory: true)
    }

    /// The store as the app sets it up.
    private func appStore(_ folder: URL) -> SettingsStore {
        SettingsStore(directory: folder, backupDirectory: own(folder))
    }

    private func copy(_ folder: URL) throws -> String {
        try String(contentsOf: file(own(folder), "settings.broken.json"), encoding: .utf8)
    }

    private func changedSettings() -> AppSettings {
        var settings = AppSettings.standard
        settings.types.reverse()
        settings.types[0].isEnabled = true
        settings.types[0].label = "Changed"
        settings.types.append(FileType(id: UUID().uuidString, label: "Make", naming: .fixed("Makefile")))
        settings.showsHiddenFileHint = false
        settings.didFinishOnboarding = true
        return settings
    }

    @Test func standardValues() {
        #expect(AppSettings.standard.types == FileTypeCatalog.builtIn)
        #expect(AppSettings.standard.showsHiddenFileHint)
        #expect(!AppSettings.standard.didFinishOnboarding)
    }

    @Test func missingFileGivesStandard() throws {
        try withTemporaryFolder { folder in
            let missing = folder.appendingPathComponent("not-yet-there", isDirectory: true)
            #expect(SettingsStore(directory: missing).load() == .standard)
            #expect(!FileManager.default.fileExists(atPath: missing.path))
        }
    }

    @Test func roundTrip() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder.appendingPathComponent("new/deeper", isDirectory: true))
            let settings = changedSettings()
            try store.save(settings)
            #expect(store.load() == settings)
        }
    }

    @Test func currentFormatStaysReadable() throws {
        let decoded = try JSONDecoder().decode(AppSettings.self, from: Data(Self.currentFormat.utf8))
        #expect(decoded.didFinishOnboarding)
        #expect(!decoded.showsHiddenFileHint)
        #expect(
            decoded.types == [
                FileType(
                    id: "txt", label: "Notes", naming: .ext("txt"), template: "Hello\n",
                    isEnabled: false, isBuiltIn: true),
                FileType(
                    id: "C0FFEE", label: "Make", naming: .fixed("Makefile"), isExecutable: true),
            ])

        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        #expect(String(decoding: try encoder.encode(decoded), as: UTF8.self) == Self.currentFormat)
    }

    @Test func missingAndUnknownKeysAreTolerated() throws {
        let json = #"{"later":1,"types":[{"id":"a","naming":{"ext":{"_0":"a"}},"later":true}]}"#
        let decoded = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))
        #expect(decoded.types == [FileType(id: "a", label: "a", naming: .ext("a"))])
        #expect(decoded.showsHiddenFileHint)
        #expect(!decoded.didFinishOnboarding)
        #expect(try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8)) == .standard)
    }

    static let damaged = #"""
        {"didFinishOnboarding":true,"showsHiddenFileHint":"no","types":[
        {"id":"mine","label":"Mine","naming":{"ext":{"_0":"mine"}}},
        {"id":"no-naming","label":"x"},
        {"id":"strange","naming":{"regex":{"_0":"a"}}},
        {"naming":{"ext":{"_0":"no-id"}}},
        null, "text",
        {"id":"md","label":"x","naming":5},
        {"id":"txt","label":7,"isEnabled":"yes","template":null,"naming":{"ext":{"_0":"txt"}}},
        {"id":"last","naming":{"fixed":{"_0":"Last"}},"isExecutable":1,"isEnabled":false}]}
        """#

    @Test func damagedEntriesDoNotCostTheRest() throws {
        try withTemporaryFolder { folder in
            try Data(Self.damaged.utf8).write(to: file(folder))
            let loaded = try appStore(folder).loadForEditing()

            let expected = [
                FileType(id: "mine", label: "Mine", naming: .ext("mine")),
                try catalog("md"),
                try catalog("txt"),
                FileType(id: "last", label: "last", naming: .fixed("Last"), isEnabled: false),
            ]
            #expect(Array(loaded.types.prefix(expected.count)) == expected)
            #expect(loaded.types.count == FileTypeCatalog.builtIn.count + 2)
            #expect(loaded.didFinishOnboarding)
            #expect(loaded.showsHiddenFileHint)
            #expect(try copy(folder) == Self.damaged)
        }
    }

    @Test(arguments: [
        #"{"types":[{"id":"a"}]}"#,
        #"{"types":[{"naming":{"ext":{"_0":"a"}}}]}"#,
        #"{"types":[{"id":"sh","naming":{"ext":{"_0":"sh"}},"isExecutable":"yes"}]}"#,
        #"{"didFinishOnboarding":1}"#,
        #"{"types":{}}"#,
        #"{"types":null}"#,
        "[1]",
    ])
    func anythingSkippedOrReplacedKeepsACopy(json: String) throws {
        try withTemporaryFolder { folder in
            try Data(json.utf8).write(to: file(folder))
            _ = try appStore(folder).loadForEditing()
            #expect(hasBrokenCopy(own(folder)))
        }
    }

    @Test func missingKeysComeFromTheCatalogWithoutACopy() throws {
        try withTemporaryFolder { folder in
            let json = #"{"types":[{"id":"sh","naming":{"ext":{"_0":"sh"}}}]}"#
            try Data(json.utf8).write(to: file(folder))
            let loaded = try appStore(folder).loadForEditing()
            let shell = try catalog("sh")
            #expect(loaded.types.first == shell)
            #expect(!hasBrokenCopy(own(folder)))
        }
    }

    @Test func eachTypeIDOccursOnce() throws {
        try withTemporaryFolder { folder in
            let store = appStore(folder)
            var settings = AppSettings.standard
            var second = settings.types[0]
            second.label = "Second"
            settings.types[0].label = "First"
            settings.types.append(second)
            try store.save(settings)

            let loaded = try store.loadForEditing()
            #expect(loaded.types.map(\.id) == FileTypeCatalog.builtIn.map(\.id))
            #expect(loaded.types.first?.label == "First")
            // Something of the file is gone after the next save, so a copy is kept.
            #expect(hasBrokenCopy(own(folder)))
        }
    }

    // MARK: - Loading for editing

    @Test func loadForEditingAcceptsAMissingFile() throws {
        try withTemporaryFolder { folder in
            let missing = folder.appendingPathComponent("not-yet-there", isDirectory: true)
            let loaded = try SettingsStore(directory: missing).loadForEditing()
            #expect(loaded == .standard)
            #expect(!FileManager.default.fileExists(atPath: missing.path))
        }
    }

    @Test func loadForEditingThrowsIfTheFileCannotBeRead() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder)
            try store.save(changedSettings())
            try withRights(0o000, on: file(folder)) {
                #expect(throws: (any Error).self) { try store.loadForEditing() }
                #expect(store.load() == .standard)
            }
        }
    }

    @Test(arguments: ["{kaputt", #"{"types":[{"id":"a"}]}"#])
    func loadForEditingThrowsWithoutABackup(json: String) throws {
        try withTemporaryFolder { folder in
            let store = appStore(folder)
            try Data(json.utf8).write(to: file(folder))
            try FileManager.default.createDirectory(at: own(folder), withIntermediateDirectories: false)
            try withRights(0o555, on: own(folder)) {
                #expect(throws: (any Error).self) { try store.loadForEditing() }
                _ = store.load()  // the extension carries on
            }
            // Without a folder for the copy there is none either.
            #expect(throws: (any Error).self) { try SettingsStore(directory: folder).loadForEditing() }
            let settings = try store.loadForEditing()
            #expect(settings == store.load())
            #expect(hasBrokenCopy(own(folder)))
        }
    }

    @Test func loadForEditingNeedsNoBackupForAHealthyFile() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder)
            let settings = changedSettings()
            try store.save(settings)
            try withRights(0o555, on: folder) {
                let loaded = try store.loadForEditing()
                #expect(loaded == settings)
            }
        }
    }

    // MARK: - Files

    /// Another program can read the shared folder: what was read there must not be written
    /// back under another name, or a file of the user could reach that program.
    @Test func theCopyNeverGoesIntoTheSharedFolder() throws {
        try withTemporaryFolder { folder in
            let shared = folder.appendingPathComponent("shared", isDirectory: true)
            try FileManager.default.createDirectory(at: shared, withIntermediateDirectories: false)
            try Data("older".utf8).write(to: file(shared, "settings.broken.json"))
            try Data("{kaputt".utf8).write(to: file(shared))
            let store = SettingsStore(directory: shared, backupDirectory: own(folder))
            #expect(try store.loadForEditing() == .standard)
            #expect(try copy(folder) == "{kaputt")
            // An old copy stays where it was, unchanged.
            let old = try String(contentsOf: file(shared, "settings.broken.json"), encoding: .utf8)
            #expect(old == "older")
            let left = try FileManager.default.contentsOfDirectory(atPath: shared.path).sorted()
            #expect(left == ["settings.broken.json", "settings.json"])
        }
    }

    @Test func loadWritesNothing() throws {
        try withTemporaryFolder { folder in
            try Data("{kaputt".utf8).write(to: file(folder))
            #expect(appStore(folder).load() == .standard)
            #expect(SettingsStore(directory: folder).load() == .standard)
            let left = try FileManager.default.contentsOfDirectory(atPath: folder.path)
            #expect(left == ["settings.json"])
        }
    }

    @Test func emptyFileKeepsTheOlderCopy() throws {
        try withTemporaryFolder { folder in
            try FileManager.default.createDirectory(at: own(folder), withIntermediateDirectories: false)
            try Data("useful".utf8).write(to: file(own(folder), "settings.broken.json"))
            try Data().write(to: file(folder))
            #expect(try appStore(folder).loadForEditing() == .standard)
            #expect(try copy(folder) == "useful")
        }
    }

    @Test func sameCopyIsNotWrittenAgain() throws {
        try withTemporaryFolder { folder in
            let store = appStore(folder)
            try Data("{kaputt".utf8).write(to: file(folder))
            _ = try store.loadForEditing()
            let first = try inode(file(own(folder), "settings.broken.json"))
            _ = try store.loadForEditing()
            #expect(try inode(file(own(folder), "settings.broken.json")) == first)
        }
    }

    @Test func savingReplacesTheFileAtomically() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder)
            try store.save(.standard)
            // A second link keeps the first inode in use, so it cannot be handed out again.
            try FileManager.default.linkItem(at: file(folder), to: file(folder, "first"))
            try store.save(changedSettings())
            #expect(try inode(file(folder)) != inode(file(folder, "first")))
        }
    }

    @Test func brokenFileGivesStandard() throws {
        try withTemporaryFolder { folder in
            try FileManager.default.createDirectory(at: own(folder), withIntermediateDirectories: false)
            try Data("older".utf8).write(to: file(own(folder), "settings.broken.json"))
            try Data("{kaputt".utf8).write(to: file(folder))
            #expect(try appStore(folder).loadForEditing() == .standard)
            #expect(try copy(folder) == "{kaputt")
            #expect(try String(contentsOf: file(folder), encoding: .utf8) == "{kaputt")
        }
    }

    // MARK: - Only a plain file is read

    /// Another program can write to the shared folder and put something else there.
    enum Planted: CaseIterable {
        case symbolicLink, hardLink, directory, pipe, tooLarge
    }

    @Test(arguments: Planted.allCases)
    func onlyAPlainFileIsRead(planted: Planted) throws {
        try withTemporaryFolder { folder in
            let manager = FileManager.default
            let shared = folder.appendingPathComponent("shared", isDirectory: true)
            try manager.createDirectory(at: shared, withIntermediateDirectories: false)
            let secret = folder.appendingPathComponent("secret.txt")
            try Data("secret".utf8).write(to: secret)
            switch planted {
            case .symbolicLink:
                try manager.createSymbolicLink(at: file(shared), withDestinationURL: secret)
            case .hardLink:
                try manager.linkItem(at: secret, to: file(shared))
            case .directory:
                try manager.createDirectory(at: file(shared), withIntermediateDirectories: false)
            case .pipe:
                #expect(mkfifo(file(shared).path, 0o600) == 0)
            case .tooLarge:
                #expect(manager.createFile(atPath: file(shared).path, contents: nil))
                #expect(truncate(file(shared).path, 16 * 1024 * 1024 + 1) == 0)
            }
            let store = SettingsStore(directory: shared, backupDirectory: own(folder))
            #expect(store.load() == .standard)
            #expect(throws: (any Error).self) { try store.loadForEditing() }
            #expect(!hasBrokenCopy(shared))
            #expect(!hasBrokenCopy(own(folder)))
        }
    }

    @Test func theOldCopyIsNotReadThroughALink() throws {
        try withTemporaryFolder { folder in
            let secret = folder.appendingPathComponent("secret.txt")
            try Data("{kaputt".utf8).write(to: secret)
            try Data("{kaputt".utf8).write(to: file(folder))
            try FileManager.default.createDirectory(at: own(folder), withIntermediateDirectories: false)
            let copy = file(own(folder), "settings.broken.json")
            try FileManager.default.createSymbolicLink(at: copy, withDestinationURL: secret)
            _ = try appStore(folder).loadForEditing()
            // The link is replaced by a real copy, although its target holds the same.
            let type = try FileManager.default.attributesOfItem(atPath: copy.path)[.type] as? FileAttributeType
            #expect(type == .typeRegular)
        }
    }

    @Test func newBuiltInsAreAppended() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder)
            var old = changedSettings()
            old.types.removeAll { $0.id == "swift" || $0.id == "txt" }
            try store.save(old)

            let loaded = store.load()
            #expect(Array(loaded.types.prefix(old.types.count)) == old.types)
            let appended = loaded.types.dropFirst(old.types.count)
            #expect(appended.map(\.id) == ["txt", "swift"])
            #expect(appended.allSatisfy { !$0.isEnabled && $0.isBuiltIn })
        }
    }

    @Test func unreadableDirectoryGivesStandard() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder)
            let settings = changedSettings()
            try store.save(settings)
            // Loading needs no write access: the extension only reads.
            try withRights(0o555, on: folder) {
                #expect(store.load() == settings)
            }
            try withRights(0o000, on: folder) {
                #expect(store.load() == .standard)
            }
        }
    }
}

@Suite struct HiddenFileHintTests {
    @Test func hintIsDueForDotFilesUnlessSwitchedOff() {
        var settings = AppSettings.standard
        #expect(settings.hiddenFileHintIsDue(forFileNamed: ".env"))
        #expect(!settings.hiddenFileHintIsDue(forFileNamed: "a.env"))
        settings.showsHiddenFileHint = false
        #expect(!settings.hiddenFileHintIsDue(forFileNamed: ".env"))
    }

    @Test func turningTheHintOffChangesOnlyThisValue() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder)
            var settings = AppSettings.standard
            settings.types[0].label = "Mine"
            settings.didFinishOnboarding = true
            try store.save(settings)
            try store.turnOffHiddenFileHint()
            settings.showsHiddenFileHint = false
            #expect(store.load() == settings)
        }
    }

    @Test func turningTheHintOffSavesNothingIfLoadingFails() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder)
            try store.save(.standard)
            let file = folder.appendingPathComponent("settings.json")
            let before = try Data(contentsOf: file)
            try withRights(0o000, on: file) {
                #expect(throws: (any Error).self) { try store.turnOffHiddenFileHint() }
            }
            let after = try Data(contentsOf: file)
            #expect(after == before)
        }
    }
}
