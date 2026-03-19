import Combine
import SwiftUI

final class OnboardingViewModel: ObservableObject {
    let defaults: UserDefaults

    @Published var selectedCategories: Set<NewsCategory> = []
    @Published var isAnimating = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var canContinue: Bool {
        !selectedCategories.isEmpty
    }

    func toggleCategory(_ category: NewsCategory) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            if selectedCategories.contains(category) {
                selectedCategories.remove(category)
            } else {
                selectedCategories.insert(category)
            }
        }
    }

    func completeOnboarding() {
        let categoryNames = NewsCategory.allCases
            .filter { selectedCategories.contains($0) }
            .map(\.rawValue)
        defaults.set(categoryNames, forKey: "selectedCategories")
        defaults.set(true, forKey: "hasCompletedOnboarding")

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}
