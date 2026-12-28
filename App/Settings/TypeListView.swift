import RapidFileCore
import SwiftUI

/// The pane "File Types": the list on the left, the chosen type on the right.
struct TypeListView: View {
    @ObservedObject var model: SettingsModel
    @State private var selection: String?
    @State private var isAdding = false
    @State private var typeToDelete: FileType?

    init(model: SettingsModel) {
        self.model = model
        _selection = State(initialValue: model.settings?.types.first?.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let settings = model.settings {
                if model.saveFailed { SaveFailure() }
                HStack(alignment: .top, spacing: 20) {
                    list(settings.types)
                        .frame(width: 240)
                    if let type = settings.types.first(where: { $0.id == selection }) {
                        TypeEditorView(model: model, type: type)
                            .id(type.id)
                    } else {
                        Text("Select a file type on the left.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            } else {
                UnreadableSettings()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(20)
        .frame(width: 680, height: 430)
        .sheet(isPresented: $isAdding) {
            AddTypeSheet(model: model) { selection = $0 }
        }
        .alert(
            "Delete “\(typeToDelete?.menuTitle ?? "")”?",
            isPresented: Binding(get: { typeToDelete != nil }, set: { if !$0 { typeToDelete = nil } }),
            presenting: typeToDelete
        ) { type in
            Button("Delete", role: .destructive) { delete(type) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("The start content of this type will be lost.")
        }
    }

    private func list(_ types: [FileType]) -> some View {
        let selected = types.first { $0.id == selection }
        return VStack(alignment: .leading, spacing: 8) {
            Text("Checked types appear in the menu. Drag to change the order.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            ScrollViewReader { proxy in
                List(selection: $selection) {
                    ForEach(types) { type in
                        row(type)
                    }
                    .onMove { offsets, destination in
                        model.change { $0.moveTypes(from: offsets, to: destination) }
                    }
                }
                .listStyle(.bordered(alternatesRowBackgrounds: true))
                // A new type is at the end of a long list.
                .onChange(of: selection) { _, id in
                    if let id { proxy.scrollTo(id) }
                }
            }
            HStack(spacing: 6) {
                Button {
                    isAdding = true
                } label: {
                    Image(systemName: "plus").frame(width: 14, height: 14)
                }
                .help("Add File Type")
                .accessibilityLabel("Add File Type")
                Button {
                    typeToDelete = selected
                } label: {
                    Image(systemName: "minus").frame(width: 14, height: 14)
                }
                .disabled(selected?.isBuiltIn != false)
                .help("Delete File Type")
                .accessibilityLabel("Delete File Type")
            }
        }
    }

    /// The name is not part of the checkbox: a click on it only selects the row.
    private func row(_ type: FileType) -> some View {
        HStack(spacing: 6) {
            Toggle(
                type.menuTitle,
                isOn: Binding(
                    get: { type.isEnabled },
                    set: { isOn in
                        model.change { settings in
                            guard let index = settings.types.firstIndex(where: { $0.id == type.id }) else {
                                return
                            }
                            settings.types[index].isEnabled = isOn
                        }
                    })
            )
            .toggleStyle(.checkbox)
            .labelsHidden()
            Text(verbatim: type.menuTitle)
                .lineLimit(1)
                .truncationMode(.middle)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
        }
        .tag(type.id)
        .contextMenu {
            Button("Move Up") { move(type, by: -1) }
                .disabled(!canMove(type, by: -1))
            Button("Move Down") { move(type, by: 1) }
                .disabled(!canMove(type, by: 1))
        }
        // Not offered where there is no place to move to.
        .accessibilityActions {
            if canMove(type, by: -1) {
                Button("Move Up") { move(type, by: -1) }
            }
            if canMove(type, by: 1) {
                Button("Move Down") { move(type, by: 1) }
            }
        }
    }

    private func canMove(_ type: FileType, by step: Int) -> Bool {
        model.settings?.canMoveType(id: type.id, by: step) == true
    }

    private func move(_ type: FileType, by step: Int) {
        model.change { $0.moveType(id: type.id, by: step) }
    }

    private func delete(_ type: FileType) {
        let index = model.settings?.types.firstIndex { $0.id == type.id } ?? 0
        model.change { $0.deleteType(id: type.id) }
        let types = model.settings?.types ?? []
        selection = types.indices.contains(index) ? types[index].id : types.last?.id
    }
}
