import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSWindowController {
    private let shortcutStore: ShortcutSettingsStore
    private let launchAtLoginStore: LaunchAtLoginStore
    private let autoDeleteSettingsStore: AutoDeleteSettingsStore
    private let historyCapacitySettingsStore: HistoryCapacitySettingsStore
    private let lanAccessSettingsStore: LANAccessSettingsStore
    private let lanWebServer: LANWebServer

    init(
        shortcutStore: ShortcutSettingsStore,
        launchAtLoginStore: LaunchAtLoginStore,
        autoDeleteSettingsStore: AutoDeleteSettingsStore,
        historyCapacitySettingsStore: HistoryCapacitySettingsStore,
        lanAccessSettingsStore: LANAccessSettingsStore,
        lanWebServer: LANWebServer
    ) {
        self.shortcutStore = shortcutStore
        self.launchAtLoginStore = launchAtLoginStore
        self.autoDeleteSettingsStore = autoDeleteSettingsStore
        self.historyCapacitySettingsStore = historyCapacitySettingsStore
        self.lanAccessSettingsStore = lanAccessSettingsStore
        self.lanWebServer = lanWebServer

        let hostingController = NSHostingController(
            rootView: SettingsView(
                shortcutStore: shortcutStore,
                launchAtLoginStore: launchAtLoginStore,
                autoDeleteSettingsStore: autoDeleteSettingsStore,
                historyCapacitySettingsStore: historyCapacitySettingsStore,
                lanAccessSettingsStore: lanAccessSettingsStore,
                lanWebServer: lanWebServer
            )
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 760),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )

        window.title = "设置"
        window.contentViewController = hostingController
        window.isReleasedWhenClosed = false
        window.center()

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func show() {
        launchAtLoginStore.refreshStatus()

        if let hostingController = window?.contentViewController as? NSHostingController<SettingsView> {
            hostingController.rootView = SettingsView(
                shortcutStore: shortcutStore,
                launchAtLoginStore: launchAtLoginStore,
                autoDeleteSettingsStore: autoDeleteSettingsStore,
                historyCapacitySettingsStore: historyCapacitySettingsStore,
                lanAccessSettingsStore: lanAccessSettingsStore,
                lanWebServer: lanWebServer
            )
        }

        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
