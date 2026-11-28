// swift-tools-version: 6.2
import PackageDescription

let minimumMacOS = "14.0"

// SwiftPM's default build system stamps the deployment target as the binary's SDK version, and
// macOS 26 shows its current design only to apps that report SDK 26 or later. 26.0 is what the
// app reported when it required macOS 26.
let reportedSDK = "26.0"

let package = Package(
    name: "MacCalendar",
    platforms: [.macOS(minimumMacOS)],
    targets: [
        .target(name: "CalendarCore"),
        .executableTarget(
            name: "MacCalendar",
            dependencies: ["CalendarCore"],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-platform_version", "-Xlinker", "macos", "-Xlinker", minimumMacOS, "-Xlinker", reportedSDK])]
        ),
        .testTarget(name: "CalendarCoreTests", dependencies: ["CalendarCore"]),
    ]
)
