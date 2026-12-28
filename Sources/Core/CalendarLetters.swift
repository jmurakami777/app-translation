/// Single letters that mean a weekday above a calendar and something else in other places.
struct CalendarLetters: Sendable {
    /// From Sunday to Saturday.
    private let week: [String]
    let units: [String: String]
    /// 一, 二, 三 and 四 also number the points of a list, so a Chinese calendar needs its weekend.
    /// 六 alone is enough, because Vision often overlooks 日.
    private let needsWeekend: Bool

    private static let english = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    /// "년 월 일" of a date picker already has two of the Korean letters.
    private static let weekdaysInACalendar = 4

    init(in language: SourceLanguage) {
        switch language {
        case .korean:
            week = "일월화수목금토".map { String($0) }
            needsWeekend = false
            units = ["년": "year", "월": "month", "일": "day", "시": "hour", "분": "min"]
        case .japanese:
            week = "日月火水木金土".map { String($0) }
            needsWeekend = false
            units = ["年": "year", "月": "month", "日": "day", "時": "hour", "分": "min"]
        case .simplifiedChinese, .traditionalChinese:
            week = "日一二三四五六".map { String($0) }
            needsWeekend = true
            units = [
                "年": "year", "月": "month", "日": "day", "分": "min",
                "时": "hour", "時": "hour", "点": "hour", "點": "hour",
            ]
        }
    }

    var weekdays: [String: String] {
        Dictionary(uniqueKeysWithValues: zip(week, Self.english))
    }

    func isCalendar(_ texts: [String]) -> Bool {
        let found = Set(texts).intersection(week)
        let hasWeekend = found.contains(week[0]) || found.contains(week[6])
        return found.count >= Self.weekdaysInACalendar && (hasWeekend || !needsWeekend)
    }

    func isKnown(_ letter: String) -> Bool { week.contains(letter) || units[letter] != nil }

    /// All seven days, although Vision took 一 for a dash or overlooked 二. The others must show
    /// whether the week starts on Sunday or on Monday.
    func week(with letters: [String], places: Int) -> [String]? {
        let found = letters.filter(week.contains)
        guard places == week.count, found.count >= Self.weekdaysInACalendar else { return nil }
        let orders = [week, Array(week.dropFirst()) + week.prefix(1)].filter { order in
            let days = found.compactMap { order.firstIndex(of: $0) }
            return zip(days, days.dropFirst()).allSatisfy { $0 < $1 }
        }
        return orders.count == 1 ? orders[0] : nil
    }
}
