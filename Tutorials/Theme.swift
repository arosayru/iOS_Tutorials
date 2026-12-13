import SwiftUI

// MARK: - Colours
enum Theme {
    static let bgTop    = Color(red: 0.05, green: 0.09, blue: 0.16)
    static let bgBottom = Color(red: 0.02, green: 0.03, blue: 0.07)
    static let panel    = Color(red: 0.07, green: 0.11, blue: 0.18)

    static let neonGreen  = Color(red: 0.25, green: 1.00, blue: 0.60)
    static let neonCyan   = Color(red: 0.30, green: 0.85, blue: 1.00)
    static let neonBlue   = Color(red: 0.30, green: 0.60, blue: 1.00)
    static let neonOrange = Color(red: 1.00, green: 0.62, blue: 0.20)
    static let neonRed    = Color(red: 1.00, green: 0.28, blue: 0.32)
    static let gold       = Color(red: 1.00, green: 0.80, blue: 0.25)
}

// MARK: - Shapes
// Rectangle with cut (chamfered) corners, the "sci-fi panel" look
struct ChamferedRectangle: Shape {
    var cut: CGFloat = 16

    func path(in rect: CGRect) -> Path {
        let c = min(cut, min(rect.width, rect.height) / 2)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - c, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + c))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - c))
        p.addLine(to: CGPoint(x: rect.maxX - c, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + c, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - c))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + c))
        p.closeSubpath()
        return p
    }
}

struct HexagonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.25))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.75))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.75))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.25))
        p.closeSubpath()
        return p
    }
}

// MARK: - Background
// Dark gradient with a coloured glow at the top and a faint grid
struct NeonBackground: View {
    var glow: Color = Theme.neonCyan

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgTop, Theme.bgBottom],
                           startPoint: .top, endPoint: .bottom)

            RadialGradient(colors: [glow.opacity(0.22), .clear],
                           center: .top, startRadius: 0, endRadius: 460)

            Canvas { context, size in
                var grid = Path()
                let step: CGFloat = 38

                var x: CGFloat = 0
                while x <= size.width {
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: size.height))
                    x += step
                }
                var y: CGFloat = 0
                while y <= size.height {
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                context.stroke(grid, with: .color(glow.opacity(0.05)), lineWidth: 1)
            }
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Components
// Big gradient title with a glow
struct NeonTitle: View {
    let text: String
    var colors: [Color] = [Theme.neonCyan, Theme.neonGreen]
    var size: CGFloat = 48

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .heavy, design: .rounded).italic())
            .foregroundStyle(LinearGradient(colors: colors,
                                            startPoint: .leading, endPoint: .trailing))
            .shadow(color: (colors.first ?? .white).opacity(0.7), radius: 12)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
    }
}

// Small label such as HOT, NEW, TRIVIA, BEST: 74
struct NeonTag: View {
    let text: String
    let color: Color
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(text.uppercased())
                .font(.system(size: 11, weight: .bold))
                .tracking(0.8)
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 5).fill(color.opacity(0.18)))
        .overlay(RoundedRectangle(cornerRadius: 5).stroke(color.opacity(0.8), lineWidth: 1))
    }
}

// Hexagon back button used on every game screen
struct NeonBackButton: View {
    @Environment(\.dismiss) private var dismiss
    var color: Color = Theme.neonCyan

    var body: some View {
        Button {
            dismiss()
        } label: {
            ZStack {
                HexagonShape().fill(Theme.panel)
                HexagonShape().stroke(color, lineWidth: 2)
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(color)
            }
            .frame(width: 46, height: 52)
            .shadow(color: color.opacity(0.6), radius: 8)
        }
        .buttonStyle(.plain)
    }
}

// Slight shrink while a card or button is pressed
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - View helpers
extension View {
    // Glowing chamfered panel with a coloured border
    func neonPanel(_ color: Color, cut: CGFloat = 16, fill: Double = 0.16) -> some View {
        self
            .background(
                ChamferedRectangle(cut: cut)
                    .fill(LinearGradient(colors: [color.opacity(fill), Theme.panel.opacity(0.92)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                ChamferedRectangle(cut: cut)
                    .stroke(color.opacity(0.9), lineWidth: 1.5)
            )
            .shadow(color: color.opacity(0.45), radius: 10)
    }

    // Full game-screen chrome: neon background, hidden system bar, hex back button.
    // Used by Tap Frenzy, Light It Up and Quiz Rush in the next steps.
    func neonScreen(accent: Color) -> some View {
        ZStack(alignment: .topLeading) {
            NeonBackground(glow: accent)

            self
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            NeonBackButton(color: accent)
                .padding(.leading, 16)
                .padding(.top, 4)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }
}
