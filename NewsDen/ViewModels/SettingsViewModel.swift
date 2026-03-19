import Combine
import SwiftUI

final class SettingsViewModel: ObservableObject {
    let newsService: NewsService
    let defaults: UserDefaults

    @Published var availableCountries: [NewsCountry] = NewsCountry.allCases
    @Published var selectedCategories: Set<NewsCategory> = []
    @Published var selectedCountry: NewsCountry = .unitedStates
    @Published var selectedTheme: AppTheme = .system
    @Published var refreshInterval: RefreshInterval = .thirtyMinutes
    @Published var showClearCacheConfirmation = false
    @Published var countryLoadingError: String?

    init(newsService: NewsService = .shared, defaults: UserDefaults = .standard) {
        self.newsService = newsService
        self.defaults = defaults
        loadPreferences()
    }

    enum RefreshInterval: Int, CaseIterable, Identifiable, Sendable {
        case fifteenMinutes = 15
        case thirtyMinutes = 30
        case oneHour = 60

        var id: Int { rawValue }

        var displayName: String {
            switch self {
            case .fifteenMinutes: "15 minutes"
            case .thirtyMinutes: "30 minutes"
            case .oneHour: "1 hour"
            }
        }
    }

    var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    func loadPreferences() {
        if let saved = defaults.stringArray(forKey: "selectedCategories") {
            selectedCategories = Set(saved.compactMap { NewsCategory(rawValue: $0) })
        } else {
            selectedCategories = Set(NewsCategory.allCases)
        }

        if let savedCountry = defaults.string(forKey: "selectedCountry"),
           let country = NewsCountry(rawValue: savedCountry) {
            selectedCountry = country
        } else {
            selectedCountry = .unitedStates
        }

        if let savedTheme = defaults.string(forKey: "selectedTheme"),
           let theme = AppTheme(rawValue: savedTheme) {
            selectedTheme = theme
        } else {
            selectedTheme = .system
        }

        let interval = defaults.integer(forKey: "refreshInterval")
        refreshInterval = RefreshInterval(rawValue: interval) ?? .thirtyMinutes
    }

    func toggleCategory(_ category: NewsCategory) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            if selectedCategories.contains(category) {
                if selectedCategories.count > 1 {
                    selectedCategories.remove(category)
                }
            } else {
                selectedCategories.insert(category)
            }
        }
        savePreferences()
    }

    func setCountry(_ country: NewsCountry) {
        selectedCountry = country
        defaults.set(country.rawValue, forKey: "selectedCountry")
    }

    func loadAvailableCountries() async {
        do {
            let fetchedCountries = try await newsService.fetchAvailableCountries()
            var resolvedCountries = fetchedCountries.isEmpty ? NewsCountry.allCases : fetchedCountries
            if !resolvedCountries.contains(selectedCountry) {
                resolvedCountries.append(selectedCountry)
            }
            availableCountries = resolvedCountries.sorted { $0.displayName < $1.displayName }
            countryLoadingError = nil
        } catch {
            availableCountries = NewsCountry.allCases.sorted { $0.displayName < $1.displayName }
            countryLoadingError = error.localizedDescription
        }
    }

    func setTheme(_ theme: AppTheme) {
        selectedTheme = theme
        defaults.set(theme.rawValue, forKey: "selectedTheme")
    }

    func setRefreshInterval(_ interval: RefreshInterval) {
        refreshInterval = interval
        defaults.set(interval.rawValue, forKey: "refreshInterval")
    }

    func clearCache() async {
        await newsService.clearCache()
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    private func savePreferences() {
        let categoryNames = NewsCategory.allCases
            .filter { selectedCategories.contains($0) }
            .map(\.rawValue)
        defaults.set(categoryNames, forKey: "selectedCategories")
    }
}
