import Foundation
import Testing
import SwiftUI
@testable import NewsDen

@Suite("AppTheme")
struct AppThemeTests {

    @Test("Three theme options exist")
    func threeOptions() {
        #expect(AppTheme.allCases.count == 3)
    }

    @Test("Raw values are correct")
    func rawValues() {
        #expect(AppTheme.system.rawValue == "system")
        #expect(AppTheme.dark.rawValue == "dark")
        #expect(AppTheme.light.rawValue == "light")
    }

    @Test("System theme returns nil color scheme")
    func systemReturnsNil() {
        #expect(AppTheme.system.colorScheme == nil)
    }

    @Test("Dark theme returns .dark")
    func darkReturnsDark() {
        #expect(AppTheme.dark.colorScheme == .dark)
    }

    @Test("Light theme returns .light")
    func lightReturnsLight() {
        #expect(AppTheme.light.colorScheme == .light)
    }

    @Test("Display names are non-empty")
    func displayNamesNonEmpty() {
        for theme in AppTheme.allCases {
            #expect(!theme.displayName.isEmpty)
        }
    }

    @Test("Themes are identifiable by raw value")
    func identifiableByRawValue() {
        for theme in AppTheme.allCases {
            #expect(theme.id == theme.rawValue)
        }
    }

    @Test("Theme round-trips through Codable")
    func codableRoundTrip() throws {
        for theme in AppTheme.allCases {
            let data = try JSONEncoder().encode(theme)
            let decoded = try JSONDecoder().decode(AppTheme.self, from: data)
            #expect(decoded == theme)
        }
    }
}
