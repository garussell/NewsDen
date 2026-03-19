import SwiftUI

struct SavedView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @ObservedObject var savedViewModel: SavedViewModel
    @State private var selectedArticle: NewsArticle?

    var body: some View {
        ScrollView {
            if savedViewModel.savedArticles.isEmpty {
                EmptyStateView(
                    icon: "bookmark",
                    title: "No Saved Stories Yet",
                    message: "Bookmark stories from Home and they’ll show up here for easy reading later."
                )
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 420)
                .padding(.horizontal, 20)
            } else if isRegularWidth {
                LazyVGrid(columns: articleColumns, spacing: 20) {
                    ForEach(savedViewModel.savedArticles) { article in
                        savedArticleCard(for: article)
                    }
                }
                .frame(maxWidth: 1_180, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .top)
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
            } else {
                LazyVStack(spacing: 16) {
                    ForEach(savedViewModel.savedArticles) { article in
                        savedArticleCard(for: article)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
        }
        .background(Color.theme.background.ignoresSafeArea())
        .navigationTitle("Saved")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(item: $selectedArticle) { article in
            ArticleDetailView(article: article, savedViewModel: savedViewModel)
        }
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var articleColumns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 20, alignment: .top),
            GridItem(.flexible(), spacing: 20, alignment: .top)
        ]
    }

    private func savedArticleCard(for article: NewsArticle) -> some View {
        ArticleCardView(
            article: article,
            isBookmarked: true
        ) {
            savedViewModel.toggleBookmark(article)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        .onTapGesture {
            selectedArticle = article
        }
    }
}

struct SavedView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                SavedView(savedViewModel: previewSavedViewModel)
            }
            .previewDisplayName("Saved - iPhone")

            NavigationStack {
                SavedView(savedViewModel: previewSavedViewModel)
            }
            .previewDevice("iPad Pro (11-inch) (4th generation)")
            .previewDisplayName("Saved - iPad")
        }
    }

    private static var previewSavedViewModel: SavedViewModel {
        let suiteName = "SavedViewPreviewDefaults"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return SavedViewModel()
        }
        defaults.removePersistentDomain(forName: suiteName)
        let encoder = JSONEncoder()
        let sampleArticles = [
            NewsArticle(
                id: UUID(),
                title: "Markets settle after a volatile week as investors weigh fresh inflation data",
                description: "Treasury yields eased while analysts looked for clearer signals ahead of the next central bank meeting.",
                url: "https://example.com/markets",
                imageURL: nil,
                publishedAt: Date().addingTimeInterval(-3_600),
                sourceName: "Financial Desk",
                category: .business
            ),
            NewsArticle(
                id: UUID(),
                title: "A new coastal restoration project brings scientists and local fishermen together",
                description: "Researchers say the effort could become a model for balancing economic needs with long-term ecosystem health.",
                url: "https://example.com/coast",
                imageURL: nil,
                publishedAt: Date().addingTimeInterval(-7_200),
                sourceName: "Morning Ledger",
                category: .science
            )
        ]
        defaults.set(try? encoder.encode(sampleArticles), forKey: "savedArticles")
        return SavedViewModel(defaults: defaults)
    }
}
