import SwiftUI
public import Combine

enum GamePhase {
    case idle, playing, over
}

struct ContentView: View {
    // Constants
    private let initialButtonSize: CGFloat = 200
    private let minButtonSize: CGFloat = 80
    private let shrinkStep: CGFloat = 8
    private let trapChance = 0.35
    private let trapDuration = 0.5
    private let comboWindow = 0.3
    private let maxCombo = 3
    private let maxOffsetX: CGFloat = 70
    private let maxOffsetY: CGFloat = 50
    private let bonusChance = 0.3
    private let bonusPoints = 5

    // State
    @State private var score = 0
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
    @AppStorage("highScore") private var highScore = 0

    var body: some View {
        VStack(spacing: 30) {
            Text("Tap Frenzy")
                .font(.title)
                .fontWeight(.bold)

            switch phase {
            case .idle, .playing:
                gameView
            case .over:
                gameOverView
            }
        }
        .padding()
        .overlay {
            // gold "+5" bonus button somewhere on the screen
            GeometryReader { geo in
                if showBonus {
                    Button(action: tapBonus) {
                        Text("+\(bonusPoints)")
                            .font(.title2)
                            .fontWeight(.heavy)
                            .foregroundColor(.black)
                            .frame(width: 70, height: 70)
                            .background(Color(red: 1.0, green: 0.84, blue: 0.0))
                            .clipShape(Circle())
                    }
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
    }

    // Game screen (idle + playing)
    private var gameView: some View {
        VStack(spacing: 30) {
            // Score with combo multiplier next to it.
            // The hidden placeholder on the left keeps the score centred.
            HStack(spacing: 12) {
                Text("x\(maxCombo)!")
                    .font(.title)
                    .fontWeight(.bold)
                    .hidden()

                Text("\(score)")
                    .font(.system(size: 80, weight: .heavy))

                Text("x\(combo)!")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)
                    .opacity(combo > 1 ? 1 : 0)
            }

            Text(phase == .idle ? "Tap to start (avoid red!)" : "Time: \(timeRemaining)")
                .font(.title2)

            Spacer()

            // Fixed-size play area so the button has room to move
            // without pushing the rest of the layout around.
            ZStack {
                Button(action: handleTap) {
                    Text("TAP")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(width: buttonSize, height: buttonSize)
                        .background(isTrap ? Color.red : Color.green)
                        .clipShape(Circle())
                }
                .offset(x: buttonOffset.width, y: buttonOffset.height)
                .animation(.easeOut(duration: 0.1), value: buttonSize)
                .animation(.easeInOut(duration: 0.15), value: isTrap)
                .animation(.easeInOut(duration: 0.3), value: buttonOffset)
            }
            .frame(height: initialButtonSize + maxOffsetY * 2)

            Spacer()
        }
    }

    // Game over screen
    private var gameOverView: some View {
        VStack(spacing: 30) {
            Spacer()

            Text("Game Over")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Score: \(score)")
                .font(.system(size: 50, weight: .heavy))

            Text("Best: \(highScore)")
                .font(.title2)
                .foregroundColor(.secondary)

            Button(action: playAgain) {
                Text("Play Again")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 16)
                    .background(Color.green)
                    .clipShape(Capsule())
            }

            Spacer()
        }
    }

    // Game logic
    private func handleTap() {
        if phase == .idle {
            startGame()
        }
        if phase == .playing {
            if isTrap {
                // tapping during a trap costs a point and breaks the combo
                score = max(0, score - 1)
                combo = 1
                lastTapTime = nil
            } else {
                // fast consecutive taps build a multiplier
                let now = Date()
                if let last = lastTapTime, now.timeIntervalSince(last) < comboWindow {
                    combo = min(combo + 1, maxCombo)
                } else {
                    combo = 1
                }
                lastTapTime = now

                score += combo

                // shrink the button on every tap
                buttonSize = max(minButtonSize, buttonSize - shrinkStep)
            }
        }
    }

    // show the bonus at a random spot for 1-2 seconds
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
        score += bonusPoints
        withAnimation { showBonus = false }
    }

    // jump the button to a random position
    private func moveTarget() {
        buttonOffset = CGSize(
            width: CGFloat.random(in: -maxOffsetX...maxOffsetX),
            height: CGFloat.random(in: -maxOffsetY...maxOffsetY)
        )
    }

    // drop the combo if the player stopped tapping quickly
    private func resetComboIfStale() {
        guard let last = lastTapTime else {
            combo = 1
            return
        }
        if Date().timeIntervalSince(last) >= comboWindow {
            combo = 1
        }
    }

    // occasionally turn the button red for a moment
    private func maybeTriggerTrap() {
        guard !isTrap, Double.random(in: 0...1) < trapChance else { return }
        isTrap = true
        DispatchQueue.main.asyncAfter(deadline: .now() + trapDuration) {
            isTrap = false
        }
    }

    private func startGame() {
        phase = .playing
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
        phase = .over
    }

    private func playAgain() {
        score = 0
        timeRemaining = 10
        buttonSize = initialButtonSize
        isTrap = false
        combo = 1
        lastTapTime = nil
        buttonOffset = .zero
        showBonus = false
        phase = .idle
    }
}

#Preview {
    ContentView()
}
