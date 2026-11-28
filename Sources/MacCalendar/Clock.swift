import AppKit
import Observation

@Observable @MainActor
final class Clock {
    private(set) var today = Date()

    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init() {
        let names: [Notification.Name] = [.NSSystemClockDidChange, .NSCalendarDayChanged, .NSSystemTimeZoneDidChange]
        for name in names {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.today = Date() }
            })
        }
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.today = Date() }
        })
    }
}
