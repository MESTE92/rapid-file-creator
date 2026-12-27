import Foundation
import RapidFileCore
import Testing

@Test func coveredExistingFolderHasNoProblem() throws {
    try withTemporaryFolder { folder in
        #expect(FileCreatorError.problem(with: folder, isCovered: true) == nil)
        #expect(FileCreatorError.problem(with: folder, isCovered: false) == .accessEnded)
    }
}

@Test func missingFolderCountsBeforeMissingAccess() throws {
    try withTemporaryFolder { folder in
        let gone = folder.appendingPathComponent("gone", isDirectory: true)
        let file = folder.appendingPathComponent("file")
        try Data().write(to: file)
        for url in [gone, file, file.appendingPathComponent("below")] {
            #expect(FileCreatorError.problem(with: url, isCovered: false) == .folderMissing)
            #expect(FileCreatorError.problem(with: url, isCovered: true) == .folderMissing)
        }
    }
}

@Test func folderThatCannotBeLookedAtIsNotCalledMissing() throws {
    try withTemporaryFolder { folder in
        let inner = folder.appendingPathComponent("inner", isDirectory: true)
        try FileManager.default.createDirectory(at: inner, withIntermediateDirectories: false)
        try withRights(0o000, on: folder) {
            #expect(FileCreatorError.problem(with: inner, isCovered: false) == .accessEnded)
        }
    }
}

@Test func kindOfAnErrorNeverContainsTheName() {
    #expect(FileCreatorError.alreadyExists("secret.txt").kind == "alreadyExists")
    #expect(FileCreatorError.invalidName(.tooLong).kind == "invalidName")
    #expect(FileCreatorError.other(5).kind == "other 5")
}
