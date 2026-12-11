import XCTest
@testable import WakelaneCore

final class SessionTests: XCTestCase {
    let session = Session(mode: .system, now: 100, duration: 60)
    let ac = Environment(power: .ac, batteryPercent: nil, thermal: .nominal)
    func evaluate(_ env: Environment, acOnly: Bool = false, now: TimeInterval = 101, minimum: Int = 20) -> Decision {
        SafetyEngine.evaluate(session: session, environment: env, policy: SafetyPolicy(acOnly: acOnly, minimumBattery: minimum), now: now)
    }
    func testACWithoutBattery() { XCTAssertEqual(evaluate(ac), .active) }
    func testExpiryBoundary() { XCTAssertEqual(evaluate(ac, now: 159.99), .active); XCTAssertEqual(evaluate(ac, now: 160), .stop(.expired)) }
    func testBatteryBoundary() { XCTAssertEqual(evaluate(.init(power: .battery, batteryPercent: 20, thermal: .nominal)), .stop(.lowBattery)); XCTAssertEqual(evaluate(.init(power: .battery, batteryPercent: 21, thermal: .nominal)), .active) }
    func testACOnlyPausesAndResumes() { XCTAssertEqual(evaluate(.init(power: .battery, batteryPercent: 80, thermal: .nominal), acOnly: true), .waitingForPower); XCTAssertEqual(evaluate(ac, acOnly: true), .active) }
    func testUnplugAndReconnectIconTransitionsForBothModes() {
        let battery = Environment(power: .battery, batteryPercent: 80, thermal: .nominal)
        for mode in WakeMode.allCases {
            let session = Session(mode: mode, now: 100, duration: 60)
            let policy = SafetyPolicy(acOnly: true)
            let activeIcon: MenuBarIcon = mode == .system ? .active : .display
            for (environment, time, expectedDecision, expectedIcon) in [
                (ac, 101.0, Decision.active, activeIcon),
                (battery, 110.0, Decision.waitingForPower, MenuBarIcon.paused),
                (ac, 120.0, Decision.active, activeIcon),
                (battery, 130.0, Decision.waitingForPower, MenuBarIcon.paused),
                (ac, 160.0, Decision.stop(.expired), MenuBarIcon.inactive)
            ] {
                let decision = SafetyEngine.evaluate(session: session, environment: environment, policy: policy, now: time)
                XCTAssertEqual(decision, expectedDecision)
                XCTAssertEqual(MenuBarIcon.resolve(mode: mode, decision: decision), expectedIcon)
            }
            XCTAssertEqual(session.deadline, 160)
        }
    }
    func testPausePreferenceToggleWhileOnBattery() {
        let battery = Environment(power: .battery, batteryPercent: 80, thermal: .nominal)
        XCTAssertFalse(SafetyPolicy().acOnly)
        for mode in WakeMode.allCases {
            let session = Session(mode: mode, now: 100, duration: nil)
            var policy = SafetyPolicy()
            let activeIcon: MenuBarIcon = mode == .system ? .active : .display
            for (enabled, expectedDecision, expectedIcon) in [
                (false, Decision.active, activeIcon),
                (true, Decision.waitingForPower, MenuBarIcon.paused),
                (false, Decision.active, activeIcon)
            ] {
                policy.acOnly = enabled
                let decision = SafetyEngine.evaluate(session: session, environment: battery, policy: policy, now: 110)
                XCTAssertEqual(decision, expectedDecision)
                XCTAssertEqual(MenuBarIcon.resolve(mode: mode, decision: decision), expectedIcon)
            }
            XCTAssertNil(session.deadline)
        }
    }
    func testPauseDoesNotExtendSession() { XCTAssertEqual(evaluate(.init(power: .battery, batteryPercent: 80, thermal: .nominal), acOnly: true, now: 160), .stop(.expired)) }
    func testThermalOverridesACOnly() { for t in [ThermalLevel.serious, .critical] { XCTAssertEqual(evaluate(.init(power: .battery, batteryPercent: 80, thermal: t), acOnly: true), .stop(.thermal)) } }
    func testLowBatteryOverridesPause() { XCTAssertEqual(evaluate(.init(power: .battery, batteryPercent: 10, thermal: .nominal), acOnly: true), .stop(.lowBattery)) }
    func testUnknownSensors() { XCTAssertEqual(evaluate(.init(power: .unknown, batteryPercent: nil, thermal: .nominal)), .stop(.missingData)); XCTAssertEqual(evaluate(.init(power: .ac, batteryPercent: nil, thermal: .unknown)), .stop(.missingData)); for b in [nil, -1, 101] as [Int?] { XCTAssertEqual(evaluate(.init(power: .battery, batteryPercent: b, thermal: .nominal)), .stop(.missingData)) } }
    func testFairThermalStateAllowed() { XCTAssertEqual(evaluate(.init(power: .ac, batteryPercent: nil, thermal: .fair)), .active) }
    func testDurationAndUnlimited() { XCTAssertEqual(session.remaining(at: 120), 40); XCTAssertEqual(session.remaining(at: 170), 0); let unlimited = Session(mode: .display, now: 0, duration: nil); XCTAssertNil(unlimited.remaining(at: 9999)); XCTAssertEqual(SafetyEngine.evaluate(session: unlimited, environment: ac, policy: .init(), now: 9999), .active) }
    func testCutoffClamped() { XCTAssertEqual(SafetyPolicy(minimumBattery: -1).minimumBattery, 10); XCTAssertEqual(SafetyPolicy(minimumBattery: 99).minimumBattery, 50) }
}

final class MenuBarIconTests: XCTestCase {
    func testActiveModesHaveDistinctIcons() {
        XCTAssertEqual(MenuBarIcon.resolve(mode: .system, decision: .active), .active)
        XCTAssertEqual(MenuBarIcon.resolve(mode: .display, decision: .active), .display)
    }
    func testOnlyOrdinaryModesExist() {
        XCTAssertEqual(WakeMode.allCases, [.system, .display])
        XCTAssertNil(WakeMode(rawValue: "closedLid"))
        XCTAssertNil(MenuBarIcon(rawValue: "closed-lid"))
    }
    func testPausedModesSharePausedIcon() {
        for mode in WakeMode.allCases {
            XCTAssertEqual(MenuBarIcon.resolve(mode: mode, decision: .waitingForPower), .paused)
        }
    }
    func testInactiveAndStoppedModes() {
        XCTAssertEqual(MenuBarIcon.resolve(mode: nil, decision: nil), .inactive)
        XCTAssertEqual(MenuBarIcon.resolve(mode: .display, decision: .stop(.expired)), .inactive)
        XCTAssertEqual(MenuBarIcon.resolve(mode: .system, decision: nil), .inactive)
    }
}
