import Foundation
import Darwin
import IOKit
import OSLog
import WakelaneCore
import WakelaneMac

// A single serial executor owns all writes to the global setting.
final class Engine {
    private let log = Logger(subsystem: "ir.rootprompt.wakelane", category: "ClosedLidHelper")
    private var lastPowerError = "None"
    private var lastJournalError = "None"
    private let queue = DispatchQueue(label: "ir.rootprompt.wakelane.helper.engine")
    private let journal = URL(fileURLWithPath: "/var/db/ir.rootprompt.wakelane/restore-sleep")
    private var owner: String?
    private var retired = Set<String>()
    private var leaseEnd = 0.0
    private var absoluteEnd = 0.0
    private var policy = SafetyPolicy()
    private var timer: DispatchSourceTimer!
    private var wasClosed = false
    private var recoveryRequired = false
    private var now: Double { ProcessInfo.processInfo.systemUptime }

    init() {
        umask(0o077)
        recoveryRequired = FileManager.default.fileExists(atPath: journal.path)
        if recoveryRequired { _ = restore() }
        timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: .seconds(2))
        timer.setEventHandler { [weak self] in self?.check() }
        timer.resume()
    }

    private func pmset(_ arguments: [String]) -> (Int32, String)? {
        let process = Process(); let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = arguments; process.standardOutput = pipe; process.standardError = pipe
        process.environment = ["PATH": "/usr/bin:/bin", "LANG": "C", "LC_ALL": "C"]
        do { try process.run() } catch { lastPowerError = "pmset launch failed: \(error.localizedDescription)"; return nil }
        // Bound runtime. Kill a stuck child; a journal remains for retry.
        let deadline = DispatchTime.now() + .seconds(4)
        while process.isRunning && DispatchTime.now() < deadline { usleep(20_000) }
        let timedOut = process.isRunning
        if timedOut { kill(process.processIdentifier, SIGKILL) }
        process.waitUntilExit()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        if timedOut { lastPowerError = "pmset timed out"; return nil }
        if process.terminationStatus != 0 {
            // Fixed commands only; keep output bounded in diagnostics.
            lastPowerError = "pmset exit \(process.terminationStatus): \(String(output.prefix(300)))"
        }
        return (process.terminationStatus, output)
    }
    private func sleepDisabled() -> Bool? {
        guard let (code, text) = pmset(["-g"]), code == 0 else { return nil }
        for line in text.split(separator: "\n") {
            let fields = line.split(whereSeparator: { $0.isWhitespace })
            if fields.count >= 2 && ["sleepdisabled", "disablesleep"].contains(fields[0].lowercased()) {
                if fields[1] == "1" { return true }; if fields[1] == "0" { return false }; lastPowerError = "Unrecognized SleepDisabled value"; return nil
            }
        }
        // pmset omits the flag on some machines when it is off.
        return false
    }
    private func writeFlag(_ value: Bool) -> Bool {
        lastPowerError = "None"
        guard let (code, _) = pmset(["-a", "disablesleep", value ? "1" : "0"]), code == 0 else { return false }
        guard let actual = sleepDisabled() else { return false }
        guard actual == value else { lastPowerError = "SleepDisabled readback did not match requested value"; return false }
        return true
    }
    private func journalBeforeWrite() -> Bool {
        do {
            try FileManager.default.createDirectory(at: journal.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            try Data("restore-to-zero\n".utf8).write(to: journal, options: .atomic)
            // Flush journal before setting the system flag.
            let fd = open(journal.path, O_RDONLY | O_NOFOLLOW)
            guard fd >= 0 else { lastJournalError = "journal open errno \(errno)"; return false }; defer { close(fd) }
            guard fsync(fd) == 0 else { lastJournalError = "journal fsync errno \(errno)"; return false }
            let dir = open(journal.deletingLastPathComponent().path, O_RDONLY)
            guard dir >= 0 else { lastJournalError = "directory open errno \(errno)"; return false }; defer { close(dir) }
            guard fsync(dir) == 0 else { lastJournalError = "directory fsync errno \(errno)"; return false }
            return true
        } catch { lastJournalError = error.localizedDescription; return false }
    }
    @discardableResult private func restore() -> Bool {
        if let owner { retired.insert(owner) }
        owner = nil; leaseEnd = 0; absoluteEnd = 0; wasClosed = false
        guard recoveryRequired || FileManager.default.fileExists(atPath: journal.path) else { return true }
        recoveryRequired = true
        guard writeFlag(false) else { log.error("Recovery failed: \(self.lastPowerError, privacy: .public)"); return false }
        do { try FileManager.default.removeItem(at: journal) } catch {
            if FileManager.default.fileExists(atPath: journal.path) { return false }
        }
        recoveryRequired = false; return true
    }
    private func lidClosed() -> Bool? {
        // Match the power-management service by class, not a model-specific registry path.
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return nil }; defer { IOObjectRelease(root) }
        return IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
    }
    private func safetyFailure(_ policy: SafetyPolicy) -> String? {
        let environment = readEnvironment()
        if let failure = ClosedLidPreflight.failure(environment: environment, policy: policy, lidKnown: lidClosed() != nil) { return failure }
        return nil
    }
    private func check() {
        if owner == nil { if recoveryRequired { _ = restore() }; return }
        let failure: String?
        if now >= leaseEnd || now >= absoluteEnd { failure = "Lease or session expired" }
        else if let reason = safetyFailure(policy) { failure = reason }
        else if sleepDisabled() != true { failure = "Sleep override no longer confirmed" }
        else { failure = nil }
        if let failure {
            log.notice("Watchdog restoring sleep: \(failure, privacy: .public)")
            _ = restore(); return
        }
        if let closed = lidClosed() {
            if closed && !wasClosed { _ = pmset(["displaysleepnow"]) }
            wasClosed = closed
        }
    }
    func renew(_ token: String, seconds: Double, minimum: Int, acOnly: Bool, reply: @escaping (Bool, String) -> Void) {
        queue.async {
            guard UUID(uuidString: token) != nil, seconds.isFinite, seconds > 0, seconds <= 30, (10...50).contains(minimum) else { reply(false, "Invalid lease"); return }
            guard !self.retired.contains(token) else { reply(false, "Session ended; start a new session"); return }
            if let owner = self.owner, owner != token { reply(false, "Another session owns the override"); return }
            if self.owner == token && (self.now >= self.leaseEnd || self.now >= self.absoluteEnd || self.sleepDisabled() != true) {
                _ = self.restore(); reply(false, "Lease expired or system state changed"); return
            }
            let requestedPolicy = SafetyPolicy(acOnly: acOnly, minimumBattery: minimum)
            if let failure = self.safetyFailure(requestedPolicy) {
                if self.owner == token { _ = self.restore() }
                self.log.error("Preflight rejected: \(failure, privacy: .public)")
                reply(false, failure); return
            }
            if self.owner == nil {
                guard !self.recoveryRequired else { reply(false, "Previous sleep recovery pending"); return }
                self.lastPowerError = "None"
                guard let disabled = self.sleepDisabled() else { reply(false, "Cannot read sleep setting: \(self.lastPowerError)"); return }
                guard !disabled else { reply(false, "An existing system-wide sleep override is active; stop the other override first"); return }
                guard self.journalBeforeWrite() else {
                    reply(false, "Cannot persist recovery journal: \(self.lastJournalError)"); return
                }
                self.recoveryRequired = true
                guard self.writeFlag(true) else {
                    let failure = self.lastPowerError
                    let restored = self.restore()
                    reply(false, "macOS sleep override failed: \(failure). \(restored ? "Restore verified." : "Recovery pending; watchdog will retry.")"); return
                }
                self.owner = token; self.absoluteEnd = self.now + 4 * 3600
                self.log.notice("Sleep override verified")
            }
            self.policy = requestedPolicy
            guard self.now < self.absoluteEnd else { _ = self.restore(); reply(false, "Session safety limit reached"); return }
            self.leaseEnd = min(self.absoluteEnd, self.now + seconds)
            reply(true, "Closed-lid override verified")
        }
    }
    func stop(_ token: String, reply: @escaping (Bool, String) -> Void) {
        queue.async {
            guard self.owner == nil || self.owner == token else { reply(false, "Not session owner"); return }
            self.retired.insert(token)
            let ok = self.restore(); reply(ok, ok ? "Wakelane override released or not acquired" : "Recovery pending; watchdog will retry")
        }
    }
}
final class Service: NSObject, ClosedLidService {
    let engine: Engine
    init(_ engine: Engine) { self.engine = engine }
    func renew(_ session: String, seconds: Double, minimumBattery: Int, acOnly: Bool, reply: @escaping (Bool, String) -> Void) { engine.renew(session, seconds: seconds, minimum: minimumBattery, acOnly: acOnly, reply: reply) }
    func stop(_ session: String, reply: @escaping (Bool, String) -> Void) { engine.stop(session, reply: reply) }
}
final class Listener: NSObject, NSXPCListenerDelegate {
    let engine = Engine()
    let fingerprint: String
    init(fingerprint: String) { self.fingerprint = fingerprint }
    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        connection.setCodeSigningRequirement(requirement(identifier: appID, fingerprint: fingerprint))
        connection.exportedInterface = NSXPCInterface(with: ClosedLidService.self)
        connection.exportedObject = Service(engine)
        connection.resume(); return true
    }
}
let startupLog = Logger(subsystem: "ir.rootprompt.wakelane", category: "ClosedLidHelper")
guard geteuid() == 0 else { startupLog.error("Helper not running as root"); exit(78) }
guard let fingerprint = signingCertificateFingerprint() else { startupLog.error("Helper signing identity validation failed"); exit(78) }
startupLog.notice("Authenticated helper starting")
let delegate = Listener(fingerprint: fingerprint)
let listener = NSXPCListener(machServiceName: helperID)
listener.delegate = delegate; listener.resume()
RunLoop.main.run()
