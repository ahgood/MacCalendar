import AppKit
import CalendarCore
import ServiceManagement
import SwiftUI

struct AboutPanel: View {
    private let about = AboutInfo(info: Bundle.main.infoDictionary ?? [:], timeZone: .autoupdatingCurrent)

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("MacCalendar")
                    .font(.system(size: 13, weight: .semibold))
                Group {
                    if let version = about.versionText { Text(version) }
                    if let release = about.releaseText { Text(release) }
                }
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)

            MenuDivider()
            MenuRow(title: "View on GitHub") {
                NSWorkspace.shared.open(AboutInfo.gitHubURL)
                dismiss()
            }
            MenuDivider()
            LaunchAtLoginRow()
            MenuDivider()
            MenuRow(title: "Quit") { NSApplication.shared.terminate(nil) }
        }
        .padding(6)
        .frame(minWidth: 200, alignment: .leading)
        .fixedSize()
    }
}

private struct MenuDivider: View {
    var body: some View {
        Divider()
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
    }
}

private struct LaunchAtLoginRow: View {
    @State private var isOn = false

    var body: some View {
        Toggle("Launch at login", isOn: Binding(get: { isOn }, set: { setLaunchAtLogin($0) }))
            .toggleStyle(.checkbox)
            .font(.system(size: 13))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .onAppear { isOn = SMAppService.mainApp.status == .enabled }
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
        isOn = service.status == .enabled
    }
}

private struct MenuRow: View {
    let title: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(isHovered ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(isHovered ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.clear),
                            in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
