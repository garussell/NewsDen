import Combine
import SwiftUI

final class SavedViewModel: ObservableObject {
    private let storageKey = "savedArticles"
    let defaults: UserDefaults

    @Published var savedArticles: [NewsArticle] = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadSavedArticles()
    }

    func isBookmarked(_ article: NewsArticle) -> Bool {
        savedArticles.contains(where: { $0.url == article.url })
    }

    func toggleBookmark(_ article: NewsArticle) {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            if let index = savedArticles.firstIndex(where: { $0.url == article.url }) {
                savedArticles.remove(at: index)
            } else {
                savedArticles.insert(article, at: 0)
            }
        }

        persistSavedArticles()
    }

    func removeArticle(at offsets: IndexSet) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            savedArticles.remove(atOffsets: offsets)
        }

        persistSavedArticles()
    }

    var savedCount: Int {
        savedArticles.count
    }

    private func loadSavedArticles() {
        guard let data = defaults.data(forKey: storageKey) else { return }

        do {
            let decodedArticles = try JSONDecoder().decode([NewsArticle].self, from: data)
            savedArticles = Array(
                Dictionary(grouping: decodedArticles, by: \.url)
                    .compactMap { $0.value.first }
                    .sorted { $0.publishedAt > $1.publishedAt }
            )
        } catch {
            savedArticles = []
        }
    }

    private func persistSavedArticles() {
        do {
            let data = try JSONEncoder().encode(savedArticles)
            defaults.set(data, forKey: storageKey)
        } catch {
            assertionFailure("Failed to persist saved articles: \(error)")
        }
    }
}
