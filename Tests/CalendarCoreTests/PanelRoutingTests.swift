import Testing
@testable import CalendarCore

@Test func secondaryClickOnClosedWindowOpensAbout() {
    var state = PanelState()
    #expect(state.secondaryClick() == .toggleWindow)
    state.opened()
    #expect(state.window == .open(.about))
}

@Test func secondaryClickOnAboutClosesIt() {
    var state = PanelState()
    _ = state.secondaryClick()
    state.opened()
    #expect(state.secondaryClick() == .toggleWindow)
    state.closed()
    #expect(state.window == .closed)
}

@Test func secondaryClickOnCalendarSwapsToAboutInPlace() {
    var state = PanelState()
    state.opened()
    #expect(state.secondaryClick() == .keepWindow)
    #expect(state.window == .open(.about))
}

@Test func reopeningWithoutAClickShowsTheCalendarAfterAbout() {
    var state = PanelState()
    _ = state.secondaryClick()
    state.opened()
    state.closed()
    state.opened()
    #expect(state.window == .open(.calendar))
}

@Test func onlyOneContentIsEverOpen() {
    var state = PanelState()
    state.opened()
    _ = state.secondaryClick()
    #expect(state.window == .open(.about))
    _ = state.secondaryClick()
    state.closed()
    #expect(state.window == .closed)
}
