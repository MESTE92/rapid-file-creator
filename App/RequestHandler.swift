import Cocoa
import RapidFileCore
import os

/// Carries out what the extension has put into the queue.
@MainActor
final class RequestHandler {
    private static let logger = Logger(subsystem: "de.mst-labs.rapidfilecreator", category: "requests")

    private let queue: RequestQueue
    private let store: SettingsStore
    private let access: FolderAccess
    private let messages: MessagePresenter
    private let creator = FileCreator()
    private let backlog = SerialBacklog<CreateRequest>()

    init(directory: URL, access: FolderAccess, messages: MessagePresenter) {
        queue = RequestQueue(directory: directory)
        store = SettingsStore(directory: directory)
        self.access = access
        self.messages = messages
    }

    /// Takes the waiting requests out of the queue at once, so that they do not expire
    /// behind an open panel, and handles them one after another.
    func processPending() async {
        await backlog.process(adding: queue.drain(now: Date())) { request in
            await self.handle(request)
        }
    }

    private func handle(_ request: CreateRequest) async {
        // The other actions have no menu entry yet.
        guard case .create(let typeID) = request.action, let folder = request.folder, folder.isFileURL
        else { return }

        guard let type = store.load().types.first(where: { $0.id == typeID }) else {
            report(String(localized: "This file type no longer exists."))
            return
        }
        if !access.covers(folder) {
            // No point in asking for a folder that is gone.
            var info = stat()
            if lstat(folder.path, &info) != 0, errno == ENOENT {
                report(message(for: .folderMissing))
                return
            }
            guard await access.requestAccess(suggesting: folder) else {
                if access.wasCancelled {
                    dropRequestsWithoutAccess()
                }
                return
            }
        }

        do {
            let url = try access.withAccess(to: folder) {
                try creator.create(type: type, baseName: String(localized: "New File"), in: folder)
            }
            if request.revealsFile && !url.lastPathComponent.hasPrefix(".") {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } catch let error as FileCreatorError {
            Self.logger.error("File not created: \(String(describing: error), privacy: .private)")
            report(message(for: error))
        } catch {
            Self.logger.error("File not created: \(error, privacy: .private)")
            report(error.localizedDescription)
        }
    }

    /// After "Cancel" the same question is not asked again for requests that already wait.
    private func dropRequestsWithoutAccess() {
        backlog.drop { request in
            guard let folder = request.folder else { return false }
            return !access.covers(folder)
        }
    }

    private func report(_ text: String) {
        messages.show(String(localized: "No file was created"), text)
    }

    private func message(for error: FileCreatorError) -> String {
        switch error {
        case .alreadyExists(let name):
            String(localized: "“\(name)” already exists here. It was not changed.")
        case .invalidName(.empty):
            String(localized: "The file name is empty.")
        case .invalidName(.invalidCharacter):
            String(localized: "The file name contains a character that is not allowed.")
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
        case .other(let code):
            String(localized: "The file could not be created. (System error \(code))")
        }
    }
}
