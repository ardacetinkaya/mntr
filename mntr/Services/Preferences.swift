import Foundation

enum Metric: String, CaseIterable, Identifiable, Codable {
    case cpu = "CPU"
    case memory = "Memory"
    case network = "Network"
    case disk = "Storage"
    case gpu = "GPU"
    case temperature = "CPU temperature"
    case uptime = "Uptime"
    var id: String { rawValue }
}

enum SpeedUnit: String, CaseIterable, Codable {
    case auto = "Automatic"
    case kilo = "KB/s"
    case mega = "MB/s"
}

struct Preferences: Codable {
    var interval = 2
    var fahrenheit = false
    var speedUnit = SpeedUnit.auto
    var visible = Set(Metric.allCases)
    var graphs = true
    var topApps = true
    var alerts = false
    var cpuLimit = 90
    var duration = 60
    var criticalOnly = true
    var diskLimit = 10
    var cooldown = 15

    static func load() -> Self {
        guard let data = UserDefaults.standard.data(forKey: "preferences"),
            let prefs = try? JSONDecoder().decode(Self.self, from: data)
        else { return Self() }
        return prefs
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: "preferences")
    }
}
