import AppKit
import CalendarCore
import ServiceManagement
import SwiftUI

struct CalendarPanel: View {
    /// Matches the Notification Center column so the popup reads as part of the same system UI.
    static let panelWidth: CGFloat = 344

    let clock: Clock

    @State private var displayedMonth = Date()
    @State private var eventMonitor = PanelEventMonitor()
    @Environment(\.dismiss) private var dismiss

    private let calendar = Calendar.autoupdatingCurrent

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button(action: showToday) {
                Text(clock.today, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Go to today")

            HStack {
                Text(displayedMonth, format: .dateTime.month(.wide).year())
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                ChevronButton(systemName: "chevron.up", help: "Previous month") { shiftMonth(by: -1) }
                ChevronButton(systemName: "chevron.down", help: "Next month") { shiftMonth(by: 1) }
            }

            MonthGridView(
                days: monthGrid(containing: displayedMonth, today: clock.today, calendar: calendar),
                weekdays: weekdaySymbols(calendar: calendar)
            )

            Divider()

            PanelFooter(showToday: showToday)
        }
        .padding(16)
        .frame(width: Self.panelWidth)
        .onAppear {
            displayedMonth = clock.today
            eventMonitor.start(onStep: { shiftMonth(by: $0) }, onEscape: { dismiss() })
        }
        .onDisappear { eventMonitor.stop() }
    }

    private func showToday() {
        withAnimation(.snappy) { displayedMonth = clock.today }
    }

    private func shiftMonth(by months: Int) {
        guard let month = calendar.date(byAdding: .month, value: months, to: displayedMonth) else { return }
        withAnimation(.snappy) { displayedMonth = month }
    }
}

private struct MonthGridView: View {
    let days: [Day]
    let weekdays: [String]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(Array(weekdays.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(height: 24)
            }
            ForEach(days) { DayCell(day: $0) }
        }
    }
}

private struct DayCell: View {
    let day: Day

    @State private var isHovered = false

    var body: some View {
        Text(day.number, format: .number)
            .font(.system(size: 13, weight: day.isToday ? .semibold : .regular))
            .monospacedDigit()
            .foregroundStyle(foreground)
            .frame(width: 34, height: 34)
            .background {
                if day.isToday {
                    Circle().fill(Color.accentColor)
                } else if isHovered {
                    Circle().fill(.quaternary)
                }
            }
            .contentShape(Circle())
            .onHover { isHovered = $0 }
            .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).month(.wide).day().year()))
            .accessibilityValue(day.isToday ? Text("Today") : Text(""))
    }

    private var foreground: AnyShapeStyle {
        if day.isToday { return AnyShapeStyle(.white) }
        return day.isInDisplayedMonth ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary)
    }
}

private struct ChevronButton: View {
    let systemName: String
    let help: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .semibold))
                .frame(width: 28, height: 28)
                .background(isHovered ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct PanelFooter: View {
    let showToday: () -> Void

    @State private var launchAtLogin = false

    var body: some View {
        HStack {
            Button("Today", action: showToday)
            Spacer()
            Toggle("Launch at login", isOn: Binding(get: { launchAtLogin }, set: { setLaunchAtLogin($0) }))
                .toggleStyle(.checkbox)
            Button("Quit") { NSApp.terminate(nil) }
        }
        .controlSize(.small)
        .onAppear { launchAtLogin = SMAppService.mainApp.status == .enabled }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        let service = SMAppService.mainApp
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            NSLog("Launch at login change failed: \(error)")
        }
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        launchAtLogin = service.status == .enabled
    }
}

/// While the panel is open: Esc closes it (MenuBarExtra windows ignore Esc on their own), and
/// scroll-wheel or trackpad scrolling steps the month as on Windows, where scrolling down moves
/// to the next month. One step per trackpad gesture; momentum is ignored.
@MainActor
private final class PanelEventMonitor {
    private static let escapeKeyCode: UInt16 = 53

    private var monitor: Any?
    private var accumulated: CGFloat = 0
    private var steppedThisGesture = false

    func start(onStep: @escaping @MainActor (Int) -> Void, onEscape: @escaping @MainActor () -> Void) {
        stop()
        accumulated = 0
        steppedThisGesture = false
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel, .keyDown]) { [weak self] event in
            if event.type == .keyDown {
                guard event.keyCode == Self.escapeKeyCode else { return event }
                MainActor.assumeIsolated { onEscape() }
                return nil
            }
            MainActor.assumeIsolated { self?.handle(event, onStep: onStep) }
            return event
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func handle(_ event: NSEvent, onStep: (Int) -> Void) {
        guard event.momentumPhase.isEmpty else { return }
        if event.phase.contains(.began) {
            accumulated = 0
            steppedThisGesture = false
        }
        // Undo natural scrolling so "down" means the same physical direction for every user.
        let physicalDelta = event.isDirectionInvertedFromDevice ? -event.scrollingDeltaY : event.scrollingDeltaY

        if !event.hasPreciseScrollingDeltas {
            if physicalDelta != 0 { onStep(physicalDelta < 0 ? 1 : -1) }
            return
        }
        // Smooth-scroll mice and utilities send precise deltas with no phase, so no .began ever
        // arrives to clear the lock. Only real gestures take or respect it.
        let inGesture = !event.phase.isEmpty
        guard !(inGesture && steppedThisGesture) else { return }
        accumulated += physicalDelta
        guard abs(accumulated) >= 24 else { return }
        onStep(accumulated < 0 ? 1 : -1)
        accumulated = 0
        steppedThisGesture = inGesture
    }
}
