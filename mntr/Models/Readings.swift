import Foundation

enum Pressure: Int, CaseIterable {
    case normal = 1
    case warning = 2
    case critical = 4
    var label: String {
        switch self {
        case .normal: "Normal"
        case .warning: "Warning"
        case .critical: "Critical"
        }
    }
}

struct Memory {
    let used, total, cached, compressed: Double
    let swap: Double?
    let pressure: Pressure?
    var percent: Double { used / total * 100 }
}

struct Disk: Identifiable {
    let id, name: String
    let total: Double
    let available, free: Double?
    var remainingPercent: Double? { available.map { $0 / total * 100 } }
    var reclaimable: Double? {
        guard let available, let free, available >= free else { return nil }
        return available - free
    }
}

struct Traffic {
    var down = 0.0
    var up = 0.0
    mutating func add(_ value: Traffic) {
        down += value.down
        up += value.up
    }
}

struct Network {
    var rate: Traffic?
    var interfaces: [String: Traffic] = [:]
    var session = Traffic()
}

struct Consumer: Identifiable {
    let id: Int32
    let name: String
    let cpu: Double?
    let memory: Double
}

struct Snapshot {
    var date = Date()
    var cpu, temperature, gpu, uptime: Double?
    var memory: Memory?
    var startup: Disk?
    var external: [Disk] = []
    var network = Network()
    var apps: [Consumer] = []
}

struct Point: Identifiable {
    let date: Date
    let cpu, memory, down, up: Double?
    let segment: Int
    var id: Date { date }

    init(_ sample: Snapshot, segment: Int) {
        date = sample.date
        cpu = sample.cpu
        memory = sample.memory?.percent
        down = sample.network.rate?.down
        up = sample.network.rate?.up
        self.segment = segment
    }
}
