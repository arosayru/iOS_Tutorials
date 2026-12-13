import SwiftUI

struct HomeView: View {
    // Each mode saves its own best score
    @AppStorage("highScore") private var tapFrenzyBest = 0
    @AppStorage("highScoreLightItUp") private var lightItUpBest = 0
    // Round length chosen in Settings
    @AppStorage("lightItUpRoundLength") private var roundLength = 60

    @State private var showSettings = false

    // Player level, worked out from the best scores: +1 level per 25 points
    private var totalPoints: Int { tapFrenzyBest + lightItUpBest }
    private var playerLevel: Int { 1 + totalPoints / 25 }
    private var levelProgress: Double { Double(totalPoints % 25) / 25.0 }

    var body: some View {
        NavigationStack {
            ZStack {
                NeonBackground()

                VStack(spacing: 0) {
                    topBar

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 18) {
                            titleBlock
                                .padding(.top, 36)
                                .padding(.bottom, 14)

                            // Mode 1: Tutorial 1 game
                            NavigationLink {
                                ContentView()
                            } label: {
                                ModeCard(
                                    title: "Tap Frenzy",
                                    subtitle: "Tap as fast as you can",
                                    icon: "hand.tap.fill",
                                    color: Theme.neonGreen,
                                    frame: .circle,
                                    arrow: "chevron.right",
                                    tag: "HOT",
                                    tagColor: Theme.neonRed,
                                    best: tapFrenzyBest
                                )
                            }
                            .buttonStyle(PressableStyle())

                            // Mode 2: Tutorial 2 game
                            NavigationLink {
                                LightItUpView()
                            } label: {
                                ModeCard(
                                    title: "Light It Up",
                                    subtitle: "Tap the lit card",
                                    icon: "square.grid.3x3.fill",
                                    color: Theme.neonBlue,
                                    frame: .square,
                                    arrow: "chevron.right.2",
                                    chip: "\(roundLength)s speed round",
                                    best: lightItUpBest
                                )
                            }
                            .buttonStyle(PressableStyle())

                            // Mode 3: Tutorial 3 game
                            NavigationLink {
                                QuizRushView()
                            } label: {
                                ModeCard(
                                    title: "Quiz Rush",
                                    subtitle: "10 trivia questions",
                                    icon: "questionmark",
                                    color: Theme.neonOrange,
                                    frame: .hexagon,
                                    arrow: "chevron.right",
                                    tag: "NEW",
                                    tagColor: Theme.neonOrange,
                                    badge: "Trivia"
                                )
                            }
                            .buttonStyle(PressableStyle())
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 30)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .presentationDetents([.medium])
            }
        }
    }

    // MARK: - Top bar: level pill + settings button
    private var topBar: some View {
        HStack(spacing: 10) {
            Spacer()
            levelPill
            gearButton
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var levelPill: some View {
        HStack(spacing: -8) {
            ZStack {
                HexagonShape().fill(Theme.panel)
                HexagonShape().stroke(Theme.gold, lineWidth: 2)
                Text("\(playerLevel)")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(Theme.gold)
            }
            .frame(width: 36, height: 40)
            .shadow(color: Theme.gold.opacity(0.5), radius: 6)
            .zIndex(1)

            ZStack(alignment: .leading) {
                Capsule().fill(Theme.panel)

                GeometryReader { geo in
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.gold, .orange],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(8, geo.size.width * levelProgress))
                }
                .padding(2)

                Capsule().stroke(Theme.gold.opacity(0.5), lineWidth: 1)
            }
            .frame(width: 110, height: 16)
        }
    }

    private var gearButton: some View {
        Button {
            showSettings = true
        } label: {
            ZStack {
                HexagonShape().fill(Theme.panel)
                HexagonShape().stroke(Theme.neonBlue, lineWidth: 2)
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20))
                    .foregroundColor(Theme.neonCyan)
            }
            .frame(width: 46, height: 52)
            .shadow(color: Theme.neonBlue.opacity(0.6), radius: 8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Title
    private var titleBlock: some View {
        VStack(spacing: 14) {
            NeonTitle(text: "Tap Games", size: 54)

            HStack(spacing: 8) {
                Capsule()
                    .fill(Theme.neonCyan.opacity(0.5))
                    .frame(width: 40, height: 1)
                Circle()
                    .fill(Theme.neonCyan)
                    .frame(width: 6, height: 6)
                Text("PICK A MODE")
                    .font(.system(size: 18, weight: .semibold))
                    .tracking(2)
                    .foregroundColor(Theme.neonCyan)
                Circle()
                    .fill(Theme.neonGreen)
                    .frame(width: 6, height: 6)
                Capsule()
                    .fill(Theme.neonGreen.opacity(0.5))
                    .frame(width: 40, height: 1)
            }
        }
    }
}

// The icon frame styles used in the mockup
enum IconFrame {
    case circle, square, hexagon
}

// One big mode button on the Home screen
struct ModeCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    var frame: IconFrame = .circle
    var arrow: String = "chevron.right"
    var tag: String? = nil
    var tagColor: Color = Theme.neonRed
    var chip: String? = nil
    var best: Int? = nil
    var badge: String? = nil

    var body: some View {
        HStack(spacing: 16) {
            iconBadge

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(title.uppercased())
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundColor(color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    if let tag {
                        NeonTag(text: tag, color: tagColor)
                    }
                }

                if let chip {
                    NeonTag(text: chip, color: color)
                }

                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))

                if let best {
                    NeonTag(text: "Best: \(best)", color: color, icon: "trophy.fill")
                } else if let badge {
                    NeonTag(text: badge, color: color)
                }
            }

            Spacer(minLength: 4)

            Image(systemName: arrow)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(color)
                .shadow(color: color.opacity(0.8), radius: 6)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .neonPanel(color)
    }

    // Icon inside a circle, rounded square or hexagon
    private var iconBadge: some View {
        ZStack {
            iconShape.fill(color.opacity(0.15))
            iconShape.stroke(color, lineWidth: 2)

            Image(systemName: icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundColor(color)
        }
        .frame(width: 64, height: 64)
        .shadow(color: color.opacity(0.6), radius: 8)
    }

    private var iconShape: AnyShape {
        switch frame {
        case .circle:  return AnyShape(Circle())
        case .square:  return AnyShape(RoundedRectangle(cornerRadius: 14))
        case .hexagon: return AnyShape(HexagonShape())
        }
    }
}

#Preview {
    HomeView()
}
