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

    @Test(arguments: [#"{"types":[{"id":"a"}]}"#, #"{"types":[{"naming":{"ext":{"_0":"a"}}}]}"#])
    func idAndNamingAreRequired(json: String) {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))
        }
    }

    @Test func brokenFileGivesStandard() throws {
        try withTemporaryFolder { folder in
            let store = SettingsStore(directory: folder)
            try Data("older".utf8).write(to: file(folder, "settings.broken.json"))
            try Data("{kaputt".utf8).write(to: file(folder))
            #expect(store.load() == .standard)
            #expect(try String(contentsOf: file(folder, "settings.broken.json"), encoding: .utf8) == "{kaputt")
            #expect(try String(contentsOf: file(folder), encoding: .utf8) == "{kaputt")
        }
    }

    @Test func brokenFileInReadOnlyDirectoryGivesStandard() throws {
        try withTemporaryFolder { folder in
            try Data("{kaputt".utf8).write(to: file(folder))
            try withRights(0o555, on: folder) {
                #expect(SettingsStore(directory: folder).load() == .standard)
            }
            #expect(!FileManager.default.fileExists(atPath: file(folder, "settings.broken.json").path))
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
