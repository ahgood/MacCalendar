import AppKit
import Observation

/// Publishes the current time once per minute, on the minute, and re-syncs whenever
/// the system clock, day, or time zone changes or the Mac wakes from sleep.
@Observable @MainActor
final class Clock {
    private(set) var now = Date()

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init() {
        let names: [Notification.Name] = [.NSSystemClockDidChange, .NSCalendarDayChanged, .NSSystemTimeZoneDidChange]
        for name in names {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.resync() }
            })
        }
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.resync() }
        })
        resync()
    }

    private func resync() {
        now = Date()
        timer?.invalidate()
        let nextMinute = Calendar.autoupdatingCurrent.nextDate(
            after: now, matching: DateComponents(second: 0), matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(60)
        let timer = Timer(fire: nextMinute, interval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.now = Date() }
        }
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}
