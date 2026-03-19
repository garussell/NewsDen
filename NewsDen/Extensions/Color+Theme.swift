import SwiftUI

extension Color {
    static let theme = ThemeColors()
}

struct ThemeColors: Sendable {
    let background = Color(red: 0.039, green: 0.055, blue: 0.102)    // #0A0E1A
    let surface = Color(red: 0.067, green: 0.082, blue: 0.141)       // #111524
    let surfaceLight = Color(red: 0.098, green: 0.118, blue: 0.184)  // #191E2F
    let accent = Color(red: 0.31, green: 0.56, blue: 0.97)           // #4F8EF7
    let textPrimary = Color.white
    let textSecondary = Color(white: 0.65)
    let textTertiary = Color(white: 0.45)
    let destructive = Color(red: 0.91, green: 0.30, blue: 0.40)
}

extension Color {
    static let darkBackground = Color(red: 0.039, green: 0.055, blue: 0.102)
    static let darkSurface = Color(red: 0.067, green: 0.082, blue: 0.141)
    static let electricBlue = Color(red: 0.31, green: 0.56, blue: 0.97)
}
