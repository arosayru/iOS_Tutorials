import Foundation

// One card in the Light It Up grid.
// Identifiable lets ForEach render a list of cards.
struct Card: Identifiable {
    let id: Int
    var isLit: Bool = false
}
