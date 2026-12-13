import SwiftUI

struct HomeView: View {
    // Each mode saves its own best score
    @AppStorage("highScore") private var tapFrenzyBest = 0
    @AppStorage("highScoreLightItUp") private var lightItUpBest = 0
    // Round length chosen in Settings
    @AppStorage("lightItUpRoundLength") private var roundLength = 60

    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()

                Text("Tap Games")
                    .font(.system(size: 44, weight: .heavy))

                Text("Pick a mode")
                    .font(.title3)
                    .foregroundColor(.secondary)

                Spacer().frame(height: 10)

                // Mode 1: Tutorial 1 game, unchanged
                NavigationLink {
                    ContentView()
                } label: {
                    modeLabel(
                        title: "Tap Frenzy",
                        subtitle: "Tap as fast as you can",
                        best: tapFrenzyBest,
                        icon: "hand.tap.fill",
                        color: .green
                    )
                }

                // Mode 2: Tutorial 2 game
                NavigationLink {
                    LightItUpView()
                } label: {
                    modeLabel(
                        title: "Light It Up",
                        subtitle: "Tap the lit card · \(roundLength)s round",
                        best: lightItUpBest,
                        icon: "square.grid.3x3.fill",
                        color: .blue
                    )
                }

                // Mode 3: new trivia game (no best score yet)
                NavigationLink {
                    QuizRushView()
                } label: {
                    modeLabel(
                        title: "Quiz Rush",
                        subtitle: "10 trivia questions",
                        best: nil,
                        icon: "questionmark.circle.fill",
                        color: .orange
                    )
                }

                Spacer()
            }
            .padding(24)
            // Settings button (top right)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .presentationDetents([.medium])
            }
        }
    }

    // Reusable big button look for each mode.
    // `best` is optional: modes without a best score pass nil.
    private func modeLabel(title: String, subtitle: String, best: Int?, icon: String, color: Color) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 36))
                .frame(width: 50)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
                Text(subtitle)
                    .font(.subheadline)
                    .opacity(0.85)
                if let best {
                    Text("Best: \(best)")
                        .font(.footnote)
                        .fontWeight(.semibold)
                        .opacity(0.95)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.headline)
        }
        .foregroundColor(.white)
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(color)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

#Preview {
    HomeView()
}
