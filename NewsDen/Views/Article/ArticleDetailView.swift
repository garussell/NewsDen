import SwiftUI

struct ArticleDetailView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let article: NewsArticle
    @ObservedObject var savedViewModel: SavedViewModel

    @State private var isPresentingSafari = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                heroImage

                articleContent

                actionsSection
            }
            .frame(maxWidth: detailMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(.horizontal, 20)
            .padding(.vertical, isRegularWidth ? 28 : 20)
        }
        .background(Color.theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    savedViewModel.toggleBookmark(article)
                } label: {
                    Image(systemName: savedViewModel.isBookmarked(article) ? "bookmark.fill" : "bookmark")
                        .foregroundStyle(savedViewModel.isBookmarked(article) ? Color.theme.accent : Color.theme.textPrimary)
                }
                .accessibilityIdentifier("bookmark_button")
            }
        }
        .sheet(isPresented: $isPresentingSafari) {
            if let url = URL(string: article.url) {
                SafariView(url: url)
                    .ignoresSafeArea()
            }
        }
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var detailMaxWidth: CGFloat {
        isRegularWidth ? 1_040 : .infinity
    }

    private var readableWidth: CGFloat {
        isRegularWidth ? 760 : .infinity
    }

    private var articleContent: some View {
        VStack(alignment: .leading, spacing: isRegularWidth ? 18 : 14) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    articleMetadata
                }

                VStack(alignment: .leading, spacing: 8) {
                    articleMetadata
                }
            }

            Text(article.title)
                .font(.system(size: isRegularWidth ? 34 : 30, weight: .bold, design: .serif))
                .foregroundStyle(Color.theme.textPrimary)

            if let description = article.description, !description.isEmpty {
                Text(description)
                    .font(.system(size: isRegularWidth ? 18 : 17))
                    .foregroundStyle(Color.theme.textSecondary)
                    .lineSpacing(isRegularWidth ? 6 : 4)
            }
        }
        .frame(maxWidth: readableWidth, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    @ViewBuilder
    private var articleMetadata: some View {
        Label(article.category.displayName, systemImage: article.category.sfSymbol)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(article.category.accentColor)

        Text(article.sourceName)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Color.theme.textSecondary)

        Text(article.publishedAt.timeAgoDisplay)
            .font(.system(size: 13))
            .foregroundStyle(Color.theme.textTertiary)
    }

    @ViewBuilder
    private var actionsSection: some View {
        if isRegularWidth, let shareURL = URL(string: article.url) {
            HStack(spacing: 14) {
                readButton
                shareButton(url: shareURL)
            }
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity, alignment: .center)
        } else {
            VStack(spacing: 12) {
                readButton

                if let shareURL = URL(string: article.url) {
                    shareButton(url: shareURL)
                }
            }
            .frame(maxWidth: isRegularWidth ? 520 : .infinity)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private var readButton: some View {
        Button {
            isPresentingSafari = true
        } label: {
            Label("Read Full Article", systemImage: "safari")
                .accessibilityIdentifier("read_full_article")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.theme.accent, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private func shareButton(url: URL) -> some View {
        ShareLink(item: url) {
            Label("Share Story", systemImage: "square.and.arrow.up")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.theme.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.theme.surface, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    @ViewBuilder
    private var heroImage: some View {
        if let imageURL = article.imageURL, let url = URL(string: imageURL) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure:
                    imagePlaceholder
                case .empty:
                    imagePlaceholder
                        .overlay {
                            ProgressView()
                                .tint(Color.theme.textSecondary)
                        }
                @unknown default:
                    imagePlaceholder
                }
            }
            .frame(maxWidth: isRegularWidth ? 980 : .infinity)
            .frame(height: isRegularWidth ? 420 : 260)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .frame(maxWidth: .infinity, alignment: .center)
        } else {
            imagePlaceholder
                .frame(maxWidth: isRegularWidth ? 980 : .infinity)
                .frame(height: isRegularWidth ? 420 : 260)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private var imagePlaceholder: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.theme.surface)
            .overlay {
                Image(systemName: "newspaper.fill")
                    .font(.system(size: 42))
                    .foregroundStyle(Color.theme.textTertiary)
            }
    }
}

struct ArticleDetailView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                ArticleDetailView(
                    article: previewArticle,
                    savedViewModel: SavedViewModel()
                )
            }
            .previewDisplayName("Article - iPhone")

            NavigationStack {
                ArticleDetailView(
                    article: previewArticle,
                    savedViewModel: SavedViewModel()
                )
            }
            .previewDevice("iPad Pro (11-inch) (4th generation)")
            .previewDisplayName("Article - iPad")
        }
    }

    private static var previewArticle: NewsArticle {
        NewsArticle(
            id: UUID(),
            title: "City leaders approve a new clean energy plan after months of debate",
            description: "The proposal is expected to reshape how regional utilities invest over the next decade.",
            url: "https://example.com/story",
            imageURL: nil,
            publishedAt: Date().addingTimeInterval(-3600),
            sourceName: "Daily Journal",
            category: .science
        )
    }
}
