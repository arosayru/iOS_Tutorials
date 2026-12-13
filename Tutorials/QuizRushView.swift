import SwiftUI

struct QuizRushView: View {
    // The view owns its ViewModel and keeps it alive for as long as the view exists
    @StateObject private var viewModel = QuizViewModel()

    var body: some View {
        VStack(spacing: 20) {
            Text("Quiz Rush")
                .font(.largeTitle)
                .fontWeight(.bold)

            // One case per state: this enum + switch is how async UI is handled properly
            switch viewModel.state {
            case .loading:
                loadingView
            case .failed(let message):
                failedView(message: message)
            case .loaded:
                loadedView
            case .finished:
                finishedView
            }
        }
        .padding()
        // Runs when the view appears and is cancelled automatically when it disappears
        .task {
            await viewModel.load()
        }
        .onDisappear {
            viewModel.cancelPendingAdvance()
        }
    }

    // MARK: - Loading state
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView("Loading questions…")
                .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Failed state
    private func failedView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 50))
                .foregroundColor(.orange)

            Text("Couldn't load questions")
                .font(.title3)
                .fontWeight(.semibold)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task { await viewModel.load() }
            } label: {
                Text("Retry")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 14)
                    .background(Color.orange)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Loaded state
    private var loadedView: some View {
        VStack(spacing: 20) {
            // Question number / score / streak
            HStack {
                statView(title: "QUESTION",
                         value: "\(viewModel.currentIndex + 1) of \(viewModel.questions.count)")
                Spacer()
                statView(title: "SCORE", value: "\(viewModel.score)")
                Spacer()
                statView(title: "STREAK", value: "\(viewModel.streak)")
            }

            ProgressView(value: Double(viewModel.currentIndex + 1),
                         total: Double(max(viewModel.questions.count, 1)))
                .tint(.orange)

            if let question = viewModel.currentQuestion {
                Text(question.category.uppercased())
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(question.question)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                // 4 shuffled answer buttons
                VStack(spacing: 12) {
                    ForEach(viewModel.answers, id: \.self) { answer in
                        answerButton(answer, for: question)
                    }
                }
            }

            Spacer()
        }
    }

    // One answer button with green / red feedback and a shake on a wrong pick
    private func answerButton(_ answer: String, for question: Question) -> some View {
        let isWrongPick = viewModel.selectedAnswer == answer && answer != question.correctAnswer

        return Button {
            viewModel.answer(answer)
        } label: {
            Text(answer)
                .font(.body)
                .fontWeight(.medium)
                .foregroundColor(answerTextColor(answer, for: question))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(answerBackground(answer, for: question))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .modifier(ShakeEffect(active: isWrongPick,
                              animatableData: CGFloat(viewModel.shakeTrigger)))
        .animation(.linear(duration: 0.4), value: viewModel.shakeTrigger)
        .animation(.easeInOut(duration: 0.2), value: viewModel.selectedAnswer)
    }

    // After answering, the correct answer always turns green; a wrong pick turns red
    private func answerBackground(_ answer: String, for question: Question) -> Color {
        guard let selected = viewModel.selectedAnswer else {
            return Color.gray.opacity(0.15)
        }
        if answer == question.correctAnswer { return .green }
        if answer == selected { return .red }
        return Color.gray.opacity(0.15)
    }

    private func answerTextColor(_ answer: String, for question: Question) -> Color {
        guard let selected = viewModel.selectedAnswer else { return .primary }
        if answer == question.correctAnswer || answer == selected { return .white }
        return .primary
    }

    // MARK: - Finished state
    private var finishedView: some View {
        VStack(spacing: 20) {
            Spacer()

            Text("Round complete!")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Score: \(viewModel.score)")
                .font(.system(size: 50, weight: .heavy))

            Text("\(viewModel.correctCount) of \(viewModel.questions.count) correct")
                .font(.title3)
                .fontWeight(.semibold)

            Text("Best streak: \(viewModel.bestStreak)")
                .font(.title3)
                .foregroundColor(.secondary)

            Button {
                Task { await viewModel.load() }
            } label: {
                Text("Play Again")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 16)
                    .background(Color.orange)
                    .clipShape(Capsule())
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func statView(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
        }
    }
}

// Shakes a view left and right twice when `animatableData` goes up by 1.
// Only the view with `active == true` moves.
struct ShakeEffect: GeometryEffect {
    var active: Bool
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        guard active else { return ProjectionTransform(.identity) }
        let offset = 8 * sin(animatableData * .pi * 4)
        return ProjectionTransform(CGAffineTransform(translationX: offset, y: 0))
    }
}

#Preview {
    QuizRushView()
}
