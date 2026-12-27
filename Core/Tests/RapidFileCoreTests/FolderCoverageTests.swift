import Foundation
import RapidFileCore
import Testing

private func folder(_ path: String) -> URL {
    URL(fileURLWithPath: path, isDirectory: true)
}

@Test(arguments: [
    ("/a/b", "/a/b", true),
    ("/a/b/c", "/a/b", true),
    ("/a", "/a/b", false),
    ("/Users/ab", "/Users/a", false),
    ("/Volumes/Stick", "/", true),
    ("/a/b/../c", "/a/b", false),
])
func coverageComparesPathComponents(path: String, root: String, covered: Bool) {
    #expect(FolderCoverage.covers(folder(path), root: folder(root)) == covered)
}

@Test func coverageFollowsSymbolicLinks() throws {
    try withTemporaryFolder { base in
        let manager = FileManager.default
        let root = base.appendingPathComponent("root", isDirectory: true)
        let inside = root.appendingPathComponent("inside", isDirectory: true)
        let outside = base.appendingPathComponent("outside", isDirectory: true)
        try manager.createDirectory(at: inside, withIntermediateDirectories: true)
        try manager.createDirectory(at: outside, withIntermediateDirectories: false)
        let leaving = root.appendingPathComponent("leaving")
        let entering = base.appendingPathComponent("entering")
        try manager.createSymbolicLink(at: leaving, withDestinationURL: outside)
        try manager.createSymbolicLink(at: entering, withDestinationURL: inside)

        // The sandbox decides by the real location, not by the spelling.
        #expect(!FolderCoverage.covers(leaving, root: root))
        #expect(FolderCoverage.covers(entering, root: root))
        #expect(FolderCoverage.covers(inside, root: entering))
        #expect(FolderCoverage.covers(root.appendingPathComponent("not-there"), root: root))
    }
}
