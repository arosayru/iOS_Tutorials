import SwiftUI
public import Combine

struct LightItUpView: View {
    // 3 cards for now (Level 1). Level progression comes in Step 6.
    @State private var cards: [Card] = (0..<3).map { Card(id: $0) }
    @State private var score = 0

    // Level 1 timing (these become level-based in Step 6)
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

            Text("Score: \(score)")
                .font(.title2)
                .fontWeight(.semibold)
                .contentTransition(.numericText())

            Spacer()

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(cards) { card in
                    cardView(for: card)
                        .onTapGesture {
                            handleTap(on: card)
                        }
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
            .fill(fillColor(for: card))
            .aspectRatio(1, contentMode: .fit)
            .shadow(color: card.isLit ? Color.blue.opacity(0.6) : .clear, radius: 12)
            .scaleEffect(card.isLit ? 1.08 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: card.isLit)
            .animation(.easeInOut(duration: 0.15), value: card.feedback)
    }

    // Feedback flash wins over the normal lit/off colours
    private func fillColor(for card: Card) -> Color {
        switch card.feedback {
        case .correct: return .green
        case .wrong:   return .red
        case .neutral: return card.isLit ? .blue : Color.gray.opacity(0.25)
        }
    }

    // MARK: - Game logic
    // Pick one random card, light it, then turn it off after the lit window
    private func lightRandomCard() {
        guard let index = cards.indices.randomElement() else { return }
        let cardID = cards[index].id

        cards[index].isLit = true

        DispatchQueue.main.asyncAfter(deadline: .now() + litWindow) {
            // Still lit when the window ends = the player missed it
            if let i = cards.firstIndex(where: { $0.id == cardID }), cards[i].isLit {
                cards[i].isLit = false
                applyPenalty()
                flash(cardID, .wrong)
            }
        }
    }

    // Tap on a lit card scores; tap on a dark card is a penalty
    private func handleTap(on card: Card) {
        guard let index = cards.firstIndex(where: { $0.id == card.id }) else { return }

        if cards[index].isLit {
            cards[index].isLit = false
            withAnimation { score += 1 }
            flash(card.id, .correct)
        } else {
            applyPenalty()
            flash(card.id, .wrong)
        }
    }

    // Small penalty: lose 1 point, never below 0
    private func applyPenalty() {
        withAnimation { score = max(0, score - 1) }
    }

    // Brief green/red flash on one card
    private func flash(_ cardID: Int, _ feedback: CardFeedback) {
        if let i = cards.firstIndex(where: { $0.id == cardID }) {
            cards[i].feedback = feedback
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if let i = cards.firstIndex(where: { $0.id == cardID }) {
                cards[i].feedback = .neutral
            }
        }
    }
}

#Preview {
    LightItUpView()
}
