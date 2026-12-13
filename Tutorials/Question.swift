import Foundation

// Matches the Open Trivia DB response:
// { "response_code": 0, "results": [ { ... }, ... ] }
struct TriviaResponse: Codable {
    let responseCode: Int
    let results: [Question]

    // Map JSON snake_case to Swift camelCase
    enum CodingKeys: String, CodingKey {
        case responseCode = "response_code"
        case results
    }
}

// One trivia question
struct Question: Codable, Identifiable {
    let category: String
    let type: String
    let difficulty: String
    let question: String
    let correctAnswer: String
    let incorrectAnswers: [String]

    // Identifiable so views can use it in ForEach. Not part of the JSON.
    var id: String { question }

    enum CodingKeys: String, CodingKey {
        case category, type, difficulty, question
        case correctAnswer = "correct_answer"
        case incorrectAnswers = "incorrect_answers"
    }
}

// Sample data for SwiftUI previews and quick tests
extension Question {
    static let sample = Question(
        category: "Geography",
        type: "multiple",
        difficulty: "easy",
        question: "What is the capital of France?",
        correctAnswer: "Paris",
        incorrectAnswers: ["London", "Berlin", "Madrid"]
    )
}
