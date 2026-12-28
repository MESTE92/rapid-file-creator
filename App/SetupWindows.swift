import Cocoa
import RapidFileCore
import SwiftUI

/// The onboarding and the settings window. Only they bring a Dock icon and a menu bar, which
/// stay until the app has no window left.
@MainActor
final class SetupWindows: NSObject, NSWindowDelegate {
    private let model: SettingsModel
    private let access: FolderAccess
    private let messages: MessagePresenter
    private let status = ExtensionStatus()
    private var onboarding: NSWindow?
    private var settings: (window: NSWindow, tabs: SettingsTabs)?
    private var timer: Timer?

    init(model: SettingsModel, access: FolderAccess, messages: MessagePresenter) {
        self.model = model
        self.access = access
        self.messages = messages
        super.init()
        // The Dock icon stays while any window is open: without it the others could be lost
        // from sight. It never appears for them alone.
        AppWindows.lastClosed = { [weak self] in self?.setRegular(false) }
    }

    /// What the user gets who starts the app: an open window again, or the onboarding until
    /// it is finished, then the settings.
    func showForUserStart() {
        if let window = onboarding ?? settings?.window {
            show(window)
            return
        }
        model.reload()
        // Unreadable settings could never be marked as finished; their window says why.
        var isFinished = model.settings?.didFinishOnboarding
        #if DEBUG
            // To test the onboarding on a Mac that has finished it; nothing is changed by this.
            if isFinished != nil && CommandLine.arguments.contains("--show-onboarding") {
                isFinished = false
            }
        #endif
        if isFinished == false {
            showOnboarding()
        } else {
            showSettings()
        }
    }

    /// `pane` nil keeps the one shown last.
    func showSettings(_ pane: SettingsPane? = nil) {
        refresh()
        if settings == nil {
            model.reload()
            let tabs = SettingsTabs(model: model, access: access, status: status)
            let window = tabs.makeWindow()
            window.delegate = self
            window.center()
            settings = (window, tabs)
            // Only the pane of the types says that the settings cannot be read.
            if model.settings == nil { tabs.select(.types) }
        }
        guard let settings else { return }
        if let pane { settings.tabs.select(pane) }
        show(settings.window)
    }

    private func showOnboarding() {
        refresh()
        let view = OnboardingView(status: status, access: access) { [weak self] in
            self?.onboarding?.close()
        }
        let controller = NSHostingController(rootView: view)
        controller.sizingOptions = .preferredContentSize
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable]
        window.title = String(localized: "Set Up Rapid File Creator")
        window.isReleasedWhenClosed = false
        // A restored window would make a start by the user look like a wake-up.
        window.isRestorable = false
        window.setContentSize(controller.view.fittingSize)
        window.delegate = self
        window.center()
        onboarding = window
        show(window)
    }

    /// The state of the extension and the folders may have changed elsewhere.
    func refresh() {
        status.refresh()
        access.restore()
    }

    private func show(_ window: NSWindow) {
        setRegular(true)
        AppWindows.opened(window)
        AppWindows.comeForward()
        window.makeKeyAndOrderFront(nil)
        startTimer()
    }

    /// System Settings may lie next to the window, so the app does not become active there.
    private func startTimer() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let windows = [self.onboarding, self.settings?.window]
                if windows.contains(where: { $0?.isVisible == true }) { self.status.refresh() }
            }
        }
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === onboarding {
            refresh()
            model.change {
                _ = $0.finishOnboarding(
                    extensionEnabled: status.isEnabled, hasFolder: !access.folders.isEmpty)
            }
            onboarding = nil
            // No window is left that could show it.
            if model.saveFailed {
                messages.show(String(localized: "The setting could not be saved."), "")
            }
        } else if window === settings?.window {
            settings = nil
        }
        AppWindows.closed(window)
        if onboarding == nil && settings == nil {
            timer?.invalidate()
            timer = nil
            // With another window still open this waits for the last one.
            if !AppWindows.hasOpenWindows { setRegular(false) }
        }
    }

    private func setRegular(_ isRegular: Bool) {
        let policy: NSApplication.ActivationPolicy = isRegular ? .regular : .accessory
        guard NSApp.activationPolicy() != policy else { return }
        NSApp.mainMenu = MainMenu.make(forDockApp: isRegular)
        NSApp.setActivationPolicy(policy)
    }
}
