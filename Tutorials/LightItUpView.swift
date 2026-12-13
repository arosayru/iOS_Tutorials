import SwiftUI
public import Combine

struct LightItUpView: View {
    // 3 cards for now (Level 1). Level progression comes in Step 6.
    @State private var cards: [Card] = (0..<3).map { Card(id: $0) }

    // Level 1 timing (these become level-based in Step 6)
    private let spawnInterval = 2.0   // seconds between lit cards
    private let litWindow = 1.5       // seconds a card stays lit

    // Ticks once per spawn interval
    @State private var timer = Timer.publish(every: 2.0, on: .main, in: .common).autoconnect()

    // Three flexible columns so the grid adapts to the screen width
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        VStack(spacing: 24) {
            Text("Light It Up")
                .font(.largeTitle)
                .fontWeight(.bold)

            Spacer()

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(cards) { card in
                    cardView(for: card)
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top)
        .onReceive(timer) { _ in
            lightRandomCard()
        }
    }

    // MARK: - Card appearance
    private func cardView(for card: Card) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(card.isLit ? Color.blue : Color.gray.opacity(0.25))
            .aspectRatio(1, contentMode: .fit)
            .shadow(color: card.isLit ? Color.blue.opacity(0.6) : .clear, radius: 12)
            .scaleEffect(card.isLit ? 1.08 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: card.isLit)
    }

    // MARK: - Game logic
    // Pick one random card, light it, then turn it off after the lit window
    private func lightRandomCard() {
        guard let index = cards.indices.randomElement() else { return }
        let cardID = cards[index].id

        cards[index].isLit = true

        DispatchQueue.main.asyncAfter(deadline: .now() + litWindow) {
            if let i = cards.firstIndex(where: { $0.id == cardID }) {
                cards[i].isLit = false
            }
        }
    }
}

#Preview {
    LightItUpView()
}
