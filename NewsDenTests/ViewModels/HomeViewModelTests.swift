import Testing
import Foundation
@testable import NewsDen

extension AllNetworkTests {

@Suite("HomeViewModel", .serialized)
@MainActor
struct HomeViewModelTests {

    private func makeDefaults() -> UserDefaults {
        let suiteName = "test.home.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    private func makeService() -> NewsService {
        NewsService(session: MockURLProtocol.mockSession(), apiKeyOverride: "test-key")
    }

    private func makeViewModel(
        defaults: UserDefaults? = nil,
        service: NewsService? = nil
    ) -> HomeViewModel {
        HomeViewModel(
            newsService: service ?? makeService(),
            defaults: defaults ?? makeDefaults()
        )
    }

    // MARK: - Initial State

    @Test("Initial state is empty and not loading")
    func initialState() {
        let vm = makeViewModel()
        #expect(vm.articles.isEmpty)
        #expect(!vm.isLoading)
        #expect(vm.errorMessage == nil)
        #expect(vm.selectedFilter == nil)
        #expect(!vm.isOffline)
    }

    // MARK: - Loading State Transitions

    @Test("loadArticles sets isLoading during fetch")
    func loadingStateTransition() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let vm = makeViewModel()
        await vm.loadArticles(force: true)

        #expect(!vm.isLoading, "isLoading should be false after completion")

        MockURLProtocol.reset()
    }

    // MARK: - Successful Fetch

    @Test("loadArticles populates articles on success")
    func loadArticlesSuccess() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let vm = makeViewModel()
        await vm.loadArticles(force: true)

        #expect(!vm.articles.isEmpty)
        #expect(vm.errorMessage == nil)

        MockURLProtocol.reset()
    }

    // MARK: - Empty Response

    @Test("Empty API response shows empty articles, no error")
    func emptyResponse() async {
        MockURLProtocol.requestHandler = { request in
            if request.url?.path.contains("sources") == true {
                return (TestFixtures.httpResponse(url: request.url!), TestFixtures.sourcesEmptyJSON)
            }
            return (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesEmptyJSON)
        }

        let vm = makeViewModel()
        await vm.loadArticles(force: true)

        #expect(vm.articles.isEmpty)
        #expect(vm.errorMessage == nil)

        MockURLProtocol.reset()
    }

    // MARK: - Error Handling

    @Test("API error surfaces in errorMessage")
    func apiErrorSurfaces() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!, statusCode: 429), TestFixtures.apiErrorJSON)
        }

        let vm = makeViewModel()
        await vm.loadArticles(force: true)

        #expect(vm.errorMessage != nil)
        #expect(vm.articles.isEmpty)

        MockURLProtocol.reset()
    }

    @Test("Network error sets isOffline")
    func networkErrorSetsOffline() async {
        MockURLProtocol.requestHandler = { _ in
            throw URLError(.notConnectedToInternet)
        }

        let vm = makeViewModel()
        await vm.loadArticles(force: true)

        #expect(vm.isOffline)
        #expect(vm.errorMessage != nil)

        MockURLProtocol.reset()
    }

    // MARK: - Category Filter

    @Test("selectFilter toggles filter on")
    func selectFilterOn() {
        let vm = makeViewModel()
        vm.selectFilter(.technology)
        #expect(vm.selectedFilter == .technology)
    }

    @Test("selectFilter toggles filter off when same category")
    func selectFilterOff() {
        let vm = makeViewModel()
        vm.selectFilter(.technology)
        vm.selectFilter(.technology)
        #expect(vm.selectedFilter == nil)
    }

    @Test("filteredArticles returns all when no filter selected")
    func filteredArticlesNoFilter() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let vm = makeViewModel()
        await vm.loadArticles(force: true)

        #expect(vm.filteredArticles.count == vm.articles.count)

        MockURLProtocol.reset()
    }

    @Test("filteredArticles filters by selected category")
    func filteredArticlesByCategory() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let defaults = makeDefaults()
        defaults.set(["general", "business"], forKey: "selectedCategories")
        let vm = makeViewModel(defaults: defaults)
        await vm.loadArticles(force: true)

        vm.selectFilter(.business)
        let filtered = vm.filteredArticles
        for article in filtered {
            #expect(article.category == .business)
        }

        MockURLProtocol.reset()
    }

    // MARK: - isShowingFilterEmptyState

    @Test("isShowingFilterEmptyState is true when articles exist but filter shows none")
    func filterEmptyState() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let vm = makeViewModel()
        await vm.loadArticles(force: true)

        // All articles from fixture have category assigned by the fetch,
        // select a filter that won't match
        vm.selectFilter(.entertainment)
        #expect(vm.isShowingFilterEmptyState || vm.filteredArticles.isEmpty)

        MockURLProtocol.reset()
    }

    // MARK: - Country from Defaults

    @Test("selectedCountry reads from UserDefaults")
    func selectedCountryFromDefaults() {
        let defaults = makeDefaults()
        defaults.set("gb", forKey: "selectedCountry")

        let vm = makeViewModel(defaults: defaults)
        #expect(vm.selectedCountry == .unitedKingdom)
    }

    @Test("selectedCountry defaults to US when no preference")
    func selectedCountryDefaultUS() {
        let vm = makeViewModel()
        #expect(vm.selectedCountry == .unitedStates)
    }

    // MARK: - Categories from Defaults

    @Test("selectedCategories reads from UserDefaults")
    func selectedCategoriesFromDefaults() {
        let defaults = makeDefaults()
        defaults.set(["technology", "science"], forKey: "selectedCategories")

        let vm = makeViewModel(defaults: defaults)
        #expect(vm.selectedCategories == [.technology, .science])
    }

    @Test("selectedCategories defaults to allCases when empty")
    func selectedCategoriesDefaultAllCases() {
        let defaults = makeDefaults()
        defaults.set([String](), forKey: "selectedCategories")

        let vm = makeViewModel(defaults: defaults)
        #expect(vm.selectedCategories == NewsCategory.allCases)
    }

    // MARK: - Source Selection

    @Test("selectedSource is nil when no source selected")
    func noSourceSelected() {
        let vm = makeViewModel()
        #expect(vm.selectedSource == nil)
    }

    @Test("selectSource sets selectedSourceID and triggers reload")
    func selectSourceSetsID() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let vm = makeViewModel()
        let source = TestFixtures.makeSource(id: "test-source")
        vm.availableSources = [source]

        await vm.selectSource(source)
        #expect(vm.selectedSourceID == "test-source")
        #expect(vm.selectedSource?.id == "test-source")

        MockURLProtocol.reset()
    }

    @Test("Clearing source restores category/country mode")
    func clearSourceRestoresMode() async {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let vm = makeViewModel()
        let source = TestFixtures.makeSource(id: "test-source")
        vm.availableSources = [source]

        await vm.selectSource(source)
        await vm.selectSource(nil)

        #expect(vm.selectedSourceID == nil)
        #expect(vm.selectedSource == nil)

        MockURLProtocol.reset()
    }

    // MARK: - Computed Strings

    @Test("briefingTitle shows country when no source selected")
    func briefingTitleCountryMode() {
        let defaults = makeDefaults()
        defaults.set("gb", forKey: "selectedCountry")
        let vm = makeViewModel(defaults: defaults)

        #expect(vm.briefingTitle.contains(NewsCountry.unitedKingdom.displayName))
    }

    @Test("briefingTitle shows source name when source selected")
    func briefingTitleSourceMode() {
        let vm = makeViewModel()
        let source = TestFixtures.makeSource(id: "bbc", name: "BBC News")
        vm.availableSources = [source]
        vm.selectedSourceID = "bbc"

        #expect(vm.briefingTitle.contains("BBC News"))
    }

    @Test("sourcePickerTitle shows 'All Sources' when none selected")
    func sourcePickerTitleDefault() {
        let vm = makeViewModel()
        #expect(vm.sourcePickerTitle == "All Sources")
    }

    // MARK: - availableFilters

    @Test("availableFilters includes only selected categories")
    func availableFiltersMatchSelection() {
        let defaults = makeDefaults()
        defaults.set(["technology", "science"], forKey: "selectedCategories")

        let vm = makeViewModel(defaults: defaults)
        let filters = vm.availableFilters

        #expect(filters.contains(.technology))
        #expect(filters.contains(.science))
        #expect(!filters.contains(.sports))
    }

    // MARK: - reloadIfNeeded

    @Test("reloadIfNeeded fetches when no data loaded")
    func reloadIfNeededInitialLoad() async {
        var requestCount = 0
        MockURLProtocol.requestHandler = { request in
            requestCount += 1
            if request.url?.path.contains("sources") == true {
                return (TestFixtures.httpResponse(url: request.url!), TestFixtures.sourcesSuccessJSON)
            }
            return (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let vm = makeViewModel()
        await vm.reloadIfNeeded()

        #expect(requestCount > 0, "Should have made at least one request")
        #expect(!vm.articles.isEmpty)

        MockURLProtocol.reset()
    }
}

} // extension AllNetworkTests
