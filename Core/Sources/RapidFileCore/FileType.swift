/// A kind of file that can be created from the menu.
public struct FileType: Codable, Identifiable, Equatable, Sendable {
    public enum Naming: Codable, Equatable, Sendable {
        /// Any base name followed by this extension, given without the leading dot.
        case ext(String)
        /// Always exactly this file name, for example `.env` or `Dockerfile`.
        case fixed(String)
    }

    /// Stable key: the extension or fixed name for built-in types, a UUID for custom ones.
    public let id: String
    public var label: String
    public var naming: Naming
    /// Initial content of a new file, written as UTF-8.
    public var template: String
    public var isExecutable: Bool
    public var isEnabled: Bool
    public let isBuiltIn: Bool

    public init(
        id: String,
        label: String,
        naming: Naming,
        template: String = "",
        isExecutable: Bool = false,
        isEnabled: Bool = true,
        isBuiltIn: Bool = false
    ) {
        self.id = id
        self.label = label
        self.naming = naming
        self.template = template
        self.isExecutable = isExecutable
        self.isEnabled = isEnabled
        self.isBuiltIn = isBuiltIn
    }

    /// Only `id` and `naming` are indispensable, so that settings saved by older versions
    /// stay readable when properties are added.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let id = try values.decode(String.self, forKey: .id)
        self.init(
            id: id,
            label: try values.decodeIfPresent(String.self, forKey: .label) ?? id,
            naming: try values.decode(Naming.self, forKey: .naming),
            template: try values.decodeIfPresent(String.self, forKey: .template) ?? "",
            isExecutable: try values.decodeIfPresent(Bool.self, forKey: .isExecutable) ?? false,
            isEnabled: try values.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true,
            isBuiltIn: try values.decodeIfPresent(Bool.self, forKey: .isBuiltIn) ?? false)
    }

    public var menuTitle: String {
        switch naming {
        case .ext(let ext): "\(label) (.\(ext))"
        case .fixed(let name): name
        }
    }
}
