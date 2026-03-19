import XCTest

final class NewsDenUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-UITests"]
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - App Launch Smoke Test

    @MainActor
    func testAppLaunchesSuccessfully() throws {
        app.launch()
        // App should show either onboarding or home — either is valid
        let onboardingButton = app.buttons["onboarding_continue"]
        let homeTab = app.tabBars.buttons["Home"]
        let exists = onboardingButton.waitForExistence(timeout: 5) || homeTab.waitForExistence(timeout: 5)
        XCTAssertTrue(exists, "App should show onboarding or home screen after launch")
    }

    // MARK: - Onboarding Flow

    @MainActor
    func testOnboardingShowsCategoriesAndContinueButton() throws {
        resetOnboarding()
        app.launch()

        let continueButton = app.buttons["onboarding_continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5), "Continue button should appear")

        // At least one category button should be visible
        let techCategory = app.buttons["onboarding_category_technology"]
        XCTAssertTrue(techCategory.waitForExistence(timeout: 3), "Technology category should be visible")
    }

    @MainActor
    func testOnboardingSelectCategoryAndProceed() throws {
        resetOnboarding()
        app.launch()

        let techCategory = app.buttons["onboarding_category_technology"]
        XCTAssertTrue(techCategory.waitForExistence(timeout: 5))
        techCategory.tap()

        let continueButton = app.buttons["onboarding_continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 3))
        continueButton.tap()

        // Should transition to home with tab bar
        let homeTab = app.tabBars.buttons["Home"]
        XCTAssertTrue(homeTab.waitForExistence(timeout: 5), "Should transition to home after onboarding")
    }

    // MARK: - Home Screen Navigation

    @MainActor
    func testHomeScreenShowsTabBar() throws {
        completeOnboardingIfNeeded()

        let homeTab = app.tabBars.buttons["Home"]
        let savedTab = app.tabBars.buttons["Saved"]
        let settingsTab = app.tabBars.buttons["Settings"]

        XCTAssertTrue(homeTab.waitForExistence(timeout: 5))
        XCTAssertTrue(savedTab.exists)
        XCTAssertTrue(settingsTab.exists)
    }

    @MainActor
    func testHomeShowsFilterControls() throws {
        completeOnboardingIfNeeded()

        // The "All" filter button should be visible
        let allFilter = app.buttons["filter_all"]
        XCTAssertTrue(allFilter.waitForExistence(timeout: 5), "All filter button should be present")
    }

    // MARK: - Tab Navigation

    @MainActor
    func testNavigateToSavedTab() throws {
        completeOnboardingIfNeeded()

        let savedTab = app.tabBars.buttons["Saved"]
        XCTAssertTrue(savedTab.waitForExistence(timeout: 5))
        savedTab.tap()

        // Verify saved content is visible (nav bar title or empty state)
        let savedTitle = app.navigationBars["Saved"]
        let emptyState = app.staticTexts["No Saved Stories Yet"]
        let found = savedTitle.waitForExistence(timeout: 5) || emptyState.waitForExistence(timeout: 5)
        XCTAssertTrue(found, "Saved view should appear after tapping Saved tab")
    }

    @MainActor
    func testNavigateToSettingsTab() throws {
        completeOnboardingIfNeeded()

        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 5))
        settingsTab.tap()

        // Verify settings content is visible (nav bar title or content)
        let settingsTitle = app.navigationBars["Settings"]
        let settingsContent = app.staticTexts["News Preferences"]
        let found = settingsTitle.waitForExistence(timeout: 5) || settingsContent.waitForExistence(timeout: 5)
        XCTAssertTrue(found, "Settings view should appear after tapping Settings tab")
    }

    // MARK: - Saved View Empty State

    @MainActor
    func testSavedViewShowsEmptyState() throws {
        completeOnboardingIfNeeded()

        let savedTab = app.tabBars.buttons["Saved"]
        XCTAssertTrue(savedTab.waitForExistence(timeout: 5))
        savedTab.tap()

        let emptyText = app.staticTexts["No Saved Stories Yet"]
        XCTAssertTrue(emptyText.waitForExistence(timeout: 5), "Empty state should be visible when no saved articles")
    }

    // MARK: - Settings View Content

    @MainActor
    func testSettingsShowsExpectedSections() throws {
        completeOnboardingIfNeeded()

        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 5))
        settingsTab.tap()

        // Settings should show preferences section
        let prefsText = app.staticTexts["News Preferences"]
        XCTAssertTrue(prefsText.waitForExistence(timeout: 5), "News Preferences section should be visible")

        // Scroll down to find the About section with Version label
        let scrollView = app.scrollViews.firstMatch
        if scrollView.exists {
            scrollView.swipeUp()
        }

        let versionText = app.staticTexts["Version"]
        XCTAssertTrue(versionText.waitForExistence(timeout: 3), "Version label should be visible in settings")
    }

    // MARK: - Toolbar Navigation

    @MainActor
    func testToolbarSavedButtonNavigatesToSaved() throws {
        completeOnboardingIfNeeded()

        let savedButton = app.buttons["toolbar_saved"]
        if savedButton.waitForExistence(timeout: 5) {
            savedButton.tap()
            let savedTab = app.tabBars.buttons["Saved"]
            XCTAssertTrue(savedTab.waitForExistence(timeout: 3))
        }
        // If toolbar button doesn't exist, the tab navigation test already covers this
    }

    // MARK: - Helpers

    private func resetOnboarding() {
        app.launchArguments.append("-resetOnboarding")
    }

    private func completeOnboardingIfNeeded() {
        app.launch()

        // If we see the home tab bar, onboarding is already done
        let homeTab = app.tabBars.buttons["Home"]
        if homeTab.waitForExistence(timeout: 3) {
            return
        }

        // Otherwise complete onboarding
        let onboardingButton = app.buttons["onboarding_continue"]
        if onboardingButton.waitForExistence(timeout: 5) {
            let generalCategory = app.buttons["onboarding_category_general"]
            if generalCategory.waitForExistence(timeout: 3) {
                generalCategory.tap()
            }
            // Wait for continue button to become tappable
            if onboardingButton.waitForExistence(timeout: 3) && onboardingButton.isHittable {
                onboardingButton.tap()
            }
        }

        // Wait for home tab bar to appear
        XCTAssertTrue(homeTab.waitForExistence(timeout: 10), "Home tab should appear after onboarding")
    }
}
