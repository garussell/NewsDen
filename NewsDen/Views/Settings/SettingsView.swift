import SwiftUI

struct SettingsView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        ScrollView {
            Group {
                if isRegularWidth {
                    HStack(alignment: .top, spacing: 20) {
                        preferencesCard
                            .frame(maxWidth: .infinity, alignment: .topLeading)

                        VStack(spacing: 20) {
                            appearanceCard
                            cacheCard
                            aboutCard
                        }
                        .frame(width: 340)
                    }
                } else {
                    VStack(spacing: 20) {
                        preferencesCard
                        appearanceCard
                        cacheCard
                        aboutCard
                    }
                }
            }
            .frame(maxWidth: isRegularWidth ? 1_080 : .infinity, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(.horizontal, 20)
            .padding(.vertical, isRegularWidth ? 20 : 16)
        }
        .background(Color.theme.background.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .task {
            await viewModel.loadAvailableCountries()
        }
        .confirmationDialog(
            "Clear cached stories?",
            isPresented: Binding(
                get: { viewModel.showClearCacheConfirmation },
                set: { viewModel.showClearCacheConfirmation = $0 }
            ),
            titleVisibility: .visible
        ) {
            Button("Clear Cache", role: .destructive) {
                Task {
                    await viewModel.clearCache()
                }
            }
        } message: {
            Text("The next refresh will fetch fresh stories from the API.")
        }
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var preferencesCard: some View {
        settingsCard(title: "News Preferences", subtitle: "Pick the topics and region you want to follow.") {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Categories")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.theme.textPrimary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: isRegularWidth ? 170 : 140), spacing: 10)], spacing: 10) {
                        ForEach(NewsCategory.allCases) { category in
                            let isSelected = viewModel.selectedCategories.contains(category)

                            Button {
                                viewModel.toggleCategory(category)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: category.sfSymbol)
                                        .font(.system(size: 13, weight: .semibold))
                                    Text(category.displayName)
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(isSelected ? category.accentColor : Color.theme.surfaceLight)
                                )
                                .foregroundStyle(isSelected ? .white : Color.theme.textSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                settingPickerRow(title: "Country") {
                    Picker(
                        "Country",
                        selection: Binding(
                            get: { viewModel.selectedCountry },
                            set: { viewModel.setCountry($0) }
                        )
                    ) {
                        ForEach(viewModel.availableCountries) { country in
                            Text(country.displayName).tag(country)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Color.theme.textPrimary)

                    #if DEBUG
                    if let countryLoadingError = viewModel.countryLoadingError {
                        Text("Country source list fallback: \(countryLoadingError)")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.theme.textTertiary)
                    }
                    #endif
                }

                settingPickerRow(title: "Refresh interval") {
                    Picker(
                        "Refresh Interval",
                        selection: Binding(
                            get: { viewModel.refreshInterval },
                            set: { viewModel.setRefreshInterval($0) }
                        )
                    ) {
                        ForEach(SettingsViewModel.RefreshInterval.allCases) { interval in
                            Text(interval.displayName).tag(interval)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Color.theme.textPrimary)
                }
            }
        }
    }

    private var appearanceCard: some View {
        settingsCard(title: "Appearance", subtitle: "Theme support is lightweight for now, but your preference is saved.") {
            settingPickerRow(title: "Theme") {
                Picker(
                    "Theme",
                    selection: Binding(
                        get: { viewModel.selectedTheme },
                        set: { viewModel.setTheme($0) }
                    )
                ) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.displayName).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var cacheCard: some View {
        settingsCard(title: "Storage", subtitle: "Manage local cache used to keep the feed feeling fast.") {
            Button {
                viewModel.showClearCacheConfirmation = true
            } label: {
                HStack {
                    Label("Clear Cached Stories", systemImage: "trash")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.theme.destructive)
            }
            .buttonStyle(.plain)
        }
    }

    private var aboutCard: some View {
        settingsCard(title: "About NewsDen", subtitle: "A calm, focused way to read the daily news.") {
            HStack {
                Text("Version")
                    .foregroundStyle(Color.theme.textSecondary)
                Spacer()
                Text(viewModel.appVersion)
                    .foregroundStyle(Color.theme.textPrimary)
            }
            .font(.system(size: 15))
        }
    }

    private func settingsCard<Content: View>(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(Color.theme.textPrimary)

                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.theme.textSecondary)
            }

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.theme.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private func settingPickerRow<Content: View>(title: String, @ViewBuilder picker: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.theme.textPrimary)

            picker()
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                SettingsView(viewModel: SettingsViewModel())
            }
            .previewDisplayName("Settings - iPhone")

            NavigationStack {
                SettingsView(viewModel: SettingsViewModel())
            }
            .previewDevice("iPad Pro (11-inch) (4th generation)")
            .previewDisplayName("Settings - iPad")
        }
    }
}
