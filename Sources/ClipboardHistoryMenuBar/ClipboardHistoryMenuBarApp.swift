import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let shortcutStore = ShortcutSettingsStore()
    let launchAtLoginStore = LaunchAtLoginStore()
    let autoDeleteSettingsStore = AutoDeleteSettingsStore()
    let historyCapacitySettingsStore = HistoryCapacitySettingsStore()
    let lanAccessSettingsStore = LANAccessSettingsStore()
    lazy var store = ClipboardHistoryStore(
        autoDeleteSettingsStore: autoDeleteSettingsStore,
        historyCapacitySettingsStore: historyCapacitySettingsStore
    )
    lazy var lanWebServer = LANWebServer(store: store, settingsStore: lanAccessSettingsStore)

    private var statusBarController: StatusBarController?
    private var settingsWindowController: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        _ = lanWebServer
        settingsWindowController = SettingsWindowController(
            shortcutStore: shortcutStore,
            launchAtLoginStore: launchAtLoginStore,
            autoDeleteSettingsStore: autoDeleteSettingsStore,
            historyCapacitySettingsStore: historyCapacitySettingsStore,
            lanAccessSettingsStore: lanAccessSettingsStore,
            lanWebServer: lanWebServer
        )
        statusBarController = StatusBarController(
            store: store,
            shortcutStore: shortcutStore,
            settingsWindowController: settingsWindowController
        )
    }
}

@main
struct ClipboardHistoryMenuBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView(
                shortcutStore: appDelegate.shortcutStore,
                launchAtLoginStore: appDelegate.launchAtLoginStore,
                autoDeleteSettingsStore: appDelegate.autoDeleteSettingsStore,
                historyCapacitySettingsStore: appDelegate.historyCapacitySettingsStore,
                lanAccessSettingsStore: appDelegate.lanAccessSettingsStore,
                lanWebServer: appDelegate.lanWebServer
            )
        }
    }
}
