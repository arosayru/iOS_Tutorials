import SwiftUI

// Difficulty levels for a round.
// Each level decides how many cards there are and how long a card stays lit.
enum Level: Int, CaseIterable {
    case one = 1, two, three, four

    // Number of cards in the grid
    var gridCount: Int {
        switch self {
        case .one:   return 3
        case .two:   return 4
        case .three: return 6
        case .four:  return 9
        }
    }

    // Grid columns: L1/L2 are one row, L3 is 2x3, L4 is 3x3
    var columnCount: Int {
        switch self {
        case .one:   return 3
        case .two:   return 4
        case .three: return 3
        case .four:  return 3
        }
    }

    // Seconds a card stays lit
    var litWindow: Double {
        switch self {
        case .one:   return 1.5
        case .two:   return 1.2
        case .three: return 1.0
        case .four:  return 0.8
        }
    }

    // Seconds between lighting cards
    var spawnInterval: Double {
        switch self {
        case .one:   return 2.0
        case .two:   return 1.7
        case .three: return 1.4
        case .four:  return 1.2
        }
    }

    // How many cards light up at the same time (L4 lights two)
    var litCount: Int {
        switch self {
        case .four: return 2
        default:    return 1
        }
    }

    // Glow colour for each level
    // (green and red are avoided because they mean correct / wrong)
    var glowColor: Color {
        switch self {
        case .one:   return .blue
        case .two:   return .purple
        case .three: return .orange
        case .four:  return .pink
        }
    }

    // Stretch goal: the level now depends on how far through the round we are,
    // so it works for 30s, 60s and 90s rounds (25% / 50% / 75%)
    static func level(forElapsed seconds: Double, roundLength: Double) -> Level {
        let progress = seconds / roundLength
        switch progress {
        case ..<0.25: return .one
        case ..<0.50: return .two
        case ..<0.75: return .three
        default:      return .four
        }
    }
}
