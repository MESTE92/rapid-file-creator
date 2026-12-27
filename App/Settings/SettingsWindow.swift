import Cocoa
import SwiftUI

enum SettingsPane: String, CaseIterable {
    case types, folders, general

    var title: String {
        switch self {
        case .types: String(localized: "File Types")
        case .folders: String(localized: "Folders")
        case .general: String(localized: "General")
        }
    }

    var symbol: String {
        switch self {
        case .types: "doc.badge.plus"
        case .folders: "folder"
        case .general: "gearshape"
        }
    }
}

/// The settings window: one toolbar button per pane, the title names the pane, and the
/// window takes the height of the pane.
final class SettingsTabs: NSTabViewController {
    private static let paneKey = "settingsPane"

    init(model: SettingsModel, access: FolderAccess, status: ExtensionStatus) {
        super.init(nibName: nil, bundle: nil)
        tabStyle = .toolbar
        for pane in SettingsPane.allCases {
            let view: AnyView =
                switch pane {
                case .types: AnyView(TypeListView(model: model))
                case .folders: AnyView(FoldersView(access: access))
                case .general: AnyView(GeneralView(model: model, status: status))
                }
            let controller = NSHostingController(rootView: view)
            controller.title = pane.title
            let item = NSTabViewItem(viewController: controller)
            item.identifier = pane.rawValue
            item.label = pane.title
            item.image = NSImage(systemSymbolName: pane.symbol, accessibilityDescription: nil)
            addTabViewItem(item)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Not used")
    }

    func makeWindow() -> NSWindow {
        let last = UserDefaults.standard.string(forKey: Self.paneKey).flatMap(SettingsPane.init)
        select(last ?? .types)
        let window = NSWindow(contentViewController: self)
        // Neither resizable nor minimisable.
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        // A restored window would make a start by the user look like a wake-up.
        window.isRestorable = false
        fit(window)
        return window
    }

    func select(_ pane: SettingsPane) {
        selectedTabViewItemIndex = SettingsPane.allCases.firstIndex(of: pane) ?? 0
    }

    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        if let pane = (tabViewItem?.identifier as? String).flatMap(SettingsPane.init) {
            UserDefaults.standard.set(pane.rawValue, forKey: Self.paneKey)
        }
        if let window = view.window { fit(window) }
    }

    /// Keeps the top left corner where it is.
    private func fit(_ window: NSWindow) {
        guard tabViewItems.indices.contains(selectedTabViewItemIndex),
            let pane = tabViewItems[selectedTabViewItemIndex].viewController,
            let content = window.contentView
        else { return }
        window.title = pane.title ?? ""
        let size = pane.view.fittingSize
        var frame = window.frame
        frame.size.width += size.width - content.frame.width
        frame.size.height += size.height - content.frame.height
        frame.origin.y = window.frame.maxY - frame.height
        window.setFrame(frame, display: true)
    }
}
