import Foundation

// Turns HTML entities like &quot; &#039; &amp; &eacute; into real characters.
extension String {
    var decodingHTMLEntities: String {
        guard contains("&") else { return self }

        var result = ""
        var current = startIndex

        while current < endIndex {
            let char = self[current]

            // An entity looks like &name; or &#123; or &#x1F;: find its closing ";"
            if char == "&",
               let semicolon = self[current...].firstIndex(of: ";"),
               distance(from: current, to: semicolon) <= 10 {

                let body = String(self[index(after: current)..<semicolon])

                if let decoded = Self.decodeEntity(body) {
                    result += decoded
                    current = index(after: semicolon)
                    continue
                }
            }

            // Not a known entity: keep the character as it is
            result.append(char)
            current = index(after: current)
        }

        return result
    }

    // Decodes one entity body (the part between & and ;)
    private static func decodeEntity(_ body: String) -> String? {
        // Numeric: #039 (decimal) or #x27 (hex)
        if body.hasPrefix("#") {
            let digits = body.dropFirst()
            let value: UInt32?

            if digits.hasPrefix("x") || digits.hasPrefix("X") {
                value = UInt32(digits.dropFirst(), radix: 16)
            } else {
                value = UInt32(digits, radix: 10)
            }

            guard let value, let scalar = Unicode.Scalar(value) else { return nil }
            return String(Character(scalar))
        }

        // Named: quot, amp, eacute, ...
        return namedEntities[body]
    }

    // The entities Open Trivia DB commonly uses. Unknown ones are left unchanged.
    private static let namedEntities: [String: String] = [
        // Basics
        "quot": "\"", "amp": "&", "apos": "'", "lt": "<", "gt": ">",
        "nbsp": "\u{00A0}", "shy": "", "lrm": "", "rlm": "",

        // Accented letters
        "Aacute": "Á", "aacute": "á", "Agrave": "À", "agrave": "à",
        "Acirc": "Â", "acirc": "â", "Auml": "Ä", "auml": "ä",
        "Aring": "Å", "aring": "å", "Atilde": "Ã", "atilde": "ã",
        "AElig": "Æ", "aelig": "æ", "Ccedil": "Ç", "ccedil": "ç",
        "Eacute": "É", "eacute": "é", "Egrave": "È", "egrave": "è",
        "Ecirc": "Ê", "ecirc": "ê", "Euml": "Ë", "euml": "ë",
        "Iacute": "Í", "iacute": "í", "Igrave": "Ì", "igrave": "ì",
        "Icirc": "Î", "icirc": "î", "Iuml": "Ï", "iuml": "ï",
        "Ntilde": "Ñ", "ntilde": "ñ",
        "Oacute": "Ó", "oacute": "ó", "Ograve": "Ò", "ograve": "ò",
        "Ocirc": "Ô", "ocirc": "ô", "Ouml": "Ö", "ouml": "ö",
        "Otilde": "Õ", "otilde": "õ", "Oslash": "Ø", "oslash": "ø",
        "Uacute": "Ú", "uacute": "ú", "Ugrave": "Ù", "ugrave": "ù",
        "Ucirc": "Û", "ucirc": "û", "Uuml": "Ü", "uuml": "ü",
        "Yacute": "Ý", "yacute": "ý", "yuml": "ÿ", "szlig": "ß",

        // Punctuation
        "ldquo": "“", "rdquo": "”", "lsquo": "‘", "rsquo": "’",
        "sbquo": "‚", "bdquo": "„", "ndash": "–", "mdash": "—",
        "hellip": "…", "bull": "•", "middot": "·", "laquo": "«",
        "raquo": "»", "iexcl": "¡", "iquest": "¿", "dagger": "†",

        // Symbols
        "deg": "°", "plusmn": "±", "times": "×", "divide": "÷",
        "micro": "µ", "para": "¶", "sect": "§", "copy": "©",
        "reg": "®", "trade": "™", "cent": "¢", "pound": "£",
        "euro": "€", "yen": "¥", "frac12": "½", "frac14": "¼",
        "frac34": "¾", "sup2": "²", "sup3": "³", "permil": "‰",

        // Maths and Greek
        "pi": "π", "Pi": "Π", "Delta": "Δ", "delta": "δ",
        "alpha": "α", "beta": "β", "gamma": "γ", "theta": "θ",
        "lambda": "λ", "mu": "μ", "Sigma": "Σ", "sigma": "σ",
        "Omega": "Ω", "omega": "ω", "infin": "∞", "ne": "≠",
        "le": "≤", "ge": "≥", "rarr": "→", "larr": "←"
    ]
}

// Cleans every text field of a question so the whole app only sees readable text.
// The correct and wrong answers are decoded the same way, so comparing them still works.
extension Question {
    func decodingEntities() -> Question {
        Question(
            category: category.decodingHTMLEntities,
            type: type,
            difficulty: difficulty,
            question: question.decodingHTMLEntities,
            correctAnswer: correctAnswer.decodingHTMLEntities,
            incorrectAnswers: incorrectAnswers.map { $0.decodingHTMLEntities }
        )
    }
}
