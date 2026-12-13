import SwiftUI

struct LightItUpView: View {
    // Cards held as @State so the view updates when a card changes
    @State private var cards: [Card] = (0..<3).map { Card(id: $0) }

    var body: some View {
        VStack(spacing: 16) {
            Text("Light It Up")
                .font(.largeTitle)
                .fontWeight(.bold)

            // Temporary check: replaced by the real grid in Step 3
            ForEach(cards) { card in
                Text("Card \(card.id + 1): \(card.isLit ? "lit" : "off")")
                    .font(.title3)
            }
        }
    }
}

#Preview {
    LightItUpView()
}
