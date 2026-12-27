import RapidFileCore
import Testing

@Test func appGroupNeedsATeamPrefix() {
    #expect(AppGroup.identifier(from: "ABCDE12345.de.example.app") == "ABCDE12345.de.example.app")
    // Without a team the build setting expands to nothing.
    #expect(AppGroup.identifier(from: ".de.example.app") == nil)
    #expect(AppGroup.identifier(from: "") == nil)
    #expect(AppGroup.identifier(from: nil) == nil)
}
