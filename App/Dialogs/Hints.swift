import RapidFileCore
import os

/// Short explanations the user can switch off.
@MainActor
struct Hints {
    private static let logger = Logger(subsystem: "de.mst-labs.rapidfilecreator", category: "hints")

    let model: SettingsModel
    let messages: MessagePresenter

    /// Explains a new file that Finder does not show, unless the hint is switched off.
    func fileCreated(named name: String) {
        guard model.current.hiddenFileHintIsDue(forFileNamed: name) else { return }
        messages.show(
            String(localized: "\(name) was created"),
            String(localized: "Finder hides files whose names start with a dot. Press ⌘⇧. to show them."),
            button: String(localized: "Don’t Show Again")
        ) {
            do {
                try model.turnOffHiddenFileHint()
            } catch {
                Self.logger.error("Hint not switched off: \(error, privacy: .private)")
                messages.show(String(localized: "The setting could not be saved."), "")
            }
        }
    }
}
