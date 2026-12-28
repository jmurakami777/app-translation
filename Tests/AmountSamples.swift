import Foundation

/// Gives the same numbers in every run.
struct SeededRandom: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state ^ (state >> 33)
    }
}

/// A random amount and one of the ways to write it: "1,234,500", "1억 2,345만" or "1억2천3백만".
struct AmountSample {
    let text: String
    let value: Int
    /// "12억 5,000" may mean 5,000 or 5,000만, so the reader has to refuse it.
    let isDoubtful: Bool

    private static let units = [("조", 1_000_000_000_000), ("억", 100_000_000), ("만", 10_000), ("", 1)]

    init(using random: inout SeededRandom) {
        var parts: [(count: Int, name: String, size: Int)] = []
        while parts.isEmpty {
            for (name, size) in Self.units {
                let count = Self.count(using: &random) % (name == "조" ? 1_000 : 10_000)
                if count > 0 { parts.append((count, name, size)) }
            }
        }
        let total = parts.map { $0.count * $0.size }.reduce(0, +)
        let style = Int.random(in: 0..<3, using: &random)
        let separator = Bool.random(using: &random) ? " " : ""

        var pieces: [String] = []
        for (index, part) in parts.enumerated() {
            let count = style == 1
                ? Self.grouped(part.count)
                : Self.spelled(part.count, isFirst: index == 0, using: &random)
            pieces.append(count + part.name)
        }
        value = total
        text = style == 0 ? Self.grouped(total) : pieces.joined(separator: separator)
        isDoubtful = style != 0 && parts.count > 1
            && parts[parts.count - 1].size == 1 && parts[parts.count - 2].size >= 100_000_000
    }

    /// Often round and often zero, like real prices.
    private static func count(using random: inout SeededRandom) -> Int {
        switch Int.random(in: 0..<20, using: &random) {
        case 0..<7: 0
        case 7..<12: Int.random(in: 1..<10, using: &random) * [1, 10, 100, 1_000].randomElement(using: &random)!
        default: Int.random(in: 1..<10_000, using: &random)
        }
    }

    static func grouped(_ number: Int) -> String {
        number.formatted(.number.locale(Locale(identifier: "en_US")))
    }

    private static func spelled(_ number: Int, isFirst: Bool, using random: inout SeededRandom) -> String {
        var rest = number
        var result = ""
        for (name, size) in [("천", 1_000), ("백", 100), ("십", 10)] {
            let digit = rest / size
            rest %= size
            guard digit > 0 else { continue }
            let mayDropOne = digit == 1 && (!isFirst || !result.isEmpty) && Bool.random(using: &random)
            result += (mayDropOne ? "" : String(digit)) + name
        }
        return rest > 0 ? result + String(rest) : result
    }
}
