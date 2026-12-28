import Foundation

/// Machine translation sometimes damages amounts, above all with the Korean units
/// 만 (10,000) and 억 (100,000,000). This checks that every number survived.
enum NumberGuard {
    static func isSuspicious(korean: String, english: String) -> Bool {
        let expected = KoreanNumberParser.amounts(in: korean)
        guard !expected.isEmpty else { return false }

        let translation = EnglishNumbers(in: english)
        // Only a Korean date may be found inside "12.28". Otherwise 5% would pass as "0.5%".
        let hasDate = expected.contains { $0.kind == .month }
        let found = translation.values + (hasDate ? translation.dateParts : [])
        let hasForeignNumber = translation.values.contains { number in
            !expected.contains { contains(number, in: readings(of: $0)) }
        }

        return expected.contains { amount in
            guard amount.isCertain else { return true }
            if readings(of: amount).contains(where: { contains($0, in: found) }) { return false }
            if isInWords(amount, in: translation, found: found) { return false }
            // "1인당" becomes "per person": a missing 1 is normal, unless another number replaced it.
            return amount.value != 1 || amount.kind == .hour || hasForeignNumber
        }
    }

    /// "15시" may be written as 15:00 or 3 PM, and "26년" as 2026.
    private static func readings(of amount: KoreanNumberParser.Amount) -> [Double] {
        switch amount.kind {
        case .plain, .month: [amount.value]
        case .hour: [amount.value, amount.value + 12, amount.value - 12]
        case .year: [amount.value, amount.value + 2000, amount.value + 1900]
        }
    }

    /// "12월 28일" and "12.28" may become "December 28", and "12시" noon.
    private static func isInWords(
        _ amount: KoreanNumberParser.Amount, in translation: EnglishNumbers, found: [Double]
    ) -> Bool {
        switch amount.kind {
        case .year:
            return false
        case .hour:
            return translation.namesNoonOrMidnight && contains(12, in: readings(of: amount))
        case .month:
            return translation.namesMonth(Int(amount.value))
        case .plain:
            guard (1..<13).contains(amount.value) else { return false }
            let month = Int(amount.value)
            let day = (amount.value - Double(month)) * 100
            return translation.namesMonth(month) && (contains(day, in: found) || contains(day / 10, in: found))
        }
    }

    private static func contains(_ number: Double, in values: [Double]) -> Bool {
        values.contains { abs($0 - number) <= max(abs($0), abs(number)) * 1e-9 }
    }
}
