import Foundation
import UserNotifications

struct Alerts {
    private var previousLimit: Int?
    private var highSince: Date?
    private var lastSent: [String: Date] = [:]

    mutating func evaluate(_ sample: Snapshot, _ prefs: Preferences, gap: Bool) -> [String] {
        if gap || previousLimit != prefs.cpuLimit { highSince = nil }
        previousLimit = prefs.cpuLimit
        guard prefs.alerts else {
            highSince = nil
            return []
        }
        var messages: [String] = []
        let now = sample.date
        if let cpu = sample.cpu, cpu >= Double(prefs.cpuLimit) {
            let start = highSince ?? now
            highSince = start
            if now.timeIntervalSince(start) >= Double(prefs.duration) {
                messages.append(
                    "CPU usage has reached \(prefs.cpuLimit)% or higher for \(prefs.duration) seconds.")
            }
        } else {
            highSince = nil
        }
        if let pressure = sample.memory?.pressure,
            pressure == .critical || (!prefs.criticalOnly && pressure == .warning)
        {
            messages.append("Memory pressure is \(pressure.label.lowercased()).")
        }
        if let remaining = sample.startup?.remainingPercent, remaining < Double(prefs.diskLimit) {
            messages.append("Less than \(prefs.diskLimit)% available on your startup disk.")
        }
        return messages.filter { message in
            guard now.timeIntervalSince(lastSent[message] ?? .distantPast) >= Double(prefs.cooldown * 60)
            else {
                return false
            }
            lastSent[message] = now
            return true
        }
    }

    static func post(_ message: String) {
        let content = UNMutableNotificationContent()
        content.title = "mntr"
        content.body = message
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { NSLog("Notification failed: %@", error.localizedDescription) }
        }
    }
}
