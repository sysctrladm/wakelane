import Foundation
import IOKit
import IOKit.pwr_mgt
import IOKit.ps
import WakelaneCore

struct PowerError: LocalizedError {
    let code: IOReturn
    var errorDescription: String? { "macOS refused a power assertion (\(code))." }
}

// Only process-owned, short-lived assertions. No pmset writes or privilege escalation.
final class PowerAssertions {
    private var ids: [IOPMAssertionID] = []
    private var lastRenewal: TimeInterval = -.infinity
    private var currentMode: WakeMode?
    private var leaseEnd: TimeInterval = -.infinity
    private let leaseSeconds: TimeInterval = 15
    func maintain(mode: WakeMode, now: TimeInterval, remaining: TimeInterval?) throws {
        let timeout = min(leaseSeconds, remaining ?? leaseSeconds)
        guard timeout > 0 else { release(); return }
        if currentMode == mode && now - lastRenewal < 5 && leaseEnd > now { return }
        let types = mode == .display ? ["PreventUserIdleSystemSleep", "PreventUserIdleDisplaySleep"] : ["PreventUserIdleSystemSleep"]
        var newIDs: [IOPMAssertionID] = []
        for type in types {
            var id: IOPMAssertionID = 0
            let result = IOPMAssertionCreateWithDescription(
                type as CFString, "Wakelane — \(mode.title)" as CFString,
                nil, nil, nil, timeout, "TimeoutActionRelease" as CFString, &id)
            guard result == kIOReturnSuccess else {
                newIDs.forEach { _ = IOPMAssertionRelease($0) }
                release()
                throw PowerError(code: result)
            }
            newIDs.append(id)
        }
        release()
        ids = newIDs; lastRenewal = now; leaseEnd = now + timeout; currentMode = mode
    }
    func release() {
        ids.forEach { _ = IOPMAssertionRelease($0) }
        ids.removeAll(); currentMode = nil; lastRenewal = -.infinity; leaseEnd = -.infinity
    }
    deinit { release() }
}

func readEnvironment() -> Environment {
    let thermal: ThermalLevel
    switch ProcessInfo.processInfo.thermalState {
    case .nominal: thermal = .nominal
    case .fair: thermal = .fair
    case .serious: thermal = .serious
    case .critical: thermal = .critical
    @unknown default: thermal = .unknown
    }
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
          let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() else {
        return Environment(power: .unknown, batteryPercent: nil, thermal: thermal)
    }
    let source: PowerSource
    switch type as String {
    case "AC Power": source = .ac
    case "Battery Power": source = .battery
    default: source = .unknown
    }
    var battery: Int?
    if let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] {
        for entry in list {
            guard let description = IOPSGetPowerSourceDescription(info, entry)?.takeUnretainedValue() as? [String: Any],
                  description["Type"] as? String == "InternalBattery",
                  let current = description["Current Capacity"] as? Int,
                  let max = description["Max Capacity"] as? Int, max > 0, current >= 0, current <= max else { continue }
            battery = Int((Double(current) / Double(max) * 100).rounded(.down))
            break
        }
    }
    return Environment(power: source, batteryPercent: battery, thermal: thermal)
}
