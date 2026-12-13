import Foundation

// Everything that can go wrong when fetching questions.
// LocalizedError gives each case a readable message for the error screen.
enum QuizServiceError: LocalizedError {
    case invalidURL
    case badStatus(Int)
    case rateLimited
    case apiError(Int)
    case noQuestions

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The quiz address is invalid."
        case .badStatus(let code):
            return "The quiz server returned an error (code \(code))."
        case .rateLimited:
            return "Too many requests. Wait a few seconds and try again."
        case .apiError(let code):
            return "The quiz server could not provide questions (code \(code))."
        case .noQuestions:
            return "No questions were returned. Try again."
        }
    }
}

// Talks to Open Trivia DB. Views never see URLs: they only call this service.
struct QuizService {
    func fetchQuestions(amount: Int = 10) async throws -> [Question] {
        guard let url = URL(string: "https://opentdb.com/api.php?amount=\(amount)&type=multiple") else {
            throw QuizServiceError.invalidURL
        }

        // Network failures (offline, timeout) are thrown by URLSession itself
        let (data, response) = try await URLSession.shared.data(from: url)

        if let http = response as? HTTPURLResponse {
            if http.statusCode == 429 {
                throw QuizServiceError.rateLimited
            }
            guard (200...299).contains(http.statusCode) else {
                throw QuizServiceError.badStatus(http.statusCode)
            }
        }

        let decoded = try JSONDecoder().decode(TriviaResponse.self, from: data)

        // response_code 0 = success, 5 = rate limited, anything else = problem
        switch decoded.responseCode {
        case 0:  break
        case 5:  throw QuizServiceError.rateLimited
        default: throw QuizServiceError.apiError(decoded.responseCode)
        }

        guard !decoded.results.isEmpty else {
            throw QuizServiceError.noQuestions
        }

        // Stretch goal: turn &quot; &#039; &amp; etc. into readable text
        return decoded.results.map { $0.decodingEntities() }
    }
}
