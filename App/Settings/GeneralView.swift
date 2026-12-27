import RapidFileCore
import SwiftUI

/// The pane "General".
struct GeneralView: View {
    @ObservedObject var model: SettingsModel
    @ObservedObject var status: ExtensionStatus

    var body: some View {
        Form {
            Section {
                LabeledContent {
                    Button("Open System Settings …") { status.openSystemSettings() }
                } label: {
                    Text("Finder Extension")
                    Label(
                        status.isEnabled ? "Switched on" : "Switched off",
                        systemImage: status.isEnabled ? "checkmark.circle.fill" : "xmark.circle"
                    )
                    .foregroundStyle(.secondary)
                }
            }
            Section {
                if let settings = model.settings {
                    Toggle(
                        isOn: Binding(
                            get: { settings.showsHiddenFileHint },
                            set: { isOn in model.change { $0.showsHiddenFileHint = isOn } })
                    ) {
                        Text("Hint for hidden files")
                        Text(
                            "After creating a file such as .env, explains how to make it visible in Finder."
                        )
                    }
                    if model.saveFailed { SaveFailure() }
                } else {
                    UnreadableSettings()
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 680, height: 230)
    }
}
