import SwiftUI

struct ContentView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("selectedTheme") private var selectedThemeRawValue = AppTheme.system.rawValue

    @StateObject private var savedViewModel = SavedViewModel()
    @StateObject private var settingsViewModel = SettingsViewModel()

    private var selectedTheme: AppTheme {
        AppTheme(rawValue: selectedThemeRawValue) ?? .system
    }

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                AppShellView(
                    savedViewModel: savedViewModel,
                    settingsViewModel: settingsViewModel
                )
            } else {
                OnboardingView {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        hasCompletedOnboarding = true
                    }
                    settingsViewModel.loadPreferences()
                }
            }
        }
        .preferredColorScheme(selectedTheme.colorScheme)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
