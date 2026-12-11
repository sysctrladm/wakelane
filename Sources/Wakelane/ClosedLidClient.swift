import Foundation
import ServiceManagement
import WakelaneMac

final class ClosedLidClient {
    private var connection: NSXPCConnection?
    private var token: String?
    private var requestID: UUID?
    private var inFlight: Bool { requestID != nil }
    private var lastRenewal = -Double.infinity
    private(set) var confirmed = false
    private(set) var lastEvent = "Not started"
    private(set) var lastStop = "No stop requested"
    var service: SMAppService { .daemon(plistName: daemonPlist) }
    var available: Bool { signingCertificateFingerprint() != nil && service.status == .enabled }

    func begin() { token = UUID().uuidString; confirmed = false; lastRenewal = -.infinity; requestID = nil; lastEvent = "Starting helper handshake"; lastStop = "Not requested" }
    func renew(now: Double, remaining: Double?, minimumBattery: Int, acOnly: Bool, result: @escaping (Bool, String) -> Void) {
        guard let token, let fingerprint = signingCertificateFingerprint(), service.status == .enabled else { lastEvent = "Signed helper not authorized (service status: \(service.status.rawValue))"; result(false, lastEvent); return }
        if inFlight || now - lastRenewal < 5 { return }
        let seconds = min(20, remaining ?? 20)
        guard seconds > 0 else { result(false, "Session finished"); return }
        if connection == nil {
            let new = NSXPCConnection(machServiceName: helperID, options: .privileged)
            new.setCodeSigningRequirement(requirement(identifier: helperID, fingerprint: fingerprint))
            new.remoteObjectInterface = NSXPCInterface(with: ClosedLidService.self)
            let disconnected: () -> Void = { [weak self] in
                DispatchQueue.main.async {
                    guard let self, self.token == token else { return }
                    self.confirmed = false
                    self.requestID = nil
                    self.lastEvent = "Closed-lid helper disconnected; check Login Items & Extensions and helper logs"
                    result(false, self.lastEvent)
                }
            }
            new.interruptionHandler = disconnected
            new.invalidationHandler = disconnected
            new.resume(); connection = new
        }
        guard let connection else { result(false, "Helper unavailable"); return }
        let request = UUID()
        requestID = request
        lastEvent = confirmed ? "Renewing helper lease" : "Waiting for authenticated helper response"
        let finish: (Bool, String) -> Void = { [weak self] ok, message in
            DispatchQueue.main.async {
                guard let self, self.token == token, self.requestID == request else { return }
                self.requestID = nil; self.confirmed = ok
                self.lastEvent = message
                if ok { self.lastRenewal = now }
                result(ok, message)
            }
        }
        guard let proxy = connection.remoteObjectProxyWithErrorHandler({ error in
            let ns = error as NSError
            finish(false, "XPC error \(ns.domain) (\(ns.code)): \(ns.localizedDescription)")
        }) as? ClosedLidService else { finish(false, "Helper unavailable"); return }
        proxy.renew(token, seconds: seconds, minimumBattery: minimumBattery, acOnly: acOnly, reply: finish)
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            guard let self, self.token == token, self.requestID == request else { return }
            finish(false, "Helper response timed out (10 seconds)")
        }
    }
    func stop() {
        let previous = connection; let previousToken = token
        token = nil; connection = nil; confirmed = false; requestID = nil; lastRenewal = -.infinity
        guard let previous, let previousToken else { return }
        lastStop = "Awaiting helper restoration acknowledgement"
        let report: (String) -> Void = { [weak self] message in
            DispatchQueue.main.async {
                guard let self, self.token == nil, self.lastStop == "Awaiting helper restoration acknowledgement" else { return }
                self.lastStop = message
            }
        }
        if let proxy = previous.remoteObjectProxyWithErrorHandler({ error in
            report("Stop not acknowledged: \(error.localizedDescription); watchdog recovery pending")
            previous.invalidate()
        }) as? ClosedLidService {
            proxy.stop(previousToken) { ok, message in
                report(ok ? message : "Stop failed: \(message)")
                previous.invalidate()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                report("Stop acknowledgement timed out; check pmset -g; watchdog recovery pending")
                previous.invalidate()
            }
        } else {
            report("Stop proxy unavailable; watchdog recovery pending")
            previous.invalidate()
        }
    }
}
