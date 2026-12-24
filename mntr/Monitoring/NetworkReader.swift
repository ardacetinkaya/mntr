import Foundation
import SystemConfiguration

struct NetworkReader {
    private var previous: [String: Traffic] = [:]
    private var session = Traffic()

    static func counters() -> [String: Traffic]? {
        // Count physical interfaces only, never their VPN tunnel or loopback copies.
        guard let devices = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface],
            let store = SCDynamicStoreCreate(nil, "mntr" as CFString, nil, nil)
        else { return nil }
        var result: [String: Traffic] = [:]
        for device in devices {
            guard let id = SCNetworkInterfaceGetBSDName(device) as String?, id.hasPrefix("en") else {
                continue
            }
            let key = "State:/Network/Interface/\(id)/Link" as CFString
            let link = SCDynamicStoreCopyValue(store, key) as? [String: Any]
            guard link?["Active"] as? Bool == true else { continue }
            // IFMIB provides full counters even when routing messages truncate to 32 bits.
            var mib = [
                CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_IFDATA, Int32(if_nametoindex(id)), IFDATA_GENERAL,
            ]
            var info = ifmibdata()
            var size = MemoryLayout.size(ofValue: info)
            guard sysctl(&mib, 6, &info, &size, nil, 0) == 0 else { return nil }
            let data = info.ifmd_data
            let label = SCNetworkInterfaceGetLocalizedDisplayName(device) as String? ?? "Network"
            let name = label.contains(id) ? label : "\(label) (\(id))"
            result[name] = Traffic(down: Double(data.ifi_ibytes), up: Double(data.ifi_obytes))
        }
        return result
    }

    mutating func sample(_ current: [String: Traffic]?, seconds: Double?) -> Network {
        defer { previous = current ?? [:] }
        var network = Network(session: session)
        guard let current, let seconds, seconds > 0 else { return network }
        var total = Traffic()
        for (name, value) in current {
            guard let old = previous[name], value.down >= old.down, value.up >= old.up else { continue }
            let delta = Traffic(down: value.down - old.down, up: value.up - old.up)
            network.interfaces[name] = Traffic(down: delta.down / seconds, up: delta.up / seconds)
            session.add(delta)
            total.add(delta)
        }
        if !network.interfaces.isEmpty && network.interfaces.count == current.count {
            network.rate = Traffic(down: total.down / seconds, up: total.up / seconds)
        }
        network.session = session
        return network
    }
}
