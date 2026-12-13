import SwiftUI

struct ContentView: View {
    @State private var score = 0

    var body: some View {
        VStack(spacing: 30) {
            Text("Tap Frenzy")
                .font(.title)
                .fontWeight(.bold)

            // Score label
            Text("\(score)")
                .font(.system(size: 80, weight: .heavy))

            // Timer label
            Text("Time: 10")
                .font(.title2)

            Spacer()

            // Big circular TAP button
            Button(action: {
                score += 1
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
