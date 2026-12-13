import SwiftUI

struct QuizRushView: View {
    // The view owns its ViewModel and keeps it alive for as long as the view exists
    @StateObject private var viewModel = QuizViewModel()

    // Stretch goal: the player's choices, remembered between launches
    @AppStorage("quizCategoryID") private var categoryID = 0
    @AppStorage("quizDifficulty") private var difficultyRaw = QuizDifficulty.any.rawValue

    private var selectedCategory: QuizCategory {
        QuizCategory.all.first { $0.id == categoryID } ?? .any
    }

    private var selectedDifficulty: QuizDifficulty {
        QuizDifficulty(rawValue: difficultyRaw) ?? .any
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Quiz Rush")
                .font(.largeTitle)
                .fontWeight(.bold)

            // One case per state: this enum + switch is how async UI is handled properly
            switch viewModel.state {
            case .setup:
                setupView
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
        // Stops the timer and any fetch in progress when the player leaves
        .onDisappear {
            viewModel.stopActivity()
        }
    }

    // MARK: - Setup state (category + difficulty)
    private var setupView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "questionmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)

            Text("Choose your round")
                .font(.title2)
                .fontWeight(.bold)

            VStack(alignment: .leading, spacing: 8) {
                Text("CATEGORY")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Picker("Category", selection: $categoryID) {
                    ForEach(QuizCategory.all) { category in
                        Text(category.name).tag(category.id)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .tint(.orange)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.gray.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("DIFFICULTY")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Picker("Difficulty", selection: $difficultyRaw) {
                    ForEach(QuizDifficulty.allCases) { level in
                        Text(level.title).tag(level.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Button {
                viewModel.start(category: selectedCategory, difficulty: selectedDifficulty)
            } label: {
                Text("Start Round")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.orange)
                    .clipShape(Capsule())
            }

            Text("10 questions · 10 seconds each")
                .font(.footnote)
                .foregroundColor(.secondary)

            Spacer()
        }
        .frame(maxWidth: .infinity)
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
                viewModel.reload()
            } label: {
                Text("Retry")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 14)
                    .background(Color.orange)
                    .clipShape(Capsule())
            }

            // Only shown when a previous fetch was saved
            if viewModel.hasCachedQuestions {
                Button {
                    viewModel.playWithCachedQuestions()
                } label: {
                    Text("Play with saved questions")
                        .font(.headline)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .overlay(
                            Capsule().stroke(Color.orange, lineWidth: 2)
                        )
                }
            }

            Button("Change category or difficulty") {
                viewModel.showSettings()
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Loaded state
    private var loadedView: some View {
        VStack(spacing: 16) {
            // Shown only while playing with saved questions
            if viewModel.isUsingCache {
                Label("Playing saved questions", systemImage: "externaldrive.fill")
                    .font(.footnote)
                    .fontWeight(.semibold)
                    .foregroundColor(.orange)
            }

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

            // Per-question countdown bar
            VStack(spacing: 4) {
                HStack {
                    Text("TIME LEFT")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(Int(ceil(viewModel.timeRemaining)))s")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(timerColor)
                }
                ProgressView(value: viewModel.timeRemaining, total: viewModel.questionTime)
                    .tint(timerColor)
            }

            if let question = viewModel.currentQuestion {
                // Category and difficulty of this question
                Text("\(question.category.uppercased()) · \(question.difficulty.uppercased())")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                Text(question.question)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                // Speed bonus / time-up message (fixed height so nothing jumps)
                Text(feedbackText)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(viewModel.didTimeOut ? .red : .green)
                    .frame(height: 20)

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

    // Timer bar turns green, then amber, then red
    private var timerColor: Color {
        if viewModel.timeRemaining > 6 {
            return .green
        } else if viewModel.timeRemaining > 3 {
            return Color(red: 1.0, green: 0.75, blue: 0.0)   // amber
        } else {
            return .red
        }
    }

    private var feedbackText: String {
        if viewModel.didTimeOut {
            return "Time's up!"
        }
        if viewModel.selectedAnswer != nil && viewModel.lastSpeedBonus > 0 {
            return "Speed bonus +\(viewModel.lastSpeedBonus)"
        }
        return ""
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
                viewModel.reload()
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

            Button("Change category or difficulty") {
                viewModel.showSettings()
            }
            .font(.subheadline)
            .foregroundColor(.secondary)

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
