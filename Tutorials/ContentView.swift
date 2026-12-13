import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 30) {
            Text("Tap Frenzy")
                .font(.title)
                .fontWeight(.bold)

            // Score label
            Text("0")
                .font(.system(size: 80, weight: .heavy))

            // Timer label
            Text("Time: 10")
                .font(.title2)

            Spacer()

            // Big circular TAP button
            Button(action: {
                // Tap logic comes in Step 3
            }) {
                Text("TAP")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .frame(width: 200, height: 200)
                    .background(Color.green)
                    .clipShape(Circle())
            }

            Spacer()
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
