import Foundation

struct NewsArticle: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let title: String
    let description: String?
    let url: String
    let imageURL: String?
    let publishedAt: Date
    let sourceName: String
    let category: NewsCategory

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: NewsArticle, rhs: NewsArticle) -> Bool {
        lhs.id == rhs.id
    }
}
