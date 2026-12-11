import Foundation
import Darwin
import IOKit
import WakelaneCore
import WakelaneMac

// A single serial executor owns all writes to the global setting.
final class Engine {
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
        do { try process.run() } catch { return nil }
        // Bound runtime. Kill a stuck child; a journal remains for retry.
        let deadline = DispatchTime.now() + .seconds(4)
        while process.isRunning && DispatchTime.now() < deadline { usleep(20_000) }
        if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self))
    }
    private func sleepDisabled() -> Bool? {
        guard let (code, text) = pmset(["-g"]), code == 0 else { return nil }
        for line in text.split(separator: "\n") {
            let fields = line.split(whereSeparator: { $0.isWhitespace })
            if fields.count >= 2 && ["sleepdisabled", "disablesleep"].contains(fields[0].lowercased()) {
                if fields[1] == "1" { return true }; if fields[1] == "0" { return false }; return nil
            }
        }
        // pmset omits the flag on some machines when it is off.
        return false
    }
    private func writeFlag(_ value: Bool) -> Bool {
        guard let (code, _) = pmset(["-a", "disablesleep", value ? "1" : "0"]), code == 0 else { return false }
        return sleepDisabled() == value
    }
    private func journalBeforeWrite() -> Bool {
        do {
            try FileManager.default.createDirectory(at: journal.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            try Data("restore-to-zero\n".utf8).write(to: journal, options: .atomic)
            // Flush journal before setting the system flag.
            let fd = open(journal.path, O_RDONLY | O_NOFOLLOW)
            guard fd >= 0 else { return false }; defer { close(fd) }
            guard fsync(fd) == 0 else { return false }
            let dir = open(journal.deletingLastPathComponent().path, O_RDONLY)
            guard dir >= 0 else { return false }; defer { close(dir) }
            return fsync(dir) == 0
        } catch { return false }
    }
    @discardableResult private func restore() -> Bool {
        if let owner { retired.insert(owner) }
        owner = nil; leaseEnd = 0; absoluteEnd = 0; wasClosed = false
        guard recoveryRequired || FileManager.default.fileExists(atPath: journal.path) else { return true }
        recoveryRequired = true
        guard writeFlag(false) else { return false }
        do { try FileManager.default.removeItem(at: journal) } catch {
            if FileManager.default.fileExists(atPath: journal.path) { return false }
        }
        recoveryRequired = false; return true
    }
    private func lidClosed() -> Bool? {
        let root = IORegistryEntryFromPath(kIOMainPortDefault, "IOService:/IOResources/IOPMrootDomain")
        guard root != 0 else { return nil }; defer { IOObjectRelease(root) }
        return IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
    }
    private func safe(_ policy: SafetyPolicy) -> Bool {
        let environment = readEnvironment()
        guard let battery = environment.batteryPercent, (0...100).contains(battery), battery > policy.minimumBattery, lidClosed() != nil else { return false }
        return SafetyEngine.evaluate(session: Session(mode: .closedLid, now: 0, duration: nil), environment: environment, policy: policy, now: 0) == .active
    }
    private func check() {
        if owner == nil { if recoveryRequired { _ = restore() }; return }
        guard now < leaseEnd, now < absoluteEnd, safe(policy), sleepDisabled() == true else { _ = restore(); return }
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
            guard self.safe(requestedPolicy) else { if self.owner == token { _ = self.restore() }; reply(false, "Safety conditions not met"); return }
            if self.owner == nil {
                guard !self.recoveryRequired, self.sleepDisabled() == false else { reply(false, "Existing sleep override or recovery pending"); return }
                guard self.journalBeforeWrite() else { reply(false, "Cannot write recovery journal"); return }
                self.recoveryRequired = true
                guard self.writeFlag(true) else { _ = self.restore(); reply(false, "macOS refused sleep override"); return }
                self.owner = token; self.absoluteEnd = self.now + 4 * 3600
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
            let ok = self.restore(); reply(ok, ok ? "Normal sleep restored" : "Recovery pending; watchdog will retry")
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
guard geteuid() == 0, let fingerprint = signingCertificateFingerprint() else { exit(78) }
let delegate = Listener(fingerprint: fingerprint)
let listener = NSXPCListener(machServiceName: helperID)
listener.delegate = delegate; listener.resume()
RunLoop.main.run()
