import SwiftUI

struct HomeView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @StateObject private var viewModel: HomeViewModel
    @State private var selectedArticle: NewsArticle?

    @ObservedObject var savedViewModel: SavedViewModel
    let openSaved: () -> Void
    let openSettings: () -> Void

    init(
        savedViewModel: SavedViewModel,
        openSaved: @escaping () -> Void,
        openSettings: @escaping () -> Void,
        viewModel: HomeViewModel = HomeViewModel()
    ) {
        self.savedViewModel = savedViewModel
        self.openSaved = openSaved
        self.openSettings = openSettings
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                topSection

                if viewModel.isOffline {
                    OfflineBannerView()
                }

                if !isRegularWidth {
                    sourcePickerCard
                    compactFilterStrip
                }

                contentView
            }
            .frame(maxWidth: contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(.horizontal, 20)
            .padding(.top, isRegularWidth ? 20 : 12)
            .padding(.bottom, isRegularWidth ? 32 : 24)
        }
        .background(Color.theme.background.ignoresSafeArea())
        .navigationTitle("Top Stories")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(action: openSaved) {
                    Label("Saved", systemImage: "bookmark")
                }
                .accessibilityIdentifier("toolbar_saved")

                Button(action: openSettings) {
                    Label("Settings", systemImage: "slider.horizontal.3")
                }
                .accessibilityIdentifier("toolbar_settings")
            }
        }
        .refreshable {
            await viewModel.refresh()
        }
        .onAppear {
            Task {
                await viewModel.reloadIfNeeded()
            }
        }
        .navigationDestination(item: $selectedArticle) { article in
            ArticleDetailView(article: article, savedViewModel: savedViewModel)
        }
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var contentMaxWidth: CGFloat {
        isRegularWidth ? 1_180 : .infinity
    }

    private var articleColumns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 20, alignment: .top),
            GridItem(.flexible(), spacing: 20, alignment: .top)
        ]
    }

    private var headerView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Date().briefingDateString)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.theme.textSecondary)

            Text(viewModel.briefingTitle)
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundStyle(Color.theme.textPrimary)

            Text("Filter by topic, save articles for later, and stay current without the noise.")
                .font(.system(size: 15))
                .foregroundStyle(Color.theme.textSecondary)
        }
    }

    @ViewBuilder
    private var topSection: some View {
        if isRegularWidth {
            HStack(alignment: .top, spacing: 24) {
                headerView
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)

                VStack(spacing: 16) {
                    sourcePickerCard
                    regularFilterPanel
                }
                .frame(width: 360)
            }
        } else {
            headerView
        }
    }

    private var sourcePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Source")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.theme.textPrimary)

                    Text(viewModel.sourcePickerSummary)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 12)

                Menu {
                    Button {
                        Task {
                            await viewModel.selectSource(nil)
                        }
                    } label: {
                        if viewModel.selectedSourceID == nil {
                            Label("All Sources", systemImage: "checkmark")
                        } else {
                            Text("All Sources")
                        }
                    }

                    if viewModel.availableSources.isEmpty && viewModel.isLoadingSources {
                        Text("Loading sources...")
                    } else {
                        ForEach(viewModel.availableSources) { source in
                            Button {
                                Task {
                                    await viewModel.selectSource(source)
                                }
                            } label: {
                                if viewModel.selectedSourceID == source.id {
                                    Label(source.name, systemImage: "checkmark")
                                } else {
                                    Text(source.name)
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 10) {
                        if viewModel.isLoadingSources {
                            ProgressView()
                                .controlSize(.small)
                                .tint(Color.theme.textPrimary)
                        }

                        Text(viewModel.sourcePickerTitle)
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Color.theme.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(Color.theme.surfaceLight)
                    )
                }
            }

            if let selectedSource = viewModel.selectedSource {
                VStack(alignment: .leading, spacing: 4) {
                    Text(selectedSource.description)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.theme.textSecondary)
                        .lineLimit(2)

                    Text(selectedSource.url)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.theme.textTertiary)
                        .lineLimit(1)
                }
            }

            #if DEBUG
            if let sourceLoadingError = viewModel.sourceLoadingError {
                Text("Source list issue: \(sourceLoadingError)")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            #endif
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.theme.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private var compactFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                filterButtons
            }
            .padding(.vertical, 4)
        }
    }

    private var regularFilterPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Topics")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.theme.textPrimary)

            Text("Fine-tune the current briefing without leaving the feed.")
                .font(.system(size: 13))
                .foregroundStyle(Color.theme.textSecondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], alignment: .leading, spacing: 10) {
                filterButtons
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.theme.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    @ViewBuilder
    private var contentView: some View {
        if viewModel.isLoading && viewModel.articles.isEmpty {
            if isRegularWidth {
                LazyVGrid(columns: articleColumns, spacing: 20) {
                    ForEach(0..<4, id: \.self) { _ in
                        SkeletonCardView()
                    }
                }
            } else {
                LazyVStack(spacing: 16) {
                    ForEach(0..<4, id: \.self) { _ in
                        SkeletonCardView()
                    }
                }
            }
        } else if let errorMessage = viewModel.errorMessage, viewModel.articles.isEmpty {
            EmptyStateView(
                icon: viewModel.isOffline ? "wifi.slash" : "exclamationmark.triangle",
                title: viewModel.isOffline ? "You're Offline" : "Unable to Load News",
                message: errorMessage,
                buttonTitle: "Try Again"
            ) {
                Task {
                    await viewModel.refresh()
                }
            }
            .frame(maxWidth: .infinity)
        } else if viewModel.articles.isEmpty {
            EmptyStateView(
                icon: "globe.europe.africa.fill",
                title: "No Headlines Available",
                message: viewModel.feedEmptyMessage,
                buttonTitle: "Try Again"
            ) {
                Task {
                    await viewModel.refresh()
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 320)
        } else if viewModel.isShowingFilterEmptyState {
            EmptyStateView(
                icon: "line.3.horizontal.decrease.circle",
                title: "No Stories for This Filter",
                message: "Try another category or update your interests in Settings."
            )
            .frame(maxWidth: .infinity)
            .frame(minHeight: 320)
        } else {
            if isRegularWidth {
                LazyVGrid(columns: articleColumns, spacing: 20) {
                    ForEach(viewModel.filteredArticles) { article in
                        articleCard(for: article)
                    }
                }
            } else {
                LazyVStack(spacing: 16) {
                    ForEach(viewModel.filteredArticles) { article in
                        articleCard(for: article)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var filterButtons: some View {
        filterButton(title: "All", isSelected: viewModel.selectedFilter == nil) {
            viewModel.selectFilter(nil)
        }
        .accessibilityIdentifier("filter_all")

        ForEach(viewModel.availableFilters) { category in
            CategoryPillView(
                category: category,
                isSelected: viewModel.selectedFilter == category
            ) {
                viewModel.selectFilter(category)
            }
        }
    }

    private func articleCard(for article: NewsArticle) -> some View {
        ArticleCardView(
            article: article,
            isBookmarked: savedViewModel.isBookmarked(article)
        ) {
            savedViewModel.toggleBookmark(article)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        .onTapGesture {
            selectedArticle = article
        }
        .accessibilityIdentifier("article_card")
    }

    private func filterButton(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(isSelected ? Color.theme.accent : Color.theme.surfaceLight)
                )
                .foregroundStyle(isSelected ? .white : Color.theme.textSecondary)
        }
        .buttonStyle(.plain)
    }
}

struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                HomeView(
                    savedViewModel: SavedViewModel(),
                    openSaved: {},
                    openSettings: {}
                )
            }
            .previewDisplayName("Home - iPhone")

            NavigationStack {
                HomeView(
                    savedViewModel: SavedViewModel(),
                    openSaved: {},
                    openSettings: {}
                )
            }
            .previewDevice("iPad Pro (11-inch) (4th generation)")
            .previewDisplayName("Home - iPad")
        }
    }
}
