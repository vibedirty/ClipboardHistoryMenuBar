import Combine
import CryptoKit
import Foundation
import SystemConfiguration

struct LANAccessSettings: Codable, Equatable {
    var isEnabled = false
    var port = 38765
    var password = LANAccessSettingsStore.generatePassword()
    var sessionSecret = UUID().uuidString.replacingOccurrences(of: "-", with: "")
    var passwordVersion = 1
}

@MainActor
final class LANAccessSettingsStore: ObservableObject {
    @Published private(set) var settings: LANAccessSettings {
        didSet {
            persistSettings()
        }
    }

    @Published private(set) var statusMessage = "局域网访问未开启。"
    @Published private(set) var currentAccessURL: URL?
    @Published private(set) var currentIPv4AccessURL: URL?

    private let userDefaults: UserDefaults
    private let settingsKey = "clipboard.lanAccess.settings"

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        if let data = userDefaults.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(LANAccessSettings.self, from: data) {
            settings = Self.sanitized(decoded)
        } else {
            settings = LANAccessSettings()
        }

        refreshStatus()
    }

    var normalizedPassword: String {
        settings.password.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasPassword: Bool {
        !normalizedPassword.isEmpty
    }

    var isUsingBonjourAccessURL: Bool {
        guard let currentAccessURL else { return false }
        return currentAccessURL != currentIPv4AccessURL
    }

    func setEnabled(_ enabled: Bool) {
        guard settings.isEnabled != enabled else { return }
        settings.isEnabled = enabled
        refreshStatus()
    }

    func setPort(_ port: Int) {
        let sanitizedPort = Self.clampedPort(port)
        guard settings.port != sanitizedPort else { return }
        settings.port = sanitizedPort
        refreshStatus()
    }

    func setPassword(_ password: String) {
        let sanitizedPassword = Self.sanitizedPassword(password)
        guard settings.password != sanitizedPassword else { return }
        settings.password = sanitizedPassword
        settings.passwordVersion += 1
        refreshStatus()
    }

    func regeneratePassword() {
        settings.password = Self.generatePassword()
        settings.passwordVersion += 1
        refreshStatus()
    }

    func verifyPassword(_ password: String) -> Bool {
        Self.sanitizedPassword(password) == normalizedPassword
    }

    func updateCurrentAccessURL() {
        refreshStatus()
    }

    func makeAccessURL() -> URL? {
        guard settings.isEnabled else { return nil }
        if let host = localHostName(), let url = makeURL(host: host, port: settings.port) {
            return url
        }
        guard let ipv4Address = primaryIPv4Address() else { return nil }
        return makeURL(host: ipv4Address, port: settings.port)
    }

    func makeSessionCookieValue() -> String {
        let version = settings.passwordVersion
        let payload = "v\(version)"
        let signature = sha256("\(payload):\(settings.sessionSecret)")
        return "\(payload).\(signature)"
    }

    func isValidSessionCookie(_ value: String?) -> Bool {
        guard let value else { return false }
        let expected = makeSessionCookieValue()
        return expected == value
    }

    func refreshStatus(serverPort: Int? = nil) {
        if settings.isEnabled {
            let effectivePort = serverPort ?? settings.port
            let ipv4Address = primaryIPv4Address()
            currentIPv4AccessURL = ipv4Address.flatMap { makeURL(host: $0, port: effectivePort) }
            let bonjourAccessURL = localHostName().flatMap { makeURL(host: $0, port: effectivePort) }
            currentAccessURL = bonjourAccessURL ?? currentIPv4AccessURL

            if let currentAccessURL {
                statusMessage = "局域网服务已准备好，手机可访问 \(currentAccessURL.absoluteString)"
            } else {
                statusMessage = "局域网服务已开启，但暂时无法识别本机地址。"
            }
        } else {
            currentAccessURL = nil
            currentIPv4AccessURL = nil
            statusMessage = "局域网访问未开启。"
        }
    }

    private func persistSettings() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        userDefaults.set(data, forKey: settingsKey)
    }

    private static func sanitized(_ settings: LANAccessSettings) -> LANAccessSettings {
        var sanitized = settings
        sanitized.port = clampedPort(settings.port)
        sanitized.password = sanitizedPassword(settings.password)

        if sanitized.password.isEmpty {
            sanitized.password = generatePassword()
            sanitized.passwordVersion += 1
        }

        if sanitized.sessionSecret.isEmpty {
            sanitized.sessionSecret = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        }

        sanitized.passwordVersion = max(1, sanitized.passwordVersion)
        return sanitized
    }

    private static func clampedPort(_ port: Int) -> Int {
        min(max(port, 1024), 65535)
    }

    private static func sanitizedPassword(_ password: String) -> String {
        let trimmed = password.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? generatePassword() : trimmed
    }

    private func makeURL(host: String, port: Int) -> URL? {
        guard !host.isEmpty else { return nil }

        var components = URLComponents()
        components.scheme = "http"
        components.host = host
        components.port = port
        return components.url
    }

    private func localHostName() -> String? {
        if let configuredName = SCDynamicStoreCopyLocalHostName(nil) as String?,
           let normalizedName = Self.normalizedBonjourHostName(configuredName) {
            return normalizedName
        }

        let processHostName = ProcessInfo.processInfo.hostName
        guard processHostName.lowercased().hasSuffix(".local") ||
                processHostName.lowercased().hasSuffix(".local.") else {
            return nil
        }
        return Self.normalizedBonjourHostName(processHostName)
    }

    private static func normalizedBonjourHostName(_ hostName: String) -> String? {
        var normalizedName = hostName.trimmingCharacters(in: .whitespacesAndNewlines)
        while normalizedName.hasSuffix(".") {
            normalizedName.removeLast()
        }

        guard !normalizedName.isEmpty else { return nil }
        if normalizedName.lowercased().hasSuffix(".local") {
            return normalizedName
        }
        return "\(normalizedName).local"
    }

    private func primaryIPv4Address() -> String? {
        var address: String?
        var ifaddrPointer: UnsafeMutablePointer<ifaddrs>?

        guard getifaddrs(&ifaddrPointer) == 0, let firstAddress = ifaddrPointer else {
            return nil
        }

        defer { freeifaddrs(ifaddrPointer) }

        for pointer in sequence(first: firstAddress, next: { $0.pointee.ifa_next }) {
            let interface = pointer.pointee
            let name = String(cString: interface.ifa_name)
            guard let socketAddress = interface.ifa_addr else { continue }
            let family = socketAddress.pointee.sa_family
            guard family == UInt8(AF_INET) else { continue }
            guard name == "en0" || name == "en1" || name == "bridge0" else { continue }

            var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(
                socketAddress,
                socklen_t(socketAddress.pointee.sa_len),
                &hostname,
                socklen_t(hostname.count),
                nil,
                0,
                NI_NUMERICHOST
            )

            let bytes = hostname.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
            let value = String(decoding: bytes, as: UTF8.self)
            if !value.isEmpty, value != "127.0.0.1" {
                address = value
                break
            }
        }

        return address
    }

    private func sha256(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    nonisolated static func generatePassword() -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789")
        return String((0..<10).compactMap { _ in alphabet.randomElement() })
    }
}
