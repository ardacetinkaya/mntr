import Foundation

enum DiskReader {
    private static let keys: Set<URLResourceKey> = [
        .volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey,
        .volumeAvailableCapacityForImportantUsageKey, .volumeIsInternalKey,
        .volumeIsLocalKey, .volumeIsBrowsableKey,
    ]

    static func read(_ url: URL, external: Bool = false) -> Disk? {
        guard let values = try? url.resourceValues(forKeys: keys),
            let capacity = values.volumeTotalCapacity, capacity > 0
        else { return nil }
        if external
            && (values.volumeIsInternal != false || values.volumeIsLocal != true
                || values.volumeIsBrowsable != true || !url.path.hasPrefix("/Volumes/"))
        {
            return nil
        }
        let free = values.volumeAvailableCapacity.flatMap { (0...capacity).contains($0) ? Double($0) : nil }
        let available = values.volumeAvailableCapacityForImportantUsage.flatMap {
            (0...Int64(capacity)).contains($0) ? Double($0) : nil
        }
        return Disk(
            id: url.path, name: values.volumeName ?? url.lastPathComponent,
            total: Double(capacity), available: available, free: free)
    }

    static func external() -> [Disk] {
        let urls =
            FileManager.default.mountedVolumeURLs(
                includingResourceValuesForKeys: nil,
                options: .skipHiddenVolumes) ?? []
        return urls.filter { $0.path.hasPrefix("/Volumes/") }.compactMap { read($0, external: true) }
    }
}
