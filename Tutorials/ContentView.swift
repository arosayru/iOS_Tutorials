import SwiftUI
public import Combine

struct ContentView: View {
    @State private var score = 0
    @State private var timeRemaining = 10

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 30) {
            Text("Tap Frenzy")
                .font(.title)
                .fontWeight(.bold)

            // Score label
            Text("\(score)")
                .font(.system(size: 80, weight: .heavy))

            // Timer label
            Text("Time: \(timeRemaining)")
                .font(.title2)

            Spacer()

            // Big circular TAP button
            Button(action: {
                if timeRemaining > 0 {
                    score += 1
                }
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
        .onReceive(timer) { _ in
            if timeRemaining > 0 {
                timeRemaining -= 1
            }
        }
    }
}

#Preview {
    ContentView()
}
