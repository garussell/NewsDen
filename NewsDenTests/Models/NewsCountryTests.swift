import Foundation
import Testing
@testable import NewsDen

@Suite("NewsCountry")
struct NewsCountryTests {

    // MARK: - Country Code Correctness

    @Test("United Kingdom uses 'gb' not 'uk'")
    func unitedKingdomUsesGB() {
        #expect(NewsCountry.unitedKingdom.rawValue == "gb")
    }

    @Test("United States uses 'us'")
    func unitedStatesUsesUS() {
        #expect(NewsCountry.unitedStates.rawValue == "us")
    }

    @Test("All country codes are lowercase two-letter strings")
    func allCodesAreTwoLetterLowercase() {
        for country in NewsCountry.allCases {
            let code = country.rawValue
            #expect(code.count == 2, "Country \(country) has code '\(code)' which is not 2 characters")
            #expect(code == code.lowercased(), "Country \(country) has code '\(code)' which is not lowercase")
        }
    }

    // MARK: - Key Country Codes

    @Test("Key country raw values are correct",
          arguments: [
            (NewsCountry.canada, "ca"),
            (NewsCountry.germany, "de"),
            (NewsCountry.france, "fr"),
            (NewsCountry.australia, "au"),
            (NewsCountry.japan, "jp"),
            (NewsCountry.india, "in"),
            (NewsCountry.brazil, "br"),
            (NewsCountry.southKorea, "kr"),
            (NewsCountry.china, "cn"),
            (NewsCountry.mexico, "mx"),
          ])
    func keyCountryCodes(country: NewsCountry, expected: String) {
        #expect(country.rawValue == expected)
    }

    // MARK: - Display Name

    @Test("Display names are non-empty")
    func displayNamesNonEmpty() {
        for country in NewsCountry.allCases {
            #expect(!country.displayName.isEmpty, "Country \(country.rawValue) has empty display name")
        }
    }

    @Test("United Kingdom display name is recognizable")
    func unitedKingdomDisplayName() {
        let name = NewsCountry.unitedKingdom.displayName
        #expect(name.contains("United Kingdom") || name.contains("UK"),
                "Got '\(name)' — expected something recognizable for GB")
    }

    @Test("United States display name is recognizable")
    func unitedStatesDisplayName() {
        let name = NewsCountry.unitedStates.displayName
        #expect(name.contains("United States") || name.contains("US"),
                "Got '\(name)' — expected something recognizable for US")
    }

    // MARK: - Identifiable

    @Test("Countries are identifiable by raw value")
    func identifiableByRawValue() {
        for country in NewsCountry.allCases {
            #expect(country.id == country.rawValue)
        }
    }

    // MARK: - Codable Round-Trip

    @Test("Country survives encode/decode round-trip")
    func codableRoundTrip() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        for country in NewsCountry.allCases {
            let data = try encoder.encode(country)
            let decoded = try decoder.decode(NewsCountry.self, from: data)
            #expect(decoded == country)
        }
    }

    // MARK: - No Duplicate Codes

    @Test("All country codes are unique")
    func noDuplicateCodes() {
        let codes = NewsCountry.allCases.map(\.rawValue)
        let uniqueCodes = Set(codes)
        #expect(codes.count == uniqueCodes.count, "Found duplicate country codes")
    }
}
