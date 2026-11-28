public enum PanelContent: Sendable {
    case calendar, about
}

public enum PanelWindow: Equatable, Sendable {
    case closed
    case open(PanelContent)
}

public enum StatusClick: Sendable {
    case primary, secondary
}

public enum WindowAction: Sendable {
    case passThrough
    case toggle
    case keep
}

public struct ClickOutcome: Equatable, Sendable {
    public let show: PanelContent?
    public let window: WindowAction

    public var consumesEvent: Bool { window != .passThrough }
}

public func route(_ click: StatusClick, window: PanelWindow) -> ClickOutcome {
    switch (click, window) {
    case (.primary, .closed): ClickOutcome(show: .calendar, window: .passThrough)
    case (.primary, .open): ClickOutcome(show: nil, window: .passThrough)
    case (.secondary, .closed): ClickOutcome(show: .about, window: .toggle)
    case (.secondary, .open(.about)): ClickOutcome(show: nil, window: .toggle)
    case (.secondary, .open(.calendar)): ClickOutcome(show: .about, window: .keep)
    }
}
