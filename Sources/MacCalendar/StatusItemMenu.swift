import AppKit

struct AboutInfo {
    static let gitHubURL = URL(string: "https://github.com/ahgood/mac-calendar")!

    let version: String?
    let build: String?
    let releaseDate: Date?

    init(bundle: Bundle) {
        let info = bundle.infoDictionary ?? [:]
        version = info["CFBundleShortVersionString"] as? String
        build = info["CFBundleVersion"] as? String
        // Midnight in the current time zone, so the formatted date never lands on the day before.
        releaseDate = (info["MCReleaseDate"] as? String).flatMap {
            try? Date($0, strategy: Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
        }
    }
}

/// MenuBarExtra has no API for a right-click menu, so a local event monitor catches the click on
/// the status bar button before SwiftUI does.
@MainActor
final class StatusItemMenu: NSObject {
    private static let appName = "MacCalendar"

    private let menu = NSMenu()
    private var monitor: Any?

    init(about: AboutInfo) {
        super.init()
        buildMenu(about)
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .leftMouseDown]) { [weak self] event in
            let shown = MainActor.assumeIsolated { self?.popUpIfStatusItemClick(event) ?? false }
            return shown ? nil : event
        }
    }

    private func buildMenu(_ about: AboutInfo) {
        menu.autoenablesItems = false
        addInfo(Self.appName)
        if let version = about.version {
            addInfo(about.build.map { "Version \(version) (\($0))" } ?? "Version \(version)")
        }
        if let date = about.releaseDate {
            addInfo("Released \(date.formatted(.dateTime.year().month(.wide).day()))")
        }
        menu.addItem(.separator())
        let gitHub = menu.addItem(withTitle: "View on GitHub", action: #selector(openGitHub), keyEquivalent: "")
        gitHub.target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit \(Self.appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    private func addInfo(_ title: String) {
        menu.addItem(withTitle: title, action: nil, keyEquivalent: "").isEnabled = false
    }

    private func popUpIfStatusItemClick(_ event: NSEvent) -> Bool {
        let isSecondaryClick = event.type == .rightMouseDown || event.modifierFlags.contains(.control)
        guard isSecondaryClick, let button = statusBarButton(in: event.window?.contentView?.superview) else { return false }
        button.highlight(true)
        defer { button.highlight(false) }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 5), in: button)
        return true
    }

    private func statusBarButton(in view: NSView?) -> NSStatusBarButton? {
        guard let view else { return nil }
        if let button = view as? NSStatusBarButton { return button }
        return view.subviews.lazy.compactMap { self.statusBarButton(in: $0) }.first
    }

    @objc private func openGitHub() {
        NSWorkspace.shared.open(AboutInfo.gitHubURL)
    }
}
