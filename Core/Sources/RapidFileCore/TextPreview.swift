/// The beginning of a text, small enough to be shown in a window at once.
public struct TextPreview: Equatable, Sendable {
    public let text: String
    /// Whether something of the original is missing.
    public let isShortened: Bool

    /// Looks only at the beginning, however long `text` is. The limit counts code points,
    /// because a single character can consist of very many of them.
    public init(_ text: String, maxLines: Int, maxCharacters: Int) {
        let scalars = text.unicodeScalars
        let end =
            scalars.index(scalars.startIndex, offsetBy: maxCharacters, limitedBy: scalars.endIndex)
            ?? scalars.endIndex
        let beginning = String(scalars[..<end])
        let lines = beginning.split(maxSplits: maxLines, omittingEmptySubsequences: false) { $0.isNewline }
        self.text = lines.prefix(maxLines).joined(separator: "\n")
        isShortened = end < scalars.endIndex || lines.count > maxLines
    }
}
