import AppKit
import Foundation
import IOKit.ps
import ServiceManagement
import WakelaneCore
import WakelaneMac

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
    private var powerSourceNotifications: CFRunLoopSource?
    private var observers: [NSObjectProtocol] = []
    private let status = NSStatusBar.system.statusItem(withLength: 28)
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
        RunLoop.main.add(timer, forMode: .common)
        RunLoop.main.add(timer, forMode: .eventTracking)
        self.timer = timer
        // React to actual power-source changes; keep polling for safety and as a fallback.
        if let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            // The source is installed only on the main run loop, and invalidated on quit.
            MainActor.assumeIsolated {
                Unmanaged<AppDelegate>.fromOpaque(context).takeUnretainedValue().tick()
            }
        }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue() {
            powerSourceNotifications = source
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
            CFRunLoopAddSource(CFRunLoopGetMain(), source, CFRunLoopMode(rawValue: RunLoop.Mode.eventTracking.rawValue as CFString))
        }
        let workspace = NSWorkspace.shared.notificationCenter
        observers.append(workspace.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            // Explicit OS sleep wins. Never resume a session automatically after sleep.
            self?.stopSession(message: "Mac went to sleep — session ended")
        })
        observers.append(workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in self?.tick() })
    }
    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        if let source = powerSourceNotifications { CFRunLoopSourceInvalidate(source) }
        powerSourceNotifications = nil
        power.release()
        for observer in observers { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
    }
    private func tick() {
        environment = readEnvironment()
        if let session {
            let time = now
            let next = SafetyEngine.evaluate(session: session, environment: environment, policy: policy, now: time)
            do { try power.apply(next, session: session, now: time) }
            catch { stopSession(message: error.localizedDescription); return }
            if case .stop(let reason) = next {
                stopSession(message: reason.rawValue); return
            }
            decision = next
        }
        refreshStatus()
    }
    private func start(_ mode: WakeMode) {
        power.release()
        let duration = durationMinutes == 0 ? nil : Double(durationMinutes * 60)
        session = Session(mode: mode, now: now, duration: duration)
        lastMessage = ""; tick(); rebuildMenu()
    }
    private func stopSession(message: String) {
        power.release(); session = nil; decision = nil; lastMessage = message
        refreshStatus()
    }
    private func image(_ name: String) -> NSImage? {
        guard let icon = MenuBarIcon(rawValue: name) else { return nil }
        return CupIcon.image(for: icon)
    }
    private func refreshStatus() {
        let icon = MenuBarIcon.resolve(mode: session?.mode, decision: decision).rawValue
        if currentIcon != icon {
            status.button?.image = image(icon) ?? NSImage(systemSymbolName: "cup.and.saucer", accessibilityDescription: "Wakelane")
            status.button?.needsDisplay = true
            currentIcon = icon
        }
        let title: String
        if decision == .waitingForPower { title = "Paused" }
        else if let session, decision == .active { title = session.mode.title }
        else { title = "Normal sleep" }
        let countdown: String
        if let session {
            if let remaining = session.remaining(at: now) {
                let seconds = Int(ceil(remaining))
                countdown = String(format: "%02d:%02d:%02d remaining", seconds / 3600, seconds / 60 % 60, seconds % 60)
            } else { countdown = "Until manually stopped" }
        } else { countdown = lastMessage }
        let detail = decision == .waitingForPower
            ? "Waiting for external power · \(countdown)" : countdown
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
    func menuDidClose(_ menu: NSMenu) { if menu === self.menu { tick() } }
    private func rebuildMenu() {
        menu.removeAllItems()
        headline = item("Wakelane"); details = item("")
        menu.addItem(headline!); menu.addItem(details!); menu.addItem(.separator())
        menu.addItem(item("Normal sleep", #selector(end), tag: 100, icon: "inactive"))
        menu.addItem(item("Keep awake", #selector(startSystem), tag: 101, icon: "active"))
        menu.addItem(item("Keep display awake", #selector(startDisplay), tag: 102, icon: "display"))
        menu.addItem(.separator())
        let durations = NSMenu(); durations.autoenablesItems = false
        for minutes in [15, 30, 60, 120, 240, 0] {
            let label = minutes == 0 ? "Unlimited" : (minutes < 60 ? "\(minutes) minutes" : "\(minutes / 60) hour\(minutes == 60 ? "" : "s")")
            durations.addItem(item(label, #selector(changeDuration(_:)), tag: minutes, checked: minutes == durationMinutes))
        }
        let durationItem = item("Duration for next session"); durationItem.submenu = durations; durationItem.isEnabled = true; menu.addItem(durationItem)
        menu.addItem(item("Pause when unplugged", #selector(togglePauseWhenUnplugged), checked: policy.acOnly, icon: "paused"))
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
    @objc private func togglePauseWhenUnplugged() { policy.acOnly.toggle(); defaults.set(policy.acOnly, forKey: "acOnly"); tick(); rebuildMenu() }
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
        let lines = ["Wakelane \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")", "macOS: \(ProcessInfo.processInfo.operatingSystemVersionString)", "Mode: \(session?.mode.rawValue ?? "off")", "State: \(String(describing: decision))", "Power: \(environment.power.rawValue)", "Battery: \(environment.batteryPercent.map(String.init) ?? "unknown")", "Thermal: \(environment.thermal.rawValue)", "Pause when unplugged: \(policy.acOnly)", "Battery cutoff: \(policy.minimumBattery)%", "Last message: \(lastMessage)"]
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
    }
    @objc private func about() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
        showAlert("Wakelane \(version)", "Stay awake. Stay productive.\n\nNative macOS idle-sleep prevention. Closing the lid follows normal macOS behavior.")
    }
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
