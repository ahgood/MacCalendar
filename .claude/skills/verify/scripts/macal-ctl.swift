// Verification harness for MacCalendar. Drives one isolated instance through the macOS
// Accessibility API, the same controls a user clicks. Build and run via ./macal-ctl.
import AppKit
import ApplicationServices

let usageText = """
usage: macal-ctl <command> --run <dir> [options]
  launch [--locale <id>]       build, bundle, and start an isolated instance in <dir>/instance
  doctor                       read-only health check of that instance
  open                         click the menu bar icon (opens the panel on the calendar)
  close [--via esc|icon|right-click]   close the panel with Esc (default), an icon click, or a right-click (About only)
  menu [--control]             right-click (or Control-click) the menu bar icon (opens the panel on About)
  tree [--out <file>]          print the panel's accessibility tree (and save it)
  press --label <text>         press the control whose title, description, or help is <text>
  scroll --lines <n>           mouse-wheel over the app; negative = wheel down = next month
  scroll --pixels <n>          one precise, phaseless scroll event (smooth-scroll mice and utilities)
  wait-text --text <s> [--timeout <sec>]   wait until the tree contains <s>
  shot --out <file.png>        screenshot the panel window (needs Screen Recording)
  stop                         quit the instance, delete <dir>/instance, keep <dir>/evidence
"""

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

var arguments = Array(CommandLine.arguments.dropFirst())
guard !arguments.isEmpty else { fail(usageText) }
let command = arguments.removeFirst()

func option(_ name: String) -> String? {
    guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
    return arguments[index + 1]
}

let fm = FileManager.default
guard let runPath = option("--run") else { fail(usageText) }
let runDir = URL(fileURLWithPath: runPath).standardizedFileURL
let instanceDir = runDir.appendingPathComponent("instance")
let appURL = instanceDir.appendingPathComponent("MacCalendar.app")
let pidFile = instanceDir.appendingPathComponent("pid")
let evidenceDir = runDir.appendingPathComponent("evidence")

let lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

@discardableResult
func shell(_ launchPath: String, _ args: [String]) -> (status: Int32, output: String) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: launchPath)
    process.arguments = args
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe
    do { try process.run() } catch { fail("cannot run \(launchPath): \(error)") }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(decoding: data, as: UTF8.self))
}

/// `open` registers each copy with Launch Services, and the Apps panel keeps listing a registered
/// copy after its bundle is deleted, so unregister it first. `-u` also clears a path already gone,
/// but then reports not found (-10814) when nothing was registered, so only a real copy warns.
func removeInstance() {
    let existed = fm.fileExists(atPath: appURL.path)
    let result = shell(lsregister, ["-u", appURL.path])
    if existed, result.status != 0 { print("warning: lsregister -u \(appURL.path) failed: \(result.output)") }
    try? fm.removeItem(at: instanceDir)
}

func poll(timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        if condition() { return true }
        RunLoop.current.run(until: Date().addingTimeInterval(0.1))
    }
    return condition()
}

func samePath(_ a: URL?, _ b: URL) -> Bool {
    a?.resolvingSymlinksInPath().path == b.resolvingSymlinksInPath().path
}

/// The instance this run started, or nil. Never matches another copy of the app.
func ownInstance() -> NSRunningApplication? {
    guard let text = try? String(contentsOf: pidFile, encoding: .utf8),
          let pid = pid_t(text.trimmingCharacters(in: .whitespacesAndNewlines)),
          let app = NSRunningApplication(processIdentifier: pid),
          !app.isTerminated, samePath(app.bundleURL, appURL) else { return nil }
    return app
}

func requireInstance() -> pid_t {
    guard let app = ownInstance() else { fail("no instance running for \(runDir.path); run launch first") }
    return app.processIdentifier
}

// MARK: Accessibility

func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
    return value
}

func string(_ element: AXUIElement, _ name: String) -> String? {
    attribute(element, name) as? String
}

func children(_ element: AXUIElement) -> [AXUIElement] {
    (attribute(element, kAXChildrenAttribute) as? [AXUIElement]) ?? []
}

func frame(_ element: AXUIElement) -> CGRect? {
    guard let position = attribute(element, kAXPositionAttribute),
          let size = attribute(element, kAXSizeAttribute) else { return nil }
    var origin = CGPoint.zero, extent = CGSize.zero
    AXValueGetValue(position as! AXValue, .cgPoint, &origin)
    AXValueGetValue(size as! AXValue, .cgSize, &extent)
    return CGRect(origin: origin, size: extent)
}

func statusItem(_ pid: pid_t) -> AXUIElement? {
    guard let bar = attribute(AXUIElementCreateApplication(pid), "AXExtrasMenuBar") else { return nil }
    return children(bar as! AXUIElement).first
}

func panelWindows(_ pid: pid_t) -> [AXUIElement] {
    (attribute(AXUIElementCreateApplication(pid), kAXWindowsAttribute) as? [AXUIElement]) ?? []
}

func labels(_ element: AXUIElement) -> [String] {
    [kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute].compactMap { string(element, $0) }
}

func describe(_ element: AXUIElement) -> String {
    var parts = [string(element, kAXRoleAttribute) ?? "?"]
    if let subrole = string(element, kAXSubroleAttribute) { parts.append("(\(subrole))") }
    for (key, name) in [(kAXTitleAttribute, "title"), (kAXDescriptionAttribute, "desc"), (kAXHelpAttribute, "help")] {
        if let value = string(element, key), !value.isEmpty { parts.append("\(name)=\"\(value)\"") }
    }
    if let value = attribute(element, kAXValueAttribute) { parts.append("value=\"\(value)\"") }
    if parts[0] == kAXWindowRole, let rect = frame(element) {
        parts.append("frame=\(Int(rect.minX)),\(Int(rect.minY)) \(Int(rect.width))x\(Int(rect.height))")
    }
    if (attribute(element, kAXEnabledAttribute) as? Bool) == false { parts.append("disabled") }
    return parts.joined(separator: " ")
}

func walk(_ element: AXUIElement, depth: Int = 0, _ visit: (AXUIElement, Int) -> Void) {
    visit(element, depth)
    for child in children(element) { walk(child, depth: depth + 1, visit) }
}

func treeLines(_ pid: pid_t) -> [String] {
    var lines: [String] = []
    if let item = statusItem(pid) { lines.append("status-item: " + describe(item)) }
    let windows = panelWindows(pid)
    if windows.isEmpty { lines.append("panel: closed") }
    for window in windows {
        walk(window) { element, depth in
            lines.append(String(repeating: "  ", count: depth) + describe(element))
        }
    }
    return lines
}

func showsAbout(_ pid: pid_t) -> Bool {
    treeLines(pid).contains { $0.contains("value=\"Version ") }
}

/// A right-click, or with `control` a Control-held left click, which macOS treats the same way.
func postHardwareSecondaryClick(at point: CGPoint, control: Bool = false) {
    let (down, up, button): (CGEventType, CGEventType, CGMouseButton) =
        control ? (.leftMouseDown, .leftMouseUp, .left) : (.rightMouseDown, .rightMouseUp, .right)
    if control { postControlKey(down: true) }
    for type in [down, up] {
        let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: button)
        if control { event?.flags = .maskControl }
        event?.post(tap: .cghidEventTap)
    }
    if control { postControlKey(down: false) }
}

/// A flag set only on the click events stays latched in the system modifier state and turns every
/// later click into a Control-click, so Control is pressed and released as a key.
func postControlKey(down: Bool) {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: 59, keyDown: down)
    event?.type = .flagsChanged
    event?.flags = down ? .maskControl : []
    event?.post(tap: .cghidEventTap)
}

/// The first click after an instance launches sometimes never reaches the app, so a miss is
/// retried once and reported.
func secondaryClickIconWithOneRetry(_ pid: pid_t, control: Bool) -> Bool {
    for (attempt, timeout) in [1.5, 3].enumerated() {
        if showsAbout(pid) { return true }
        guard let item = statusItem(pid), let rect = frame(item) else { return false }
        if attempt > 0 { print("retried: first click got no response") }
        postHardwareSecondaryClick(at: CGPoint(x: rect.midX, y: rect.midY), control: control)
        if poll(timeout: timeout, { showsAbout(pid) }) { return true }
    }
    return false
}

func postKey(_ pid: pid_t, _ keyCode: CGKeyCode) {
    for down in [true, false] {
        CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: down)?.postToPid(pid)
    }
}

// MARK: Commands

switch command {
case "launch":
    guard fm.fileExists(atPath: "Package.swift"), fm.fileExists(atPath: "Resources/Info.plist") else {
        fail("run from the mac-calendar repo root")
    }
    if let running = ownInstance() { fail("instance already running (pid \(running.processIdentifier)); run stop first") }

    let build = shell("/usr/bin/env", ["swift", "build", "-c", "release", "--product", "MacCalendar"])
    guard build.status == 0 else { fail(build.output) }
    let binDir = shell("/usr/bin/env", ["swift", "build", "-c", "release", "--show-bin-path"])
        .output.trimmingCharacters(in: .whitespacesAndNewlines)

    removeInstance()
    do {
        try fm.createDirectory(at: appURL.appendingPathComponent("Contents/MacOS"), withIntermediateDirectories: true)
        try fm.createDirectory(at: appURL.appendingPathComponent("Contents/Resources"), withIntermediateDirectories: true)
        try fm.createDirectory(at: evidenceDir, withIntermediateDirectories: true)
        try fm.copyItem(atPath: binDir + "/MacCalendar", toPath: appURL.path + "/Contents/MacOS/MacCalendar")
        try fm.copyItem(atPath: "Resources/Info.plist", toPath: appURL.path + "/Contents/Info.plist")
        try fm.copyItem(atPath: "Resources/AppIcon.icns", toPath: appURL.path + "/Contents/Resources/AppIcon.icns")
    } catch { fail("bundling failed: \(error)") }
    let released = shell("/usr/bin/env", ["git", "log", "-1", "--format=%cs"])
    if released.status == 0 {
        let date = released.output.trimmingCharacters(in: .whitespacesAndNewlines)
        let stamp = shell("/usr/libexec/PlistBuddy", ["-c", "Add :MCReleaseDate string \(date)", appURL.path + "/Contents/Info.plist"])
        guard stamp.status == 0 else { fail("release date stamp failed: \(stamp.output)") }
    }
    let sign = shell("/usr/bin/codesign", ["--force", "--sign", "-", appURL.path])
    guard sign.status == 0 else { fail(sign.output) }

    let log = instanceDir.appendingPathComponent("app.log").path
    var openArgs = ["-n", "-g", "--stdout", log, "--stderr", log, appURL.path]
    if let locale = option("--locale") { openArgs += ["--args", "-AppleLocale", locale] }
    let opened = shell("/usr/bin/open", openArgs)
    guard opened.status == 0 else { fail(opened.output) }

    let bundleID = Bundle(url: appURL)?.bundleIdentifier ?? "local.maccalendar.MacCalendar"
    var launched: NSRunningApplication?
    _ = poll(timeout: 10) {
        launched = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .first { samePath($0.bundleURL, appURL) }
        return launched != nil
    }
    guard let app = launched else { fail("instance did not start; see \(log)") }
    try? "\(app.processIdentifier)\n".write(to: pidFile, atomically: true, encoding: .utf8)

    if AXIsProcessTrusted(), !poll(timeout: 10, { statusItem(app.processIdentifier) != nil }) {
        fail("pid \(app.processIdentifier) started but its menu bar icon never appeared; see \(log)")
    }
    print("ready pid=\(app.processIdentifier)")
    print("app=\(appURL.path)")
    print("evidence=\(evidenceDir.path)")

case "doctor":
    var healthy = true
    func report(_ name: String, _ ok: Bool, _ detail: String) {
        print("\(name.padding(toLength: 17, withPad: " ", startingAt: 0)) \(ok ? "ok  " : "FAIL") \(detail)")
        if !ok { healthy = false }
    }
    let app = ownInstance()
    report("instance", app != nil, app.map { "pid \($0.processIdentifier) \(appURL.path)" } ?? "none for \(runDir.path)")
    if app != nil, let bundle = Bundle(url: appURL) {
        let version = bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let attributes = try? fm.attributesOfItem(atPath: appURL.path + "/Contents/MacOS/MacCalendar")
        let built = (attributes?[.modificationDate] as? Date).map { "\($0)" } ?? "?"
        report("build", true, "version \(version), binary built \(built)")
    }
    report("accessibility", AXIsProcessTrusted(), AXIsProcessTrusted()
           ? "can read and press the panel's controls"
           : "grant your terminal app in System Settings > Privacy & Security > Accessibility")
    let session = CGSessionCopyCurrentDictionary() as? [String: Any]
    let locked = session?["CGSSessionScreenIsLocked"] as? Bool ?? false
    report("screen-unlocked", !locked, locked
           ? "screen is locked; the panel opens at width 0 and tree hangs until the user unlocks"
           : "panel can lay out")
    let screen = CGPreflightScreenCaptureAccess()
    print("\("screen-recording".padding(toLength: 17, withPad: " ", startingAt: 0)) \(screen ? "ok  " : "warn") "
          + (screen ? "screenshots available" : "shot will fail; grant your terminal app in Screen Recording"))
    if let pid = app?.processIdentifier, AXIsProcessTrusted() {
        let item = statusItem(pid)
        report("menu-bar-icon", item != nil, item.map { labels($0).joined(separator: " / ") } ?? "not found")
        let windows = panelWindows(pid)
        print("panel             \(windows.isEmpty ? "closed" : "open, width \(Int(frame(windows[0])?.width ?? 0))")")
    }
    exit(healthy ? 0 : 1)

case "open":
    let pid = requireInstance()
    if showsAbout(pid) { fail("About is open; run close first, then open for the calendar") }
    if !panelWindows(pid).isEmpty { print("already open"); exit(0) }
    guard let item = statusItem(pid) else { fail("menu bar icon not found (Accessibility granted?)") }
    AXUIElementPerformAction(item, kAXPressAction as CFString)
    guard poll(timeout: 3, { !panelWindows(pid).isEmpty }) else { fail("panel did not open") }
    print("open")

case "close":
    let pid = requireInstance()
    if panelWindows(pid).isEmpty { print("already closed"); exit(0) }
    switch option("--via") {
    case "icon":
        guard let item = statusItem(pid) else { fail("menu bar icon not found") }
        AXUIElementPerformAction(item, kAXPressAction as CFString)
    case "right-click":
        guard showsAbout(pid) else { fail("right-click closes About only; on the calendar it swaps to About") }
        guard let item = statusItem(pid), let rect = frame(item) else { fail("menu bar icon not found") }
        let cursor = CGEvent(source: nil)?.location
        postHardwareSecondaryClick(at: CGPoint(x: rect.midX, y: rect.midY))
        if let cursor { CGWarpMouseCursorPosition(cursor) }
    default:
        postKey(pid, 53) // Escape
    }
    guard poll(timeout: 3, { panelWindows(pid).isEmpty }) else { fail("panel did not close") }
    print("closed")

case "menu":
    let pid = requireInstance()
    if showsAbout(pid) { print("already open"); exit(0) }
    let cursor = CGEvent(source: nil)?.location
    let opened = secondaryClickIconWithOneRetry(pid, control: CommandLine.arguments.contains("--control"))
    if let cursor { CGWarpMouseCursorPosition(cursor) }
    guard opened else { fail("About did not open (menu bar icon missing, or Accessibility not granted?)") }
    print("about open")

case "tree":
    let lines = treeLines(requireInstance())
    print(lines.joined(separator: "\n"))
    if let out = option("--out") {
        try? (lines.joined(separator: "\n") + "\n").write(toFile: out, atomically: true, encoding: .utf8)
    }

case "press":
    let pid = requireInstance()
    guard let label = option("--label") else { fail("press needs --label <text>") }
    var matches: [AXUIElement] = []
    for root in panelWindows(pid) {
        walk(root) { element, _ in if labels(element).contains(label) { matches.append(element) } }
    }
    guard matches.count == 1 else {
        fail(matches.isEmpty ? "no control labelled \"\(label)\" (is the panel open?)"
                             : "\"\(label)\" is ambiguous:\n" + matches.map(describe).joined(separator: "\n"))
    }
    let pressed = describe(matches[0])
    let result = AXUIElementPerformAction(matches[0], kAXPressAction as CFString)
    if result == .cannotComplete, poll(timeout: 2, { ownInstance() == nil }) {
        print("pressed \(pressed) (app exited)")
        exit(0)
    }
    guard result == .success else { fail("press failed: \(result.rawValue)") }
    print("pressed \(pressed)")

case "scroll":
    let pid = requireInstance()
    let pixels = option("--pixels").flatMap(Int32.init)
    guard let amount = pixels ?? option("--lines").flatMap(Int32.init) else {
        fail("scroll needs --lines <n> or --pixels <n>")
    }
    CGEvent(scrollWheelEvent2Source: nil, units: pixels == nil ? .line : .pixel,
            wheelCount: 1, wheel1: amount, wheel2: 0, wheel3: 0)?
        .postToPid(pid)
    print("scrolled \(amount)\(pixels == nil ? "" : " pixels")")

case "wait-text":
    let pid = requireInstance()
    guard let text = option("--text") else { fail("wait-text needs --text <s>") }
    let timeout = option("--timeout").flatMap(TimeInterval.init) ?? 3
    guard poll(timeout: timeout, { treeLines(pid).contains { $0.contains(text) } }) else {
        fail("\"\(text)\" not in tree after \(timeout)s")
    }
    print("found \"\(text)\"")

case "shot":
    let pid = requireInstance()
    guard let out = option("--out") else { fail("shot needs --out <file.png>") }
    guard CGPreflightScreenCaptureAccess() else { fail("Screen Recording not granted to your terminal app") }
    let windows = (CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? [])
        .filter { ($0[kCGWindowOwnerPID as String] as? pid_t) == pid }
        .compactMap { info -> (id: Int, area: CGFloat)? in
            guard let id = info[kCGWindowNumber as String] as? Int,
                  let bounds = info[kCGWindowBounds as String] as! CFDictionary?,
                  let rect = CGRect(dictionaryRepresentation: bounds), rect.height > 60 else { return nil }
            return (id, rect.width * rect.height)
        }
    guard let panel = windows.max(by: { $0.area < $1.area }) else { fail("panel window not on screen; open it first") }
    let capture = shell("/usr/sbin/screencapture", ["-x", "-o", "-l\(panel.id)", out])
    guard capture.status == 0 else { fail(capture.output) }
    print("saved \(out)")

case "stop":
    if let app = ownInstance() {
        app.terminate()
        if !poll(timeout: 5, { app.isTerminated }) { app.forceTerminate() }
        _ = poll(timeout: 3) { app.isTerminated }
        print("stopped pid \(app.processIdentifier)")
    } else {
        print("no instance running")
    }
    removeInstance()
    print("evidence kept at \(evidenceDir.path)")

default:
    fail(usageText)
}
