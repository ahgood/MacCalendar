import Foundation

public struct Day: Identifiable, Hashable, Sendable {
    public let date: Date
    public let number: Int
    public let isInDisplayedMonth: Bool
    public let isToday: Bool

    public var id: Date { date }
}

/// Six full weeks (42 days) covering the month that contains `month`, starting on
/// `calendar.firstWeekday`. A fixed row count keeps the panel height stable between months.
public func monthGrid(containing month: Date, today: Date, calendar: Calendar) -> [Day] {
    guard let first = calendar.dateInterval(of: .month, for: month)?.start else { return [] }
    let leading = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
    guard let gridStart = calendar.date(byAdding: .day, value: -leading, to: first) else { return [] }

    return (0..<42).compactMap { offset in
        guard let date = calendar.date(byAdding: .day, value: offset, to: gridStart) else { return nil }
        return Day(
            date: date,
            number: calendar.component(.day, from: date),
            isInDisplayedMonth: calendar.isDate(date, equalTo: first, toGranularity: .month),
            isToday: calendar.isDate(date, inSameDayAs: today)
        )
    }
}

/// Weekday column headers, rotated so the first entry matches `calendar.firstWeekday`.
public func weekdaySymbols(calendar: Calendar) -> [String] {
    let symbols = calendar.veryShortStandaloneWeekdaySymbols
    let start = calendar.firstWeekday - 1
    return Array(symbols[start...] + symbols[..<start])
}
