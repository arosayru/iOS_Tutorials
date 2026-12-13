import SwiftUI

// Big glowing call-to-action button label (START ROUND, PLAY AGAIN, RETRY...)
struct NeonButtonLabel: View {
    let title: String
    var color: Color = Theme.neonOrange
    var showsChevrons = true

    var body: some View {
        HStack(spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 20, weight: .heavy))
                .tracking(1.5)

            if showsChevrons {
                Image(systemName: "chevron.right.2")
                    .font(.system(size: 18, weight: .bold))
            }
        }
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .neonPanel(color, cut: 14, fill: 0.55)
    }
}
