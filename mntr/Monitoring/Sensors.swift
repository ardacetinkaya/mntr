import Foundation
import IOKit

enum Sensors {
    static func gpuUsage() -> Double? {
        let device = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOAccelerator"))
        guard device != 0 else { return nil }
        defer { IOObjectRelease(device) }
        let stats =
            IORegistryEntryCreateCFProperty(device, "PerformanceStatistics" as CFString, nil, 0)?
            .takeRetainedValue() as? [String: Any]
        guard let value = stats?["Device Utilization %"] as? Double, (0...100).contains(value) else {
            return nil
        }
        return value
    }

    // Only use mapped CPU probes. SMC names aren't stable across Mac models.
    static func cpuTemperature() -> Double? {
        guard model == "Mac16,10" else { return nil }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        var connection: io_connect_t = 0
        guard IOServiceOpen(service, mach_task_self_, 0, &connection) == KERN_SUCCESS else { return nil }
        defer { IOServiceClose(connection) }
        let keys = ["Tp01", "Tp05", "Tp09", "Tp0D"]
        return keys.compactMap { temperature($0, connection) }.max()
    }

    static let model: String = {
        var bytes = [CChar](repeating: 0, count: 128)
        var size = bytes.count
        guard sysctlbyname("hw.model", &bytes, &size, nil, 0) == 0 else { return "" }
        return String(cString: bytes)
    }()

    // AppleSMC's 80-byte KeyData layout. Query type and length before a read.
    private static func temperature(_ key: String, _ connection: io_connect_t) -> Double? {
        var input = [UInt8](repeating: 0, count: 80)
        var output = input
        func request(_ command: UInt8) -> Bool {
            input[42] = command
            var size = 80
            let status = IOConnectCallStructMethod(connection, 2, &input, 80, &output, &size)
            return status == KERN_SUCCESS && size == 80 && output[40] == 0
        }
        input.replaceSubrange(0..<4, with: key.utf8.reversed())
        guard request(9), output[28] == 4, output[32..<36].elementsEqual(" tlf".utf8) else { return nil }
        input[28] = 4
        guard request(5) else { return nil }
        let value = output.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 48, as: Float.self) }
        return (1...125).contains(value) ? Double(value) : nil
    }
}
