import SwiftUI
public import Combine

struct LightItUpView: View {
    // MARK: - Constants
    private let maxLives = 3

    // MARK: - State
    // GamePhase (idle, playing, over) is reused from ContentView.swift
    @State private var phase: GamePhase = .idle
    @State private var level: Level = .one
    @State private var cards: [Card] = (0..<Level.one.gridCount).map { Card(id: $0) }
    @State private var score = 0
    @State private var lives = 3
    @State private var endedEarly = false   // true when the round ended by running out of lives
    @State private var elapsed = 0.0
    @State private var nextSpawnTime = 0.6
    @State private var isNewBest = false
    // The level shown in the "Level N!" flash (nil = hidden)
    @State private var levelUpBanner: Level?
    // Remembers which "lit" event is current for each card,
    // so an old lit-window timer can't affect a newer one
    @State private var litTokens: [Int: UUID] = [:]
    // Ticks 10 times per second to drive the round clock
    @State private var timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    // Saved on the device, separate from Tap Frenzy's "highScore"
    @AppStorage("highScoreLightItUp") private var highScore = 0
    // Stretch goal: round length chosen in Settings (30 / 60 / 90 seconds)
    @AppStorage("lightItUpRoundLength") private var roundLengthSetting = 60

    private var roundLength: Double {
        Double(roundLengthSetting)
    }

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

            // Score / level / lives / time
            HStack {
                statView(title: "SCORE", value: "\(score)")
                Spacer()
                statView(title: "LEVEL", value: "\(level.rawValue)", color: level.glowColor)
                Spacer()
                livesView
                Spacer()
                statView(title: "TIME", value: "\(timeLeft)s")
            }
            .padding(.horizontal, 24)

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
        // "Level N!" flash in the middle of the screen
        .overlay {
            if let banner = levelUpBanner {
                Text("Level \(banner.rawValue)!")
                    .font(.system(size: 52, weight: .heavy))
                    .foregroundColor(banner.glowColor)
                    .padding(.horizontal, 36)
                    .padding(.vertical, 18)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: banner.glowColor.opacity(0.5), radius: 16)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)   // taps pass through to the cards
            }
        }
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

    // Lives shown as hearts (filled = alive, outline = lost)
    private var livesView: some View {
        VStack(spacing: 2) {
            Text("LIVES")
                .font(.caption)
                .foregroundColor(.secondary)
            HStack(spacing: 3) {
                ForEach(0..<maxLives, id: \.self) { i in
                    Image(systemName: i < lives ? "heart.fill" : "heart")
                        .foregroundColor(.red)
                }
            }
            .font(.title3)
            .animation(.easeInOut(duration: 0.2), value: lives)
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
            Text("Tap any card to start · a miss or wrong tap costs a life")
                .font(.footnote)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .opacity(phase == .idle ? 1 : 0)
        }
    }

    private var gameOverView: some View {
        VStack(spacing: 24) {
            Text(endedEarly ? "Out of lives!" : "Time's up!")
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
            endRound(early: false)
            return
        }

        updateLevelIfNeeded()

        if elapsed >= nextSpawnTime {
            lightCards()
            nextSpawnTime = elapsed + level.spawnInterval
        }
    }

    // Switch level when the round crosses 25%, 50% or 75%
    private func updateLevelIfNeeded() {
        let newLevel = Level.level(forElapsed: elapsed, roundLength: roundLength)
        guard newLevel != level else { return }

        withAnimation(.easeInOut(duration: 0.3)) {
            level = newLevel
            rebuildCards()
        }

        showLevelUpFlash(for: newLevel)
    }

    // Show "Level N!" briefly, then hide it again
    private func showLevelUpFlash(for newLevel: Level) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            levelUpBanner = newLevel
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation(.easeOut(duration: 0.3)) {
                levelUpBanner = nil
            }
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
                flash(cardID, .wrong)
                loseLife()
            }
        }
    }

    // The first tap starts the round (not scored).
    // After that: lit card scores, dark card costs a life.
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
            flash(card.id, .wrong)
            loseLife()
        }
    }

    // A wrong tap or a missed card costs one life.
    // Running out of lives ends the round early. The score is never reduced.
    private func loseLife() {
        guard phase == .playing else { return }

        let remaining = max(0, lives - 1)
        withAnimation { lives = remaining }

        if remaining == 0 {
            endRound(early: true)
        }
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
        lives = maxLives
        endedEarly = false
        elapsed = 0
        nextSpawnTime = 0.6
        level = .one
        isNewBest = false
        levelUpBanner = nil
        rebuildCards()
        phase = .playing
    }

    private func endRound(early: Bool) {
        for i in cards.indices { cards[i].isLit = false }
        litTokens = [:]
        endedEarly = early
        levelUpBanner = nil

        // Save the high score if this round beat it
        if score > highScore {
            highScore = score
            isNewBest = true
        }

        phase = .over
    }

    private func playAgain() {
        score = 0
        lives = maxLives
        endedEarly = false
        elapsed = 0
        nextSpawnTime = 0.6
        level = .one
        isNewBest = false
        levelUpBanner = nil
        rebuildCards()
        phase = .idle
    }
}

#Preview {
    LightItUpView()
}
