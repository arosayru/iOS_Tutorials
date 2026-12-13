import Foundation
public import Combine

// The screens the quiz can be in
enum QuizViewState {
    case setup            // choose category + difficulty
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
    private let maxBonusSteps = 5      // caps the streak bonus at +25
    private let maxSpeedBonus = 5      // bonus for answering quickly
    private let wrongPenalty = 5
    private let feedbackDelay: UInt64 = 1_100_000_000   // 1.1 seconds, in nanoseconds

    // Seconds allowed per question (the view reads this for its bar)
    let questionTime: Double = 10

    // MARK: - Published state (the view redraws when these change)
    @Published var state: QuizViewState = .setup
    @Published var questions: [Question] = []
    @Published var currentIndex = 0
    @Published var score = 0
    @Published var streak = 0
    @Published var bestStreak = 0
    @Published var correctCount = 0
    // The 4 answers for the current question, shuffled once
    @Published var answers: [String] = []
    // The answer the player tapped (nil = not answered yet, "" = time ran out)
    @Published var selectedAnswer: String?
    // Goes up by 1 on every wrong answer; the view uses it to trigger the shake
    @Published var shakeTrigger = 0
    // Saved questions available after a failed fetch
    @Published var hasCachedQuestions = false
    // True while playing with saved questions
    @Published var isUsingCache = false
    // Per-question timer
    @Published var timeRemaining: Double = 10
    @Published var didTimeOut = false
    @Published var lastSpeedBonus = 0
    // Stretch goal: the options chosen on the setup screen
    @Published var category: QuizCategory = .any
    @Published var difficulty: QuizDifficulty = .any

    private let service: QuizService
    private let cache: QuestionCache
    private var loadTask: Task<Void, Never>?
    private var advanceTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?
    private var questionDeadline = Date()

    init(service: QuizService = QuizService(), cache: QuestionCache = QuestionCache()) {
        self.service = service
        self.cache = cache
    }

    // The question currently on screen (nil if there are none)
    var currentQuestion: Question? {
        guard questions.indices.contains(currentIndex) else { return nil }
        return questions[currentIndex]
    }

    // MARK: - Starting a round
    // Called by the Start button on the setup screen
    func start(category: QuizCategory, difficulty: QuizDifficulty) {
        self.category = category
        self.difficulty = difficulty
        reload()
    }

    // Fetch again with the same options (Retry and Play Again)
    func reload() {
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            await self?.load()
        }
    }

    // Go back to the setup screen
    func showSettings() {
        stopActivity()
        resetRound()
        isUsingCache = false
        state = .setup
    }

    // MARK: - Loading
    // Fetch 10 questions: loading, then loaded or failed
    private func load() async {
        state = .loading
        resetRound()
        isUsingCache = false

        do {
            let fetched = try await service.fetchQuestions(amount: 10,
                                                           category: category,
                                                           difficulty: difficulty)
            guard !Task.isCancelled else { return }

            questions = fetched
            cache.save(fetched)        // remember this batch
            prepareAnswers()
            state = .loaded
            startTimer()
        } catch {
            // Leaving the screen cancels the task: that isn't a real error
            if Task.isCancelled { return }
            hasCachedQuestions = cache.hasQuestions
            state = .failed(error.localizedDescription)
        }
    }

    // Play with the last saved questions instead of the network
    func playWithCachedQuestions() {
        let saved = cache.load()
        guard !saved.isEmpty else { return }

        resetRound()
        questions = saved.shuffled()
        isUsingCache = true
        prepareAnswers()
        state = .loaded
        startTimer()
    }

    // MARK: - Answering
    // Called when the player taps an answer button
    func answer(_ choice: String) {
        guard case .loaded = state,
              selectedAnswer == nil,
              let question = currentQuestion else { return }

        // Freeze the clock and note how much time was left
        timeRemaining = max(0, questionDeadline.timeIntervalSinceNow)
        stopTimer()
        selectedAnswer = choice

        if choice == question.correctAnswer {
            // Correct: base points + streak bonus + speed bonus
            streak += 1
            correctCount += 1
            bestStreak = max(bestStreak, streak)
            let bonusSteps = min(streak - 1, maxBonusSteps)
            let speed = speedBonus()
            lastSpeedBonus = speed
            score += basePoints + bonusSteps * streakBonus + speed
        } else {
            // Wrong: small penalty, streak resets, view shakes the button
            streak = 0
            score = max(0, score - wrongPenalty)
            shakeTrigger += 1
        }

        scheduleAdvance()
    }

    // +5 for a near-instant answer, fading to 0 as time runs out
    private func speedBonus() -> Int {
        min(maxSpeedBonus, Int(ceil(timeRemaining)) / 2)
    }

    // Advance after a short delay so the feedback stays visible
    private func scheduleAdvance() {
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
        didTimeOut = false
        lastSpeedBonus = 0

        if currentIndex + 1 < questions.count {
            currentIndex += 1
            prepareAnswers()
            startTimer()
        } else {
            state = .finished
        }
    }

    // MARK: - Question timer
    // Counts down from questionTime using a deadline, so it stays accurate
    private func startTimer() {
        timerTask?.cancel()
        timeRemaining = questionTime
        questionDeadline = Date().addingTimeInterval(questionTime)

        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)   // 0.1 seconds
                guard !Task.isCancelled, let self else { return }
                self.tick()
            }
        }
    }

    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    private func tick() {
        guard case .loaded = state, selectedAnswer == nil else { return }

        timeRemaining = max(0, questionDeadline.timeIntervalSinceNow)
        if timeRemaining <= 0 {
            timeUp()
        }
    }

    // Time ran out: counts as a wrong answer. The correct answer is revealed.
    private func timeUp() {
        stopTimer()
        didTimeOut = true
        selectedAnswer = ""   // matches no answer button, so only the correct one turns green
        streak = 0
        score = max(0, score - wrongPenalty)
        scheduleAdvance()
    }

    // MARK: - Stopping work
    // Stops the pending "next question" and the timer (used when a round is reset)
    private func cancelGameActivity() {
        advanceTask?.cancel()
        advanceTask = nil
        stopTimer()
    }

    // Stops everything, including a fetch in progress (used when the player leaves)
    func stopActivity() {
        loadTask?.cancel()
        loadTask = nil
        cancelGameActivity()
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
        cancelGameActivity()
        questions = []
        currentIndex = 0
        score = 0
        streak = 0
        bestStreak = 0
        correctCount = 0
        answers = []
        selectedAnswer = nil
        didTimeOut = false
        lastSpeedBonus = 0
        timeRemaining = questionTime
    }
}
