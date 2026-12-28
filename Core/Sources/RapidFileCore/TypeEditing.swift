import Foundation

/// How the user changes the list of file types. The naming of a type is fixed once it exists.
extension AppSettings {
    public enum TypeError: Error, Equatable {
        /// `invalidExtension` also stands for an unusable fixed name.
        case emptyLabel, invalidExtension, duplicate
    }

    /// Adds an own type, switched on, at the end of the list. A fixed name is its own label.
    public mutating func addType(
        label: String, naming: FileType.Naming, template: String
    ) throws(TypeError) {
        var label = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let naming = Self.normalized(naming)
        let fileName: String
        switch naming {
        case .ext(let ext):
            if label.isEmpty { throw .emptyLabel }
            if ext.isEmpty { throw .invalidExtension }
            fileName = "x.\(ext)"
        case .fixed(let name):
            label = name
            fileName = name
        }
        do {
            try FileNaming.validate(fileName)
        } catch {
            throw .invalidExtension
        }
        if existingType(naming: naming) != nil { throw .duplicate }
        types.append(FileType(id: UUID().uuidString, label: label, naming: naming, template: template))
    }

    /// The type that already creates such files, also a switched off one. Ignores case.
    public func existingType(naming: FileType.Naming) -> FileType? {
        let wanted = Self.key(Self.normalized(naming))
        return types.first { Self.key($0.naming) == wanted }
    }

    private static func normalized(_ naming: FileType.Naming) -> FileType.Naming {
        switch naming {
        case .ext(let ext): .ext(FileNaming.normalizedExtension(ext))
        case .fixed(let name): .fixed(name.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    private static func key(_ naming: FileType.Naming) -> FileType.Naming {
        switch naming {
        case .ext(let ext): .ext(ext.lowercased())
        case .fixed(let name): .fixed(name.lowercased())
        }
    }

    /// Built-in types stay.
    public mutating func deleteType(id: String) {
        types.removeAll { $0.id == id && !$0.isBuiltIn }
    }

    /// Like `move(fromOffsets:toOffset:)` of SwiftUI: `to` counts before anything is taken out.
    public mutating func moveTypes(from: IndexSet, to: Int) {
        let moved = from.map { types[$0] }
        for index in from.reversed() {
            types.remove(at: index)
        }
        types.insert(contentsOf: moved, at: to - from.count(in: 0..<to))
    }

    /// Whether there is a place one up (-1) or down (1) from where the type is.
    public func canMoveType(id: String, by step: Int) -> Bool {
        guard let index = types.firstIndex(where: { $0.id == id }) else { return false }
        return types.indices.contains(index + step)
    }

    /// One place up (-1) or down (1).
    public mutating func moveType(id: String, by step: Int) {
        guard canMoveType(id: id, by: step), let index = types.firstIndex(where: { $0.id == id })
        else { return }
        types.swapAt(index, index + step)
    }

    /// Returns false and keeps the old label if the new one is empty, or for a fixed name.
    @discardableResult
    public mutating func renameType(id: String, to label: String) -> Bool {
        let label = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty, let index = types.firstIndex(where: { $0.id == id }),
            case .ext = types[index].naming
        else { return false }
        types[index].label = label
        return true
    }

    /// What the label field saves while it is edited. An empty field stands for the label it
    /// had before, not for the last letter that was left of it.
    public mutating func editLabel(id: String, to label: String, startedWith original: String) {
        if !renameType(id: id, to: label) {
            renameType(id: id, to: original)
        }
    }

    /// Whether this is a shipped type whose content the user has changed.
    public func isTemplateChanged(id: String) -> Bool {
        guard let type = types.first(where: { $0.id == id }), type.isBuiltIn,
            let original = FileTypeCatalog.builtIn.first(where: { $0.id == id })
        else { return false }
        return type.template != original.template
    }

    public mutating func resetTemplate(id: String) {
        guard isTemplateChanged(id: id), let index = types.firstIndex(where: { $0.id == id }),
            let original = FileTypeCatalog.builtIn.first(where: { $0.id == id })
        else { return }
        types[index].template = original.template
    }
}
