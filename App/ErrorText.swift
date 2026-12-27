import Foundation
import RapidFileCore

extension FileCreatorError {
    /// The sentence shown to the user.
    var text: String {
        switch self {
        case .alreadyExists(let name):
            String(localized: "“\(name)” already exists here. It was not changed.")
        case .invalidName(.empty):
            String(localized: "The file name is empty.")
        case .invalidName(.invalidCharacter):
            String(localized: "The file name must not contain “/”, “:” or control characters such as line breaks.")
        case .invalidName(.reserved):
            String(localized: "This file name is reserved by the system.")
        case .invalidName(.tooLong):
            String(localized: "The name or path is too long.")
        case .noPermission:
            String(localized: "You are not allowed to create files in this folder.")
        case .diskFull:
            String(localized: "There is not enough free space.")
        case .folderMissing:
            String(localized: "The folder no longer exists.")
        case .accessEnded:
            String(localized: "Access to this folder is no longer allowed. Choose the menu entry again.")
        case .other(let code):
            String(localized: "The file could not be created. (System error \(code))")
        }
    }
}
