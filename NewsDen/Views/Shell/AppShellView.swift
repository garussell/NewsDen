import SwiftUI

struct AppShellView: View {
    enum Tab: Hashable {
        case home
        case saved
        case settings
    }

    @ObservedObject var savedViewModel: SavedViewModel
    @ObservedObject var settingsViewModel: SettingsViewModel

    @State private var selectedTab: Tab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                HomeView(
                    savedViewModel: savedViewModel,
                    openSaved: { selectedTab = .saved },
                    openSettings: { selectedTab = .settings }
                )
            }
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }
            .tag(Tab.home)
            .accessibilityIdentifier("tab_home")

            NavigationStack {
                SavedView(savedViewModel: savedViewModel)
            }
            .tabItem {
                Label("Saved", systemImage: "bookmark.fill")
            }
            .tag(Tab.saved)
            .accessibilityIdentifier("tab_saved")

            NavigationStack {
                SettingsView(viewModel: settingsViewModel)
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
            .tag(Tab.settings)
            .accessibilityIdentifier("tab_settings")
        }
        .tint(Color.theme.accent)
    }
}

struct AppShellView_Previews: PreviewProvider {
    static var previews: some View {
        AppShellView(
            savedViewModel: SavedViewModel(),
            settingsViewModel: SettingsViewModel()
        )
    }
}
