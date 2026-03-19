import Testing
import Foundation
@testable import NewsDen

@Suite("OnboardingViewModel")
@MainActor
struct OnboardingViewModelTests {

    private func makeDefaults() -> UserDefaults {
        let suiteName = "test.onboarding.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    // MARK: - Initial State

    @Test("Starts with no categories selected")
    func initialStateEmpty() {
        let vm = OnboardingViewModel(defaults: makeDefaults())
        #expect(vm.selectedCategories.isEmpty)
        #expect(!vm.canContinue)
    }

    // MARK: - Category Toggle

    @Test("Toggling category adds it to selection")
    func toggleAdds() {
        let vm = OnboardingViewModel(defaults: makeDefaults())
        vm.toggleCategory(.technology)
        #expect(vm.selectedCategories.contains(.technology))
        #expect(vm.canContinue)
    }

    @Test("Toggling same category removes it")
    func toggleRemoves() {
        let vm = OnboardingViewModel(defaults: makeDefaults())
        vm.toggleCategory(.sports)
        vm.toggleCategory(.sports)
        #expect(!vm.selectedCategories.contains(.sports))
    }

    @Test("Multiple categories can be selected")
    func multipleSelection() {
        let vm = OnboardingViewModel(defaults: makeDefaults())
        vm.toggleCategory(.business)
        vm.toggleCategory(.health)
        vm.toggleCategory(.science)
        #expect(vm.selectedCategories.count == 3)
        #expect(vm.canContinue)
    }

    // MARK: - canContinue

    @Test("canContinue is false when nothing selected")
    func canContinueFalseWhenEmpty() {
        let vm = OnboardingViewModel(defaults: makeDefaults())
        #expect(!vm.canContinue)
    }

    @Test("canContinue is true when at least one selected")
    func canContinueTrueWhenSelected() {
        let vm = OnboardingViewModel(defaults: makeDefaults())
        vm.toggleCategory(.general)
        #expect(vm.canContinue)
    }

    // MARK: - Persistence

    @Test("completeOnboarding saves categories to UserDefaults")
    func savesCategoriesToDefaults() {
        let defaults = makeDefaults()
        let vm = OnboardingViewModel(defaults: defaults)

        vm.toggleCategory(.technology)
        vm.toggleCategory(.science)
        vm.completeOnboarding()

        let saved = defaults.stringArray(forKey: "selectedCategories") ?? []
        #expect(saved.contains("technology"))
        #expect(saved.contains("science"))
    }

    @Test("completeOnboarding sets hasCompletedOnboarding flag")
    func setsOnboardingFlag() {
        let defaults = makeDefaults()
        let vm = OnboardingViewModel(defaults: defaults)

        #expect(!defaults.bool(forKey: "hasCompletedOnboarding"))

        vm.toggleCategory(.general)
        vm.completeOnboarding()

        #expect(defaults.bool(forKey: "hasCompletedOnboarding"))
    }

    @Test("Saved categories preserve order matching allCases")
    func preservesCategoryOrder() {
        let defaults = makeDefaults()
        let vm = OnboardingViewModel(defaults: defaults)

        // Select in reverse order
        vm.toggleCategory(.general)
        vm.toggleCategory(.business)
        vm.completeOnboarding()

        let saved = defaults.stringArray(forKey: "selectedCategories") ?? []
        // Should be sorted by allCases order: business before general
        let businessIndex = saved.firstIndex(of: "business")
        let generalIndex = saved.firstIndex(of: "general")
        #expect(businessIndex != nil)
        #expect(generalIndex != nil)
        if let bi = businessIndex, let gi = generalIndex {
            #expect(bi < gi, "business should come before general in allCases order")
        }
    }
}
