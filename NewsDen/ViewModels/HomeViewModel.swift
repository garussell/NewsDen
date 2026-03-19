import Combine
import SwiftUI

final class HomeViewModel: ObservableObject {
    private struct FeedConfiguration: Equatable {
        let categories: [NewsCategory]
        let country: NewsCountry
        let sourceID: String?
    }

    let newsService: NewsService
    let defaults: UserDefaults

    @Published var articles: [NewsArticle] = []
    @Published var availableSources: [NewsSource] = []
    @Published var isLoading = false
    @Published var isLoadingSources = false
    @Published var errorMessage: String?
    @Published var sourceLoadingError: String?
    @Published var selectedFilter: NewsCategory?
    @Published var selectedSourceID: String?
    @Published var isOffline = false

    private var lastLoadedConfiguration: FeedConfiguration?
    private var lastLoadedSourcesCountry: NewsCountry?

    init(newsService: NewsService = .shared, defaults: UserDefaults = .standard) {
        self.newsService = newsService
        self.defaults = defaults
    }

    var selectedCategories: [NewsCategory] {
        guard let saved = defaults.stringArray(forKey: "selectedCategories") else {
            return NewsCategory.allCases
        }
        let categories = saved.compactMap { NewsCategory(rawValue: $0) }
        return categories.isEmpty ? NewsCategory.allCases : categories
    }

    var selectedCountry: NewsCountry {
        guard let rawValue = defaults.string(forKey: "selectedCountry"),
              let country = NewsCountry(rawValue: rawValue) else {
            return .unitedStates
        }
        return country
    }

    var availableFilters: [NewsCategory] {
        NewsCategory.allCases.filter { selectedCategories.contains($0) }
    }

    var selectedSource: NewsSource? {
        guard let selectedSourceID else { return nil }
        return availableSources.first { $0.id == selectedSourceID }
    }

    var filteredArticles: [NewsArticle] {
        if let filter = selectedFilter {
            return articles.filter { $0.category == filter }
        }
        return articles
    }

    var isShowingFilterEmptyState: Bool {
        !articles.isEmpty && filteredArticles.isEmpty
    }

    var feedEmptyMessage: String {
        if let selectedSource {
            #if DEBUG
            return "NewsAPI returned zero headlines for source \(selectedSource.name) (\(selectedSource.id)). Check the debug logs for request URLs, status codes, and response bodies."
            #else
            return "No headlines are available from \(selectedSource.name) right now. Try another source or switch back to all sources."
            #endif
        }

        let categorySummary = selectedCategories.map(\.displayName).joined(separator: ", ")
        #if DEBUG
        return "NewsAPI returned zero headlines for \(selectedCountry.displayName) using categories: \(categorySummary). Check the debug logs for request URLs, status codes, and response bodies."
        #else
        return "No headlines are available for \(selectedCountry.displayName) right now. Try another country or refresh again shortly."
        #endif
    }

    var briefingTitle: String {
        if let selectedSource {
            return "Direct from \(selectedSource.name)"
        }
        return "Your daily briefing from \(selectedCountry.displayName)"
    }

    var sourcePickerTitle: String {
        selectedSource?.name ?? "All Sources"
    }

    var sourcePickerSummary: String {
        if isLoadingSources {
            return "Loading sources for \(selectedCountry.displayName)..."
        }

        if let selectedSource {
            return "Source mode uses \(selectedSource.name) only. Topic chips below filter the loaded stories locally."
        }

        if availableSources.isEmpty {
            return "Browse all available headlines for \(selectedCountry.displayName)."
        }

        return "\(availableSources.count) sources available for \(selectedCountry.displayName)."
    }

    func loadArticles(force: Bool = false) async {
        let configuration = FeedConfiguration(
            categories: selectedCategories,
            country: selectedCountry,
            sourceID: selectedSourceID
        )

        if !force,
           configuration == lastLoadedConfiguration,
           !articles.isEmpty {
            return
        }

        isLoading = true
        errorMessage = nil
        isOffline = false

        do {
            let fetched: [NewsArticle]
            if let selectedSource {
                fetched = try await newsService.fetchHeadlines(source: selectedSource)
            } else {
                fetched = try await newsService.fetchMultipleCategories(
                    configuration.categories,
                    country: configuration.country
                )
            }
            articles = fetched
            lastLoadedConfiguration = configuration
            if let selectedFilter, !configuration.categories.contains(selectedFilter) {
                self.selectedFilter = nil
            }
            if fetched.isEmpty {
                errorMessage = nil
            }
        } catch let error as NewsError {
            if case .noConnection = error {
                isOffline = true
            }
            errorMessage = error.errorDescription
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func loadAvailableSources(force: Bool = false) async {
        let country = selectedCountry

        if !force,
           lastLoadedSourcesCountry == country,
           !availableSources.isEmpty {
            return
        }

        isLoadingSources = true
        sourceLoadingError = nil

        do {
            let fetchedSources = try await newsService.fetchSources(country: country)
            availableSources = fetchedSources.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            lastLoadedSourcesCountry = country

            if let selectedSourceID,
               !availableSources.contains(where: { $0.id == selectedSourceID }) {
                self.selectedSourceID = nil
            }
        } catch let error as NewsError {
            sourceLoadingError = error.errorDescription
        } catch {
            sourceLoadingError = error.localizedDescription
        }

        isLoadingSources = false
    }

    func reloadIfNeeded() async {
        if let lastLoadedSourcesCountry,
           lastLoadedSourcesCountry != selectedCountry {
            selectedSourceID = nil
            availableSources = []
        }

        let needsSourceRefresh = lastLoadedSourcesCountry != selectedCountry || (availableSources.isEmpty && sourceLoadingError == nil)
        if needsSourceRefresh {
            await loadAvailableSources(force: true)
        }

        let configuration = FeedConfiguration(
            categories: selectedCategories,
            country: selectedCountry,
            sourceID: selectedSourceID
        )
        let configurationChanged = configuration != lastLoadedConfiguration
        let noDataYet = articles.isEmpty && !isLoading

        if configurationChanged || noDataYet {
            await loadArticles(force: configurationChanged)
        }
    }

    func refresh() async {
        await newsService.clearCache()
        await loadAvailableSources(force: true)
        await loadArticles(force: true)
    }

    func selectFilter(_ category: NewsCategory?) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            if selectedFilter == category {
                selectedFilter = nil
            } else {
                selectedFilter = category
            }
        }
    }

    func selectSource(_ source: NewsSource?) async {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        await MainActor.run {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                self.selectedSourceID = source?.id
            }
        }

        await loadArticles(force: true)
    }
}
