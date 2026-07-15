import Foundation

enum HistoryCapacityMode: String, Codable, CaseIterable, Identifiable {
    case preset
    case custom
    case unlimited

    var id: String { rawValue }

    var title: String {
        switch self {
        case .preset:
            return "固定选项"
        case .custom:
            return "自定义"
        case .unlimited:
            return "无限制"
        }
    }
}

enum HistoryCapacityPreset: String, Codable, CaseIterable, Identifiable {
    case twentyFive
    case fifty
    case oneHundred
    case twoHundred
    case fiveHundred

    var id: String { rawValue }

    var title: String {
        "\(capacity) 条"
    }

    var capacity: Int {
        switch self {
        case .twentyFive:
            return 25
        case .fifty:
            return 50
        case .oneHundred:
            return 100
        case .twoHundred:
            return 200
        case .fiveHundred:
            return 500
        }
    }
}

struct HistoryCapacitySettings: Codable, Equatable {
    var mode: HistoryCapacityMode = .preset
    var preset: HistoryCapacityPreset = .fifty
    var customCapacity = 50
}

@MainActor
final class HistoryCapacitySettingsStore: ObservableObject {
    @Published private(set) var settings: HistoryCapacitySettings {
        didSet {
            persistSettings()
        }
    }

    private let userDefaults: UserDefaults
    private let settingsKey = "clipboard.historyCapacity.settings"

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        if let data = userDefaults.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(HistoryCapacitySettings.self, from: data) {
            settings = Self.sanitized(decoded)
        } else {
            settings = HistoryCapacitySettings()
        }
    }

    var effectiveLimit: Int? {
        switch settings.mode {
        case .preset:
            return settings.preset.capacity
        case .custom:
            return max(1, settings.customCapacity)
        case .unlimited:
            return nil
        }
    }

    var capacityDescription: String {
        switch settings.mode {
        case .preset:
            return "保留最近 \(settings.preset.capacity) 条非收藏历史。"
        case .custom:
            return "保留最近 \(max(1, settings.customCapacity)) 条非收藏历史。"
        case .unlimited:
            return "不按数量清理历史，图片会继续占用本地存储空间。"
        }
    }

    func setMode(_ mode: HistoryCapacityMode) {
        guard settings.mode != mode else { return }
        settings.mode = mode
    }

    func setPreset(_ preset: HistoryCapacityPreset) {
        guard settings.preset != preset else { return }
        settings.preset = preset
    }

    func setCustomCapacity(_ capacity: Int) {
        let sanitizedCapacity = max(1, capacity)
        guard settings.customCapacity != sanitizedCapacity else { return }
        settings.customCapacity = sanitizedCapacity
    }

    private func persistSettings() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        userDefaults.set(data, forKey: settingsKey)
    }

    private static func sanitized(_ settings: HistoryCapacitySettings) -> HistoryCapacitySettings {
        var sanitizedSettings = settings
        sanitizedSettings.customCapacity = max(1, sanitizedSettings.customCapacity)
        return sanitizedSettings
    }
}
