import Foundation

// Difficulty levels for a 60-second round.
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

    // Which level applies at a given time in the round
    static func level(forElapsed seconds: Double) -> Level {
        switch seconds {
        case ..<15: return .one
        case ..<30: return .two
        case ..<45: return .three
        default:    return .four
        }
    }
}
