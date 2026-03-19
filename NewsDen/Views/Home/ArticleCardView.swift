import SwiftUI

struct ArticleCardView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let article: NewsArticle
    let isBookmarked: Bool
    let onBookmark: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Hero image
            if let imageURL = article.imageURL, let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: imageHeight)
                            .clipped()
                            .transition(.opacity)
                    case .failure:
                        imagePlaceholder
                    case .empty:
                        imagePlaceholder
                            .overlay(
                                ProgressView()
                                    .tint(Color.theme.textSecondary)
                            )
                    @unknown default:
                        imagePlaceholder
                    }
                }
                .frame(height: imageHeight)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            // Source + time
            HStack {
                Text(article.sourceName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(article.category.accentColor)

                Text("·")
                    .foregroundStyle(Color.theme.textTertiary)

                Text(article.publishedAt.timeAgoDisplay)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.theme.textTertiary)

                Spacer()

                Button(action: onBookmark) {
                    Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 14))
                        .foregroundStyle(isBookmarked ? Color.theme.accent : Color.theme.textTertiary)
                }
                .buttonStyle(.plain)
            }

            // Title
            Text(article.title)
                .font(.system(size: isRegularWidth ? 19 : 17, weight: .bold, design: .serif))
                .foregroundStyle(Color.theme.textPrimary)
                .lineLimit(isRegularWidth ? 3 : 2)

            // Description
            if let description = article.description {
                Text(description)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.theme.textSecondary)
                    .lineLimit(isRegularWidth ? 4 : 3)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.theme.surface)
        )
        .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 4)
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var imageHeight: CGFloat {
        isRegularWidth ? 220 : 180
    }

    private var imagePlaceholder: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color.theme.surfaceLight)
            .frame(height: imageHeight)
            .overlay(
                Image(systemName: "photo")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.theme.textTertiary)
            )
    }
}
