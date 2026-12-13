import SwiftUI

struct HomeView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Text("Tap Games")
                    .font(.system(size: 44, weight: .heavy))

                Text("Pick a mode")
                    .font(.title3)
                    .foregroundColor(.secondary)

                Spacer().frame(height: 20)

                // Mode 1: Tutorial 1 game, unchanged
                NavigationLink {
                    ContentView()
                } label: {
                    modeLabel(
                        title: "Tap Frenzy",
                        subtitle: "Tap as fast as you can",
                        icon: "hand.tap.fill",
                        color: .green
                    )
                }

                // Mode 2: new game
                NavigationLink {
                    LightItUpView()
                } label: {
                    modeLabel(
                        title: "Light It Up",
                        subtitle: "Tap the lit card",
                        icon: "square.grid.3x3.fill",
                        color: .blue
                    )
                }

                Spacer()
            }
            .padding(24)
        }
    }

    // Reusable big button look for each mode
    private func modeLabel(title: String, subtitle: String, icon: String, color: Color) -> some View {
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
