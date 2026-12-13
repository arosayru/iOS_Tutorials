import SwiftUI

struct QuizRushView: View {
    // The view owns its ViewModel and keeps it alive for as long as the view exists
    @StateObject private var viewModel = QuizViewModel()

    var body: some View {
        VStack(spacing: 20) {
            Text("Quiz Rush")
                .font(.largeTitle)
                .fontWeight(.bold)

            // Temporary check that fetching works. Replaced by real screens in Step 5.
            Text(statusText)
                .font(.headline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            if let question = viewModel.currentQuestion {
                Text(question.question)
                    .font(.title3)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        // Runs when the view appears and is cancelled automatically when it disappears
        .task {
            await viewModel.load()
        }
    }

    // Describes the current view state in words
    private var statusText: String {
        switch viewModel.state {
        case .loading:
            return "Loading…"
        case .loaded:
            return "Loaded \(viewModel.questions.count) questions"
        case .failed(let message):
            return "Failed: \(message)"
        }
    }
}

#Preview {
    QuizRushView()
}
