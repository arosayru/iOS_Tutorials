import Foundation

// Everything that can go wrong when fetching questions.
// LocalizedError gives each case a readable message for the error screen.
enum QuizServiceError: LocalizedError {
    case invalidURL
    case badStatus(Int)
    case rateLimited
    case notEnoughQuestions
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
        case .notEnoughQuestions:
            return "Not enough questions for that category and difficulty. Try different settings."
        case .apiError(let code):
            return "The quiz server could not provide questions (code \(code))."
        case .noQuestions:
            return "No questions were returned. Try again."
        }
    }
}

// Talks to Open Trivia DB. Views never see URLs: they only call this service.
struct QuizService {
    func fetchQuestions(amount: Int = 10,
                        category: QuizCategory = .any,
                        difficulty: QuizDifficulty = .any) async throws -> [Question] {

        // Build the URL with only the options the player chose
        var items = [
            URLQueryItem(name: "amount", value: "\(amount)"),
            URLQueryItem(name: "type", value: "multiple")
        ]
        if category.id != 0 {
            items.append(URLQueryItem(name: "category", value: "\(category.id)"))
        }
        if let level = difficulty.apiValue {
            items.append(URLQueryItem(name: "difficulty", value: level))
        }

        var components = URLComponents(string: "https://opentdb.com/api.php")
        components?.queryItems = items

        guard let url = components?.url else {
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

        // response_code: 0 = success, 1 = not enough questions, 5 = rate limited
        switch decoded.responseCode {
        case 0:  break
        case 1:  throw QuizServiceError.notEnoughQuestions
        case 5:  throw QuizServiceError.rateLimited
        default: throw QuizServiceError.apiError(decoded.responseCode)
        }

        guard !decoded.results.isEmpty else {
            throw QuizServiceError.noQuestions
        }

        // Turn &quot; &#039; &amp; etc. into readable text
        return decoded.results.map { $0.decodingEntities() }
    }
}
