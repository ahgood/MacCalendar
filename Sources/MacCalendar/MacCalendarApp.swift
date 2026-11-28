import SwiftUI

@main
struct MacCalendarApp: App {
    @State private var clock = Clock()
    private let panel = PanelModel()
    private let clickRouter: StatusClickRouter

    init() {
        // SwiftUI autosaves the icon as Item-0. A registered default places a fresh install
        // rightmost, and a position the user drags to still wins.
        UserDefaults.standard.register(defaults: ["NSStatusItem Preferred Position Item-0": 1])
        clickRouter = StatusClickRouter(panel: panel)
    }

    var body: some Scene {
        MenuBarExtra("Calendar", systemImage: "calendar") {
            PanelRoot(clock: clock, panel: panel)
        }
        .menuBarExtraStyle(.window)
    }
}
