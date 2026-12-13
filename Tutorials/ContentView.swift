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

    // State
    @State private var score = 0
    @State private var timeRemaining = 10
    @State private var phase: GamePhase = .idle
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var buttonSize: CGFloat = 200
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
        .onReceive(timer) { _ in
            guard phase == .playing else { return }
            if timeRemaining > 1 {
                timeRemaining -= 1
            } else {
                timeRemaining = 0
                endGame()
            }
        }
    }

    // Game screen (idle + playing)
    private var gameView: some View {
        VStack(spacing: 30) {
            Text("\(score)")
                .font(.system(size: 80, weight: .heavy))

            Text(phase == .idle ? "Tap to start" : "Time: \(timeRemaining)")
                .font(.title2)

            Spacer()

            // Fixed-height container so the layout doesn't jump as the button shrinks
            ZStack {
                Button(action: handleTap) {
                    Text("TAP")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(width: buttonSize, height: buttonSize)
                        .background(Color.green)
                        .clipShape(Circle())
                }
                .animation(.easeOut(duration: 0.1), value: buttonSize)
            }
            .frame(height: initialButtonSize)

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
            score += 1
            // Challenge C4: shrink the button on every tap
            buttonSize = max(minButtonSize, buttonSize - shrinkStep)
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
        phase = .over
    }

    private func playAgain() {
        score = 0
        timeRemaining = 10
        buttonSize = initialButtonSize
        phase = .idle
    }
}

#Preview {
    ContentView()
}
