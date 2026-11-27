// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MacCalendar",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "CalendarCore"),
        .executableTarget(name: "MacCalendar", dependencies: ["CalendarCore"]),
        .testTarget(name: "CalendarCoreTests", dependencies: ["CalendarCore"]),
    ]
)
