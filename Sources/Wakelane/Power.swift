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
    // Apply the same evaluated decision used by the status icon.
    func apply(_ decision: Decision, session: Session, now: TimeInterval) throws {
        switch decision {
        case .active:
            try maintain(mode: session.mode, now: now, remaining: session.remaining(at: now))
        case .waitingForPower, .stop:
            release()
        }
    }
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

