import Foundation

public enum WakeMode: String, CaseIterable, Sendable {
    case system, display, closedLid
    public var title: String {
        switch self { case .system: return "Keep awake"; case .display: return "Keep display awake"; case .closedLid: return "Closed-lid mode" }
    }
}
public enum PowerSource: String, Sendable { case ac, battery, unknown }
public enum ThermalLevel: String, Sendable { case nominal, fair, serious, critical, unknown }

public struct Environment: Equatable, Sendable {
    public var power: PowerSource
    public var batteryPercent: Int?
    public var thermal: ThermalLevel
    public init(power: PowerSource, batteryPercent: Int?, thermal: ThermalLevel) {
        self.power = power; self.batteryPercent = batteryPercent; self.thermal = thermal
    }
}
public struct SafetyPolicy: Equatable, Sendable {
    public var acOnly: Bool
    public var minimumBattery: Int
    public init(acOnly: Bool = false, minimumBattery: Int = 20) {
        self.acOnly = acOnly; self.minimumBattery = min(50, max(10, minimumBattery))
    }
}
public struct Session: Equatable, Sendable {
    public let mode: WakeMode
    public let deadline: TimeInterval?
    // now is monotonic elapsed time (seconds), not wall-clock time.
    public init(mode: WakeMode, now: TimeInterval, duration: TimeInterval?) {
        self.mode = mode; self.deadline = duration.map { now + max(0, $0) }
    }
    public func remaining(at now: TimeInterval) -> TimeInterval? { deadline.map { max(0, $0 - now) } }
}
public enum StopReason: String, Equatable, Sendable {
    case expired = "Session finished"
    case lowBattery = "Low battery — session ended"
    case thermal = "Thermal pressure — session ended"
    case missingData = "Safety data unavailable — session ended"
}
public enum Decision: Equatable, Sendable {
    case active, waitingForPower, stop(StopReason)
}
public enum SafetyEngine {
    public static func evaluate(session: Session, environment: Environment, policy: SafetyPolicy, now: TimeInterval) -> Decision {
        if let deadline = session.deadline, now >= deadline { return .stop(.expired) }
        switch environment.thermal {
        case .serious, .critical: return .stop(.thermal)
        case .unknown: return .stop(.missingData)
        default: break
        }
        switch environment.power {
        case .unknown: return .stop(.missingData)
        case .battery:
            guard let battery = environment.batteryPercent, (0...100).contains(battery) else { return .stop(.missingData) }
            if battery <= policy.minimumBattery { return .stop(.lowBattery) }
        case .ac: break
        }
        if policy.acOnly && environment.power != .ac { return .waitingForPower }
        return .active
    }
}

/// The same icon mapping is used for the status item across session transitions.
public enum MenuBarIcon: String, Sendable {
    case inactive, active, display, paused
    case closedLid = "closed-lid"

    public static func resolve(mode: WakeMode?, decision: Decision?) -> Self {
        guard let mode else { return .inactive }
        switch decision {
        case .active: switch mode { case .system: return .active; case .display: return .display; case .closedLid: return .closedLid }
        case .waitingForPower: return .paused
        default: return .inactive
        }
    }
}
