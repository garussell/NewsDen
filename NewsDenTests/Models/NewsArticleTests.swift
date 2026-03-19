import Testing
import Foundation
@testable import NewsDen

@Suite("NewsArticle")
struct NewsArticleTests {

    @Test("Articles with same ID are equal")
    func equalityById() {
        let id = UUID()
        let a = TestFixtures.makeArticle(id: id, title: "Title A", url: "https://a.com")
        let b = TestFixtures.makeArticle(id: id, title: "Title B", url: "https://b.com")
        #expect(a == b)
    }

    @Test("Articles with different IDs are not equal")
    func inequalityByDifferentId() {
        let a = TestFixtures.makeArticle(id: UUID(), url: "https://same.com")
        let b = TestFixtures.makeArticle(id: UUID(), url: "https://same.com")
        #expect(a != b)
    }

    @Test("Hash value is based on ID")
    func hashBasedOnId() {
        let id = UUID()
        let a = TestFixtures.makeArticle(id: id, title: "A")
        let b = TestFixtures.makeArticle(id: id, title: "B")
        #expect(a.hashValue == b.hashValue)
    }

    @Test("Article encodes and decodes via JSON")
    func codableRoundTrip() throws {
        let original = TestFixtures.makeArticle(
            title: "Round Trip Test",
            description: "Testing codable.",
            url: "https://example.com/roundtrip",
            imageURL: "https://example.com/img.jpg",
            publishedAt: Date(timeIntervalSince1970: 1_710_000_000),
            sourceName: "Test Source",
            category: .technology
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(NewsArticle.self, from: data)

        #expect(decoded.id == original.id)
        #expect(decoded.title == original.title)
        #expect(decoded.description == original.description)
        #expect(decoded.url == original.url)
        #expect(decoded.imageURL == original.imageURL)
        #expect(decoded.sourceName == original.sourceName)
        #expect(decoded.category == original.category)
    }

    @Test("Article with nil optional fields encodes correctly")
    func nilOptionalFieldsEncode() throws {
        let article = TestFixtures.makeArticle(description: nil, imageURL: nil)
        let data = try JSONEncoder().encode(article)
        let decoded = try JSONDecoder().decode(NewsArticle.self, from: data)

        #expect(decoded.description == nil)
        #expect(decoded.imageURL == nil)
    }
}
