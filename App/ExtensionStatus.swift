import Cocoa
import FinderSync

/// Whether the user has switched the Finder extension on.
@MainActor
final class ExtensionStatus: ObservableObject {
    @Published private(set) var isEnabled: Bool
    private let check: () -> Bool

    init(check: @escaping () -> Bool = { FIFinderSyncController.isExtensionEnabled }) {
        self.check = check
        isEnabled = check()
    }

    func refresh() {
        let enabled = check()
        if enabled != isEnabled { isEnabled = enabled }
    }

    func openSystemSettings() {
        FIFinderSyncController.showExtensionManagementInterface()
    }
}
