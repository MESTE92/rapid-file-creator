import Cocoa
import RapidFileCore
import SwiftUI

/// The onboarding and the settings window. Only while one of them is open does the app have
/// a Dock icon and a menu bar.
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
        if let settings = model.settings, !settings.didFinishOnboarding {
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
            setRegular(false)
        }
    }

    private func setRegular(_ isRegular: Bool) {
        let policy: NSApplication.ActivationPolicy = isRegular ? .regular : .accessory
        guard NSApp.activationPolicy() != policy else { return }
        NSApp.mainMenu = MainMenu.make(forDockApp: isRegular)
        NSApp.setActivationPolicy(policy)
    }
}
