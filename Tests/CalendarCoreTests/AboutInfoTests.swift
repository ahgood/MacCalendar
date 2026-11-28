import Foundation
import Testing
@testable import CalendarCore

private let info: [String: String] = [
    "CFBundleShortVersionString": "1.1",
    "CFBundleVersion": "2",
    "MCReleaseDate": "2026-11-27",
]

@Test func versionLineLeavesOutTheBuildNumber() {
    let about = AboutInfo(info: info, timeZone: .gmt, locale: Locale(identifier: "en_US"))
    #expect(about.versionText == "Version 1.1")
}

@Test(arguments: [-10 * 3600, 14 * 3600])
func releaseDateKeepsItsDayInEveryTimeZone(secondsFromGMT: Int) {
    let zone = TimeZone(secondsFromGMT: secondsFromGMT)!
    let about = AboutInfo(info: info, timeZone: zone, locale: Locale(identifier: "en_US"))
    #expect(about.releaseText == "Released November 27, 2026")
}

@Test func missingFieldsLeaveTheirLinesOut() {
    let about = AboutInfo(info: [:], timeZone: .gmt)
    #expect(about.versionText == nil)
    #expect(about.releaseText == nil)
}
