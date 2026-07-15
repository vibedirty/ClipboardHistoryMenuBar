import Foundation
import ServiceManagement

@MainActor
final class LaunchAtLoginStore: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var statusMessage = "当前未启用开机自启。"
    @Published var errorMessage: String?

    init() {
        refreshStatus()
    }

    func setEnabled(_ enabled: Bool) {
        errorMessage = nil

        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        refreshStatus()
    }

    func refreshStatus() {
        let status = SMAppService.mainApp.status

        switch status {
        case .enabled:
            isEnabled = true
            statusMessage = "应用已加入登录项，开机登录后会自动启动。"
        case .requiresApproval:
            isEnabled = false
            statusMessage = "已请求开机自启，但仍需在系统设置中批准。"
        case .notFound:
            isEnabled = false
            statusMessage = "当前运行环境暂不支持注册开机自启。"
        case .notRegistered:
            isEnabled = false
            statusMessage = "当前未启用开机自启。"
        @unknown default:
            isEnabled = false
            statusMessage = "无法识别当前开机自启状态。"
        }
    }
}
