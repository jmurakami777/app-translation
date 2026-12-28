import Foundation

/// A regular expression that is part of the program, so a mistake in it is a programming error.
struct TextPattern: Sendable {
    struct Match {
        let range: NSRange
        let text: String
        /// The text of each capture group, nil where a group took no part in the match.
        let groups: [String?]
    }

    private let regex: NSRegularExpression

    init(_ pattern: String) {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            preconditionFailure("Invalid pattern: \(pattern)")
        }
        self.regex = regex
    }

    func matches(in text: String) -> [Match] {
        let source = NSString(string: text)
        return regex.matches(in: text, range: NSRange(location: 0, length: source.length)).map { result in
            let groups = (1..<result.numberOfRanges).map { index -> String? in
                let range = result.range(at: index)
                return range.location == NSNotFound ? nil : source.substring(with: range)
            }
            return Match(range: result.range, text: source.substring(with: result.range), groups: groups)
        }
    }

    func replacing(in text: String, with replacement: (Match) -> String) -> String {
        let source = NSString(string: text)
        var result = ""
        var position = 0
        for match in matches(in: text) {
            result += source.substring(
                with: NSRange(location: position, length: match.range.location - position)
            )
            result += replacement(match)
            position = match.range.location + match.range.length
        }
        return result + source.substring(from: position)
    }
}

extension TextPattern {
    /// "2026.12.28", "26-12-28" or "2026/ 12/ 28": year, month and day.
    static let date = TextPattern(
        "(?<![0-9])([0-9]{4}|[0-9]{2})[./-]\\s?([0-9]{1,2})[./-]\\s?([0-9]{1,2})(?![0-9])"
    )
}
