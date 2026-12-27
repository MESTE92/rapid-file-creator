import Foundation

/// What the Finder extension asks the app to do.
public struct CreateRequest: Codable, Equatable, Identifiable, Sendable {
    public enum Action: Codable, Equatable, Sendable {
        case create(typeID: String)
        case otherName, clipboard, manageTypes
    }

    public let id: UUID
    public let action: Action
    /// The folder the menu was opened in, if the action needs one.
    public let folder: URL?
    /// Whether the new file should be selected in Finder.
    public let revealsFile: Bool
    public let createdAt: Date

    public init(id: UUID = UUID(), action: Action, folder: URL?, revealsFile: Bool, createdAt: Date = Date()) {
        self.id = id
        self.action = action
        self.folder = folder
        self.revealsFile = revealsFile
        self.createdAt = createdAt
    }
}
