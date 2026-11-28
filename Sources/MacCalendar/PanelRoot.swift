import AppKit
import CalendarCore
import Observation
import SwiftUI

@Observable @MainActor
final class PanelModel {
    var content = PanelContent.calendar
    private(set) var isOpen = false

    var window: PanelWindow { isOpen ? .open(content) : .closed }

    func didOpen() { isOpen = true }

    /// An Accessibility press opens the window without a click the router sees, so every close
    /// leaves the calendar waiting.
    func didClose() {
        isOpen = false
        content = .calendar
    }
}

struct PanelRoot: View {
    let clock: Clock
    let panel: PanelModel

    @State private var escapeMonitor = EscapeMonitor()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // A ZStack, not a Group, so these modifiers attach once to the window's content and do not
        // fire again when the content swaps in place.
        ZStack {
            switch panel.content {
            case .calendar: CalendarPanel(clock: clock)
            case .about: AboutPanel()
            }
        }
        .onAppear {
            panel.didOpen()
            escapeMonitor.start { dismiss() }
        }
        .onDisappear {
            panel.didClose()
            escapeMonitor.stop()
        }
    }
}

/// MenuBarExtra windows ignore Esc on their own.
@MainActor
private final class EscapeMonitor {
    private static let escapeKeyCode: UInt16 = 53

    private var monitor: Any?

    func start(onEscape: @escaping @MainActor () -> Void) {
        stop()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.keyCode == Self.escapeKeyCode else { return event }
            MainActor.assumeIsolated { onEscape() }
            return nil
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}
