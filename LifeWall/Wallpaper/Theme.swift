import SwiftUI

/// Red-and-black palette to match the (PRODUCT)RED iPhone SE.
enum Theme {
    static let red = Color(red: 0.886, green: 0.294, blue: 0.290)      // #E24B4A
    static let softRed = Color(red: 0.941, green: 0.584, blue: 0.584)  // #F09595
    static let darkRed = Color(red: 0.639, green: 0.176, blue: 0.176)  // #A32D2D

    /// Top and bottom colours for each mode.
    static func colors(_ mode: Mode) -> (top: Color, bottom: Color) {
        switch mode {
        case .morning: return (rgb(0x5a, 0x1c, 0x14), rgb(0x16, 0x06, 0x06))
        case .work, .auto: return (rgb(0x2a, 0x0c, 0x0c), rgb(0x08, 0x03, 0x03))
        case .study: return (rgb(0x2a, 0x0d, 0x22), rgb(0x08, 0x03, 0x06))
        case .sleep, .lowBattery: return (.black, .black)
        case .travel: return (rgb(0x33, 0x12, 0x10), rgb(0x0a, 0x04, 0x04))
        case .offline: return (rgb(0x4a, 0x0a, 0x0c), .black)
        case .pack: return (rgb(0x2c, 0x10, 0x10), .black)
        }
    }

    /// Flat colour used behind the Ronin (his outline fill must match the background).
    static func flat(_ mode: Mode) -> Color { colors(mode).bottom }

    private static func rgb(_ r: Int, _ g: Int, _ b: Int) -> Color {
        Color(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
    }
}
