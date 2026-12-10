import SwiftUI

/// What a streak badge is made of. Each tier replaces the macro ring colors with the look of its material: an angular
/// gradient that reads as light moving across a polished ring. Stops run clockwise from 12 o'clock, with the main
/// highlight at about 10:30 and a smaller bounce near 4:30, as if lit from the top left.
nonisolated enum BadgeMaterial: CaseIterable {
    case bronze, silver, gold, diamond, supernova

    init(badge: StreakBadge) {
        switch badge {
        case .oneWeek: self = .bronze
        case .oneMonth: self = .silver
        case .threeMonths: self = .gold
        case .sixMonths: self = .diamond
        case .oneYear: self = .supernova
        }
    }

    var reflections: [Gradient.Stop] {
        let table: [(Double, UInt32)]
        switch self {
        case .bronze:
            table = [
                (0.00, 0xB9693C), (0.10, 0x6B3A21), (0.22, 0x8F4F2B), (0.34, 0xD08A5A), (0.40, 0xE3A57C),
                (0.50, 0x8A4B2A), (0.62, 0x5A301A), (0.74, 0x9C562F), (0.84, 0xE8B28C), (0.88, 0xF7D3B5),
                (0.93, 0xD08A5A), (1.00, 0xB9693C)
            ]
        case .silver:
            table = [
                (0.00, 0x8E939A), (0.08, 0x565A61), (0.18, 0x2B2E34), (0.30, 0x9A9FA6), (0.375, 0xEEF0F2),
                (0.45, 0x7C8189), (0.58, 0x34373D), (0.70, 0x8E939A), (0.80, 0xD5D9DD), (0.875, 0xFFFFFF),
                (0.93, 0xC4C8CD), (1.00, 0x8E939A)
            ]
        case .gold:
            table = [
                (0.00, 0xD9A020), (0.10, 0x9B6A10), (0.20, 0x7A4E08), (0.32, 0xD9A020), (0.375, 0xF5CF63),
                (0.48, 0xB7790F), (0.62, 0x8A5A0B), (0.74, 0xDDA524), (0.82, 0xF6D77A), (0.875, 0xFFF3C4),
                (0.93, 0xEDBE45), (1.00, 0xD9A020)
            ]
        case .diamond:
            table = [
                (0.00, 0x9FDEF7), (0.10, 0x2F9FD8), (0.17, 0xD6F4FF), (0.19, 0x3FAEE0), (0.30, 0xE4F8FF),
                (0.375, 0xF4FCFF), (0.42, 0x6CC8EE), (0.55, 0x2A8CC8), (0.60, 0xC8BCFF), (0.68, 0x8EDCF2),
                (0.78, 0xDDF5FF), (0.86, 0xF4FCFF), (0.90, 0x6CCBEE), (1.00, 0x9FDEF7)
            ]
        case .supernova:
            table = [
                (0.00, 0x6A44F0), (0.12, 0x34188F), (0.25, 0x8A32CC), (0.35, 0xFF4FD8), (0.42, 0xFFE3FA),
                (0.52, 0xB02CD8), (0.65, 0x3A22A8), (0.78, 0x4F72FF), (0.84, 0xC65BFF), (0.88, 0xFFFFFF),
                (0.93, 0xFF6AE0), (1.00, 0x6A44F0)
            ]
        }
        return table.map { Gradient.Stop(color: Color(rgb: $0.1), location: $0.0) }
    }

    /// Soft halo behind the ring: a faint contact shadow for metals, a colored glow for the top tier.
    func halo(in scheme: ColorScheme) -> Color {
        switch self {
        case .supernova: Color(rgb: 0xB04CFF).opacity(scheme == .dark ? 0.55 : 0.3)
        case .diamond: Color(rgb: 0x2A96D0).opacity(0.45)
        default: .black.opacity(0.22)
        }
    }

    func haloRadius(in scheme: ColorScheme) -> Double {
        switch self {
        case .supernova: scheme == .dark ? 0.075 : 0.05
        case .diamond: 0.05
        default: 0.015
        }
    }

    /// Edge shade that keeps pale materials from dissolving into a white page.
    var edgeShade: Color {
        switch self {
        case .diamond: Color(rgb: 0x1B6FA0).opacity(0.65)
        case .supernova: Color(rgb: 0x120640).opacity(0.7)
        default: .black.opacity(0.55)
        }
    }

    /// Seconds for one slow sweep of light around the ring. Only the top two tiers move.
    var shineDuration: Double? {
        switch self {
        case .diamond: 14
        case .supernova: 10
        default: nil
        }
    }
}

extension Color {
    nonisolated fileprivate init(rgb: UInt32) {
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255, green: Double((rgb >> 8) & 0xFF) / 255, blue: Double(rgb & 0xFF) / 255
        )
    }
}
