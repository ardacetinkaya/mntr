import Darwin
import Foundation

struct AppReader {
    private var previous: [Int32: UInt64] = [:]
    private static let nanosPerTick: Double = {
        var clock = mach_timebase_info_data_t()
        mach_timebase_info(&clock)
        return Double(clock.numer) / Double(clock.denom)
    }()

    // Report the main process footprint. Per-process CPU uses one core as 100%.
    mutating func read(_ apps: [Int32: String], seconds: Double?) -> [Consumer] {
        var current: [Int32: UInt64] = [:]
        defer { previous = current }
        return apps.compactMap { pid, name in
            var usage = rusage_info_v2()
            let status = withUnsafeMutablePointer(to: &usage) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                    proc_pid_rusage(pid, RUSAGE_INFO_V2, $0)
                }
            }
            guard status == 0 else { return nil }
            let ticks = usage.ri_user_time + usage.ri_system_time
            current[pid] = ticks
            var cpu: Double?
            if let last = previous[pid], ticks >= last, let seconds, seconds > 0 {
                cpu = Double(ticks - last) * Self.nanosPerTick / 1e9 / seconds * 100
            }
            return Consumer(id: pid, name: name, cpu: cpu, memory: Double(usage.ri_phys_footprint))
        }
    }
}
