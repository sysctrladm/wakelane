import AppKit
import Foundation
import ServiceManagement
import WakelaneCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let power = PowerAssertions()
    private let clock = ContinuousClock()
    private lazy var origin = clock.now
    private var now: TimeInterval {
        let parts = origin.duration(to: clock.now).components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }
    private var session: Session?
    private var decision: Decision?
    private var durationMinutes = 120 // 0 = unlimited
    private var policy = SafetyPolicy()
    private var lastMessage = "Normal macOS sleep"
    private var environment = Environment(power: .unknown, batteryPercent: nil, thermal: .unknown)
    private var timer: Timer?
    private var observers: [NSObjectProtocol] = []
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private var headline: NSMenuItem?
    private var details: NSMenuItem?
    private var powerLine: NSMenuItem?
    private var thermalLine: NSMenuItem?
    private var currentIcon = ""
    private let defaults = UserDefaults.standard

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: ["duration": 120, "acOnly": false, "batteryLimit": 20])
        let savedDuration = defaults.integer(forKey: "duration")
        durationMinutes = [0, 15, 30, 60, 120, 240].contains(savedDuration) ? savedDuration : 120
        policy = SafetyPolicy(acOnly: defaults.bool(forKey: "acOnly"), minimumBattery: defaults.integer(forKey: "batteryLimit"))
        _ = now // initialize monotonic origin
        menu.delegate = self; menu.autoenablesItems = false; status.menu = menu
        rebuildMenu(); tick()
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common); self.timer = timer
        let workspace = NSWorkspace.shared.notificationCenter
        observers.append(workspace.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            // Explicit OS sleep wins. Never resume a session automatically after sleep.
            self?.stopSession(message: "Mac went to sleep — session ended")
        })
        observers.append(workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in self?.tick() })
    }
    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate(); power.release()
        for observer in observers { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
    }
    private func tick() {
        environment = readEnvironment()
        if let session {
            let time = now
            decision = SafetyEngine.evaluate(session: session, environment: environment, policy: policy, now: time)
            switch decision {
            case .active:
                do { try power.maintain(mode: session.mode, now: time, remaining: session.remaining(at: time)) }
                catch { stopSession(message: error.localizedDescription); return }
            case .waitingForPower: power.release()
            case .stop(let reason): stopSession(message: reason.rawValue); return
            case nil: power.release()
            }
        }
        refreshStatus()
    }
    private func start(_ mode: WakeMode) {
        power.release()
        session = Session(mode: mode, now: now, duration: durationMinutes == 0 ? nil : Double(durationMinutes * 60))
        lastMessage = ""; tick(); rebuildMenu()
    }
    private func stopSession(message: String) {
        power.release(); session = nil; decision = nil; lastMessage = message
        refreshStatus()
    }
    private func image(_ name: String) -> NSImage? {
        let size = NSSize(width: 22, height: 20)
        let image = NSImage(size: size)
        for suffix in ["", "@2x"] {
            guard let url = Bundle.main.url(forResource: name + suffix, withExtension: "png", subdirectory: "MenuBar"),
                  let data = try? Data(contentsOf: url),
                  let rep = NSBitmapImageRep(data: data) else { continue }
            rep.size = size
            image.addRepresentation(rep)
        }
        guard !image.representations.isEmpty else { return nil }
        image.isTemplate = true
        return image
    }
    private func refreshStatus() {
        let icon = decision == .waitingForPower ? "paused" : (decision == .active ? "active" : "inactive")
        if currentIcon != icon {
            status.button?.image = image(icon) ?? NSImage(systemSymbolName: "cup.and.saucer", accessibilityDescription: "Wakelane")
            currentIcon = icon
        }
        let title: String
        if decision == .waitingForPower { title = "Waiting for power" }
        else if let session, decision == .active { title = session.mode.title }
        else { title = "Normal sleep" }
        let detail: String
        if let session {
            if let remaining = session.remaining(at: now) {
                let seconds = Int(ceil(remaining))
                detail = String(format: "%02d:%02d:%02d remaining", seconds / 3600, seconds / 60 % 60, seconds % 60)
            } else { detail = "Until manually stopped" }
        } else { detail = lastMessage }
        status.button?.toolTip = "Wakelane — \(title) · \(detail)"
        status.button?.setAccessibilityLabel("Wakelane, \(title)")
        headline?.title = "Wakelane · \(title)"
        details?.title = detail
        powerLine?.title = "Power: \(environment.power == .ac ? "AC" : environment.power.rawValue.capitalized) · \(environment.batteryPercent.map { "\($0)%" } ?? "—")"
        thermalLine?.title = "Thermal: \(environment.thermal.rawValue.capitalized)"
        menu.item(withTag: 100)?.state = session == nil ? .on : .off
        menu.item(withTag: 101)?.state = session?.mode == .system ? .on : .off
        menu.item(withTag: 102)?.state = session?.mode == .display ? .on : .off
        menu.item(withTag: 103)?.isEnabled = session != nil
    }
    private func item(_ title: String, _ action: Selector? = nil, tag: Int = 0, checked: Bool = false, icon: String? = nil, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self; item.tag = tag; item.state = checked ? .on : .off; item.isEnabled = action != nil
        if let icon { item.image = image(icon) }
        return item
    }
    func menuWillOpen(_ menu: NSMenu) { if menu === self.menu { tick(); rebuildMenu() } }
    private func rebuildMenu() {
        menu.removeAllItems()
        headline = item("Wakelane"); details = item("")
        menu.addItem(headline!); menu.addItem(details!); menu.addItem(.separator())
        menu.addItem(item("Normal sleep", #selector(end), tag: 100, icon: "inactive"))
        menu.addItem(item("Keep awake", #selector(startSystem), tag: 101, icon: "active"))
        menu.addItem(item("Keep display awake", #selector(startDisplay), tag: 102, icon: "active"))
        menu.addItem(item("Closed-lid mode — not available yet", nil, icon: "closed-lid"))
        menu.addItem(.separator())
        let durations = NSMenu(); durations.autoenablesItems = false
        for minutes in [15, 30, 60, 120, 240, 0] {
            let label = minutes == 0 ? "Unlimited" : (minutes < 60 ? "\(minutes) minutes" : "\(minutes / 60) hour\(minutes == 60 ? "" : "s")")
            durations.addItem(item(label, #selector(changeDuration(_:)), tag: minutes, checked: minutes == durationMinutes))
        }
        let durationItem = item("Duration for next session"); durationItem.submenu = durations; durationItem.isEnabled = true; menu.addItem(durationItem)
        menu.addItem(item("Only while connected to power", #selector(toggleAC), checked: policy.acOnly))
        let batteryMenu = NSMenu(); batteryMenu.autoenablesItems = false
        for value in [10, 15, 20, 25, 30, 40, 50] { batteryMenu.addItem(item("\(value)%", #selector(changeBattery(_:)), tag: value, checked: value == policy.minimumBattery)) }
        let batteryItem = item("Stop on battery at \(policy.minimumBattery)%"); batteryItem.submenu = batteryMenu; batteryItem.isEnabled = true; menu.addItem(batteryItem)
        menu.addItem(item("Thermal protection always on"))
        menu.addItem(.separator())
        powerLine = item(""); thermalLine = item("")
        menu.addItem(powerLine!); menu.addItem(thermalLine!)
        menu.addItem(item("End session", #selector(end), tag: 103))
        menu.addItem(.separator())
        let login = SMAppService.mainApp.status
        menu.addItem(item(login == .requiresApproval ? "Launch at login — approval needed" : "Launch at login", #selector(toggleLogin), checked: login == .enabled))
        menu.addItem(item("Copy diagnostics", #selector(copyDiagnostics)))
        menu.addItem(item("About Wakelane", #selector(about)))
        menu.addItem(item("Quit Wakelane", #selector(quit), key: "q"))
        refreshStatus()
    }
    @objc private func startSystem() { start(.system) }
    @objc private func startDisplay() { start(.display) }
    @objc private func end() { stopSession(message: "Normal macOS sleep"); rebuildMenu() }
    @objc private func changeDuration(_ sender: NSMenuItem) { durationMinutes = sender.tag; defaults.set(durationMinutes, forKey: "duration"); rebuildMenu() }
    @objc private func toggleAC() { policy.acOnly.toggle(); defaults.set(policy.acOnly, forKey: "acOnly"); tick(); rebuildMenu() }
    @objc private func changeBattery(_ sender: NSMenuItem) { policy.minimumBattery = sender.tag; defaults.set(sender.tag, forKey: "batteryLimit"); tick(); rebuildMenu() }
    @objc private func toggleLogin() {
        do {
            switch SMAppService.mainApp.status {
            case .enabled: try SMAppService.mainApp.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default: try SMAppService.mainApp.register()
            }
        } catch { showAlert("Launch at login", error.localizedDescription) }
        rebuildMenu()
    }
    @objc private func copyDiagnostics() {
        let lines = ["Wakelane \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")", "macOS: \(ProcessInfo.processInfo.operatingSystemVersionString)", "Mode: \(session?.mode.rawValue ?? "off")", "State: \(String(describing: decision))", "Power: \(environment.power.rawValue)", "Battery: \(environment.batteryPercent.map(String.init) ?? "unknown")", "Thermal: \(environment.thermal.rawValue)", "AC only: \(policy.acOnly)", "Battery cutoff: \(policy.minimumBattery)%", "Last message: \(lastMessage)", "Closed-lid override: not implemented"]
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
    }
    @objc private func about() { showAlert("Wakelane 0.1.1", "Stay awake. Stay productive.\n\nNative macOS sleep prevention. No root privileges or persistent power-setting changes. Closing the lid can still put your Mac to sleep. This is a developer preview.") }
    @objc private func quit() { NSApplication.shared.terminate(nil) }
    private func showAlert(_ title: String, _ message: String) {
        let alert = NSAlert(); alert.messageText = title; alert.informativeText = message; alert.addButton(withTitle: "OK")
        NSApplication.shared.activate(ignoringOtherApps: true); alert.runModal()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
