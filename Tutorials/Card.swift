import Foundation

enum CardFeedback {
    case neutral, correct, wrong
}

// Identifiable lets ForEach render a list of cards.
struct Card: Identifiable {
    let id: Int
    var isLit: Bool = false
    var feedback: CardFeedback = .neutral
}
