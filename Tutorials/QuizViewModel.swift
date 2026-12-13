import Foundation
public import Combine

// The screens the quiz can be in
enum QuizViewState {
    case loading
    case loaded
    case finished         // all 10 questions answered
    case failed(String)   // holds the error message to show
}

// Holds all quiz state and logic so the view only displays it.
// @MainActor keeps every change on the main thread, which SwiftUI needs.
@MainActor
final class QuizViewModel: ObservableObject {
    // MARK: - Scoring rules
    private let basePoints = 10
    private let streakBonus = 5        // extra points per consecutive correct answer after the first
    private let maxBonusSteps = 5      // caps the bonus at +25
    private let wrongPenalty = 5
    private let feedbackDelay: UInt64 = 1_100_000_000   // 1.1 seconds, in nanoseconds

    // MARK: - Published state (the view redraws when these change)
    @Published var state: QuizViewState = .loading
    @Published var questions: [Question] = []
    @Published var currentIndex = 0
    @Published var score = 0
    @Published var streak = 0
    @Published var bestStreak = 0
    @Published var correctCount = 0
    // The 4 answers for the current question, shuffled once
    @Published var answers: [String] = []
    // The answer the player tapped (nil = not answered yet)
    @Published var selectedAnswer: String?
    // Goes up by 1 on every wrong answer; the view uses it to trigger the shake
    @Published var shakeTrigger = 0

    private let service: QuizService
    private var advanceTask: Task<Void, Never>?

    init(service: QuizService = QuizService()) {
        self.service = service
    }

    // The question currently on screen (nil if there are none)
    var currentQuestion: Question? {
        guard questions.indices.contains(currentIndex) else { return nil }
        return questions[currentIndex]
    }

    // MARK: - Loading
    // Fetch 10 questions: loading, then loaded or failed
    func load() async {
        state = .loading
        resetRound()

        do {
            questions = try await service.fetchQuestions(amount: 10)
            prepareAnswers()
            state = .loaded
        } catch {
            // The view going away cancels the task: that isn't a real error
            if Task.isCancelled { return }
            state = .failed(error.localizedDescription)
        }
    }

    // MARK: - Answering
    // Called when the player taps an answer button
    func answer(_ choice: String) {
        guard case .loaded = state,
              selectedAnswer == nil,
              let question = currentQuestion else { return }

        selectedAnswer = choice

        if choice == question.correctAnswer {
            // Correct: base points + bonus for consecutive correct answers
            streak += 1
            correctCount += 1
            bestStreak = max(bestStreak, streak)
            let bonusSteps = min(streak - 1, maxBonusSteps)
            score += basePoints + bonusSteps * streakBonus
        } else {
            // Wrong: small penalty, streak resets, view shakes the button
            streak = 0
            score = max(0, score - wrongPenalty)
            shakeTrigger += 1
        }

        // Advance after a short delay so the feedback stays visible
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            guard let delay = self?.feedbackDelay else { return }
            try? await Task.sleep(nanoseconds: delay)
            guard !Task.isCancelled else { return }
            self?.advance()
        }
    }

    // Move to the next question, or finish the round
    private func advance() {
        selectedAnswer = nil

        if currentIndex + 1 < questions.count {
            currentIndex += 1
            prepareAnswers()
        } else {
            state = .finished
        }
    }

    // Stops a pending "go to next question" when the player leaves the screen
    func cancelPendingAdvance() {
        advanceTask?.cancel()
        advanceTask = nil
    }

    // MARK: - Helpers
    // Combine correct + incorrect answers and shuffle them once per question
    private func prepareAnswers() {
        guard let question = currentQuestion else {
            answers = []
            return
        }
        answers = (question.incorrectAnswers + [question.correctAnswer]).shuffled()
    }

    // Start a round from zero
    private func resetRound() {
        cancelPendingAdvance()
        questions = []
        currentIndex = 0
        score = 0
        streak = 0
        bestStreak = 0
        correctCount = 0
        answers = []
        selectedAnswer = nil
    }
}
