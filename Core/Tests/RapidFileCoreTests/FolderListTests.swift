import Foundation
import RapidFileCore
import Testing

@Suite struct FolderListTests {
    private func folder(
        _ path: String?, reachable: Bool = true, id: String? = nil, volume: String? = nil
    ) -> GrantedFolder {
        GrantedFolder(
            id: id ?? "\(volume ?? "")\(reachable ? "" : "!")\(path ?? "?")", path: path, name: "n",
            isReachable: reachable, volume: volume)
    }

    @Test func theSameFolderIsListedOnce() {
        let list = GrantedFolder.unique([
            folder("/Users/a/P"), folder("/Volumes/S", reachable: false), folder("/Users/a/P/", id: "2"),
            folder("/Users/a/P/sub"),
        ])
        #expect(list.map(\.path) == ["/Users/a/P", "/Volumes/S", "/Users/a/P/sub"])
    }

    @Test func theReachableEntryWins() {
        let list = GrantedFolder.unique([
            folder("/Volumes/S", reachable: false, volume: "1"), folder("/Volumes/S", volume: "1"),
        ])
        #expect(list == [folder("/Volumes/S", volume: "1")])
    }

    @Test func drivesOfTheSameNameAreKeptApart() {
        let unplugged = folder("/Volumes/NO NAME", reachable: false, volume: "a")
        let plugged = folder("/Volumes/NO NAME", volume: "b")
        #expect(!unplugged.isSameGrant(as: plugged))
        #expect(GrantedFolder.unique([unplugged, plugged]).count == 2)
        #expect(folder("/Volumes/S", volume: "a").isSameGrant(as: folder("/Volumes/S/", id: "2", volume: "a")))
    }

    @Test func withoutVolumeThePathDecidesBetweenReachableFolders() {
        #expect(folder("/Users/a/P", id: "1").isSameGrant(as: folder("/Users/a/P", id: "2", volume: "a")))
        #expect(!folder("/Users/a/P").isSameGrant(as: folder("/Users/a/Q")))
    }

    @Test func withoutVolumeAnUnreachableFolderIsNotTakenByItsPath() {
        let unreachable = folder("/Volumes/S", reachable: false)
        #expect(!unreachable.isSameGrant(as: folder("/Volumes/S")))
        #expect(!unreachable.isSameGrant(as: folder("/Volumes/S", volume: "a")))
        #expect(!folder("/Volumes/S").isSameGrant(as: unreachable))
        // The row the user removes is always taken.
        #expect(unreachable.isSameGrant(as: unreachable))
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
