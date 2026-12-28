import RapidFileCore
import SwiftUI

/// The first start: switch the extension on, then grant a folder.
struct OnboardingView: View {
    @ObservedObject var status: ExtensionStatus
    @ObservedObject var access: FolderAccess
    let close: () -> Void

    var body: some View {
        let next = Onboarding.nextStep(
            extensionEnabled: status.isEnabled, hasFolder: !access.folders.isEmpty)
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Text("New files with a right click")
                    .font(.title2.bold())
                Text("Two steps, then “New File” is ready in Finder.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            StepView(
                number: 1, isDone: status.isEnabled, isNext: next == .enableExtension,
                title: String(localized: "Switch on the Finder extension"),
                text: String(
                    localized:
                        "Switch on “Rapid File Creator” in System Settings. Then “New File” appears when you right-click in Finder."
                ),
                status: String(localized: "Switched on"),
                button: String(localized: "Open System Settings …")
            ) {
                status.openSystemSettings()
            }
            StepView(
                number: 2, isDone: !access.folders.isEmpty, isNext: next == .grantFolder,
                title: String(localized: "Grant a folder"),
                text: String(
                    localized:
                        "The app creates files only where you allow it. The easiest way is to grant your home folder, which covers everything in it."
                ),
                status: String(localized: "Granted: \(grantedName)"),
                button: String(localized: "Choose Folder …")
            ) {
                Task { await access.chooseFolder() }
            }
            HStack {
                Spacer()
                if next == nil {
                    Button("Done", action: close)
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("Later", action: close)
                        .keyboardShortcut(.cancelAction)
                }
            }
        }
        .padding(24)
        .frame(width: 480)
    }

    /// The home folder if it is granted, else one that can be reached.
    private var grantedName: String {
        let folders = access.folders
        let folder =
            folders.first { $0.kind(home: FolderAccess.home.path) == .home }
            ?? folders.first { $0.isReachable } ?? folders.first
        return folder?.title ?? ""
    }
}

private struct StepView: View {
    let number: Int
    let isDone: Bool
    let isNext: Bool
    let title: String
    let text: String
    let status: String
    let button: String
    let action: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "\(number).circle")
                .font(.system(size: 26))
                .foregroundStyle(isDone ? AnyShapeStyle(.green) : AnyShapeStyle(.secondary))
                .accessibilityLabel(
                    isDone ? Text("Step \(number), done") : Text("Step \(number), not done yet"))
                // SwiftUI reads a checkmark symbol as "selected", but nothing can be selected.
                .accessibilityRemoveTraits(.isSelected)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(text)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if isDone {
                    Text(status)
                        .padding(.top, 2)
                        .fixedSize(horizontal: false, vertical: true)
                } else if isNext {
                    Button(button, action: action)
                        .buttonStyle(.borderedProminent)
                        // "Done" takes over only when no step is left.
                        .keyboardShortcut(.defaultAction)
                        .padding(.top, 4)
                } else {
                    Button(button, action: action)
                        .padding(.top, 4)
                }
            }
            Spacer(minLength: 0)
        }
    }
}
