/// The two steps of the first start.
public enum Onboarding {
    public enum Step: Sendable {
        case enableExtension, grantFolder
    }

    /// The step to do next, or nil if both are done.
    public static func nextStep(extensionEnabled: Bool, hasFolder: Bool) -> Step? {
        if !extensionEnabled { return .enableExtension }
        return hasFolder ? nil : .grantFolder
    }
}

extension AppSettings {
    /// Called when the onboarding window closes. Returns whether there is something to save.
    public mutating func finishOnboarding(extensionEnabled: Bool, hasFolder: Bool) -> Bool {
        guard !didFinishOnboarding,
            Onboarding.nextStep(extensionEnabled: extensionEnabled, hasFolder: hasFolder) == nil
        else { return false }
        didFinishOnboarding = true
        return true
    }
}
