import Darwin
import Foundation

struct Ticks {
    let busy, idle: UInt64

    func usage(since last: Ticks?) -> Double? {
        guard let last, busy >= last.busy, idle >= last.idle else { return nil }
        let work = busy - last.busy
        let total = work + (idle - last.idle)
        return total > 0 ? 100 * Double(work) / Double(total) : nil
    }
}

enum SystemReader {
    private static let host = mach_host_self()

    private static func kernel<T>(_ key: String, _ initial: T) -> T? {
        var value = initial
        var size = MemoryLayout<T>.size
        let status = withUnsafeMutableBytes(of: &value) {
            sysctlbyname(key, $0.baseAddress, &size, nil, 0)
        }
        return status == 0 && size == MemoryLayout<T>.size ? value : nil
    }

    static func uptime() -> Double? {
        guard let boot = kernel("kern.boottime", timeval()) else { return nil }
        let elapsed = Date().timeIntervalSince1970 - Double(boot.tv_sec) - Double(boot.tv_usec) / 1e6
        return elapsed >= 0 ? elapsed : nil
    }

    static func cpu() -> Ticks? {
        var data = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: data) / 4)
        let result = withUnsafeMutablePointer(to: &data) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let (user, system, idle, nice) = data.cpu_ticks
        return Ticks(busy: UInt64(user) + UInt64(system) + UInt64(nice), idle: UInt64(idle))
    }

    static func memory() -> Memory? {
        var vm = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: vm) / 4)
        let result = withUnsafeMutablePointer(to: &vm) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let page = Double(getpagesize())
        let total = Double(ProcessInfo.processInfo.physicalMemory)
        let compressed = Double(vm.compressor_page_count) * page
        // Purgeable pages can be reclaimed. Count physical compressor pages only.
        let app = Double(vm.internal_page_count) - Double(vm.purgeable_count)
        let used = (app + Double(vm.wire_count)) * page + compressed
        guard app >= 0, used <= total else { return nil }
        return Memory(
            used: used, total: total,
            cached: (Double(vm.external_page_count) + Double(vm.purgeable_count)) * page,
            compressed: compressed,
            swap: kernel("vm.swapusage", xsw_usage()).map { Double($0.xsu_used) },
            pressure: kernel("kern.memorystatus_vm_pressure_level", Int32(0))
                .flatMap { Pressure(rawValue: Int($0)) })
    }
}
