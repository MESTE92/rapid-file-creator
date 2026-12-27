import Foundation

/// Rules for the names of new files.
public enum FileNaming {
    public enum NameError: Error, Equatable {
        case empty, invalidCharacter, reserved, tooLong
    }

    private static let maximumNameBytes = 255

    /// The name to try on the given attempt. The first attempt has no number,
    /// later ones count up: "name.txt", "name 2.txt".
    public static func fileName(base: String, ext: String, attempt: Int) -> String {
        let numbered = attempt > 1 ? "\(base) \(attempt)" : base
        return ext.isEmpty ? numbered : "\(numbered).\(ext)"
    }

    /// Turns typed input such as " .conf " into the bare extension "conf".
    public static func normalizedExtension(_ input: String) -> String {
        input.split(separator: ".")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: ".")
    }

    /// Checks a complete file name, including its extension.
    public static func validate(_ name: String) throws(NameError) {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw .empty
        }
        // Compare scalars: a combining mark would merge with "/" into one Character.
        if name.unicodeScalars.contains(where: { $0 == "/" || $0 == ":" || $0 == "\0" }) {
            throw .invalidCharacter
        }
        // Not CharacterSet.controlCharacters: it also holds the joiner used inside emoji.
        if name.unicodeScalars.contains(where: {
            $0.properties.generalCategory == .control || CharacterSet.newlines.contains($0)
        }) {
            throw .invalidCharacter
        }
        if name == "." || name == ".." {
            throw .reserved
        }
        if name.utf8.count > maximumNameBytes {
            throw .tooLong
        }
    }
}
