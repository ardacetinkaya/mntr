import ServiceManagement
import SwiftUI
import UserNotifications

struct PreferencesView: View {
    @Bindable var monitor: Monitor
    @State private var login = false
    @State private var message = ""
    @State private var denied = false
    @Environment(\.controlActiveState) private var active

    var body: some View {
        TabView {
            Form {
                Toggle("Launch at Login", isOn: Binding(get: { login }, set: changeLogin))
                if !message.isEmpty { Text(message).foregroundStyle(.secondary) }
                if SMAppService.mainApp.status == .requiresApproval {
                    Button("Open Login Items") { SMAppService.openSystemSettingsLoginItems() }
                }
                Picker("Refresh every", selection: $monitor.prefs.interval) {
                    ForEach([1, 2, 5, 10], id: \.self) { Text("\($0) second\($0 == 1 ? "" : "s")").tag($0) }
                }
                Picker("Temperature", selection: $monitor.prefs.fahrenheit) {
                    Text("Celsius (°C)").tag(false)
                    Text("Fahrenheit (°F)").tag(true)
                }
                Picker("Network speed", selection: $monitor.prefs.speedUnit) {
                    ForEach(SpeedUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
            }.tabItem { Label("General", systemImage: "gearshape") }
            Form {
                Section("Dashboard") {
                    Toggle("Live graphs · last 60 seconds", isOn: $monitor.prefs.graphs)
                    Toggle("Top apps", isOn: $monitor.prefs.topApps)
                }
                Section("Visible metrics") {
                    ForEach(Metric.allCases) { metric in
                        Toggle(
                            metric.rawValue,
                            isOn: Binding(
                                get: { monitor.prefs.visible.contains(metric) },
                                set: {
                                    if $0 {
                                        monitor.prefs.visible.insert(metric)
                                    } else {
                                        monitor.prefs.visible.remove(metric)
                                    }
                                }))
                    }
                }
            }.tabItem { Label("Appearance", systemImage: "rectangle.grid.1x2") }
            Form {
                Toggle("Enable notifications", isOn: $monitor.prefs.alerts)
                    .onChange(of: monitor.prefs.alerts) { _, enabled in
                        if enabled { requestNotifications() }
                    }
                if denied && monitor.prefs.alerts {
                    Text("Allow notifications for mntr in System Settings → Notifications.").foregroundStyle(
                        .secondary)
                }
                Section("Notify me when") {
                    Stepper(
                        "CPU reaches \(monitor.prefs.cpuLimit)%", value: $monitor.prefs.cpuLimit, in: 5...100,
                        step: 5)
                    Stepper(
                        "For \(monitor.prefs.duration) seconds", value: $monitor.prefs.duration, in: 10...600,
                        step: 10)
                    Picker("Memory pressure", selection: $monitor.prefs.criticalOnly) {
                        Text("Critical").tag(true)
                        Text("Warning or critical").tag(false)
                    }
                    Stepper(
                        "Startup disk below \(monitor.prefs.diskLimit)% available",
                        value: $monitor.prefs.diskLimit, in: 1...50)
                    Stepper(
                        "Repeat after \(monitor.prefs.cooldown) minutes", value: $monitor.prefs.cooldown,
                        in: 1...120)
                }
            }.tabItem { Label("Notifications", systemImage: "bell") }
        }
        .formStyle(.grouped).frame(width: 440, height: 465)
        .onChange(of: active, initial: true) { _, _ in
            login = SMAppService.mainApp.status == .enabled
            Task {
                denied =
                    await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                    == .denied
            }
        }
    }

    private func changeLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            message = ""
        } catch { message = error.localizedDescription }
        login = SMAppService.mainApp.status == .enabled
    }

    private func requestNotifications() {
        Task {
            let allowed = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert]
            )
            denied = allowed != true
        }
    }
}
