import Foundation

actor Sampler {
    private var ticks: Ticks?
    private var previousDate: Date?
    private var network = NetworkReader()
    private var consumers = AppReader()
    private var history = History()
    private var alerts = Alerts()
    private var previousInterval = 2

    func read(_ prefs: Preferences, apps: [Int32: String], reset: Bool) -> (Snapshot, [Point], [String]) {
        var sample = Snapshot()
        let elapsed = previousDate.map { sample.date.timeIntervalSince($0) } ?? 0
        let gap = reset || elapsed <= 0 || elapsed > Double(max(previousInterval, prefs.interval)) * 1.8
        previousInterval = prefs.interval
        previousDate = sample.date

        let next = SystemReader.cpu()
        sample.cpu = next?.usage(since: gap ? nil : ticks)
        ticks = next
        sample.network = network.sample(NetworkReader.counters(), seconds: gap ? nil : elapsed)
        sample.apps = consumers.read(apps, seconds: gap ? nil : elapsed)
        sample.memory = SystemReader.memory()
        sample.uptime = SystemReader.uptime()
        if prefs.visible.contains(.temperature) { sample.temperature = Sensors.cpuTemperature() }
        if prefs.visible.contains(.gpu) { sample.gpu = Sensors.gpuUsage() }
        sample.startup = DiskReader.read(URL(fileURLWithPath: "/"))
        if prefs.visible.contains(.disk) { sample.external = DiskReader.external() }

        history.append(sample, gap: gap)
        return (sample, history.points, alerts.evaluate(sample, prefs, gap: gap))
    }
}

struct History {
    private var segment = 0
    private(set) var points: [Point] = []

    mutating func append(_ sample: Snapshot, gap: Bool) {
        if gap { segment += 1 }
        points.removeAll { sample.date.timeIntervalSince($0.date) > 60 || $0.date >= sample.date }
        points.append(Point(sample, segment: segment))
    }
}
