import RapidFileCore
import SwiftUI
import os

/// The settings as the app holds them: one object for the settings window and the hints, so
/// that neither overwrites what the other changed. Every change is saved at once.
@MainActor
final class SettingsModel: ObservableObject {
    private static let logger = Logger(subsystem: "de.mst-labs.rapidfilecreator", category: "settings")

    /// Nil if the file cannot be read: then nothing is shown for editing and nothing saved.
    @Published private(set) var settings: AppSettings?
    @Published private(set) var saveFailed = false
    private let store: SettingsStore

    init(store: SettingsStore) {
        self.store = store
        reload()
    }

    /// Reads the file again. Changes that could not be saved are kept and tried again.
    func reload() {
        if saveFailed, settings != nil {
            save()
            return
        }
        do {
            settings = try store.loadForEditing()
        } catch {
            settings = nil
            Self.logger.error("Settings not readable: \(error, privacy: .private)")
        }
    }

    /// What the app works with, also when the settings cannot be edited.
    var current: AppSettings { settings ?? store.load() }

    func change(_ body: (inout AppSettings) -> Void) {
        guard var changed = settings else { return }
        body(&changed)
        guard changed != settings else { return }
        settings = changed
        save()
    }

    /// Returns the id of the new type.
    func addType(
        label: String, naming: FileType.Naming
    ) throws(AppSettings.TypeError) -> String? {
        guard var changed = settings else { return nil }
        try changed.addType(label: label, naming: naming, template: "")
        change { $0 = changed }
        return changed.types.last?.id
    }

    /// Throws if the choice could not be saved; then the switch keeps showing what is in the file.
    func turnOffHiddenFileHint() throws {
        // Without readable settings the store refuses to save, and says why.
        guard var changed = settings else { return try store.turnOffHiddenFileHint() }
        changed.showsHiddenFileHint = false
        do {
            try store.save(changed)
        } catch {
            saveFailed = true
            throw error
        }
        settings = changed
        saveFailed = false
    }

    private func save() {
        guard let settings else { return }
        do {
            try store.save(settings)
            saveFailed = false
        } catch {
            saveFailed = true
            Self.logger.error("Settings not saved: \(error, privacy: .private)")
        }
    }
}

/// Stands where settings would be edited, if their file cannot be read.
struct UnreadableSettings: View {
    var body: some View {
        Label(
            "The settings cannot be read, so they cannot be changed here.",
            systemImage: "exclamationmark.triangle"
        )
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct SaveFailure: View {
    var body: some View {
        Label("The setting could not be saved.", systemImage: "exclamationmark.triangle")
            .fixedSize(horizontal: false, vertical: true)
    }
}
