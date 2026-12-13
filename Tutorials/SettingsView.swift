import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    // Same key that LightItUpView and HomeView read
    @AppStorage("lightItUpRoundLength") private var roundLength = 60

    private let options = [30, 60, 90]

    var body: some View {
        ZStack {
            NeonBackground(glow: Theme.neonBlue)

            // ScrollView so nothing gets cut off on small screens or a half-height sheet
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    roundLengthPanel

                    Button {
                        dismiss()
                    } label: {
                        NeonButtonLabel(title: "Done", color: Theme.neonBlue, showsChevrons: false)
                    }
                    .buttonStyle(PressableStyle())
                    .padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Header
    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                HexagonShape().fill(Theme.panel)
                HexagonShape().stroke(Theme.neonBlue, lineWidth: 2)
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18))
                    .foregroundColor(Theme.neonCyan)
            }
            .frame(width: 42, height: 48)
            .shadow(color: Theme.neonBlue.opacity(0.6), radius: 8)

            NeonTitle(text: "SETTINGS", colors: [.white, Theme.neonCyan], size: 32)

            Spacer()
        }
    }

    // MARK: - Round length
    private var roundLengthPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "square.grid.3x3.fill")
                    .foregroundColor(Theme.neonBlue)
                Text("LIGHT IT UP")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundColor(Theme.neonBlue)
            }

            Text("ROUND LENGTH")
                .font(.system(size: 13, weight: .semibold))
                .tracking(1)
                .foregroundColor(.white.opacity(0.6))

            // 30s / 60s / 90s selector, same style as the other pickers
            HStack(spacing: 0) {
                ForEach(options, id: \.self) { seconds in
                    let selected = roundLength == seconds

                    Button {
                        roundLength = seconds
                    } label: {
                        Text("\(seconds)s")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(selected ? .white : .white.opacity(0.6))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background {
                                if selected {
                                    Capsule()
                                        .fill(LinearGradient(colors: [Theme.neonBlue.opacity(0.6),
                                                                      Theme.neonBlue.opacity(0.25)],
                                                             startPoint: .top, endPoint: .bottom))
                                        .overlay(Capsule().stroke(Theme.neonBlue, lineWidth: 1.5))
                                        .shadow(color: Theme.neonBlue.opacity(0.7), radius: 6)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Capsule().fill(Theme.panel))
            .overlay(Capsule().stroke(Theme.neonBlue.opacity(0.4), lineWidth: 1))
            .animation(.easeInOut(duration: 0.2), value: roundLength)

            Label("Levels change at 25%, 50% and 75% of the round.",
                  systemImage: "info.circle")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .neonPanel(Theme.neonBlue)
    }
}

#Preview {
    SettingsView()
}
