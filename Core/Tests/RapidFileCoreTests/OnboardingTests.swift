import RapidFileCore
import Testing

@Suite struct OnboardingTests {
    @Test func theFirstOpenStepIsNext() {
        #expect(Onboarding.nextStep(extensionEnabled: false, hasFolder: false) == .enableExtension)
        #expect(Onboarding.nextStep(extensionEnabled: false, hasFolder: true) == .enableExtension)
        #expect(Onboarding.nextStep(extensionEnabled: true, hasFolder: false) == .grantFolder)
        #expect(Onboarding.nextStep(extensionEnabled: true, hasFolder: true) == nil)
    }

    @Test func finishesOnlyWhenBothStepsAreDone() {
        var settings = AppSettings.standard
        let done1 = settings.finishOnboarding(extensionEnabled: true, hasFolder: false)
        #expect(!done1)
        let done2 = settings.finishOnboarding(extensionEnabled: false, hasFolder: true)
        #expect(!done2)
        #expect(!settings.didFinishOnboarding)
        let done3 = settings.finishOnboarding(extensionEnabled: true, hasFolder: true)
        #expect(done3)
        #expect(settings.didFinishOnboarding)
        // Nothing to save a second time.
        let done4 = settings.finishOnboarding(extensionEnabled: true, hasFolder: true)
        #expect(!done4)
    }
}
