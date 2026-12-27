import Foundation
import RapidFileCore
import Testing

@Suite struct FolderListTests {
    private func folder(_ path: String?, reachable: Bool = true, id: String? = nil) -> GrantedFolder {
        GrantedFolder(id: id ?? path ?? "?", path: path, name: "n", isReachable: reachable)
    }

    @Test func theSameFolderIsListedOnce() {
        let list = GrantedFolder.unique([
            folder("/Users/a/P"), folder("/Volumes/S", reachable: false), folder("/Users/a/P/"),
            folder("/Users/a/P/sub"),
        ])
        #expect(list.map(\.path) == ["/Users/a/P", "/Volumes/S", "/Users/a/P/sub"])
    }

    @Test func theReachableEntryWins() {
        let list = GrantedFolder.unique([folder("/Volumes/S", reachable: false), folder("/Volumes/S")])
        #expect(list == [folder("/Volumes/S")])
    }

    @Test func foldersWithoutPathAreKeptApart() {
        let list = GrantedFolder.unique([folder(nil, id: "1"), folder(nil, id: "2")])
        #expect(list.count == 2)
    }

    @Test func kinds() {
        #expect(folder("/Users/a").kind(home: "/Users/a/") == .home)
        #expect(folder("/Volumes/Stick").kind(home: "/Users/a") == .volume)
        #expect(folder("/").kind(home: "/Users/a") == .volume)
        #expect(folder("/Volumes/Stick/x").kind(home: "/Users/a") == .folder)
        #expect(folder("/Users/a/P").kind(home: "/Users/a") == .folder)
        #expect(folder(nil).kind(home: "/Users/a") == .folder)
    }

    @Test func foldersOnAnUnmountedVolumeAreThoseBelowIt() {
        let volume = URL(fileURLWithPath: "/Volumes/Stick")
        #expect(folder("/Volumes/Stick").isOnVolume(volume))
        #expect(folder("/Volumes/Stick/a").isOnVolume(volume))
        #expect(!folder("/Volumes/Stick 1").isOnVolume(volume))
    }
}
