import Carbon.HIToolbox
import Foundation

@MainActor
final class ShortcutSettingsStore: ObservableObject {
    static let defaultShortcut = KeyboardShortcut(
        keyCode: UInt32(kVK_ANSI_V),
        modifiers: UInt32(cmdKey | shiftKey)
    )

    @Published var shortcut: KeyboardShortcut? {
        didSet {
            persistShortcut()
        }
    }

    private let defaultsKey = "clipboard.hotkey.shortcut"

    init() {
        if let data = UserDefaults.standard.data(forKey: defaultsKey),
           let decoded = try? JSONDecoder().decode(KeyboardShortcut.self, from: data) {
            shortcut = decoded
        } else {
            shortcut = Self.defaultShortcut
        }
    }

    func restoreDefault() {
        shortcut = Self.defaultShortcut
    }

    func clear() {
        shortcut = nil
    }

    private func persistShortcut() {
        guard let shortcut else {
            UserDefaults.standard.removeObject(forKey: defaultsKey)
            return
        }

        guard let data = try? JSONEncoder().encode(shortcut) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }
}
