import XCTest
@testable import WakelaneCore

final class ClosedLidPreflightTests: XCTestCase {
    private func check(_ power: PowerSource = .battery, _ battery: Int? = 80, _ thermal: ThermalLevel = .nominal, acOnly: Bool = false, lidKnown: Bool = true) -> String? {
        ClosedLidPreflight.failure(environment: Environment(power: power, batteryPercent: battery, thermal: thermal), policy: SafetyPolicy(acOnly: acOnly, minimumBattery: 20), lidKnown: lidKnown)
    }
    func testHealthyBatteryAndAC() { XCTAssertNil(check()); XCTAssertNil(check(.ac)) }
    func testMissingLidSensorRejected() { XCTAssertNotNil(check(lidKnown: false)) }
    func testMissingAndInvalidBatteryRejectedEvenOnAC() { XCTAssertNotNil(check(.ac, nil)); XCTAssertNotNil(check(.ac, 101)) }
    func testBatteryCutoffRejectedEvenOnAC() { XCTAssertNotNil(check(.ac, 20)); XCTAssertNotNil(check(.battery, 19)) }
    func testThermalAndUnknownPowerRejected() { XCTAssertNotNil(check(.ac, 80, .serious)); XCTAssertNotNil(check(.battery, 80, .unknown)); XCTAssertNotNil(check(.unknown)) }
    func testACOnlyRejectsBattery() { XCTAssertNotNil(check(acOnly: true)); XCTAssertNil(check(.ac, acOnly: true)) }
}
