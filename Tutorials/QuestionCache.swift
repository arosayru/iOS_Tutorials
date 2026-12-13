import Foundation

// Saves the last successful batch of questions on the device (UserDefaults)
// so the player can still play when the network is down.
struct QuestionCache {
    private let key = "cachedQuestions"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // Overwrites the saved questions with the newest successful fetch
    func save(_ questions: [Question]) {
        guard !questions.isEmpty,
              let data = try? JSONEncoder().encode(questions) else { return }
        defaults.set(data, forKey: key)
    }

    // Returns the saved questions, or an empty array if nothing is saved
    func load() -> [Question] {
        guard let data = defaults.data(forKey: key),
              let questions = try? JSONDecoder().decode([Question].self, from: data) else {
            return []
        }
        return questions
    }

    var hasQuestions: Bool {
        !load().isEmpty
    }
}
