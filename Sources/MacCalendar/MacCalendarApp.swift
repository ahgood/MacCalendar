import SwiftUI

@main
struct MacCalendarApp: App {
    @State private var clock = Clock()

    var body: some Scene {
        MenuBarExtra("Calendar", systemImage: "calendar") {
            CalendarPanel(clock: clock)
        }
        .menuBarExtraStyle(.window)
    }
}
