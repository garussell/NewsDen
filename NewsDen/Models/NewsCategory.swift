import SwiftUI

enum NewsCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case business
    case technology
    case sports
    case health
    case science
    case entertainment
    case general

    var id: String { rawValue }

    var displayName: String {
        rawValue.capitalized
    }

    var sfSymbol: String {
        switch self {
        case .business: "chart.line.uptrend.xyaxis"
        case .technology: "desktopcomputer"
        case .sports: "sportscourt.fill"
        case .health: "heart.fill"
        case .science: "atom"
        case .entertainment: "film.fill"
        case .general: "newspaper.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .business: Color(red: 0.16, green: 0.73, blue: 0.61)
        case .technology: Color(red: 0.31, green: 0.56, blue: 0.97)
        case .sports: Color(red: 0.95, green: 0.45, blue: 0.32)
        case .health: Color(red: 0.91, green: 0.30, blue: 0.40)
        case .science: Color(red: 0.61, green: 0.35, blue: 0.96)
        case .entertainment: Color(red: 1.0, green: 0.76, blue: 0.03)
        case .general: Color(red: 0.31, green: 0.56, blue: 0.97)
        }
    }
}
