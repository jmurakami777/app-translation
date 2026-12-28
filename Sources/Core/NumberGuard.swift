import Foundation

/// Machine translation sometimes damages amounts, above all with the Korean units
/// 만 (10,000) and 억 (100,000,000). This checks that every number survived.
enum NumberGuard {
    private typealias Amount = KoreanNumberParser.Amount

    static func isSuspicious(korean: String, english: String) -> Bool {
        let expected = KoreanNumberParser.amounts(in: korean)
        guard !expected.isEmpty else { return false }

        let translation = EnglishNumbers(in: english)
        let withDateParts = translation.values + translation.dateParts
        let hasMonth = expected.contains { $0.kind == .month }
        let hasForeignNumber = translation.values.contains { number in
            !expected.contains { contains(number, in: readings(of: $0)) }
        }

        return expected.contains { amount in
            guard amount.isCertain else { return true }
            // Only a date may be found inside "12.28". Otherwise 5% would pass as "0.5%".
            let found = hasMonth && isPartOfDate(amount) ? withDateParts : translation.values
            if readings(of: amount).contains(where: { contains($0, in: found) }) { return false }
            if isInWords(amount, in: translation) { return false }
            return !mayBeLeftOut(amount) || hasForeignNumber
        }
    }

    /// "15시" may be written as 15:00 or 3 PM, and "26년" as 2026.
    private static func readings(of amount: Amount) -> [Double] {
        switch amount.kind {
        case .hour: [amount.value, amount.value + 12, amount.value - 12]
        case .year: [amount.value, amount.value + 2000, amount.value + 1900]
        case .plain, .percent, .month, .day, .minute: [amount.value]
        }
    }

    private static func isPartOfDate(_ amount: Amount) -> Bool {
        switch amount.kind {
        case .year, .month, .day: true
        case .plain, .percent, .hour, .minute: false
        }
    }

    /// "12월 28일" and "12.28" may become "December 28", and "12시" noon.
    private static func isInWords(_ amount: Amount, in translation: EnglishNumbers) -> Bool {
        switch amount.kind {
        case .month:
            return translation.namesMonth(Int(amount.value))
        case .hour:
            return translation.namesNoonOrMidnight && contains(12, in: readings(of: amount))
        case .plain:
            guard (1..<13).contains(amount.value) else { return false }
            let month = Int(amount.value)
            let fraction = amount.value - Double(month)
            return translation.namesMonth(month)
                && (contains(fraction * 100, in: translation.values) || contains(fraction * 10, in: translation.values))
        case .percent, .year, .day, .minute:
            return false
        }
    }

    /// "1인당" becomes "per person" and "10:00" becomes "10 a.m.". That is fine as long as no
    /// other number took the place.
    private static func mayBeLeftOut(_ amount: Amount) -> Bool {
        switch amount.kind {
        case .plain, .year, .month, .day: amount.value == 1
        case .minute: amount.value == 0
        case .percent, .hour: false
        }
    }

    private static func contains(_ number: Double, in values: [Double]) -> Bool {
        values.contains { abs($0 - number) <= max(abs($0), abs(number)) * 1e-9 }
    }
}
