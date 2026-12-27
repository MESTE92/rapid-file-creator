import RapidFileCore
import SwiftUI

extension FileDialogModel {
    private static let previewLines = 8
    private static let previewCharacters = 600

    /// Reads the clipboard once; what is shown is what gets written, whatever is copied later.
    func readText(from pasteboard: NSPasteboard) {
        guard case .unread = content else { return }
        if let text = Self.text(on: pasteboard), !text.isEmpty {
            content = .text(
                text,
                TextPreview(text, maxLines: Self.previewLines, maxCharacters: Self.previewCharacters))
        } else {
            content = .noText
        }
    }

    /// `string(forType:)` drops a byte order mark, so the UTF-8 bytes are decoded here.
    private static func text(on pasteboard: NSPasteboard) -> String? {
        guard let data = pasteboard.data(forType: .string) else { return pasteboard.string(forType: .string) }
        return String(decoding: data, as: UTF8.self)
    }
}

/// The part of the window that only "From Clipboard" has.
struct ClipboardContent: View {
    let content: FileDialogModel.Content

    var body: some View {
        switch content {
        case .template, .unread:
            EmptyView()
        case .noText:
            Label("There is no text in the clipboard.", systemImage: "clipboard")
                .foregroundStyle(.secondary)
        case .text(_, let preview):
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: preview.text)
                    .font(.system(.callout, design: .monospaced))
                    .lineLimit(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(Color(nsColor: .textBackgroundColor))
                    .border(Color(nsColor: .separatorColor))
                    .accessibilityLabel(Text("Preview of the text"))
                    .accessibilityValue(Text(verbatim: preview.text))
                if preview.isShortened {
                    Text("The text is longer than this preview.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
