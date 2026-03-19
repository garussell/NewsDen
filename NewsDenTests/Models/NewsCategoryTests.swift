import Foundation
import Testing
@testable import NewsDen

@Suite("NewsCategory")
struct NewsCategoryTests {

    @Test("All seven categories exist")
    func allCategoriesExist() {
        #expect(NewsCategory.allCases.count == 7)
    }

    @Test("Raw values match NewsAPI parameter names")
    func rawValuesMatchAPI() {
        #expect(NewsCategory.business.rawValue == "business")
        #expect(NewsCategory.technology.rawValue == "technology")
        #expect(NewsCategory.sports.rawValue == "sports")
        #expect(NewsCategory.health.rawValue == "health")
        #expect(NewsCategory.science.rawValue == "science")
        #expect(NewsCategory.entertainment.rawValue == "entertainment")
        #expect(NewsCategory.general.rawValue == "general")
    }

    @Test("Display names are capitalized raw values")
    func displayNamesCapitalized() {
        for category in NewsCategory.allCases {
            #expect(category.displayName == category.rawValue.capitalized)
        }
    }

    @Test("Every category has an SF Symbol")
    func allCategoriesHaveSFSymbol() {
        for category in NewsCategory.allCases {
            #expect(!category.sfSymbol.isEmpty)
        }
    }

    @Test("Categories are identifiable by raw value")
    func identifiableByRawValue() {
        for category in NewsCategory.allCases {
            #expect(category.id == category.rawValue)
        }
    }

    @Test("Categories decode from JSON strings")
    func decodesFromJSON() throws {
        let json = "\"technology\""
        let data = json.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(NewsCategory.self, from: data)
        #expect(decoded == .technology)
    }

    @Test("Categories encode to JSON strings")
    func encodesToJSON() throws {
        let data = try JSONEncoder().encode(NewsCategory.sports)
        let string = String(data: data, encoding: .utf8)!
        #expect(string == "\"sports\"")
    }
}
