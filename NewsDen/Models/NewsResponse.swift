import Foundation

nonisolated struct NewsResponse: Codable, Sendable {
    let status: String
    let totalResults: Int
    let articles: [ArticleDTO]

    nonisolated struct ArticleDTO: Codable, Sendable {
        let source: Source
        let author: String?
        let title: String?
        let description: String?
        let url: String?
        let urlToImage: String?
        let publishedAt: String?
        let content: String?

        nonisolated struct Source: Codable, Sendable {
            let id: String?
            let name: String
        }
    }
}

nonisolated struct NewsErrorResponse: Codable, Sendable {
    let status: String
    let code: String
    let message: String
}

nonisolated struct NewsSourcesResponse: Codable, Sendable {
    let status: String
    let sources: [SourceDTO]

    nonisolated struct SourceDTO: Codable, Sendable {
        let id: String
        let name: String
        let description: String
        let url: String
        let category: String
        let language: String
        let country: String
    }
}
