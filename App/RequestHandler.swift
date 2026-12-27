import Cocoa
import RapidFileCore
import os

/// Carries out what the extension has put into the queue.
@MainActor
final class RequestHandler {
    private static let logger = Logger(subsystem: "de.mst-labs.rapidfilecreator", category: "requests")

    private let queue: RequestQueue
    private let model: SettingsModel
    private let showTypes: () -> Void
    private let access: FolderAccess
    private let messages: MessagePresenter
    private let creator = FileCreator()
    private let backlog = SerialBacklog<CreateRequest>()
    private let dialogs = DialogPresenter()
    private let hints: Hints

    init(
        directory: URL, model: SettingsModel, access: FolderAccess, messages: MessagePresenter,
        showTypes: @escaping () -> Void
    ) {
        queue = RequestQueue(directory: directory)
        self.model = model
        self.access = access
        self.messages = messages
        self.showTypes = showTypes
        hints = Hints(model: model, messages: messages)
    }

    /// Takes the waiting requests out of the queue at once, so that they do not expire
    /// behind an open panel, and handles them one after another.
    func processPending() async {
        var requests = queue.drain(now: Date())
        // Needs no folder, and does not wait behind a panel.
        if requests.contains(where: { $0.action == .manageTypes }) {
            requests.removeAll { $0.action == .manageTypes }
            showTypes()
        }
        await backlog.process(adding: requests) { request in
            await self.handle(request)
        }
    }

    private func handle(_ request: CreateRequest) async {
        guard let folder = request.folder, folder.isFileURL else { return }

        switch request.action {
        case .create(let typeID):
            guard let type = model.current.types.first(where: { $0.id == typeID }) else {
                report(String(localized: "This file type no longer exists."))
                return
            }
            guard await makeAccessible(folder) else { return }
            let failure = create(in: folder, reveal: request.revealsFile) { () throws(FileCreatorError) in
                try creator.create(type: type, baseName: String(localized: "New File"), in: folder)
            }
            if let failure { report(failure) }
        case .otherName:
            guard await makeAccessible(folder) else { return }
            openDialog(for: folder, request: request, name: "", content: .template)
        case .clipboard:
            guard await makeAccessible(folder) else { return }
            openDialog(for: folder, request: request, name: suggestedTextName(in: folder), content: .unread)
        case .manageTypes:
            // Handled when it was taken from the queue.
            return
        }
    }

    /// Makes sure the app may write in `folder`, asking the user if necessary.
    private func makeAccessible(_ folder: URL) async -> Bool {
        let isCovered = access.covers(folder)
        // No point in asking for a folder that is gone, or in opening a window for it.
        if FileCreatorError.problem(with: folder, isCovered: isCovered) == .folderMissing {
            report(FileCreatorError.folderMissing.text)
            return false
        }
        if isCovered { return true }
        if await access.requestAccess(suggesting: folder) { return true }
        if access.wasCancelled {
            dropRequestsWithoutAccess()
        }
        return false
    }

    /// Creates a file by whatever way, then shows it. Returns why it could not be created.
    private func create(
        in folder: URL, reveal: Bool, _ body: () throws(FileCreatorError) -> URL
    ) -> String? {
        do {
            let url = try access.withAccess(to: folder, body)
            if reveal && !url.lastPathComponent.hasPrefix(".") {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
            hints.fileCreated(named: url.lastPathComponent)
            return nil
        } catch {
            // Only the kind: some errors carry the typed name.
            Self.logger.error("File not created: \(error.kind, privacy: .public)")
            return error.text
        }
    }

    private func openDialog(
        for folder: URL, request: CreateRequest, name: String, content: FileDialogModel.Content
    ) {
        let model = FileDialogModel(
            name: name, content: content,
            folderName: FileManager.default.displayName(atPath: folder.path),
            types: model.current.types
        ) { [weak self] file in
            guard let self else { return nil }
            return create(in: folder, reveal: request.revealsFile) { () throws(FileCreatorError) in
                try creator.create(
                    name: file.name, contents: file.contents, executable: file.isExecutable, in: folder)
            }
        }
        let title =
            request.action == .clipboard
            ? String(localized: "From Clipboard") : String(localized: "Other Name")
        dialogs.show(model, title: title)
    }

    private func suggestedTextName(in folder: URL) -> String {
        let baseName = String(localized: "New File")
        let fallback = FileNaming.fileName(base: baseName, ext: "txt", attempt: 1)
        guard let text = FileTypeCatalog.builtIn.first(where: { $0.id == "txt" }) else { return fallback }
        let suggestion = try? access.withAccess(to: folder) { () throws(FileCreatorError) in
            creator.suggestedName(type: text, baseName: baseName, in: folder)
        }
        return suggestion ?? fallback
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
}
