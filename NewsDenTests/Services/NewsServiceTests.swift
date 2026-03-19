import Testing
import Foundation
@testable import NewsDen

extension AllNetworkTests {

@Suite("NewsService", .serialized)
struct NewsServiceTests {

    private func makeService() -> NewsService {
        NewsService(session: MockURLProtocol.mockSession(), apiKeyOverride: "test-api-key")
    }

    // MARK: - Request Building: Country + Category Mode

    @Test("Country/category request uses correct base URL and params")
    func countryModeRequestParams() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        _ = try await service.fetchHeadlines(category: .technology, country: .unitedStates)

        let url = try #require(MockURLProtocol.lastRequest?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))

        #expect(components.scheme == "https")
        #expect(components.host == "newsapi.org")
        #expect(components.path == "/v2/top-headlines")

        let queryDict = Dictionary(
            uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") }
        )
        #expect(queryDict["country"] == "us")
        #expect(queryDict["category"] == "technology")
        #expect(queryDict["pageSize"] == "20")
        #expect(queryDict["apiKey"] == "test-api-key")
        // Source-based params should NOT be present
        #expect(queryDict["sources"] == nil)

        MockURLProtocol.reset()
    }

    @Test("United Kingdom headlines use 'gb' country code")
    func unitedKingdomUsesGB() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        _ = try await service.fetchHeadlines(category: .general, country: .unitedKingdom)

        let url = try #require(MockURLProtocol.lastRequest?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let countryParam = components.queryItems?.first(where: { $0.name == "country" })?.value
        #expect(countryParam == "gb")

        MockURLProtocol.reset()
    }

    @Test("All country codes are sent correctly in requests",
          arguments: [NewsCountry.unitedKingdom, .unitedStates, .germany, .japan, .brazil])
    func countryCodesInRequests(country: NewsCountry) async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        _ = try await service.fetchHeadlines(category: .general, country: country)

        let url = try #require(MockURLProtocol.lastRequest?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let countryParam = components.queryItems?.first(where: { $0.name == "country" })?.value
        #expect(countryParam == country.rawValue)

        MockURLProtocol.reset()
    }

    // MARK: - Request Building: Source Mode

    @Test("Source-based request uses 'sources' param, not country/category")
    func sourceModeRequestParams() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        let source = TestFixtures.makeSource(id: "bbc-news", country: .unitedKingdom)
        _ = try await service.fetchHeadlines(source: source)

        let url = try #require(MockURLProtocol.lastRequest?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let queryDict = Dictionary(
            uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") }
        )

        #expect(queryDict["sources"] == "bbc-news")
        // Country and category should NOT be present — they're incompatible with sources
        #expect(queryDict["country"] == nil)
        #expect(queryDict["category"] == nil)

        MockURLProtocol.reset()
    }

    // MARK: - Request Building: Sources Endpoint

    @Test("Sources endpoint uses correct URL and optional filters")
    func sourcesEndpointURL() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.sourcesSuccessJSON)
        }

        let service = makeService()
        _ = try await service.fetchSources(country: .unitedKingdom)

        let url = try #require(MockURLProtocol.lastRequest?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))

        #expect(components.path == "/v2/top-headlines/sources")
        let countryParam = components.queryItems?.first(where: { $0.name == "country" })?.value
        #expect(countryParam == "gb")

        MockURLProtocol.reset()
    }

    @Test("Sources endpoint without filters omits country/category")
    func sourcesEndpointNoFilters() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.sourcesSuccessJSON)
        }

        let service = makeService()
        _ = try await service.fetchSources()

        let url = try #require(MockURLProtocol.lastRequest?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let queryDict = Dictionary(
            uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") }
        )

        #expect(queryDict["country"] == nil)
        #expect(queryDict["category"] == nil)
        #expect(queryDict["apiKey"] == "test-api-key")

        MockURLProtocol.reset()
    }

    // MARK: - Response Parsing

    @Test("Successfully parses articles from API response")
    func parsesArticlesSuccessfully() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        let articles = try await service.fetchHeadlines(category: .business, country: .unitedStates)

        #expect(articles.count == 3)
        #expect(articles[0].title == "Global Markets Rally After Trade Agreement")
        #expect(articles[0].sourceName == "BBC News")
        #expect(articles[0].category == .business)

        MockURLProtocol.reset()
    }

    @Test("Filters out [Removed] and empty-title articles")
    func filtersRemovedArticles() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesWithRemovedJSON)
        }

        let service = makeService()
        let articles = try await service.fetchHeadlines(category: .general, country: .unitedStates)

        #expect(articles.count == 1)
        #expect(articles[0].title == "Valid Article Title")

        MockURLProtocol.reset()
    }

    @Test("Empty API response returns empty array")
    func emptyResponseReturnsEmptyArray() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesEmptyJSON)
        }

        let service = makeService()
        let articles = try await service.fetchHeadlines(category: .science, country: .unitedStates)

        #expect(articles.isEmpty)

        MockURLProtocol.reset()
    }

    @Test("Parses sources from API response")
    func parsesSourcesSuccessfully() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.sourcesSuccessJSON)
        }

        let service = makeService()
        let sources = try await service.fetchSources()

        #expect(sources.count == 3)
        #expect(sources[0].id == "bbc-news")
        #expect(sources[0].country == .unitedKingdom)
        #expect(sources[2].category == .technology)

        MockURLProtocol.reset()
    }

    // MARK: - Article Date Parsing

    @Test("Parses ISO 8601 date without fractional seconds")
    func parsesISODate() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        let articles = try await service.fetchHeadlines(category: .general, country: .unitedStates)
        let firstArticle = try #require(articles.first)

        // 2026-03-14T10:00:00Z
        let calendar = Calendar(identifier: .gregorian)
        let components = calendar.dateComponents(in: TimeZone(identifier: "UTC")!, from: firstArticle.publishedAt)
        #expect(components.year == 2026)
        #expect(components.month == 3)
        #expect(components.day == 14)

        MockURLProtocol.reset()
    }

    // MARK: - Error Handling

    @Test("API error response throws apiError")
    func apiErrorThrows() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!, statusCode: 429), TestFixtures.apiErrorJSON)
        }

        let service = makeService()
        await #expect(throws: NewsError.self) {
            try await service.fetchHeadlines(category: .general, country: .unitedStates)
        }

        MockURLProtocol.reset()
    }

    @Test("Non-200 without parseable body throws serverError")
    func serverErrorThrows() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!, statusCode: 500), "Internal Server Error".data(using: .utf8)!)
        }

        let service = makeService()
        await #expect(throws: NewsError.self) {
            try await service.fetchHeadlines(category: .general, country: .unitedStates)
        }

        MockURLProtocol.reset()
    }

    @Test("Malformed JSON throws decodingError")
    func malformedJSONThrows() async throws {
        MockURLProtocol.requestHandler = { request in
            (TestFixtures.httpResponse(url: request.url!), TestFixtures.malformedJSON)
        }

        let service = makeService()
        await #expect(throws: NewsError.self) {
            try await service.fetchHeadlines(category: .general, country: .unitedStates)
        }

        MockURLProtocol.reset()
    }

    // MARK: - Caching

    @Test("Second fetch for same category/country returns cached result")
    func cacheHit() async throws {
        var requestCount = 0
        MockURLProtocol.requestHandler = { request in
            requestCount += 1
            return (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        _ = try await service.fetchHeadlines(category: .business, country: .unitedStates)
        _ = try await service.fetchHeadlines(category: .business, country: .unitedStates)

        #expect(requestCount == 1, "Expected cache hit on second call but made \(requestCount) requests")

        MockURLProtocol.reset()
    }

    @Test("Different category/country bypasses cache")
    func cacheMissOnDifferentParams() async throws {
        var requestCount = 0
        MockURLProtocol.requestHandler = { request in
            requestCount += 1
            return (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        _ = try await service.fetchHeadlines(category: .business, country: .unitedStates)
        _ = try await service.fetchHeadlines(category: .technology, country: .unitedStates)

        #expect(requestCount == 2)

        MockURLProtocol.reset()
    }

    @Test("clearCache invalidates cached data")
    func clearCacheInvalidates() async throws {
        var requestCount = 0
        MockURLProtocol.requestHandler = { request in
            requestCount += 1
            return (TestFixtures.httpResponse(url: request.url!), TestFixtures.topHeadlinesSuccessJSON)
        }

        let service = makeService()
        _ = try await service.fetchHeadlines(category: .business, country: .unitedStates)
        await service.clearCache()
        _ = try await service.fetchHeadlines(category: .business, country: .unitedStates)

        #expect(requestCount == 2, "Expected cache miss after clear but made \(requestCount) requests")

        MockURLProtocol.reset()
    }

    // MARK: - NewsError Descriptions

    @Test("All NewsError cases have non-empty descriptions")
    func errorDescriptions() {
        let errors: [NewsError] = [
            .missingAPIKey,
            .invalidURL,
            .networkError("test"),
            .decodingError("test"),
            .serverError("test"),
            .apiError(code: "test", message: "test"),
            .noConnection
        ]
        for error in errors {
            #expect(error.errorDescription != nil)
            #expect(!error.errorDescription!.isEmpty)
        }
    }

    @Test("apiError includes code and message")
    func apiErrorDescription() {
        let error = NewsError.apiError(code: "rateLimited", message: "Too many requests")
        let desc = error.errorDescription ?? ""
        #expect(desc.contains("rateLimited"))
        #expect(desc.contains("Too many requests"))
    }
}

} // extension AllNetworkTests
