public enum PanelContent: Sendable {
    case calendar, about
}

public enum PanelWindow: Equatable, Sendable {
    case closed
    case open(PanelContent)
}

/// What a right-click or Control-click on the menu bar icon does to the window. Either way the
/// click is consumed; a plain click always goes to SwiftUI.
public enum SecondaryClickAction: Equatable, Sendable {
    /// Open the window on About, or close it when About is showing.
    case toggleWindow
    /// The calendar is showing, so About replaces it in the open window.
    case keepWindow
}

/// The calendar and About share one window, so only one is ever open. Every close leaves the
/// calendar waiting, because an Accessibility press opens the window without a click to route.
public struct PanelState: Equatable, Sendable {
    public private(set) var content = PanelContent.calendar
    public private(set) var isOpen = false

    public init() {}

    public var window: PanelWindow { isOpen ? .open(content) : .closed }

    public mutating func secondaryClick() -> SecondaryClickAction {
        switch window {
        case .open(.calendar):
            content = .about
            return .keepWindow
        case .closed:
            content = .about
            return .toggleWindow
        case .open(.about):
            return .toggleWindow
        }
    }

    public mutating func opened() {
        isOpen = true
    }

    public mutating func closed() {
        isOpen = false
        content = .calendar
    }
}
