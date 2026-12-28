import Foundation

/// Machine translation sometimes damages amounts, above all with the units 만 or 万 (10,000)
/// and 억 or 億 (100,000,000). This checks that every number survived.
enum NumberGuard {
    private typealias Amount = KoreanNumberParser.Amount

    static func isSuspicious(source: String, in language: SourceLanguage, english: String) -> Bool {
        guard NumberNotation.isClear(source, in: language) else { return true }
        let expected = KoreanNumberParser.amounts(in: NumberNotation.korean(source, in: language))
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
        case .plain, .numberOrDate, .percent, .month, .day, .minute: [amount.value]
        }
    }

    private static func isPartOfDate(_ amount: Amount) -> Bool {
        switch amount.kind {
        case .year, .month, .day: true
        case .plain, .numberOrDate, .percent, .hour, .minute: false
        }
    }

    /// "12월" may become "December", "12.28" "December 28" or "12/28", and "12시" noon.
    private static func isInWords(_ amount: Amount, in translation: EnglishNumbers) -> Bool {
        switch amount.kind {
        case .month:
            return translation.namesMonth(Int(amount.value))
        case .hour:
            return translation.namesNoonOrMidnight && contains(12, in: readings(of: amount))
        case .numberOrDate(let day):
            return translation.namesDate(month: Int(amount.value), day: day)
        case .plain, .percent, .year, .day, .minute:
            return false
        }
    }

    /// "1인당" becomes "per person", "100% 환급" "full refund" and "10:00" "10 a.m.". That is
    /// fine as long as no other number took the place.
    private static func mayBeLeftOut(_ amount: Amount) -> Bool {
        switch amount.kind {
        case .plain, .year: amount.value == 1
        case .percent: amount.value == 100
        case .minute: amount.value == 0
        case .numberOrDate, .month, .day, .hour: false
        }
    }

    private static func contains(_ number: Double, in values: [Double]) -> Bool {
        values.contains { abs($0 - number) <= max(abs($0), abs(number)) * 1e-9 }
    }
}
