import Foundation
@testable import NewsDen

// MARK: - JSON Fixtures

enum TestFixtures {

    // MARK: Top Headlines - Success

    static let topHeadlinesSuccessJSON = """
    {
        "status": "ok",
        "totalResults": 3,
        "articles": [
            {
                "source": {"id": "bbc-news", "name": "BBC News"},
                "author": "Jane Smith",
                "title": "Global Markets Rally After Trade Agreement",
                "description": "Stock markets worldwide surged following the announcement of a new international trade pact.",
                "url": "https://example.com/article-1",
                "urlToImage": "https://example.com/image-1.jpg",
                "publishedAt": "2026-03-14T10:00:00Z",
                "content": "Full article content here..."
            },
            {
                "source": {"id": null, "name": "Reuters"},
                "author": null,
                "title": "New Study Reveals Ocean Warming Trends",
                "description": null,
                "url": "https://example.com/article-2",
                "urlToImage": null,
                "publishedAt": "2026-03-14T08:30:00Z",
                "content": null
            },
            {
                "source": {"id": "cnn", "name": "CNN"},
                "author": "Bob Jones",
                "title": "Tech Giants Report Record Earnings",
                "description": "Major technology companies exceeded analyst expectations this quarter.",
                "url": "https://example.com/article-3",
                "urlToImage": "https://example.com/image-3.jpg",
                "publishedAt": "2026-03-13T22:15:00Z",
                "content": "Earnings content..."
            }
        ]
    }
    """.data(using: .utf8)!

    // MARK: Top Headlines - With Removed Article

    static let topHeadlinesWithRemovedJSON = """
    {
        "status": "ok",
        "totalResults": 3,
        "articles": [
            {
                "source": {"id": "bbc-news", "name": "BBC News"},
                "author": null,
                "title": "Valid Article Title",
                "description": "A valid description.",
                "url": "https://example.com/valid",
                "urlToImage": null,
                "publishedAt": "2026-03-14T10:00:00Z",
                "content": null
            },
            {
                "source": {"id": null, "name": "[Removed]"},
                "author": null,
                "title": "[Removed]",
                "description": null,
                "url": "https://removed.example.com",
                "urlToImage": null,
                "publishedAt": "2026-03-14T09:00:00Z",
                "content": null
            },
            {
                "source": {"id": null, "name": "Empty"},
                "author": null,
                "title": "",
                "description": null,
                "url": "https://example.com/empty-title",
                "urlToImage": null,
                "publishedAt": "2026-03-14T08:00:00Z",
                "content": null
            }
        ]
    }
    """.data(using: .utf8)!

    // MARK: Top Headlines - Empty

    static let topHeadlinesEmptyJSON = """
    {
        "status": "ok",
        "totalResults": 0,
        "articles": []
    }
    """.data(using: .utf8)!

    // MARK: Sources - Success

    static let sourcesSuccessJSON = """
    {
        "status": "ok",
        "sources": [
            {
                "id": "bbc-news",
                "name": "BBC News",
                "description": "Use BBC News for up-to-the-minute news.",
                "url": "https://www.bbc.co.uk/news",
                "category": "general",
                "language": "en",
                "country": "gb"
            },
            {
                "id": "cnn",
                "name": "CNN",
                "description": "View the latest news and breaking news today.",
                "url": "https://www.cnn.com",
                "category": "general",
                "language": "en",
                "country": "us"
            },
            {
                "id": "techcrunch",
                "name": "TechCrunch",
                "description": "TechCrunch is a leading technology media property.",
                "url": "https://techcrunch.com",
                "category": "technology",
                "language": "en",
                "country": "us"
            }
        ]
    }
    """.data(using: .utf8)!

    // MARK: Sources - Empty

    static let sourcesEmptyJSON = """
    {
        "status": "ok",
        "sources": []
    }
    """.data(using: .utf8)!

    // MARK: API Error

    static let apiErrorJSON = """
    {
        "status": "error",
        "code": "rateLimited",
        "message": "You have made too many requests recently. Developer accounts are limited to 100 requests over a 24 hour period."
    }
    """.data(using: .utf8)!

    // MARK: API Key Error

    static let apiKeyErrorJSON = """
    {
        "status": "error",
        "code": "apiKeyInvalid",
        "message": "Your API key is invalid or incorrect."
    }
    """.data(using: .utf8)!

    // MARK: Malformed JSON

    static let malformedJSON = """
    { "status": "ok", "totalResults": INVALID }
    """.data(using: .utf8)!

    // MARK: - HTTP Response Helpers

    static func httpResponse(url: URL = URL(string: "https://newsapi.org")!, statusCode: Int = 200) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)!
    }

    // MARK: - Model Factories

    static func makeArticle(
        id: UUID = UUID(),
        title: String = "Test Article",
        description: String? = "Test description",
        url: String = "https://example.com/test",
        imageURL: String? = nil,
        publishedAt: Date = Date(),
        sourceName: String = "Test Source",
        category: NewsCategory = .general
    ) -> NewsArticle {
        NewsArticle(
            id: id,
            title: title,
            description: description,
            url: url,
            imageURL: imageURL,
            publishedAt: publishedAt,
            sourceName: sourceName,
            category: category
        )
    }

    static func makeSource(
        id: String = "test-source",
        name: String = "Test Source",
        description: String = "A test source.",
        url: String = "https://example.com",
        category: NewsCategory? = .general,
        language: String = "en",
        country: NewsCountry? = .unitedStates
    ) -> NewsSource {
        NewsSource(
            id: id,
            name: name,
            description: description,
            url: url,
            category: category,
            language: language,
            country: country
        )
    }
}
