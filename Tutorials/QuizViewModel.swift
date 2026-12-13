import Foundation
public import Combine

// The three screens the quiz can be in while loading data
enum QuizViewState {
    case loading
    case loaded
    case failed(String)   // holds the error message to show
}

// Holds all quiz state and logic so the view only displays it.
// @MainActor keeps every change on the main thread, which SwiftUI needs.
@MainActor
final class QuizViewModel: ObservableObject {
    // MARK: - Published state (the view redraws when these change)
    @Published var state: QuizViewState = .loading
    @Published var questions: [Question] = []
    @Published var currentIndex = 0
    @Published var score = 0
    @Published var streak = 0

    private let service: QuizService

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
            state = .loaded
        } catch {
            // The view going away cancels the task: that isn't a real error
            if Task.isCancelled { return }
            state = .failed(error.localizedDescription)
        }
    }

    // Start a round from zero
    private func resetRound() {
        questions = []
        currentIndex = 0
        score = 0
        streak = 0
    }
}
