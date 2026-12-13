import SwiftUI

struct LaunchView: View {
    // Called when the progress bar reaches 100%
    var onFinished: () -> Void

    @State private var progress = 0.0
    @State private var pulse = false

    private let duration = 2.4   // seconds for the bar to fill

    // The three game icons that light up as the bar fills
    private let modes: [(icon: String, color: Color)] = [
        ("hand.tap.fill", Theme.neonGreen),
        ("square.grid.3x3.fill", Theme.neonBlue),
        ("questionmark", Theme.neonOrange)
    ]

    private var statusText: String {
        switch progress {
        case ..<0.35: return "STARTING UP"
        case ..<0.75: return "LOADING GAMES"
        case ..<1.0:  return "ALMOST READY"
        default:      return "READY"
        }
    }

    var body: some View {
        ZStack {
            NeonBackground(glow: Theme.neonCyan)

            VStack(spacing: 28) {
                Spacer()

                logo

                VStack(spacing: 10) {
                    NeonTitle(text: "TAP GAMES", size: 46)

                    Text("3 GAMES · 1 APP")
                        .font(.system(size: 14, weight: .semibold))
                        .tracking(3)
                        .foregroundColor(.white.opacity(0.6))
                }

                Spacer()

                loadingBar
                    .padding(.horizontal, 40)

                modeIcons
                    .padding(.bottom, 44)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: false)) {
                pulse = true
            }
        }
        .task {
            await runLaunch()
        }
    }

    // MARK: - Logo (hexagon with pulsing rings)
    private var logo: some View {
        ZStack {
            HexagonShape()
                .stroke(Theme.neonCyan.opacity(0.35), lineWidth: 2)
                .frame(width: 170, height: 190)
                .scaleEffect(pulse ? 1.12 : 0.96)
                .opacity(pulse ? 0.0 : 0.9)

            HexagonShape()
                .stroke(Theme.neonGreen.opacity(0.4), lineWidth: 2)
                .frame(width: 140, height: 156)
                .scaleEffect(pulse ? 1.08 : 0.96)
                .opacity(pulse ? 0.1 : 0.9)

            HexagonShape()
                .fill(LinearGradient(colors: [Theme.panel, Theme.bgBottom],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 110, height: 124)

            HexagonShape()
                .stroke(LinearGradient(colors: [Theme.neonCyan, Theme.neonGreen],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 4)
                .frame(width: 110, height: 124)

            Image(systemName: "hand.tap.fill")
                .font(.system(size: 50, weight: .semibold))
                .foregroundStyle(LinearGradient(colors: [Theme.neonCyan, Theme.neonGreen],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        .frame(width: 180, height: 200)
        .shadow(color: Theme.neonCyan.opacity(0.6), radius: 24)
    }

    // MARK: - Progress bar
    private var loadingBar: some View {
        VStack(spacing: 10) {
            HStack {
                Text(statusText)
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(2)
                    .foregroundColor(Theme.neonCyan)

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(.system(size: 13, weight: .heavy))
                    .monospacedDigit()
                    .foregroundColor(.white)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    ChamferedRectangle(cut: 5).fill(Theme.panel)
                    ChamferedRectangle(cut: 5).stroke(Theme.neonCyan.opacity(0.4), lineWidth: 1)

                    ChamferedRectangle(cut: 4)
                        .fill(LinearGradient(colors: [Theme.neonGreen, Theme.neonCyan],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(0, (geo.size.width - 6) * CGFloat(progress)))
                        .padding(3)
                        .shadow(color: Theme.neonCyan.opacity(0.8), radius: 8)
                }
            }
            .frame(height: 16)
        }
    }

    // MARK: - Mode icons (light up as the bar fills)
    private var modeIcons: some View {
        HStack(spacing: 18) {
            ForEach(modes.indices, id: \.self) { i in
                let color = modes[i].color
                let lit = progress >= Double(i + 1) / 3.0 * 0.9

                ZStack {
                    HexagonShape().fill(Theme.panel)
                    HexagonShape().stroke(color.opacity(lit ? 1 : 0.25), lineWidth: 2)

                    Image(systemName: modes[i].icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(color.opacity(lit ? 1 : 0.3))
                }
                .frame(width: 44, height: 50)
                .shadow(color: color.opacity(lit ? 0.7 : 0), radius: 8)
                .animation(.easeOut(duration: 0.3), value: lit)
            }
        }
    }

    // MARK: - Timing
    // Fills the bar over `duration` seconds, pauses briefly, then hands over to Home
    @MainActor
    private func runLaunch() async {
        let start = Date()

        while !Task.isCancelled {
            let t = min(1.0, Date().timeIntervalSince(start) / duration)
            progress = 1 - pow(1 - t, 2)     // starts fast, eases out at the end
            if t >= 1 { break }
            try? await Task.sleep(nanoseconds: 30_000_000)   // 0.03 seconds
        }

        guard !Task.isCancelled else { return }
        try? await Task.sleep(nanoseconds: 350_000_000)      // short pause on "READY"
        guard !Task.isCancelled else { return }

        onFinished()
    }
}

#Preview {
    LaunchView(onFinished: {})
}
