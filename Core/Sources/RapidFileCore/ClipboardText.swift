import Foundation

/// What reading the clipboard once has shown.
public enum ClipboardText: Equatable, Sendable {
    /// Whether macOS lets the app read what others have copied.
    public enum Access: Sendable {
        case allowed, mayAsk, denied
    }

    case text(String)
    case noText
    /// There may be text that the app did not get.
    case unreadable

    /// `data` is the UTF-8 text that was read, if any; `offersText` and `offersAnything` come
    /// from the list of types on the clipboard. It is not documented what that list holds
    /// after a refusal, so "no text" is only said when an empty list cannot mislead.
    public init(data: Data?, offersText: Bool, offersAnything: Bool, access: Access) {
        if let data {
            // Decoding this way keeps a byte order mark.
            self = data.isEmpty ? .noText : .text(String(decoding: data, as: UTF8.self))
        } else if !offersText && (access == .allowed || access == .mayAsk && offersAnything) {
            self = .noText
        } else {
            self = .unreadable
        }
    }
}
