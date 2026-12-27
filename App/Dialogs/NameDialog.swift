import RapidFileCore
import SwiftUI

/// What one of the two small windows for naming a new file shows and does.
@MainActor
final class FileDialogModel: ObservableObject {
    enum Content {
        /// "Other Name": the file gets the template of its type.
        case template
        /// "From Clipboard", before the clipboard has been read.
        case unread
        case noText
        case unreadable
        case text(String, TextPreview)
    }

    @Published var name: String {
        didSet {
            if name != oldValue { failure = nil }
        }
    }
    @Published var content: Content
    /// Why the last attempt to create the file failed.
    @Published private(set) var failure: String?
    let folderName: String
    var close: () -> Void = {}

    private let types: [FileType]
    /// Creates the file, or returns why that is not possible.
    private let save: (NewFile) -> String?

    init(
        name: String, content: Content, folderName: String, types: [FileType],
        save: @escaping (NewFile) -> String?
    ) {
        self.name = name
        self.content = content
        self.folderName = folderName
        self.types = types
        self.save = save
    }

    /// The reason shown in the window. An empty field needs none.
    var problem: String? {
        if let failure { return failure }
        guard !name.isEmpty else { return nil }
        do {
            _ = try NameInput(name: name).resolved(types: types)
            return nil
        } catch {
            return FileCreatorError.invalidName(error).text
        }
    }

    var canCreate: Bool {
        switch content {
        case .unread, .noText, .unreadable: false
        case .template, .text: (try? NameInput(name: name).resolved(types: types)) != nil
        }
    }

    /// Creates the file and closes the window. On failure the window keeps the input.
    func submit() {
        guard canCreate else { return }
        var text: String?
        if case .text(let copied, _) = content { text = copied }
        // canCreate has just checked the name.
        guard let file = try? NameInput(name: name).file(types: types, text: text) else { return }
        failure = save(file)
        if let failure {
            NSAccessibility.post(
                element: NSApp as Any, notification: .announcementRequested,
                userInfo: [.announcement: failure, .priority: NSAccessibilityPriorityLevel.high.rawValue])
        } else {
            close()
        }
    }
}

struct FileDialogView: View {
    @ObservedObject var model: FileDialogModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Create in “\(model.folderName)”")
                .font(.headline)
                .lineLimit(2)
                .truncationMode(.middle)
            NameField(model: model)
            if let problem = model.problem {
                Label(problem, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ClipboardContent(content: model.content)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { model.close() }
                    .keyboardShortcut(.cancelAction)
                Button("Create") { model.submit() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!model.canCreate)
            }
        }
        .padding(20)
        .frame(width: 420)
    }
}

/// A text field that has the keyboard focus from the start, with the part before the
/// extension selected. SwiftUI cannot set a selection on macOS 14.
private struct NameField: NSViewRepresentable {
    @ObservedObject var model: FileDialogModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeNSView(context: Context) -> FocusedTextField {
        let field = FocusedTextField(string: model.name)
        field.placeholderString = String(localized: "Name, e.g. notes.md")
        field.setAccessibilityLabel(String(localized: "File name"))
        field.lineBreakMode = .byTruncatingMiddle
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: FocusedTextField, context: Context) {
        if field.stringValue != model.name { field.stringValue = model.name }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        private let model: FileDialogModel

        init(model: FileDialogModel) {
            self.model = model
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            model.name = field.stringValue
        }

        // Return and Esc normally reach the buttons first; this covers the field itself.
        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                model.submit()
            case #selector(NSResponder.cancelOperation(_:)):
                model.close()
            default:
                return false
            }
            return true
        }
    }
}

private final class FocusedTextField: NSTextField {
    private var wasFocused = false

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil, !wasFocused else { return }
        wasFocused = true
        // A moment later, when the window has finished setting up its views.
        Task { @MainActor in
            guard let window, window.makeFirstResponder(self) else { return }
            currentEditor()?.selectedRange = NSRange(
                location: 0, length: NameInput(name: stringValue).stemLength)
        }
    }
}
