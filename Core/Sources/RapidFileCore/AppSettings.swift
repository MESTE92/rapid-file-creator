/// Everything the user can set. The app writes it, the Finder extension only reads it.
public struct AppSettings: Codable, Equatable, Sendable {
    /// All file types; this order is the order in the menu.
    public var types: [FileType]
    public var showsHiddenFileHint: Bool
    public var didFinishOnboarding: Bool

    public static let standard = AppSettings(types: FileTypeCatalog.builtIn)

    public init(types: [FileType], showsHiddenFileHint: Bool = true, didFinishOnboarding: Bool = false) {
        self.types = types
        self.showsHiddenFileHint = showsHiddenFileHint
        self.didFinishOnboarding = didFinishOnboarding
    }

    /// Whether to explain, after creating this file, why Finder does not show it.
    public func hiddenFileHintIsDue(forFileNamed name: String) -> Bool {
        showsHiddenFileHint && name.hasPrefix(".")
    }

    /// Missing keys and unreadable values get their standard value, and an unreadable type
    /// costs only itself. Only something that is not an object, or `types` that is not a
    /// list, makes the whole file unreadable.
    public init(from decoder: any Decoder) throws {
        let damage = decoder.userInfo[DecodingDamage.key] as? DecodingDamage
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let standard = AppSettings.standard
        if values.contains(.types) {
            types = try values.decode([Entry].self, forKey: .types).compactMap(\.type)
        } else {
            types = standard.types
        }
        showsHiddenFileHint = values.decode(
            .showsHiddenFileHint, or: standard.showsHiddenFileHint, noting: damage)
        didFinishOnboarding = values.decode(
            .didFinishOnboarding, or: standard.didFinishOnboarding, noting: damage)
    }

    /// One element of `types`. Decoding it never fails, so the other elements survive.
    private struct Entry: Decodable {
        private enum Key: CodingKey { case id }

        let type: FileType?

        init(from decoder: any Decoder) {
            do {
                type = try FileType(from: decoder)
            } catch {
                (decoder.userInfo[DecodingDamage.key] as? DecodingDamage)?.found = true
                // A damaged built-in type is restored from the catalog, in the same place.
                let id = try? decoder.container(keyedBy: Key.self).decode(String.self, forKey: .id)
                type = FileTypeCatalog.builtIn.first { $0.id == id }
            }
        }
    }
}
