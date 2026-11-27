import Foundation
import Testing
@testable import CalendarCore

private func calendar(firstWeekday: Int, timeZone: String = "UTC") -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: "en_US")
    calendar.timeZone = TimeZone(identifier: timeZone)!
    calendar.firstWeekday = firstWeekday
    return calendar
}

private func date(_ year: Int, _ month: Int, _ day: Int, in calendar: Calendar) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
}

private func components(_ day: Day, _ calendar: Calendar) -> (Int, Int) {
    let c = calendar.dateComponents([.month, .day], from: day.date)
    return (c.month!, c.day!)
}

@Test func november2026SundayFirstHasNoLeadingDays() {
    let cal = calendar(firstWeekday: 1)
    let grid = monthGrid(containing: date(2026, 11, 15, in: cal), today: date(2026, 11, 27, in: cal), calendar: cal)

    #expect(grid.count == 42)
    #expect(components(grid[0], cal) == (11, 1))
    #expect(grid.prefix(30).allSatisfy { $0.isInDisplayedMonth })
    #expect(grid.dropFirst(30).allSatisfy { !$0.isInDisplayedMonth })
    #expect(components(grid[41], cal) == (12, 12))
}

@Test func november2026MondayFirstHasSixLeadingDays() {
    let cal = calendar(firstWeekday: 2)
    let grid = monthGrid(containing: date(2026, 11, 1, in: cal), today: date(2026, 11, 27, in: cal), calendar: cal)

    #expect(grid.count == 42)
    #expect(grid.prefix(6).map { components($0, cal).1 } == [26, 27, 28, 29, 30, 31])
    #expect(grid.prefix(6).allSatisfy { !$0.isInDisplayedMonth })
    #expect(components(grid[6], cal) == (11, 1))
}

@Test func february2026FillsFourWeeksAndIsPaddedToSix() {
    let cal = calendar(firstWeekday: 1)
    let grid = monthGrid(containing: date(2026, 2, 10, in: cal), today: date(2026, 11, 27, in: cal), calendar: cal)

    #expect(grid.count == 42)
    #expect(grid.filter(\.isInDisplayedMonth).count == 28)
    #expect(components(grid[0], cal) == (2, 1))
    #expect(components(grid[28], cal) == (3, 1))
}

@Test func february2028LeapYearHas29Days() {
    let cal = calendar(firstWeekday: 1)
    let grid = monthGrid(containing: date(2028, 2, 1, in: cal), today: date(2028, 2, 1, in: cal), calendar: cal)

    let inMonth = grid.filter(\.isInDisplayedMonth)
    #expect(inMonth.count == 29)
    #expect(inMonth.last?.number == 29)
}

@Test func todayIsMarkedOnceOnlyWhenVisible() {
    let cal = calendar(firstWeekday: 1)
    let today = date(2026, 11, 27, in: cal)

    let current = monthGrid(containing: today, today: today, calendar: cal)
    #expect(current.filter(\.isToday).map(\.number) == [27])

    let farAway = monthGrid(containing: date(2026, 6, 1, in: cal), today: today, calendar: cal)
    #expect(farAway.allSatisfy { !$0.isToday })
}

@Test(arguments: [(2026, 11), (2026, 3)])
func daysStayConsecutiveAcrossDaylightSavingChange(year: Int, month: Int) {
    let cal = calendar(firstWeekday: 1, timeZone: "America/Toronto")
    let grid = monthGrid(containing: date(year, month, 1, in: cal), today: .now, calendar: cal)

    for (previous, next) in zip(grid, grid.dropFirst()) {
        #expect(cal.dateComponents([.day], from: previous.date, to: next.date).day == 1)
    }
}

@Test func weekdayHeaderFollowsFirstWeekday() {
    #expect(weekdaySymbols(calendar: calendar(firstWeekday: 1)) == ["S", "M", "T", "W", "T", "F", "S"])
    #expect(weekdaySymbols(calendar: calendar(firstWeekday: 2)) == ["M", "T", "W", "T", "F", "S", "S"])
}
