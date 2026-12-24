import AppKit
import SwiftUI
import UserNotifications

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate, UNUserNotificationCenterDelegate
{
    private let monitor = Monitor()
    private let panel = NSPopover()
    private var settings: NSWindow?
    private var item: NSStatusItem!
    private let menu = NSMenu()

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard NSClassFromString("XCTestCase") == nil else { return }
        configure()
    }

    private func configure() {
        panel.delegate = self
        UNUserNotificationCenter.current().delegate = self
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "waveform.path.ecg", accessibilityDescription: "mntr")
            button.toolTip = "mntr"
            button.target = self
            button.action = #selector(click)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",").target =
            self
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit mntr", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        panel.behavior = .transient
        panel.animates = false
        monitor.start()
    }

    func popoverDidClose(_ notification: Notification) {
        // Release SwiftUI subscriptions while the background sampler keeps running.
        panel.contentViewController = nil
    }

    @objc private func click() {
        guard let button = item.button else { return }
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            panel.performClose(nil)
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY + 4), in: button)
        } else if panel.isShown {
            panel.performClose(nil)
        } else {
            let maxHeight = min(730, (button.window?.screen?.visibleFrame.height ?? 800) - 48)
            let view = Dashboard(monitor: monitor, maxHeight: maxHeight) { [weak self] in self?.openSettings()
            }
            let host = NSHostingController(rootView: view)
            host.sizingOptions = [.preferredContentSize]
            panel.contentViewController = host
            panel.contentSize = host.view.fittingSize
            panel.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    @objc private func openSettings() {
        panel.performClose(nil)
        if settings == nil {
            let window = NSWindow(
                contentViewController: NSHostingController(rootView: PreferencesView(monitor: monitor)))
            window.title = "mntr Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            settings = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions { [.banner] }
}
