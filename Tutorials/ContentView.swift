import SwiftUI
public import Combine

enum GamePhase {
    case idle, playing, over
}

struct ContentView: View {
    // MARK: - Constants
    private let initialButtonSize: CGFloat = 200
    private let minButtonSize: CGFloat = 80
    private let shrinkStep: CGFloat = 8
    private let trapChance = 0.35        // chance per second that a trap appears
    private let trapDuration = 0.5       // seconds the button stays red
    private let comboWindow = 0.3        // max seconds between taps to keep a combo
    private let maxCombo = 3
    private let maxOffsetX: CGFloat = 70 // how far the button can move sideways
    private let maxOffsetY: CGFloat = 50 // how far the button can move up/down
    private let bonusChance = 0.3        // chance per second that a bonus appears
    private let bonusPoints = 5
    private let roundOptions = [5, 10, 20]

    // Haptic feedback generator
    private let haptic = UIImpactFeedbackGenerator(style: .medium)

    // MARK: - State
    @State private var score = 0
    @State private var roundLength = 10
    @State private var timeRemaining = 10
    @State private var phase: GamePhase = .idle
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var buttonSize: CGFloat = 200
    @State private var isTrap = false
    @State private var combo = 1
    @State private var lastTapTime: Date?
    @State private var buttonOffset: CGSize = .zero
    @State private var showBonus = false
    @State private var bonusPosition = CGPoint(x: 0.5, y: 0.5)
    @State private var bonusToken = UUID()
    @State private var scoreScale: CGFloat = 1.0
    @AppStorage("highScore") private var highScore = 0

    // Timer colour shift (green -> amber -> red), based on the fraction of the round left
    private var timerColor: Color {
        let fraction = Double(timeRemaining) / Double(roundLength)
        if fraction > 0.6 {
            return Theme.neonGreen
        } else if fraction > 0.3 {
            return Color(red: 1.0, green: 0.75, blue: 0.0)   // amber
        } else {
            return Theme.neonRed
        }
    }

    // The big button turns red during a trap
    private var tapColor: Color {
        isTrap ? Theme.neonRed : Theme.neonGreen
    }

    var body: some View {
        VStack(spacing: 12) {
            titleBlock

            switch phase {
            case .idle, .playing:
                gameView
            case .over:
                gameOverView
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            // Gold "+5" bonus button somewhere on the screen
            GeometryReader { geo in
                if showBonus {
                    Button(action: tapBonus) {
                        Text("+\(bonusPoints)")
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundColor(.black)
                            .frame(width: 70, height: 70)
                            .background(
                                Circle().fill(RadialGradient(colors: [.white, Theme.gold],
                                                             center: .center,
                                                             startRadius: 2, endRadius: 40))
                            )
                            .overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: 2))
                            .shadow(color: Theme.gold.opacity(0.9), radius: 14)
                    }
                    .buttonStyle(.plain)
                    .position(
                        x: geo.size.width * bonusPosition.x,
                        y: geo.size.height * bonusPosition.y
                    )
                    .transition(.scale)
                }
            }
        }
        .onReceive(timer) { _ in
            guard phase == .playing else { return }
            if timeRemaining > 1 {
                timeRemaining -= 1
                maybeTriggerTrap()
                resetComboIfStale()
                moveTarget()
                maybeTriggerBonus()
            } else {
                timeRemaining = 0
                endGame()
            }
        }
        // Keep the timer in sync with the picker while idle
        .onChange(of: roundLength) { _, newValue in
            if phase == .idle {
                timeRemaining = newValue
            }
        }
        .neonScreen(accent: Theme.neonGreen)
    }

    // MARK: - Title
    private var titleBlock: some View {
        VStack(spacing: 4) {
            NeonTitle(text: "TAP FRENZY", colors: [.white, Theme.neonGreen], size: 38)
            NeonTag(text: "Fast Clicker", color: Theme.neonGreen)
        }
        .frame(height: 64)
        .padding(.horizontal, 50)
    }

    // MARK: - Game screen (idle + playing)
    private var gameView: some View {
        VStack(spacing: 12) {
            scoreRing
            statusBanner
            roundPicker

            Spacer(minLength: 0)

            tapArea

            Text("TAP HERE TO START")
                .font(.system(size: 13, weight: .semibold))
                .tracking(2)
                .foregroundColor(Theme.neonGreen.opacity(0.8))
                .opacity(phase == .idle ? 1 : 0)

            Spacer(minLength: 0)
        }
    }

    // Score in the middle; the ring around it shows the time left
    private var scoreRing: some View {
        ZStack {
            Circle()
                .stroke(Theme.neonGreen.opacity(0.15), lineWidth: 8)

            Circle()
                .trim(from: 0, to: CGFloat(timeRemaining) / CGFloat(max(roundLength, 1)))
                .stroke(timerColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: timerColor.opacity(0.7), radius: 8)
                .animation(.linear(duration: 1), value: timeRemaining)

            VStack(spacing: 2) {
                Text("\(score)")
                    .font(.system(size: 62, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.neonGreen)
                    .shadow(color: Theme.neonGreen.opacity(0.8), radius: 10)
                    .contentTransition(.numericText())
                    .scaleEffect(scoreScale)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)

                Text("CURRENT SCORE")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.5)
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.horizontal, 24)
        }
        .frame(width: 150, height: 150)
        .overlay(alignment: .topTrailing) {
            // Combo multiplier
            Text("x\(combo)!")
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(.orange)
                .shadow(color: .orange.opacity(0.8), radius: 6)
                .opacity(combo > 1 ? 1 : 0)
                .offset(x: 26, y: -4)
        }
    }

    // "TAP TO START (AVOID RED!)" before the game, the countdown while playing
    private var statusBanner: some View {
        let color: Color = phase == .idle ? Theme.neonRed : timerColor

        return VStack(spacing: 4) {
            if phase == .idle {
                Text("TAP TO START")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(.white)

                Label("(AVOID RED!)", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.neonRed)
            } else {
                Text("TIME: \(timeRemaining)")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(timerColor)

                Text("AVOID RED!")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(1.5)
                    .foregroundColor(Theme.neonRed.opacity(0.9))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 60)
        .neonPanel(color, cut: 12, fill: 0.2)
        .animation(.easeInOut(duration: 0.3), value: timeRemaining)
    }

    // 5s / 10s / 20s selector. Stays in the layout but is hidden while playing.
    private var roundPicker: some View {
        HStack(spacing: 0) {
            ForEach(roundOptions, id: \.self) { seconds in
                let selected = roundLength == seconds

                Button {
                    roundLength = seconds
                } label: {
                    Text("\(seconds)s")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(selected ? .black : .white.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(Color.white)
                                    .shadow(color: Theme.neonGreen.opacity(0.8), radius: 8)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Capsule().fill(Theme.panel))
        .overlay(Capsule().stroke(Theme.neonGreen.opacity(0.4), lineWidth: 1))
        .frame(maxWidth: 280)
        .opacity(phase == .idle ? 1 : 0)
        .disabled(phase != .idle)
        .animation(.easeInOut(duration: 0.2), value: roundLength)
    }

    // The big TAP button inside decorative rings
    private var tapArea: some View {
        ZStack {
            ZStack {
                Circle()
                    .stroke(tapColor.opacity(0.35), lineWidth: 2)
                    .frame(width: buttonSize + 38, height: buttonSize + 38)

                Circle()
                    .stroke(tapColor.opacity(0.45),
                            style: StrokeStyle(lineWidth: 5, dash: [2, 9]))
                    .frame(width: buttonSize + 22, height: buttonSize + 22)

                Button(action: handleTap) {
                    ZStack {
                        Circle()
                            .fill(RadialGradient(colors: [tapColor.opacity(0.95), tapColor.opacity(0.45)],
                                                 center: .center,
                                                 startRadius: 4,
                                                 endRadius: buttonSize / 2))

                        Circle()
                            .stroke(Color.white.opacity(0.45), lineWidth: 3)
                            .padding(6)

                        Text("TAP")
                            .font(.system(size: buttonSize * 0.26, weight: .heavy))
                            .foregroundStyle(LinearGradient(colors: [.white, Color(white: 0.78)],
                                                            startPoint: .top, endPoint: .bottom))
                            .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                    }
                    .frame(width: buttonSize, height: buttonSize)
                    .shadow(color: tapColor.opacity(0.8), radius: 20)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .offset(x: buttonOffset.width, y: buttonOffset.height)
            .animation(.easeOut(duration: 0.1), value: buttonSize)
            .animation(.easeInOut(duration: 0.15), value: isTrap)
            .animation(.easeInOut(duration: 0.3), value: buttonOffset)
        }
        .frame(height: initialButtonSize + maxOffsetY * 2)
    }

    // MARK: - Game over screen
    private var gameOverView: some View {
        VStack(spacing: 22) {
            Spacer()

            VStack(spacing: 12) {
                Text("GAME OVER")
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundColor(Theme.neonRed)
                    .shadow(color: Theme.neonRed.opacity(0.8), radius: 10)

                Text("\(score)")
                    .font(.system(size: 84, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.neonGreen)
                    .shadow(color: Theme.neonGreen.opacity(0.8), radius: 12)

                Text("FINAL SCORE")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(2)
                    .foregroundColor(.white.opacity(0.6))

                NeonTag(text: "Best: \(highScore)", color: Theme.gold, icon: "trophy.fill")
            }
            .padding(.vertical, 28)
            .frame(maxWidth: .infinity)
            .neonPanel(Theme.neonGreen)

            Button(action: playAgain) {
                NeonButtonLabel(title: "Play Again", color: Theme.neonGreen)
            }
            .buttonStyle(PressableStyle())

            Spacer()
        }
    }

    // MARK: - Game logic
    private func handleTap() {
        if phase == .idle {
            startGame()
        }
        if phase == .playing {
            // Haptic buzz on every tap
            haptic.impactOccurred()

            if isTrap {
                // Tapping during a trap costs a point and breaks the combo
                changeScore(by: -1)
                combo = 1
                lastTapTime = nil
            } else {
                // Fast consecutive taps build a multiplier
                let now = Date()
                if let last = lastTapTime, now.timeIntervalSince(last) < comboWindow {
                    combo = min(combo + 1, maxCombo)
                } else {
                    combo = 1
                }
                lastTapTime = now

                changeScore(by: combo)

                // Shrink the button on every tap
                buttonSize = max(minButtonSize, buttonSize - shrinkStep)
            }
        }
    }

    // Change the score with an animated bounce
    private func changeScore(by points: Int) {
        withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
            score = max(0, score + points)
            scoreScale = 1.3
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                scoreScale = 1.0
            }
        }
    }

    // Show the bonus at a random spot for 1-2 seconds
    private func maybeTriggerBonus() {
        guard !showBonus, Double.random(in: 0...1) < bonusChance else { return }

        bonusPosition = CGPoint(
            x: Double.random(in: 0.15...0.85),
            y: Double.random(in: 0.25...0.85)
        )
        let token = UUID()
        bonusToken = token
        withAnimation { showBonus = true }

        let visibleFor = Double.random(in: 1.0...2.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + visibleFor) {
            // Only hide if it's still the same bonus (not a newer one)
            if bonusToken == token {
                withAnimation { showBonus = false }
            }
        }
    }

    private func tapBonus() {
        guard phase == .playing else { return }
        haptic.impactOccurred()
        changeScore(by: bonusPoints)
        withAnimation { showBonus = false }
    }

    // Jump the button to a random position
    private func moveTarget() {
        buttonOffset = CGSize(
            width: CGFloat.random(in: -maxOffsetX...maxOffsetX),
            height: CGFloat.random(in: -maxOffsetY...maxOffsetY)
        )
    }

    // Drop the combo if the player stopped tapping quickly
    private func resetComboIfStale() {
        guard let last = lastTapTime else {
            combo = 1
            return
        }
        if Date().timeIntervalSince(last) >= comboWindow {
            combo = 1
        }
    }

    // Occasionally turn the button red for a moment
    private func maybeTriggerTrap() {
        guard !isTrap, Double.random(in: 0...1) < trapChance else { return }
        isTrap = true
        DispatchQueue.main.asyncAfter(deadline: .now() + trapDuration) {
            isTrap = false
        }
    }

    private func startGame() {
        phase = .playing
        haptic.prepare()
        // Fresh timer so the first full second starts from the first tap
        timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    }

    private func endGame() {
        if score > highScore {
            highScore = score
        }
        isTrap = false
        combo = 1
        lastTapTime = nil
        buttonOffset = .zero
        showBonus = false
        scoreScale = 1.0
        phase = .over
    }

    private func playAgain() {
        score = 0
        timeRemaining = roundLength   // keep the round length the player chose
        buttonSize = initialButtonSize
        isTrap = false
        combo = 1
        lastTapTime = nil
        buttonOffset = .zero
        showBonus = false
        scoreScale = 1.0
        phase = .idle
    }
}

#Preview {
    NavigationStack {
        ContentView()
    }
}
