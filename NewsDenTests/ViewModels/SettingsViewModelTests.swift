import Testing
import Foundation
@testable import NewsDen

extension AllNetworkTests {

@Suite("SettingsViewModel", .serialized)
@MainActor
struct SettingsViewModelTests {

    private func makeDefaults() -> UserDefaults {
        let suiteName = "test.settings.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    private func makeService() -> NewsService {
        NewsService(session: MockURLProtocol.mockSession(), apiKeyOverride: "test-key")
    }

    // MARK: - Initial State

    @Test("Default state when no preferences saved")
    func defaultState() {
        let vm = SettingsViewModel(newsService: makeService(), defaults: makeDefaults())
        #expect(vm.selectedCategories == Set(NewsCategory.allCases))
        #expect(vm.selectedCountry == .unitedStates)
        #expect(vm.selectedTheme == .system)
        #expect(vm.refreshInterval == .thirtyMinutes)
    }

    // MARK: - Category Toggle

    @Test("Toggling category removes it from selection")
    func toggleRemovesCategory() {
        let vm = SettingsViewModel(newsService: makeService(), defaults: makeDefaults())
        vm.toggleCategory(.business)
        #expect(!vm.selectedCategories.contains(.business))
    }

    @Test("Toggling category back adds it")
    func toggleAddsCategory() {
        let vm = SettingsViewModel(newsService: makeService(), defaults: makeDefaults())
        vm.toggleCategory(.business)
        vm.toggleCategory(.business)
        #expect(vm.selectedCategories.contains(.business))
    }

    @Test("Cannot deselect last remaining category")
    func cannotDeselectLastCategory() {
        let defaults = makeDefaults()
        defaults.set(["technology"], forKey: "selectedCategories")
        let vm = SettingsViewModel(newsService: makeService(), defaults: defaults)

        vm.toggleCategory(.technology)
        #expect(vm.selectedCategories.contains(.technology), "Last category should not be removable")
    }

    @Test("Category changes persist to UserDefaults")
    func categoryChangesPersist() {
        let defaults = makeDefaults()
        let vm = SettingsViewModel(newsService: makeService(), defaults: defaults)

        // Remove all except technology
        for category in NewsCategory.allCases where category != .technology {
            if vm.selectedCategories.contains(category) {
                vm.toggleCategory(category)
            }
        }

        let saved = defaults.stringArray(forKey: "selectedCategories") ?? []
        #expect(saved == ["technology"])
    }

    // MARK: - Country

    @Test("Setting country persists to UserDefaults")
    func setCountryPersists() {
        let defaults = makeDefaults()
        let vm = SettingsViewModel(newsService: makeService(), defaults: defaults)

        vm.setCountry(.unitedKingdom)

        #expect(vm.selectedCountry == .unitedKingdom)
        #expect(defaults.string(forKey: "selectedCountry") == "gb")
    }

    @Test("Saved country loads on init")
    func savedCountryLoads() {
        let defaults = makeDefaults()
        defaults.set("de", forKey: "selectedCountry")

        let vm = SettingsViewModel(newsService: makeService(), defaults: defaults)
        #expect(vm.selectedCountry == .germany)
    }

    // MARK: - Theme

    @Test("Setting theme persists to UserDefaults")
    func setThemePersists() {
        let defaults = makeDefaults()
        let vm = SettingsViewModel(newsService: makeService(), defaults: defaults)

        vm.setTheme(.dark)

        #expect(vm.selectedTheme == .dark)
        #expect(defaults.string(forKey: "selectedTheme") == "dark")
    }

    @Test("Saved theme loads on init")
    func savedThemeLoads() {
        let defaults = makeDefaults()
        defaults.set("light", forKey: "selectedTheme")

        let vm = SettingsViewModel(newsService: makeService(), defaults: defaults)
        #expect(vm.selectedTheme == .light)
    }

    // MARK: - Refresh Interval

    @Test("Setting refresh interval persists")
    func setRefreshIntervalPersists() {
        let defaults = makeDefaults()
        let vm = SettingsViewModel(newsService: makeService(), defaults: defaults)

        vm.setRefreshInterval(.oneHour)

        #expect(vm.refreshInterval == .oneHour)
        #expect(defaults.integer(forKey: "refreshInterval") == 60)
    }

    @Test("Saved refresh interval loads on init")
    func savedRefreshIntervalLoads() {
        let defaults = makeDefaults()
        defaults.set(15, forKey: "refreshInterval")

        let vm = SettingsViewModel(newsService: makeService(), defaults: defaults)
        #expect(vm.refreshInterval == .fifteenMinutes)
    }

    // MARK: - Preferences Round-Trip

    @Test("All preferences survive save/load cycle")
    func preferencesRoundTrip() {
        let defaults = makeDefaults()

        let vm1 = SettingsViewModel(newsService: makeService(), defaults: defaults)
        vm1.setCountry(.japan)
        vm1.setTheme(.dark)
        vm1.setRefreshInterval(.fifteenMinutes)

        let vm2 = SettingsViewModel(newsService: makeService(), defaults: defaults)
        #expect(vm2.selectedCountry == .japan)
        #expect(vm2.selectedTheme == .dark)
        #expect(vm2.refreshInterval == .fifteenMinutes)
    }

    // MARK: - loadAvailableCountries

    @Test("loadAvailableCountries populates from service")
    func loadCountriesFromService() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.sourcesSuccessJSON)
        }

        let vm = SettingsViewModel(newsService: makeService(), defaults: makeDefaults())
        await vm.loadAvailableCountries()

        // Sources fixture has gb and us countries
        #expect(vm.availableCountries.contains(.unitedKingdom))
        #expect(vm.availableCountries.contains(.unitedStates))
        #expect(vm.countryLoadingError == nil)

        MockURLProtocol.reset()
    }

    @Test("loadAvailableCountries falls back to allCases on error")
    func loadCountriesFallback() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!, statusCode: 500), "error".data(using: .utf8)!)
        }

        let vm = SettingsViewModel(newsService: makeService(), defaults: makeDefaults())
        await vm.loadAvailableCountries()

        #expect(vm.availableCountries.count == NewsCountry.allCases.count)
        #expect(vm.countryLoadingError != nil)

        MockURLProtocol.reset()
    }

    // MARK: - RefreshInterval Display Names

    @Test("RefreshInterval display names are correct")
    func refreshIntervalDisplayNames() {
        #expect(SettingsViewModel.RefreshInterval.fifteenMinutes.displayName == "15 minutes")
        #expect(SettingsViewModel.RefreshInterval.thirtyMinutes.displayName == "30 minutes")
        #expect(SettingsViewModel.RefreshInterval.oneHour.displayName == "1 hour")
    }
}

} // extension AllNetworkTests
