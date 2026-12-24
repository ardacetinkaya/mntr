import SwiftUI

struct Dashboard: View {
    let monitor: Monitor
    let maxHeight: CGFloat
    let settings: () -> Void
    @State private var contentHeight: CGFloat = 600
    @State private var byMemory = false
    private var prefs: Preferences { monitor.prefs }
    private var sample: Snapshot { monitor.sample }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "waveform.path.ecg").foregroundStyle(.teal)
                Text("mntr").font(.title3.bold())
                if prefs.graphs { Text("60s").font(.caption).foregroundStyle(.secondary) }
                Spacer()
                Text(
                    monitor.history.isEmpty
                        ? "Sampling…" : "Updated " + sample.date.formatted(.dateTime.hour().minute().second())
                )
                .font(.caption).foregroundStyle(.secondary)
                Button(action: settings) { Image(systemName: "gearshape") }
                    .buttonStyle(.plain).help("Settings")
            }.padding(.horizontal, 16).frame(height: 44)
            Divider()
            ScrollView {
                VStack(spacing: 0) {
                    if prefs.visible.isEmpty && !prefs.topApps {
                        Text("Choose metrics in Settings.").padding()
                    }
                    ForEach(Metric.allCases.filter { prefs.visible.contains($0) }) { metric in
                        section(metric).padding(.vertical, 9)
                        Divider()
                    }
                    if prefs.topApps { consumers.padding(.vertical, 10) }
                }
                .padding(.horizontal, 16)
                .background(
                    GeometryReader { proxy in
                        Color.clear.onChange(of: proxy.size.height, initial: true) { _, height in
                            contentHeight = ceil(height)
                        }
                    })
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(contentHeight, maxHeight - 46))
        }
        .frame(width: 380)
        .monospacedDigit()
    }

    @ViewBuilder private func section(_ metric: Metric) -> some View {
        switch metric {
        case .cpu:
            row("CPU", "cpu", .blue, Format.percent(sample.cpu))
            if prefs.graphs { Trend(points: monitor.history, key: \.cpu, tint: .blue).padding(.top, 6) }
        case .memory:
            DisclosureGroup {
                detail("Compressed", Format.bytes(sample.memory?.compressed, memory: true))
                detail("Cached files", Format.bytes(sample.memory?.cached, memory: true))
                detail("Swap used", Format.bytes(sample.memory?.swap, memory: true))
            } label: {
                row(
                    "Memory", "memorychip", .purple,
                    sample.memory.map {
                        "\(Format.bytes($0.used, memory: true)) / \(Format.bytes($0.total, memory: true)) · \(Format.percent($0.percent))"
                    } ?? Format.missing)
            }
            detail("Pressure", sample.memory?.pressure?.label ?? Format.missing)
            if prefs.graphs { Trend(points: monitor.history, key: \.memory, tint: .purple).padding(.top, 5) }
        case .network:
            DisclosureGroup {
                ForEach(sample.network.interfaces.keys.sorted(), id: \.self) { name in
                    detail(name, rates(sample.network.interfaces[name]))
                }
                let session = sample.network.session
                detail("Since launch", "↓ \(Format.bytes(session.down))  ↑ \(Format.bytes(session.up))")
            } label: {
                HStack {
                    Label("Network", systemImage: "network").fontWeight(.medium)
                    Spacer()
                    Text("↓ " + Format.speed(sample.network.rate?.down, prefs.speedUnit)).foregroundStyle(
                        .teal)
                    Text("↑ " + Format.speed(sample.network.rate?.up, prefs.speedUnit)).foregroundStyle(
                        .orange)
                }.font(.callout)
            }
            if prefs.graphs {
                Trend(points: monitor.history, key: \.down, tint: .teal, network: true).padding(.top, 6)
            }
        case .disk:
            DisclosureGroup {
                if let disk = sample.startup { diskDetails(disk) }
                ForEach(sample.external) { disk in diskDetails(disk) }
            } label: {
                row("Storage", "internaldrive", .indigo, diskSummary(sample.startup))
            }
            if let disk = sample.startup, let left = disk.remainingPercent {
                ProgressView(value: 100 - left, total: 100).tint(.indigo)
                detail("Available", Format.bytes(disk.available))
            }
        case .gpu: row("GPU", "square.3.layers.3d", .green, Format.percent(sample.gpu))
        case .temperature:
            row(
                sample.temperature == nil ? "CPU temperature" : "CPU temperature · P-core max",
                "thermometer.medium", .orange,
                sample.temperature.map {
                    prefs.fahrenheit
                        ? String(format: "%.1f °F", $0 * 1.8 + 32) : String(format: "%.1f °C", $0)
                } ?? Format.missing
            ).help("Highest available performance-core sensor reading")
        case .uptime: row("Uptime", "clock", .secondary, Format.uptime(sample.uptime))
        }
    }

    private func row(_ title: String, _ symbol: String, _ color: Color, _ value: String) -> some View {
        HStack {
            Image(systemName: symbol).frame(width: 17).foregroundStyle(color)
            Text(title).fontWeight(.medium)
            Spacer()
            Text(value).foregroundStyle(value == Format.missing ? .secondary : .primary)
        }.lineLimit(1).minimumScaleFactor(0.8)
    }

    private func detail(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name)
            Spacer()
            Text(value).layoutPriority(1)
        }
        .foregroundStyle(.secondary).font(.callout).padding(.top, 3)
    }

    private func rates(_ traffic: Traffic?) -> String {
        "↓ \(Format.speed(traffic?.down, prefs.speedUnit))  ↑ \(Format.speed(traffic?.up, prefs.speedUnit))"
    }

    private func diskSummary(_ disk: Disk?) -> String {
        guard let disk, let available = disk.available, let left = disk.remainingPercent else {
            return Format.missing
        }
        return
            "\(Format.bytes(disk.total - available)) / \(Format.bytes(disk.total)) · \(Format.percent(100 - left))"
    }

    private func diskDetails(_ disk: Disk) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(disk.name).fontWeight(.medium).padding(.top, 6)
            if disk.id != "/" {
                detail("Used / capacity", diskSummary(disk))
                detail("Available", Format.bytes(disk.available))
            }
            detail("Free", Format.bytes(disk.free))
            detail("Reclaimable estimate", Format.bytes(disk.reclaimable))
        }
    }

    private var consumers: some View {
        let apps = sample.apps.filter { byMemory || $0.cpu != nil }.sorted {
            byMemory ? $0.memory > $1.memory : ($0.cpu ?? 0) > ($1.cpu ?? 0)
        }
        return VStack(spacing: 3) {
            HStack {
                Text("Top apps").fontWeight(.medium)
                Text(byMemory ? "Main process" : "100% = 1 core").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Picker("Sort", selection: $byMemory) {
                    Text("CPU").tag(false)
                    Text("Memory").tag(true)
                }.labelsHidden().pickerStyle(.segmented).frame(width: 140)
            }
            if apps.isEmpty { detail("Main processes", Format.missing) }
            ForEach(apps.prefix(3)) { app in
                detail(app.name, byMemory ? Format.bytes(app.memory, memory: true) : Format.percent(app.cpu))
            }
        }.help("Main processes only. 100% CPU equals one core.")
    }
}
