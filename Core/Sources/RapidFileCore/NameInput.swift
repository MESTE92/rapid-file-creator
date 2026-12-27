import Foundation

/// A complete file to create.
public struct NewFile: Equatable, Sendable {
    public let name: String
    public let contents: Data
    public let isExecutable: Bool

    public init(name: String, contents: Data, isExecutable: Bool) {
        self.name = name
        self.contents = contents
        self.isExecutable = isExecutable
    }
}

/// What the user typed into a name field.
public struct NameInput: Equatable, Sendable {
    public var name: String

    public init(name: String) {
        self.name = name
    }

    /// The name without surrounding space, and the type it belongs to. All types count,
    /// also those that are switched off in the menu.
    public func resolved(types: [FileType]) throws(FileNaming.NameError) -> (name: String, type: FileType?) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        try FileNaming.validate(trimmed)
        return (trimmed, FileTypeCatalog.match(fileName: trimmed, in: types))
    }

    /// The file to create. The content is `text` as UTF-8 if given, otherwise the template
    /// of the type; the type decides in both cases whether the file is executable.
    public func file(types: [FileType], text: String? = nil) throws(FileNaming.NameError) -> NewFile {
        let (name, type) = try resolved(types: types)
        return NewFile(
            name: name,
            contents: Data((text ?? type?.template ?? "").utf8),
            isExecutable: type?.isExecutable ?? false)
    }

    /// How much of the name to select so that typing keeps the extension, in UTF-16 units
    /// as text fields count them. A leading dot does not start an extension.
    public var stemLength: Int {
        guard let dot = name.lastIndex(of: "."), dot != name.startIndex else { return name.utf16.count }
        return name[..<dot].utf16.count
    }
}
