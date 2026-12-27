import RapidFileCore
import SwiftUI

/// Label, naming and start content of one type.
struct TypeEditorView: View {
    @ObservedObject var model: SettingsModel
    let type: FileType
    /// What the field shows; an empty label is not taken over.
    @State private var label: String
    /// The label from the start of editing, which comes back if the field is left empty.
    @State private var original: String
    @FocusState private var isEditingLabel: Bool
    @State private var isConfirmingReset = false

    init(model: SettingsModel, type: FileType) {
        self.model = model
        self.type = type
        _label = State(initialValue: type.label)
        _original = State(initialValue: type.label)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Form {
                switch type.naming {
                case .ext(let ext):
                    TextField("Label:", text: $label)
                        .focused($isEditingLabel)
                        // Saved at once, so closing or quitting has nothing left to do.
                        .onChange(of: label) { _, new in
                            model.change { $0.editLabel(id: type.id, to: new, startedWith: original) }
                        }
                        .onChange(of: isEditingLabel) { _, isEditing in
                            if isEditing { original = type.label } else { restoreEmptyLabel() }
                        }
                        .onDisappear { restoreEmptyLabel() }
                    if isLabelEmpty {
                        Label("The label must not be empty.", systemImage: "exclamationmark.triangle")
                            .font(.callout)
                    }
                    namingPicker(isFixed: false)
                    TextField("Extension:", text: .constant(ext))
                        .disabled(true)
                case .fixed(let name):
                    namingPicker(isFixed: true)
                    TextField("Name:", text: .constant(name))
                        .disabled(true)
                }
            }
            Text("Start content:")
                .accessibilityHidden(true)
            TemplateEditor(
                text: Binding(
                    get: { type.template },
                    set: { text in
                        model.change { settings in
                            guard let index = settings.types.firstIndex(where: { $0.id == type.id }) else {
                                return
                            }
                            settings.types[index].template = text
                        }
                    }))
            HStack {
                Text("Every new file of this type starts with it.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button("Reset") { isConfirmingReset = true }
                    .disabled(model.settings?.isTemplateChanged(id: type.id) != true)
            }
        }
        .alert("Reset the start content?", isPresented: $isConfirmingReset) {
            Button("Reset", role: .destructive) { model.change { $0.resetTemplate(id: type.id) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your own content will be lost.")
        }
    }

    private var isLabelEmpty: Bool {
        label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The settings already hold the earlier label; the field shows it again.
    private func restoreEmptyLabel() {
        if isLabelEmpty { label = original }
    }

    /// Only shows the naming: it is fixed once the type exists.
    private func namingPicker(isFixed: Bool) -> some View {
        NamingPicker(isFixed: .constant(isFixed))
            .disabled(true)
    }
}

private struct NamingPicker: View {
    @Binding var isFixed: Bool

    var body: some View {
        Picker("File name:", selection: $isFixed) {
            Text("Any name with extension").tag(false)
            Text("Fixed name").tag(true)
        }
    }
}

/// The sheet behind "+".
struct AddTypeSheet: View {
    @ObservedObject var model: SettingsModel
    let added: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var label = ""
    @State private var isFixed = false
    @State private var name = ""
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("New File Type")
                .font(.headline)
            Form {
                if !isFixed {
                    TextField("Label:", text: $label)
                }
                NamingPicker(isFixed: $isFixed)
                TextField(isFixed ? "Name:" : "Extension:", text: $name)
            }
            .autocorrectionDisabled()
            if let problem {
                Label(problem, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Add") { add() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 380)
        .onChange(of: label) { problem = nil }
        .onChange(of: isFixed) { problem = nil }
        .onChange(of: name) { problem = nil }
    }

    private var naming: FileType.Naming { isFixed ? .fixed(name) : .ext(name) }

    private func add() {
        do {
            if let id = try model.addType(label: label, naming: naming) { added(id) }
            dismiss()
        } catch {
            let text = message(for: error)
            problem = text
            NSAccessibility.post(
                element: NSApp as Any, notification: .announcementRequested,
                userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
        }
    }

    private func message(for error: AppSettings.TypeError) -> String {
        switch error {
        case .emptyLabel:
            return String(localized: "Enter a label.")
        case .invalidExtension:
            let fileName: String
            if isFixed {
                fileName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                let ext = FileNaming.normalizedExtension(name)
                if ext.isEmpty { return String(localized: "Enter an extension.") }
                fileName = "x.\(ext)"
            }
            do {
                try FileNaming.validate(fileName)
                return ""
            } catch {
                return FileCreatorError.invalidName(error).text
            }
        case .duplicate:
            guard let existing = model.settings?.existingType(naming: naming) else { return "" }
            return existing.isEnabled
                ? String(localized: "“\(existing.menuTitle)” is already in the list.")
                : String(
                    localized: "“\(existing.menuTitle)” is already in the list. It only needs its checkmark.")
        }
    }
}

/// The start content. SwiftUI's editor would replace quotes and dashes, which damages code.
private struct TemplateEditor: NSViewRepresentable {
    @Binding var text: String

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        scroll.borderType = .lineBorder
        guard let view = scroll.documentView as? NSTextView else { return scroll }
        view.isRichText = false
        view.allowsUndo = true
        view.font = .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.inlinePredictionType = .no
        view.isAutomaticSpellingCorrectionEnabled = false
        view.isContinuousSpellCheckingEnabled = false
        view.isGrammarCheckingEnabled = false
        view.smartInsertDeleteEnabled = false
        view.setAccessibilityLabel(String(localized: "Start content"))
        view.string = text
        view.delegate = context.coordinator
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.text = $text
        guard let view = scroll.documentView as? NSTextView, view.string != text else { return }
        view.string = text
        context.coordinator.undoManager.removeAllActions()
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>
        /// Its own, so that Undo never brings back the content of another type.
        let undoManager = UndoManager()

        init(text: Binding<String>) {
            self.text = text
        }

        func textDidChange(_ notification: Notification) {
            guard let view = notification.object as? NSTextView else { return }
            text.wrappedValue = view.string
        }

        func undoManager(for view: NSTextView) -> UndoManager? { undoManager }
    }
}
