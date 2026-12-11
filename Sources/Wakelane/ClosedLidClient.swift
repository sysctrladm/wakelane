import Foundation
import ServiceManagement
import WakelaneMac

final class ClosedLidClient {
    private var connection: NSXPCConnection?
    private var token: String?
    private var inFlight = false
    private var lastRenewal = -Double.infinity
    private(set) var confirmed = false
    var service: SMAppService { .daemon(plistName: daemonPlist) }
    var available: Bool { signingCertificateFingerprint() != nil && service.status == .enabled }

    func begin() { token = UUID().uuidString; confirmed = false; lastRenewal = -.infinity; inFlight = false }
    func renew(now: Double, remaining: Double?, minimumBattery: Int, acOnly: Bool, result: @escaping (Bool, String) -> Void) {
        guard let token, let fingerprint = signingCertificateFingerprint(), service.status == .enabled else { result(false, "Signed helper not authorized"); return }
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
                    result(false, "Closed-lid helper disconnected — session ended")
                }
            }
            new.interruptionHandler = disconnected
            new.invalidationHandler = disconnected
            new.resume(); connection = new
        }
        guard let connection else { result(false, "Helper unavailable"); return }
        inFlight = true
        let finish: (Bool, String) -> Void = { [weak self] ok, message in
            DispatchQueue.main.async {
                guard let self, self.token == token, self.inFlight, self.requestStarted == now else { return }
                self.inFlight = false; self.confirmed = ok
                if ok { self.lastRenewal = now }
                result(ok, message)
            }
        }
        guard let proxy = connection.remoteObjectProxyWithErrorHandler({ error in finish(false, error.localizedDescription) }) as? ClosedLidService else { finish(false, "Helper unavailable"); return }
        proxy.renew(token, seconds: seconds, minimumBattery: minimumBattery, acOnly: acOnly, reply: finish)
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            guard let self, self.token == token, self.inFlight, self.lastRenewal < now else { return }
            // Avoid an older timeout affecting a newer renewal.
            if self.requestStarted == now { finish(false, "Helper response timed out") }
        }
        requestStarted = now
    }
    private var requestStarted = -Double.infinity
    func stop() {
        let previous = connection; let previousToken = token
        token = nil; connection = nil; confirmed = false; inFlight = false; lastRenewal = -.infinity
        guard let previous, let previousToken else { return }
        if let proxy = previous.remoteObjectProxyWithErrorHandler({ _ in previous.invalidate() }) as? ClosedLidService {
            proxy.stop(previousToken) { _, _ in previous.invalidate() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { previous.invalidate() }
        } else { previous.invalidate() }
    }
}
