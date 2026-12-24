import AppKit
import Observation

@MainActor @Observable
final class Monitor {
    var prefs = Preferences.load() {
        didSet {
            prefs.save()
            if oldValue.interval != prefs.interval { schedule() }
        }
    }
    private(set) var sample = Snapshot()
    private(set) var history: [Point] = []
    private let sampler = Sampler()
    private var timer: Timer?
    private var busy = false
    private var reset = true

    func start() {
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(wake),
            name: NSWorkspace.didWakeNotification, object: nil)
        schedule()
        refresh()
    }

    @objc private func wake() {
        reset = true
        history.removeAll()
        refresh()
    }

    private func schedule() {
        timer?.invalidate()
        let timer = Timer(timeInterval: Double(prefs.interval), repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func refresh() {
        guard !busy else { return }
        busy = true
        var apps: [Int32: String] = [:]
        if prefs.topApps {
            for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
                apps[app.processIdentifier] = app.localizedName ?? "App"
            }
        }
        let restart = reset
        reset = false
        Task {
            let (reading, points, messages) = await sampler.read(prefs, apps: apps, reset: restart)
            busy = false
            if reset {
                refresh()
                return
            }
            sample = reading
            history = points
            if prefs.alerts { messages.forEach(Alerts.post) }
        }
    }
}
