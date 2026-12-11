import AppKit
import Foundation
import IOKit
import IOKit.pwr_mgt
import WakelaneCore

struct SmokeFailure: Error, CustomStringConvertible {
    let description: String
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    if !condition() { throw SmokeFailure(description: message) }
}

func testIcons() throws {
    var rasters = Set<Data>()
    for state in [MenuBarIcon.inactive, .active, .display, .paused] {
        let image = CupIcon.image(for: state)
        try require(image.isTemplate, "\(state): expected a template image")
        try require(abs(image.size.width - 20.8) < 0.001 && abs(image.size.height - 17.6) < 0.001,
                    "\(state): approved 16-point artwork canvas changed")
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 52, pixelsHigh: 44,
                                             bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                             isPlanar: false, colorSpaceName: .deviceRGB,
                                             bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
            throw SmokeFailure(description: "\(state): could not allocate bitmap")
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        let bounds = NSRect(x: 0, y: 0, width: 52, height: 44)
        context.cgContext.clear(bounds)
        image.draw(in: bounds)
        NSGraphicsContext.restoreGraphicsState()
        guard let pixels = bitmap.bitmapData else { throw SmokeFailure(description: "Missing pixels") }
        let data = Data(bytes: pixels, count: bitmap.bytesPerRow * bitmap.pixelsHigh)
        try require(data.contains { $0 != 0 }, "\(state): empty raster")
        rasters.insert(data)
    }
    try require(rasters.count == 4, "Expected four distinct cup images")
}

// Read only this smoke process's active assertions through the public IOKit API.
func ownedAssertionTypes() throws -> [String] {
    var result: Unmanaged<CFDictionary>?
    let status = IOPMCopyAssertionsByProcess(&result)
    guard status == kIOReturnSuccess, let result else {
        throw SmokeFailure(description: "Unable to read IOKit assertions: \(status)")
    }
    let all = result.takeRetainedValue() as NSDictionary
    let entries = all[NSNumber(value: ProcessInfo.processInfo.processIdentifier)] as? [[String: Any]] ?? []
    return entries.filter { ($0["AssertName"] as? String)?.hasPrefix("Wakelane — ") == true }
        .compactMap { $0["AssertType"] as? String }.sorted()
}

func expectAssertions(_ expected: [String]) throws {
    // Allow a short interval for powerd to reflect assertion transitions.
    let deadline = ProcessInfo.processInfo.systemUptime + 3
    repeat {
        if try ownedAssertionTypes() == expected.sorted() { return }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))
    } while ProcessInfo.processInfo.systemUptime < deadline
    let actual = try ownedAssertionTypes()
    throw SmokeFailure(description: "Expected \(expected), found \(actual)")
}

func testPower() throws {
    let assertions = PowerAssertions()
    defer { assertions.release() }
    try expectAssertions([])
    try assertions.maintain(mode: .system, now: ProcessInfo.processInfo.systemUptime, remaining: 15)
    try expectAssertions(["PreventUserIdleSystemSleep"])
    try assertions.maintain(mode: .display, now: ProcessInfo.processInfo.systemUptime, remaining: 15)
    try expectAssertions(["PreventUserIdleSystemSleep", "PreventUserIdleDisplaySleep"])
    assertions.release()
    try expectAssertions([])
    assertions.release() // idempotent cleanup
    try assertions.maintain(mode: .system, now: ProcessInfo.processInfo.systemUptime, remaining: 0)
    try expectAssertions([])
    // A hosted Mac need not have a physical battery or report a particular power source.
    let environment = readEnvironment()
    if let battery = environment.batteryPercent { try require((0...100).contains(battery), "Invalid battery reading") }
}

// Simulate charger transitions with real process-owned IOKit assertions.
// A hosted runner cannot physically unplug a MacBook; sensor reads are tested separately.
func testPauseTransitions() throws {
    let assertions = PowerAssertions()
    defer { assertions.release() }
    let ac = Environment(power: .ac, batteryPercent: 80, thermal: .nominal)
    let battery = Environment(power: .battery, batteryPercent: 80, thermal: .nominal)
    let policy = SafetyPolicy(acOnly: true)
    for mode in WakeMode.allCases {
        let start = ProcessInfo.processInfo.systemUptime
        let session = Session(mode: mode, now: start, duration: 60)
        let activeIcon: MenuBarIcon = mode == .system ? .active : .display
        let activeTypes = mode == .system ? ["PreventUserIdleSystemSleep"]
            : ["PreventUserIdleSystemSleep", "PreventUserIdleDisplaySleep"]
        let transitions: [(Environment, TimeInterval, Decision, MenuBarIcon, [String])] = [
            (ac, 0, .active, activeIcon, activeTypes),
            (battery, 1, .waitingForPower, .paused, []),
            (ac, 2, .active, activeIcon, activeTypes),
            (battery, 3, .waitingForPower, .paused, []),
            (ac, 60, .stop(.expired), .inactive, [])
        ]
        for (environment, offset, expectedDecision, expectedIcon, expectedTypes) in transitions {
            let time = start + offset
            let decision = SafetyEngine.evaluate(session: session, environment: environment, policy: policy, now: time)
            try require(decision == expectedDecision, "\(mode): unexpected pause decision at \(offset)")
            try assertions.apply(decision, session: session, now: time)
            try expectAssertions(expectedTypes)
            try require(MenuBarIcon.resolve(mode: mode, decision: decision) == expectedIcon,
                        "\(mode): unexpected icon at \(offset)")
        }
    }
}

do {
    _ = NSApplication.shared
    try testIcons()
    print("PASS: native cup rendering, template flag and approved dimensions")
    try testPower()
    print("PASS: native system/display assertions, release and environment read")
    try testPauseTransitions()
    print("PASS: simulated charger transitions with native assertion release/resume and icon mapping")
} catch {
    fputs("Native smoke test failed: \(error)\n", stderr)
    exit(1)
}
