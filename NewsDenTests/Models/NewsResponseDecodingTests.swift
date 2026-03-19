import Testing
import Foundation
@testable import NewsDen

@Suite("NewsResponse Decoding")
struct NewsResponseDecodingTests {

    // MARK: - Top Headlines Response

    @Test("Decodes successful top-headlines response")
    func decodesSuccessResponse() throws {
        let response = try JSONDecoder().decode(NewsResponse.self, from: TestFixtures.topHeadlinesSuccessJSON)

        #expect(response.status == "ok")
        #expect(response.totalResults == 3)
        #expect(response.articles.count == 3)
    }

    @Test("Decodes article fields correctly")
    func decodesArticleFields() throws {
        let response = try JSONDecoder().decode(NewsResponse.self, from: TestFixtures.topHeadlinesSuccessJSON)
        let article = response.articles[0]

        #expect(article.source.id == "bbc-news")
        #expect(article.source.name == "BBC News")
        #expect(article.author == "Jane Smith")
        #expect(article.title == "Global Markets Rally After Trade Agreement")
        #expect(article.description == "Stock markets worldwide surged following the announcement of a new international trade pact.")
        #expect(article.url == "https://example.com/article-1")
        #expect(article.urlToImage == "https://example.com/image-1.jpg")
        #expect(article.publishedAt == "2026-03-14T10:00:00Z")
    }

    @Test("Handles nullable article fields")
    func handlesNullableFields() throws {
        let response = try JSONDecoder().decode(NewsResponse.self, from: TestFixtures.topHeadlinesSuccessJSON)
        let article = response.articles[1]

        #expect(article.source.id == nil)
        #expect(article.author == nil)
        #expect(article.description == nil)
        #expect(article.urlToImage == nil)
        #expect(article.content == nil)
        // Non-nullable fields should still be present
        #expect(article.source.name == "Reuters")
        #expect(article.title == "New Study Reveals Ocean Warming Trends")
        #expect(article.url == "https://example.com/article-2")
    }

    @Test("Decodes empty articles array")
    func decodesEmptyArticles() throws {
        let response = try JSONDecoder().decode(NewsResponse.self, from: TestFixtures.topHeadlinesEmptyJSON)

        #expect(response.status == "ok")
        #expect(response.totalResults == 0)
        #expect(response.articles.isEmpty)
    }

    // MARK: - Sources Response

    @Test("Decodes sources response")
    func decodesSourcesResponse() throws {
        let response = try JSONDecoder().decode(NewsSourcesResponse.self, from: TestFixtures.sourcesSuccessJSON)

        #expect(response.status == "ok")
        #expect(response.sources.count == 3)
    }

    @Test("Decodes source fields correctly")
    func decodesSourceFields() throws {
        let response = try JSONDecoder().decode(NewsSourcesResponse.self, from: TestFixtures.sourcesSuccessJSON)
        let source = response.sources[0]

        #expect(source.id == "bbc-news")
        #expect(source.name == "BBC News")
        #expect(source.description == "Use BBC News for up-to-the-minute news.")
        #expect(source.url == "https://www.bbc.co.uk/news")
        #expect(source.category == "general")
        #expect(source.language == "en")
        #expect(source.country == "gb")
    }

    @Test("Source country maps to NewsCountry enum")
    func sourceCountryMapsToEnum() throws {
        let response = try JSONDecoder().decode(NewsSourcesResponse.self, from: TestFixtures.sourcesSuccessJSON)

        let bbcCountry = NewsCountry(rawValue: response.sources[0].country)
        #expect(bbcCountry == .unitedKingdom)

        let cnnCountry = NewsCountry(rawValue: response.sources[1].country)
        #expect(cnnCountry == .unitedStates)
    }

    @Test("Source category maps to NewsCategory enum")
    func sourceCategoryMapsToEnum() throws {
        let response = try JSONDecoder().decode(NewsSourcesResponse.self, from: TestFixtures.sourcesSuccessJSON)

        let generalCategory = NewsCategory(rawValue: response.sources[0].category)
        #expect(generalCategory == .general)

        let techCategory = NewsCategory(rawValue: response.sources[2].category)
        #expect(techCategory == .technology)
    }

    @Test("Decodes empty sources array")
    func decodesEmptySources() throws {
        let response = try JSONDecoder().decode(NewsSourcesResponse.self, from: TestFixtures.sourcesEmptyJSON)

        #expect(response.status == "ok")
        #expect(response.sources.isEmpty)
    }

    // MARK: - Error Response

    @Test("Decodes API error response")
    func decodesErrorResponse() throws {
        let response = try JSONDecoder().decode(NewsErrorResponse.self, from: TestFixtures.apiErrorJSON)

        #expect(response.status == "error")
        #expect(response.code == "rateLimited")
        #expect(response.message.contains("too many requests"))
    }

    @Test("Decodes API key error response")
    func decodesKeyErrorResponse() throws {
        let response = try JSONDecoder().decode(NewsErrorResponse.self, from: TestFixtures.apiKeyErrorJSON)

        #expect(response.status == "error")
        #expect(response.code == "apiKeyInvalid")
        #expect(response.message.contains("invalid"))
    }

    // MARK: - Malformed JSON

    @Test("Malformed JSON throws decoding error")
    func malformedJSONThrows() {
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(NewsResponse.self, from: TestFixtures.malformedJSON)
        }
    }
}
