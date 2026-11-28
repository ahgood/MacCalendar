import Testing
@testable import CalendarCore

@Test func primaryClickOnClosedWindowOpensTheCalendarThroughSwiftUI() {
    let outcome = route(.primary, shown: nil)
    #expect(outcome == ClickOutcome(show: .calendar, window: .passThrough))
    #expect(!outcome.consumesEvent)
}

@Test(arguments: [PanelContent.calendar, .about])
func primaryClickOnOpenWindowLetsSwiftUICloseIt(shown: PanelContent) {
    let outcome = route(.primary, shown: shown)
    #expect(outcome == ClickOutcome(show: nil, window: .passThrough))
    #expect(!outcome.consumesEvent)
}

@Test func secondaryClickOnClosedWindowOpensAbout() {
    let outcome = route(.secondary, shown: nil)
    #expect(outcome == ClickOutcome(show: .about, window: .toggle))
    #expect(outcome.consumesEvent)
}

@Test func secondaryClickOnAboutClosesIt() {
    let outcome = route(.secondary, shown: .about)
    #expect(outcome == ClickOutcome(show: nil, window: .toggle))
    #expect(outcome.consumesEvent)
}

@Test func secondaryClickOnCalendarSwapsToAboutInPlace() {
    let outcome = route(.secondary, shown: .calendar)
    #expect(outcome == ClickOutcome(show: .about, window: .keep))
    #expect(outcome.consumesEvent)
}
