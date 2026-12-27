import Foundation
import RapidFileCore
import Testing

@Test func appGroupNeedsATeamPrefix() {
    #expect(AppGroup.identifier(from: "ABCDE12345.de.example.app") == "ABCDE12345.de.example.app")
    // Without a team the build setting expands to nothing.
    #expect(AppGroup.identifier(from: ".de.example.app") == nil)
    #expect(AppGroup.identifier(from: "") == nil)
    #expect(AppGroup.identifier(from: nil) == nil)
}

@Test func sharedDirectoryMustBeReadableAndWritable() throws {
    try withTemporaryFolder { base in
        #expect(AppGroup.usable(base) == base)
        let left = try FileManager.default.contentsOfDirectory(atPath: base.path)
        #expect(left.isEmpty)

        #expect(AppGroup.usable(nil) == nil)
        #expect(AppGroup.usable(base.appendingPathComponent("missing")) == nil)
        let file = base.appendingPathComponent("file")
        try Data().write(to: file)
        #expect(AppGroup.usable(file) == nil)
        for rights in [0o555, 0o333, 0o000] {
            try withRights(rights, on: base) {
                #expect(AppGroup.usable(base) == nil, "\(String(rights, radix: 8))")
            }
        }
    }
}
