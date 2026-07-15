import Foundation

enum AutoDeleteScheduleMode: String, Codable, CaseIterable, Identifiable {
    case preset
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .preset:
            return "固定选项"
        case .custom:
            return "自定义"
        }
    }
}

enum AutoDeletePresetInterval: String, Codable, CaseIterable, Identifiable {
    case thirtyMinutes
    case oneHour
    case fourHours
    case eightHours
    case twelveHours
    case eighteenHours
    case twentyFourHours

    var id: String { rawValue }

    var title: String {
        switch self {
        case .thirtyMinutes:
            return "每 30 分钟"
        case .oneHour:
            return "每 1 小时"
        case .fourHours:
            return "每 4 小时"
        case .eightHours:
            return "每 8 小时"
        case .twelveHours:
            return "每 12 小时"
        case .eighteenHours:
            return "每 18 小时"
        case .twentyFourHours:
            return "每 24 小时"
        }
    }

    var duration: TimeInterval {
        switch self {
        case .thirtyMinutes:
            return 30 * 60
        case .oneHour:
            return 60 * 60
        case .fourHours:
            return 4 * 60 * 60
        case .eightHours:
            return 8 * 60 * 60
        case .twelveHours:
            return 12 * 60 * 60
        case .eighteenHours:
            return 18 * 60 * 60
        case .twentyFourHours:
            return 24 * 60 * 60
        }
    }
}

enum AutoDeleteTimeUnit: String, Codable, CaseIterable, Identifiable {
    case minute
    case hour
    case day

    var id: String { rawValue }

    var title: String {
        switch self {
        case .minute:
            return "分钟"
        case .hour:
            return "小时"
        case .day:
            return "天"
        }
    }

    var durationMultiplier: TimeInterval {
        switch self {
        case .minute:
            return 60
        case .hour:
            return 60 * 60
        case .day:
            return 24 * 60 * 60
        }
    }
}

enum AutoDeleteAction: String, Codable, CaseIterable, Identifiable {
    case deleteAll
    case deleteOldestTen
    case deleteOldestCustom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deleteAll:
            return "删除全部"
        case .deleteOldestTen:
            return "删除最旧 10 条"
        case .deleteOldestCustom:
            return "删除最旧 n 条"
        }
    }
}

struct AutoDeleteSettings: Codable, Equatable {
    var isEnabled = false
    var scheduleMode: AutoDeleteScheduleMode = .preset
    var presetInterval: AutoDeletePresetInterval = .oneHour
    var customIntervalValue = 1
    var customIntervalUnit: AutoDeleteTimeUnit = .hour
    var deletionAction: AutoDeleteAction = .deleteAll
    var customDeleteCount = 10
}

@MainActor
final class AutoDeleteSettingsStore: ObservableObject {
    @Published private(set) var settings: AutoDeleteSettings {
        didSet {
            persistSettings()
        }
    }

    @Published private(set) var lastExecutionDate: Date? {
        didSet {
            persistLastExecutionDate()
        }
    }

    private let userDefaults: UserDefaults
    private let settingsKey = "clipboard.autoDelete.settings"
    private let lastExecutionKey = "clipboard.autoDelete.lastExecutionDate"

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        if let data = userDefaults.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(AutoDeleteSettings.self, from: data) {
            settings = Self.sanitized(decoded)
        } else {
            settings = AutoDeleteSettings()
        }

        lastExecutionDate = userDefaults.object(forKey: lastExecutionKey) as? Date

        if settings.isEnabled, lastExecutionDate == nil {
            lastExecutionDate = .now
        }
    }

    var effectiveInterval: TimeInterval {
        switch settings.scheduleMode {
        case .preset:
            return settings.presetInterval.duration
        case .custom:
            return Double(max(1, settings.customIntervalValue)) * settings.customIntervalUnit.durationMultiplier
        }
    }

    var intervalDescription: String {
        switch settings.scheduleMode {
        case .preset:
            return settings.presetInterval.title
        case .custom:
            return "每 \(max(1, settings.customIntervalValue)) \(settings.customIntervalUnit.title)"
        }
    }

    var actionDescription: String {
        switch settings.deletionAction {
        case .deleteAll:
            return "删除全部历史"
        case .deleteOldestTen:
            return "删除最旧 10 条"
        case .deleteOldestCustom:
            return "删除最旧 \(max(1, settings.customDeleteCount)) 条"
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard settings.isEnabled != enabled else { return }
        settings.isEnabled = enabled

        if enabled {
            resetExecutionAnchor()
        }
    }

    func setScheduleMode(_ mode: AutoDeleteScheduleMode) {
        guard settings.scheduleMode != mode else { return }
        settings.scheduleMode = mode
        resetExecutionAnchorIfNeeded()
    }

    func setPresetInterval(_ interval: AutoDeletePresetInterval) {
        guard settings.presetInterval != interval else { return }
        settings.presetInterval = interval
        resetExecutionAnchorIfNeeded()
    }

    func setCustomIntervalValue(_ value: Int) {
        let sanitizedValue = max(1, value)
        guard settings.customIntervalValue != sanitizedValue else { return }
        settings.customIntervalValue = sanitizedValue
        resetExecutionAnchorIfNeeded()
    }

    func setCustomIntervalUnit(_ unit: AutoDeleteTimeUnit) {
        guard settings.customIntervalUnit != unit else { return }
        settings.customIntervalUnit = unit
        resetExecutionAnchorIfNeeded()
    }

    func setDeletionAction(_ action: AutoDeleteAction) {
        guard settings.deletionAction != action else { return }
        settings.deletionAction = action
        resetExecutionAnchorIfNeeded()
    }

    func setCustomDeleteCount(_ count: Int) {
        let sanitizedCount = max(1, count)
        guard settings.customDeleteCount != sanitizedCount else { return }
        settings.customDeleteCount = sanitizedCount
        resetExecutionAnchorIfNeeded()
    }

    func markExecution(date: Date = .now) {
        lastExecutionDate = date
    }

    func resetExecutionAnchor(date: Date = .now) {
        lastExecutionDate = date
    }

    private func resetExecutionAnchorIfNeeded() {
        guard settings.isEnabled else { return }
        resetExecutionAnchor()
    }

    private func persistSettings() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        userDefaults.set(data, forKey: settingsKey)
    }

    private func persistLastExecutionDate() {
        if let lastExecutionDate {
            userDefaults.set(lastExecutionDate, forKey: lastExecutionKey)
        } else {
            userDefaults.removeObject(forKey: lastExecutionKey)
        }
    }

    private static func sanitized(_ settings: AutoDeleteSettings) -> AutoDeleteSettings {
        var sanitizedSettings = settings
        sanitizedSettings.customIntervalValue = max(1, sanitizedSettings.customIntervalValue)
        sanitizedSettings.customDeleteCount = max(1, sanitizedSettings.customDeleteCount)
        return sanitizedSettings
    }
}
