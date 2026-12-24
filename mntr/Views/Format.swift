import Foundation

enum Format {
    static let missing = "Unavailable"
    static func percent(_ value: Double?) -> String {
        value.map { String(format: "%.1f%%", $0) } ?? missing
    }

    static func bytes(_ value: Double?, memory: Bool = false) -> String {
        guard let value else { return missing }
        let base = memory ? 1024.0 : 1000.0
        let units = memory ? ["B", "KiB", "MiB", "GiB", "TiB"] : ["B", "KB", "MB", "GB", "TB"]
        var amount = value
        var unit = 0
        while amount >= base && unit < units.count - 1 {
            amount /= base
            unit += 1
        }
        return String(format: amount < 10 && unit > 0 ? "%.2f %@" : "%.1f %@", amount, units[unit])
    }

    static func speed(_ value: Double?, _ unit: SpeedUnit) -> String {
        guard let value else { return missing }
        switch unit {
        case .auto: return bytes(value) + "/s"
        case .kilo: return String(format: "%.1f KB/s", value / 1000)
        case .mega: return String(format: "%.2f MB/s", value / 1e6)
        }
    }

    static func uptime(_ value: Double?) -> String {
        guard let value else { return missing }
        let mins = Int(value / 60)
        return "\(mins / 1440)d  \(mins / 60 % 24)h  \(mins % 60)m"
    }
}
