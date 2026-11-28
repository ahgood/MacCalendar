import AppKit
import CalendarCore

/// MenuBarExtra has no API for a right-click, so a local event monitor sees clicks on the status
/// bar button before SwiftUI does and routes them between the calendar and About.
@MainActor
final class StatusClickRouter {
    private var monitor: Any?

    init(panel: PanelModel) {
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { event in
            let consumed = MainActor.assumeIsolated { Self.handle(event, panel: panel) }
            return consumed ? nil : event
        }
    }

    private static func handle(_ event: NSEvent, panel: PanelModel) -> Bool {
        guard let button = statusBarButton(in: event.window?.contentView?.superview) else { return false }
        let isSecondary = event.type == .rightMouseDown || event.modifierFlags.contains(.control)
        let outcome = route(isSecondary ? .secondary : .primary, window: panel.window)
        if let content = outcome.show { panel.content = content }
        if outcome.window == .toggle { button.performClick(nil) }
        return outcome.consumesEvent
    }

    private static func statusBarButton(in view: NSView?) -> NSStatusBarButton? {
        guard let view else { return nil }
        if let button = view as? NSStatusBarButton { return button }
        return view.subviews.lazy.compactMap { statusBarButton(in: $0) }.first
    }
}
