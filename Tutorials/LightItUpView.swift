import SwiftUI

struct LightItUpView: View {
    // MARK: - Constants
    private let roundLength = 60.0   // seconds per round

    // MARK: - State
    // GamePhase (idle, playing, over) is reused from ContentView.swift
    @State private var phase: GamePhase = .idle
    @State private var level: Level = .one
    @State private var cards: [Card] = (0..<Level.one.gridCount).map { Card(id: $0) }
    @State private var score = 0
    @State private var elapsed = 0.0
    @State private var nextSpawnTime = 0.6
    @State private var isNewBest = false
    // Remembers which "lit" event is current for each card,
    // so an old lit-window timer can't affect a newer one
    @State private var litTokens: [Int: UUID] = [:]
    // Ticks 10 times per second to drive the round clock
    @State private var timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    // Saved on the device, separate from Tap Frenzy's "highScore"
    @AppStorage("highScoreLightItUp") private var highScore = 0

    // Grid columns come from the current level
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: level.columnCount)
    }

    private var timeLeft: Int {
        max(0, Int(ceil(roundLength - elapsed)))
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Light It Up")
                .font(.largeTitle)
                .fontWeight(.bold)

            // Score / level / time
            HStack {
                statView(title: "SCORE", value: "\(score)")
                Spacer()
                // Stretch goal: level number takes the level's colour
                statView(title: "LEVEL", value: "\(level.rawValue)", color: level.glowColor)
                Spacer()
                statView(title: "TIME", value: "\(timeLeft)s")
            }
            .padding(.horizontal, 24)

            // Stretch goal: progress bar takes the level's colour
            ProgressView(value: min(elapsed, roundLength), total: roundLength)
                .tint(level.glowColor)
                .animation(.easeInOut(duration: 0.3), value: level)
                .padding(.horizontal, 24)

            Spacer()

            if phase == .over {
                gameOverView
            } else {
                gridView
            }

            Spacer()
        }
        .padding(.top)
        .onReceive(timer) { _ in
            tick()
        }
    }

    // MARK: - Subviews
    private func statView(title: String, value: String, color: Color = .primary) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
                .contentTransition(.numericText())
        }
    }

    private var gridView: some View {
        VStack(spacing: 16) {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(cards) { card in
                    cardView(for: card)
                        .onTapGesture {
                            handleTap(on: card)
                        }
                }
            }
            .padding(.horizontal)

            // Always in the layout so the grid doesn't jump when it disappears
            Text("Tap any card to start")
                .font(.footnote)
                .foregroundColor(.secondary)
                .opacity(phase == .idle ? 1 : 0)
        }
    }

    private var gameOverView: some View {
        VStack(spacing: 24) {
            Text("Time's up!")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Score: \(score)")
                .font(.system(size: 50, weight: .heavy))

            Text(isNewBest ? "New best!" : "Best: \(highScore)")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(isNewBest ? .orange : .secondary)

            Button(action: playAgain) {
                Text("Play Again")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 16)
                    .background(Color.blue)
                    .clipShape(Capsule())
            }
        }
    }

    // MARK: - Card appearance
    private func cardView(for card: Card) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(fillColor(for: card))
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 110, maxHeight: 110)
            .shadow(color: card.isLit ? level.glowColor.opacity(0.6) : .clear, radius: 12)
            .scaleEffect(card.isLit ? 1.08 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: card.isLit)
            .animation(.easeInOut(duration: 0.15), value: card.feedback)
    }

    // Feedback flash wins over the normal lit/off colours.
    // Lit cards use the current level's glow colour.
    private func fillColor(for card: Card) -> Color {
        switch card.feedback {
        case .correct: return .green
        case .wrong:   return .red
        case .neutral: return card.isLit ? level.glowColor : Color.gray.opacity(0.25)
        }
    }

    // MARK: - Round clock
    // Runs 10 times a second while playing: advances time, level and spawning
    private func tick() {
        guard phase == .playing else { return }

        elapsed += 0.1

        if elapsed >= roundLength {
            endRound()
            return
        }

        updateLevelIfNeeded()

        if elapsed >= nextSpawnTime {
            lightCards()
            nextSpawnTime = elapsed + level.spawnInterval
        }
    }

    // Switch level when the round time crosses a boundary (15s, 30s, 45s)
    private func updateLevelIfNeeded() {
        let newLevel = Level.level(forElapsed: elapsed)
        guard newLevel != level else { return }

        withAnimation(.easeInOut(duration: 0.3)) {
            level = newLevel
            rebuildCards()
        }
    }

    // New grid for the current level; the grid reflows automatically
    private func rebuildCards() {
        cards = (0..<level.gridCount).map { Card(id: $0) }
        litTokens = [:]
    }

    // MARK: - Game logic
    // Light up one card (two on Level 4), then switch each off after the lit window
    private func lightCards() {
        let unlit = cards.indices.filter { !cards[$0].isLit }
        let picks = unlit.shuffled().prefix(level.litCount)
        let window = level.litWindow

        for index in picks {
            let cardID = cards[index].id
            let token = UUID()

            litTokens[cardID] = token
            cards[index].isLit = true

            DispatchQueue.main.asyncAfter(deadline: .now() + window) {
                // Only count a miss if this exact lit event is still active
                guard phase == .playing,
                      litTokens[cardID] == token,
                      let i = cards.firstIndex(where: { $0.id == cardID }),
                      cards[i].isLit else { return }

                cards[i].isLit = false
                litTokens[cardID] = nil
                applyPenalty()
                flash(cardID, .wrong)
            }
        }
    }

    // The first tap starts the round (not scored).
    // After that: lit card scores, dark card is a penalty.
    private func handleTap(on card: Card) {
        if phase == .idle {
            startRound()
            return
        }
        guard phase == .playing,
              let index = cards.firstIndex(where: { $0.id == card.id }) else { return }

        if cards[index].isLit {
            cards[index].isLit = false
            litTokens[card.id] = nil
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

    // MARK: - Round control
    private func startRound() {
        score = 0
        elapsed = 0
        nextSpawnTime = 0.6
        level = .one
        isNewBest = false
        rebuildCards()
        phase = .playing
    }

    private func endRound() {
        for i in cards.indices { cards[i].isLit = false }
        litTokens = [:]

        // Save the high score if this round beat it
        if score > highScore {
            highScore = score
            isNewBest = true
        }

        phase = .over
    }

    private func playAgain() {
        score = 0
        elapsed = 0
        nextSpawnTime = 0.6
        level = .one
        isNewBest = false
        rebuildCards()
        phase = .idle
    }
}

#Preview {
    LightItUpView()
}
