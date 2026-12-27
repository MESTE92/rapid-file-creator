import RapidFileCore
import SwiftUI

extension FileDialogModel {
    private static let previewLines = 8
    // Few enough that the window shows all of them, also in wide writing systems.
    private static let previewCharacters = 400

    /// Reads the clipboard once; what is shown is what gets written, whatever is copied later.
    func readText(from pasteboard: NSPasteboard) {
        guard case .unread = content else { return }
        // The only read of the content: a second one could make macOS ask again.
        let data = pasteboard.data(forType: .string)
        let types = pasteboard.types ?? []
        switch ClipboardText(
            data: data, offersText: types.contains(.string), offersAnything: !types.isEmpty,
            access: Self.access(to: pasteboard))
        {
        case .text(let text):
            content = .text(
                text,
                TextPreview(text, maxLines: Self.previewLines, maxCharacters: Self.previewCharacters))
        case .noText:
            content = .noText
        case .unreadable:
            content = .unreadable
        }
    }

    private static func access(to pasteboard: NSPasteboard) -> ClipboardText.Access {
        guard #available(macOS 15.4, *) else { return .allowed }
        return switch pasteboard.accessBehavior {
        case .alwaysAllow: .allowed
        case .alwaysDeny: .denied
        default: .mayAsk
        }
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
        case .unreadable:
            Label(
                "No text could be read from the clipboard. If you copied text, macOS may not have allowed reading it. You can change this in System Settings under Privacy & Security > Paste from Other Apps.",
                systemImage: "exclamationmark.triangle"
            )
            .fixedSize(horizontal: false, vertical: true)
        case .text(_, let preview):
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: preview.text)
                    .font(.system(.callout, design: .monospaced))
                    // Never cut off here: TextPreview alone decides what is left out.
                    .fixedSize(horizontal: false, vertical: true)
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
