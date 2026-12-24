import XCTest

@testable import mntr

final class MonitorTests: XCTestCase {
    func testCPUUsesDeltasAndRejectsBadSamples() {
        let start = Ticks(busy: 100, idle: 200)
        XCTAssertNil(start.usage(since: nil))
        XCTAssertNil(start.usage(since: start))
        XCTAssertEqual(Ticks(busy: 110, idle: 230).usage(since: start), 25)
        XCTAssertEqual(Ticks(busy: 100, idle: 230).usage(since: start), 0)
        XCTAssertNil(Ticks(busy: 10, idle: 230).usage(since: start))
    }

    func testCombinedTrafficAcrossIntervalsAndReconnect() {
        for seconds in [1.0, 2, 5, 10] {
            var reader = NetworkReader()
            let initial = ["Wi-Fi": Traffic(down: 5e9, up: 100), "LAN": Traffic()]
            XCTAssertNil(reader.sample(initial, seconds: nil).rate)
            let current = ["Wi-Fi": Traffic(down: 5e9 + 500, up: 400), "LAN": Traffic(down: 100, up: 50)]
            let value = reader.sample(current, seconds: seconds)
            XCTAssertEqual(value.rate?.down, 600 / seconds)
            XCTAssertEqual(value.rate?.up, 350 / seconds)
            XCTAssertEqual(value.interfaces["Wi-Fi"]?.up, 300 / seconds)
            XCTAssertNil(reader.sample(initial, seconds: seconds).rate)
            XCTAssertNil(reader.sample(nil, seconds: nil).rate)
            let afterWake = reader.sample(current, seconds: seconds)
            XCTAssertNil(afterWake.rate)
            XCTAssertEqual(afterWake.session.down, 600)
            XCTAssertEqual(reader.sample(current, seconds: seconds).rate?.down, 0)
        }
    }

    func testAlertDurationAndCooldown() {
        var alerts = Alerts()
        var prefs = Preferences()
        var sample = Snapshot()
        sample.cpu = 95
        XCTAssertTrue(alerts.evaluate(sample, prefs, gap: false).isEmpty)
        prefs.alerts = true
        for seconds in [0, 45, 59, 60, 61] {
            sample.date = Date(timeIntervalSince1970: Double(seconds))
            XCTAssertEqual(alerts.evaluate(sample, prefs, gap: false).count, seconds == 60 ? 1 : 0)
        }
        sample.date.addTimeInterval(1000)
        XCTAssertTrue(alerts.evaluate(sample, prefs, gap: true).isEmpty)
        sample.cpu = nil
        sample.date.addTimeInterval(60)
        XCTAssertTrue(alerts.evaluate(sample, prefs, gap: false).isEmpty)
        sample.cpu = 100
        XCTAssertTrue(alerts.evaluate(sample, prefs, gap: false).isEmpty)
    }

    func testDiskUsesAvailableSpace() {
        var alerts = Alerts()
        var prefs = Preferences()
        prefs.alerts = true
        var sample = Snapshot()
        for available in [70.0, 51.2, 51.1] {
            sample.startup = Disk(id: "/", name: "Test", total: 512, available: available, free: 40)
            XCTAssertEqual(sample.startup?.reclaimable, available - 40)
            XCTAssertEqual(alerts.evaluate(sample, prefs, gap: false).isEmpty, available >= 51.2)
        }
    }

    func testPressureIsIndependentOfUsage() {
        var alerts = Alerts()
        var prefs = Preferences()
        prefs.alerts = true
        var sample = Snapshot()
        for pressure in [Pressure.normal, .warning, .critical] {
            sample.memory = Memory(used: 15, total: 16, cached: 1, compressed: 2, swap: 0, pressure: pressure)
            XCTAssertEqual(alerts.evaluate(sample, prefs, gap: false).count, pressure == .critical ? 1 : 0)
        }
    }

    func testPreferencesAndFormatting() throws {
        let prefs = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(Preferences()))
        XCTAssertEqual(prefs.visible.count, Metric.allCases.count)
        XCTAssertFalse(prefs.alerts)
        XCTAssertEqual(prefs.interval, 2)
        XCTAssertEqual(Format.percent(nil), "Unavailable")
        XCTAssertEqual(Format.percent(0), "0.0%")
        XCTAssertEqual(Format.uptime(90060), "1d  1h  1m")
    }

    func testRollingMinuteKeepsOnlyRecentSamplesAndBreaksAtGaps() {
        for interval in [1, 2, 5, 10] {
            var history = History()
            for second in stride(from: 0, through: 3600, by: interval) {
                history.append(Snapshot(date: Date(timeIntervalSince1970: Double(second))), gap: false)
            }
            XCTAssertEqual(history.points.count, 60 / interval + 1)
            XCTAssertEqual(history.points.first?.date.timeIntervalSince1970, 3540)
            history.append(Snapshot(date: Date(timeIntervalSince1970: 3620)), gap: true)
            XCTAssertNotEqual(history.points.first?.segment, history.points.last?.segment)
            history.append(Snapshot(date: Date(timeIntervalSince1970: 3700)), gap: true)
            XCTAssertEqual(history.points.count, 1)
        }
    }

    func testChangingThresholdRestartsDuration() {
        var alerts = Alerts()
        var prefs = Preferences()
        prefs.alerts = true
        var sample = Snapshot()
        sample.cpu = 91
        _ = alerts.evaluate(sample, prefs, gap: false)
        sample.cpu = 98
        sample.date.addTimeInterval(60)
        prefs.cpuLimit = 95
        XCTAssertTrue(alerts.evaluate(sample, prefs, gap: false).isEmpty)
    }
}
