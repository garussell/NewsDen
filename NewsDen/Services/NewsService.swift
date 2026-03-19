import Foundation

enum NewsError: LocalizedError, Sendable {
    case missingAPIKey
    case invalidURL
    case networkError(String)
    case decodingError(String)
    case serverError(String)
    case apiError(code: String, message: String)
    case noConnection

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "API key not configured. Check Config.xcconfig."
        case .invalidURL:
            "Invalid request URL."
        case .networkError(let message):
            "Network error: \(message)"
        case .decodingError(let message):
            "Failed to parse response: \(message)"
        case .serverError(let message):
            message
        case .apiError(let code, let message):
            "\(message) [\(code)]"
        case .noConnection:
            "No internet connection. Please check your network."
        }
    }
}

actor NewsService {
    static let shared = NewsService()

    private let baseURL = "https://newsapi.org/v2/top-headlines"
    private let sourcesURL = "https://newsapi.org/v2/top-headlines/sources"
    private let session: URLSession
    private let apiKeyOverride: String?
    private var categoryCache: [CacheKey: CacheEntry] = [:]
    private var sourceHeadlineCache: [String: CacheEntry] = [:]
    private var sourcesCache: [SourcesCacheKey: [NewsSource]] = [:]

    init(session: URLSession = .shared, apiKeyOverride: String? = nil) {
        self.session = session
        self.apiKeyOverride = apiKeyOverride
    }

    private struct CacheKey: Hashable {
        let category: NewsCategory
        let country: NewsCountry
    }

    private struct SourcesCacheKey: Hashable {
        let country: NewsCountry?
        let category: NewsCategory?
        let language: String?
    }

    private struct CacheEntry {
        let articles: [NewsArticle]
        let timestamp: Date

        var isValid: Bool {
            Date().timeIntervalSince(timestamp) < 15 * 60
        }
    }

    private var apiKey: String {
        get throws {
            if let override = apiKeyOverride, !override.isEmpty {
                return override
            }
            guard let key = Bundle.main.object(forInfoDictionaryKey: "NEWS_API_KEY") as? String,
                  !key.isEmpty,
                  key != "YOUR_API_KEY_HERE" else {
                throw NewsError.missingAPIKey
            }
            return key
        }
    }

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        f.timeZone = TimeZone(identifier: "UTC")
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    func fetchAvailableCountries() async throws -> [NewsCountry] {
        let sources = try await fetchSources()
        let availableCountries = Set(sources.compactMap(\.country))
        return NewsCountry.allCases
            .filter { availableCountries.contains($0) }
    }

    func fetchHeadlines(category: NewsCategory, country: NewsCountry) async throws -> [NewsArticle] {
        let cacheKey = CacheKey(category: category, country: country)

        if let cached = categoryCache[cacheKey], cached.isValid {
            return cached.articles
        }

        let key = try apiKey
        var components = URLComponents(string: baseURL)!
        components.queryItems = [
            URLQueryItem(name: "country", value: country.rawValue),
            URLQueryItem(name: "category", value: category.rawValue),
            URLQueryItem(name: "pageSize", value: "20"),
            URLQueryItem(name: "apiKey", value: key)
        ]

        guard let url = components.url else {
            throw NewsError.invalidURL
        }

        let (data, _) = try await performRequest(url: url, context: "top-headlines country=\(country.rawValue) category=\(category.rawValue)")

        let newsResponse: NewsResponse
        do {
            newsResponse = try JSONDecoder().decode(NewsResponse.self, from: data)
        } catch {
            throw NewsError.decodingError(error.localizedDescription)
        }

        debugLog("Decoded \(newsResponse.articles.count) raw articles for country=\(country.rawValue), category=\(category.rawValue)")

        let articles = newsResponse.articles.compactMap { dto -> NewsArticle? in
            guard let title = dto.title, !title.isEmpty,
                  let url = dto.url, !url.isEmpty,
                  title != "[Removed]" else {
                return nil
            }

            let date: Date
            if let publishedAt = dto.publishedAt {
                date = isoFormatter.date(from: publishedAt)
                    ?? dateFormatter.date(from: publishedAt)
                    ?? Date()
            } else {
                date = Date()
            }

            return NewsArticle(
                id: UUID(),
                title: title,
                description: dto.description,
                url: url,
                imageURL: dto.urlToImage,
                publishedAt: date,
                sourceName: dto.source.name,
                category: category
            )
        }

        categoryCache[cacheKey] = CacheEntry(articles: articles, timestamp: Date())
        debugLog("Mapped \(articles.count) articles for country=\(country.rawValue), category=\(category.rawValue)")
        return articles
    }

    func fetchHeadlines(source: NewsSource) async throws -> [NewsArticle] {
        if let cached = sourceHeadlineCache[source.id], cached.isValid {
            return cached.articles
        }

        let articles = try await fetchHeadlines(
            sourceIDs: [source.id],
            sourceLookup: [source.id: source]
        )

        sourceHeadlineCache[source.id] = CacheEntry(articles: articles, timestamp: Date())
        debugLog("Mapped \(articles.count) articles for source=\(source.id)")
        return articles
    }

    func fetchMultipleCategories(_ categories: [NewsCategory], country: NewsCountry) async throws -> [NewsArticle] {
        var allArticles: [NewsArticle] = []

        try await withThrowingTaskGroup(of: [NewsArticle].self) { group in
            for category in categories {
                group.addTask {
                    try await self.fetchHeadlines(category: category, country: country)
                }
            }

            for try await articles in group {
                allArticles.append(contentsOf: articles)
            }
        }

        let dedupedArticles = deduplicatedArticles(from: allArticles)

        if !dedupedArticles.isEmpty {
            return dedupedArticles
        }

        debugLog("Category-based headlines returned 0 stories for \(country.rawValue). Falling back to country sources.")
        let sources = try await fetchSources(country: country)
        let fallbackArticles = try await fetchHeadlines(from: sources, preferredCategories: categories)
        return deduplicatedArticles(from: fallbackArticles)
    }

    func fetchSources(
        country: NewsCountry? = nil,
        category: NewsCategory? = nil,
        language: String? = nil
    ) async throws -> [NewsSource] {
        let normalizedLanguage = language?.lowercased()
        let cacheKey = SourcesCacheKey(
            country: country,
            category: category,
            language: normalizedLanguage
        )

        if let cachedSources = sourcesCache[cacheKey] {
            return cachedSources
        }

        let key = try apiKey
        var components = URLComponents(string: sourcesURL)!
        var queryItems: [URLQueryItem] = []
        if let country {
            queryItems.append(URLQueryItem(name: "country", value: country.rawValue))
        }
        if let category {
            queryItems.append(URLQueryItem(name: "category", value: category.rawValue))
        }
        if let normalizedLanguage {
            queryItems.append(URLQueryItem(name: "language", value: normalizedLanguage))
        }
        queryItems.append(URLQueryItem(name: "apiKey", value: key))
        components.queryItems = queryItems

        guard let url = components.url else {
            throw NewsError.invalidURL
        }

        let (data, _) = try await performRequest(
            url: url,
            context: country.map { "top-headlines/sources country=\($0.rawValue)" } ?? "top-headlines/sources"
        )

        let sourcesResponse: NewsSourcesResponse
        do {
            sourcesResponse = try JSONDecoder().decode(NewsSourcesResponse.self, from: data)
        } catch {
            throw NewsError.decodingError(error.localizedDescription)
        }

        let sources = sourcesResponse.sources.map { source in
            NewsSource(
                id: source.id,
                name: source.name,
                description: source.description,
                url: source.url,
                category: NewsCategory(rawValue: source.category),
                language: source.language,
                country: NewsCountry(rawValue: source.country)
            )
        }

        debugLog(
            "Decoded \(sources.count) sources for country=\(country?.rawValue ?? "all"), category=\(category?.rawValue ?? "all"), language=\(normalizedLanguage ?? "all")"
        )
        sourcesCache[cacheKey] = sources
        return sources
    }

    func clearCache() {
        categoryCache.removeAll()
        sourceHeadlineCache.removeAll()
        sourcesCache.removeAll()
    }

    private func fetchHeadlines(from sources: [NewsSource], preferredCategories: [NewsCategory]) async throws -> [NewsArticle] {
        let relevantSources = sources.filter { source in
            guard let sourceCategory = source.category else { return true }
            return preferredCategories.contains(sourceCategory)
        }

        if relevantSources.isEmpty {
            return []
        }

        let sourceLookup = Dictionary(uniqueKeysWithValues: relevantSources.map { ($0.id, $0) })
        let sourceBatches = stride(from: 0, to: relevantSources.count, by: 10).map { start in
            Array(relevantSources[start..<min(start + 10, relevantSources.count)]).map(\.id)
        }

        var articles: [NewsArticle] = []

        try await withThrowingTaskGroup(of: [NewsArticle].self) { group in
            for sourceIDs in sourceBatches {
                group.addTask {
                    try await self.fetchHeadlines(sourceIDs: sourceIDs, sourceLookup: sourceLookup)
                }
            }

            for try await batchArticles in group {
                articles.append(contentsOf: batchArticles)
            }
        }

        return articles
    }

    private func fetchHeadlines(sourceIDs: [String], sourceLookup: [String: NewsSource]) async throws -> [NewsArticle] {
        let key = try apiKey
        var components = URLComponents(string: baseURL)!
        components.queryItems = [
            URLQueryItem(name: "sources", value: sourceIDs.joined(separator: ",")),
            URLQueryItem(name: "pageSize", value: "20"),
            URLQueryItem(name: "apiKey", value: key)
        ]

        guard let url = components.url else {
            throw NewsError.invalidURL
        }

        let (data, _) = try await performRequest(
            url: url,
            context: "top-headlines sources=\(sourceIDs.joined(separator: ","))"
        )

        let newsResponse: NewsResponse
        do {
            newsResponse = try JSONDecoder().decode(NewsResponse.self, from: data)
        } catch {
            throw NewsError.decodingError(error.localizedDescription)
        }

        debugLog("Decoded \(newsResponse.articles.count) raw articles for sources batch size \(sourceIDs.count)")

        return newsResponse.articles.compactMap { dto in
            guard let title = dto.title, !title.isEmpty,
                  let url = dto.url, !url.isEmpty,
                  title != "[Removed]" else {
                return nil
            }

            let date: Date
            if let publishedAt = dto.publishedAt {
                date = isoFormatter.date(from: publishedAt)
                    ?? dateFormatter.date(from: publishedAt)
                    ?? Date()
            } else {
                date = Date()
            }

            let mappedCategory = dto.source.id
                .flatMap { sourceLookup[$0]?.category }
                ?? .general

            return NewsArticle(
                id: UUID(),
                title: title,
                description: dto.description,
                url: url,
                imageURL: dto.urlToImage,
                publishedAt: date,
                sourceName: dto.source.name,
                category: mappedCategory
            )
        }
    }

    private func performRequest(url: URL, context: String) async throws -> (Data, HTTPURLResponse) {
        debugLog("Request \(context): \(maskedURLString(for: url))")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch let error as URLError where error.code == .notConnectedToInternet ||
                                             error.code == .networkConnectionLost {
            throw NewsError.noConnection
        } catch {
            throw NewsError.networkError(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NewsError.networkError("Invalid server response.")
        }

        debugLog("Response \(context): HTTP \(httpResponse.statusCode)")

        if httpResponse.statusCode != 200 {
            if let errorResponse = try? JSONDecoder().decode(NewsErrorResponse.self, from: data) {
                debugLog("API error \(context): \(errorResponse.code) \(errorResponse.message)")
                throw NewsError.apiError(code: errorResponse.code, message: errorResponse.message)
            }

            let rawBody = String(decoding: data.prefix(500), as: UTF8.self)
            debugLog("Raw error body \(context): \(rawBody)")
            throw NewsError.serverError("Server returned status \(httpResponse.statusCode)")
        }

        let responsePreview = String(decoding: data.prefix(240), as: UTF8.self)
        debugLog("Body preview \(context): \(responsePreview)")
        return (data, httpResponse)
    }

    private func maskedURLString(for url: URL) -> String {
        guard let key = try? apiKey else { return url.absoluteString }
        return url.absoluteString.replacingOccurrences(of: key, with: "***")
    }

    private func deduplicatedArticles(from articles: [NewsArticle]) -> [NewsArticle] {
        var seenURLs = Set<String>()
        return articles
            .sorted { $0.publishedAt > $1.publishedAt }
            .filter { article in
                seenURLs.insert(article.url).inserted
            }
    }

    private func debugLog(_ message: String) {
        #if DEBUG
        print("[NewsService] \(message)")
        #endif
    }
}
