/// What the menu bar window shows. The calendar and About share one window, so only one is ever open.
public enum PanelContent: Sendable {
    case calendar, about
}

/// A click on the menu bar icon. Secondary is a right-click, or a left-click with Control held.
public enum StatusClick: Sendable {
    case primary, secondary
}

public enum WindowAction: Sendable {
    /// Let the click through, so SwiftUI opens or closes the window itself.
    case passThrough
    /// Swallow the click and toggle the window programmatically.
    case toggle
    /// Swallow the click and leave the window as it is.
    case keep
}

public struct ClickOutcome: Equatable, Sendable {
    public let show: PanelContent?
    public let window: WindowAction

    public var consumesEvent: Bool { window != .passThrough }
}

/// `shown` is nil when the window is closed.
public func route(_ click: StatusClick, shown: PanelContent?) -> ClickOutcome {
    switch (click, shown) {
    case (.primary, nil): ClickOutcome(show: .calendar, window: .passThrough)
    case (.primary, _?): ClickOutcome(show: nil, window: .passThrough)
    case (.secondary, nil): ClickOutcome(show: .about, window: .toggle)
    case (.secondary, .about): ClickOutcome(show: nil, window: .toggle)
    case (.secondary, .calendar): ClickOutcome(show: .about, window: .keep)
    }
}
