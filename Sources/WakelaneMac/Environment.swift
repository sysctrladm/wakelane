import Foundation
import IOKit
import IOKit.ps
import WakelaneCore

public func readEnvironment() -> Environment {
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
