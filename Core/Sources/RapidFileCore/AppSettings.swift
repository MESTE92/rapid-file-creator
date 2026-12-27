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

    /// Missing keys get their standard value, so that files of older versions stay readable.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let standard = AppSettings.standard
        types = try values.decodeIfPresent([FileType].self, forKey: .types) ?? standard.types
        showsHiddenFileHint =
            try values.decodeIfPresent(Bool.self, forKey: .showsHiddenFileHint) ?? standard.showsHiddenFileHint
        didFinishOnboarding =
            try values.decodeIfPresent(Bool.self, forKey: .didFinishOnboarding) ?? standard.didFinishOnboarding
    }
}
