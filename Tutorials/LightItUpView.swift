import SwiftUI
public import Combine

struct LightItUpView: View {
    // MARK: - Constants
    private let maxLives = 3

    // MARK: - State
    // GamePhase (idle, playing, over) is declared in ContentView.swift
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
    // Round length chosen in Settings (30 / 60 / 90 seconds)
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
        VStack(spacing: 16) {
            NeonTitle(text: "LIGHT IT UP", colors: [.white, Theme.neonCyan], size: 36)
                .frame(height: 52)
                .padding(.horizontal, 56)

            statsBar

            Spacer()

            if phase == .over {
                gameOverView
            } else {
                gridView
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // "Level N!" flash in the middle of the screen
        .overlay {
            if let banner = levelUpBanner {
                Text("LEVEL \(banner.rawValue)!")
                    .font(.system(size: 46, weight: .heavy))
                    .foregroundColor(banner.glowColor)
                    .shadow(color: banner.glowColor.opacity(0.8), radius: 12)
                    .padding(.horizontal, 36)
                    .padding(.vertical, 18)
                    .neonPanel(banner.glowColor, fill: 0.3)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)   // taps pass through to the cards
            }
        }
        .onReceive(timer) { _ in
            tick()
        }
        .neonScreen(accent: Theme.neonCyan)
    }

    // MARK: - Stats bar (score / level / lives / time + progress)
    private var statsBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 0) {
                statCell(title: "SCORE", value: "\(score)", footer: "POINTS",
                         icon: "star.fill", color: .white, footerColor: Theme.gold)

                statDivider

                statCell(title: "LEVEL", value: "\(level.rawValue)", footer: "BADGE",
                         icon: "hexagon.fill", color: level.glowColor, footerColor: level.glowColor)

                statDivider

                livesCell

                statDivider

                statCell(title: "TIME", value: "\(timeLeft)s", footer: "TIME",
                         icon: "timer", color: .white, footerColor: Theme.neonCyan)
            }

            progressBar
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 12)
        .neonPanel(level.glowColor, cut: 14, fill: 0.10)
        .animation(.easeInOut(duration: 0.3), value: level)
    }

    private func statCell(title: String, value: String, footer: String,
                          icon: String, color: Color, footerColor: Color) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.7))

            Text(value)
                .font(.system(size: 26, weight: .heavy))
                .foregroundColor(color)
                .contentTransition(.numericText())

            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .bold))
                Text(footer)
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundColor(footerColor)
        }
        .frame(maxWidth: .infinity)
    }

    // Lives shown as hearts (filled = alive, outline = lost)
    private var livesCell: some View {
        VStack(spacing: 3) {
            Text("LIVES")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white.opacity(0.7))

            HStack(spacing: 3) {
                ForEach(0..<maxLives, id: \.self) { i in
                    Image(systemName: i < lives ? "heart.fill" : "heart")
                        .foregroundColor(Theme.neonRed)
                        .shadow(color: Theme.neonRed.opacity(i < lives ? 0.8 : 0), radius: 4)
                }
            }
            .font(.system(size: 18))
            .frame(height: 32)
            .animation(.easeInOut(duration: 0.2), value: lives)

            Text("\(lives) LEFT")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(Theme.neonRed)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.15))
            .frame(width: 1, height: 52)
    }

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))

                Capsule()
                    .fill(LinearGradient(colors: [level.glowColor, level.glowColor.opacity(0.6)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * CGFloat(min(elapsed, roundLength) / roundLength))
                    .shadow(color: level.glowColor.opacity(0.7), radius: 5)
            }
        }
        .frame(height: 6)
    }

    // MARK: - Grid
    private var gridView: some View {
        VStack(spacing: 18) {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(cards) { card in
                    cardView(for: card)
                        .onTapGesture {
                            handleTap(on: card)
                        }
                }
            }
            .padding(.horizontal, 8)

            // Always in the layout so the grid doesn't jump when it disappears
            Label("Tap any card to start · a miss or wrong tap costs a life",
                  systemImage: "exclamationmark.triangle.fill")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .opacity(phase == .idle ? 1 : 0)
        }
    }

    // MARK: - Game over screen
    private var gameOverView: some View {
        VStack(spacing: 20) {
            VStack(spacing: 12) {
                Text(endedEarly ? "OUT OF LIVES!" : "TIME'S UP!")
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundColor(endedEarly ? Theme.neonRed : Theme.neonCyan)
                    .shadow(color: (endedEarly ? Theme.neonRed : Theme.neonCyan).opacity(0.8), radius: 10)

                Text("\(score)")
                    .font(.system(size: 76, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: Theme.neonCyan.opacity(0.6), radius: 10)

                Text("FINAL SCORE")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(2)
                    .foregroundColor(.white.opacity(0.6))

                if isNewBest {
                    NeonTag(text: "New best!", color: Theme.gold, icon: "star.fill")
                } else {
                    NeonTag(text: "Best: \(highScore)", color: Theme.gold, icon: "trophy.fill")
                }
            }
            .padding(.vertical, 26)
            .frame(maxWidth: .infinity)
            .neonPanel(Theme.neonCyan)

            Button(action: playAgain) {
                NeonButtonLabel(title: "Play Again", color: Theme.neonBlue)
            }
            .buttonStyle(PressableStyle())
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Card appearance
    private func cardColor(for card: Card) -> Color {
        switch card.feedback {
        case .correct: return Theme.neonGreen
        case .wrong:   return Theme.neonRed
        case .neutral: return level.glowColor
        }
    }

    private func cardView(for card: Card) -> some View {
        let color = cardColor(for: card)
        let active = card.isLit || card.feedback != .neutral

        return ZStack {
            ChamferedRectangle(cut: 14)
                .fill(active
                      ? LinearGradient(colors: [color.opacity(0.85), color.opacity(0.35)],
                                       startPoint: .top, endPoint: .bottom)
                      : LinearGradient(colors: [Color.white.opacity(0.10), Color.white.opacity(0.03)],
                                       startPoint: .top, endPoint: .bottom))

            ChamferedRectangle(cut: 14)
                .stroke(active ? color : Color.white.opacity(0.18),
                        lineWidth: active ? 2 : 1.5)

            if card.isLit && card.feedback == .neutral {
                Text("LIT")
                    .font(.system(size: 26, weight: .heavy))
                    .tracking(2)
                    .foregroundColor(.white)
                    .shadow(color: color, radius: 6)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 110, maxHeight: 110)
        .shadow(color: active ? color.opacity(0.7) : .clear, radius: 14)
        .scaleEffect(card.isLit ? 1.08 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: card.isLit)
        .animation(.easeInOut(duration: 0.15), value: card.feedback)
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
    NavigationStack {
        LightItUpView()
    }
}
