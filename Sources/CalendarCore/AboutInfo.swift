import Foundation

public struct AboutInfo: Equatable, Sendable {
    public static let gitHubURL = URL(string: "https://github.com/ahgood/mac-calendar")!

    public let versionText: String?
    public let releaseText: String?

    /// `MCReleaseDate` is a calendar date with no time, so it is parsed and formatted in the same
    /// time zone. Mixing zones shows the day before or after.
    public init(info: [String: Any], timeZone: TimeZone, locale: Locale = .autoupdatingCurrent) {
        versionText = (info["CFBundleShortVersionString"] as? String).map { "Version \($0)" }
        releaseText = (info["MCReleaseDate"] as? String)
            .flatMap { try? Date($0, strategy: Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()) }
            .map { "Released \($0.formatted(Date.FormatStyle(locale: locale, timeZone: timeZone).year().month(.wide).day()))" }
    }
}
