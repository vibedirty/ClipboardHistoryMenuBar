import AppKit
import Carbon.HIToolbox
import Combine
import CoreImage
import SwiftUI

struct SettingsView: View {
    @ObservedObject var shortcutStore: ShortcutSettingsStore
    @ObservedObject var launchAtLoginStore: LaunchAtLoginStore
    @ObservedObject var autoDeleteSettingsStore: AutoDeleteSettingsStore
    @ObservedObject var historyCapacitySettingsStore: HistoryCapacitySettingsStore
    @ObservedObject var lanAccessSettingsStore: LANAccessSettingsStore
    @ObservedObject var lanWebServer: LANWebServer

    @State private var lanPasswordDraft: String
    @State private var lanPortDraft: String
    @State private var revealsPassword = false
    @State private var lanMessage: String?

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
        _lanPasswordDraft = State(initialValue: lanAccessSettingsStore.settings.password)
        _lanPortDraft = State(initialValue: String(lanAccessSettingsStore.settings.port))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("设置")
                        .font(.system(size: 24, weight: .semibold))
                    Text("配置快捷键、开机自启、历史容量、自动删除和局域网访问。")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }

                shortcutSection
                launchSection
                historyCapacitySection
                autoDeleteSection
                lanSection

                Spacer(minLength: 0)
            }
        }
        .padding(24)
        .frame(width: 560, height: 760)
        .onReceive(lanAccessSettingsStore.$settings) { settings in
            lanPasswordDraft = settings.password
            lanPortDraft = String(settings.port)
        }
        .onAppear {
            lanAccessSettingsStore.updateCurrentAccessURL()
        }
    }

    private var shortcutSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 14) {
                Text("快捷键")
                    .font(.system(size: 15, weight: .semibold))

                ShortcutRecorderView(shortcutStore: shortcutStore)

                Text("设置后即刻生效。即使应用在后台，也可以通过该快捷键切换历史窗口。")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
    }

    private var launchSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 14) {
                Text("开机自启")
                    .font(.system(size: 15, weight: .semibold))

                Toggle("登录 macOS 后自动启动应用", isOn: launchAtLoginBinding)
                    .toggleStyle(.switch)

                Text(launchAtLoginStore.statusMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                if let errorMessage = launchAtLoginStore.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
    }

    private var autoDeleteSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 14) {
                Text("自动删除")
                    .font(.system(size: 15, weight: .semibold))

                Toggle("开启自动删除历史记录", isOn: autoDeleteEnabledBinding)
                    .toggleStyle(.switch)

                Text(autoDeleteDescription)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Text("删除时间")
                        .font(.system(size: 13, weight: .medium))

                    Picker("时间模式", selection: scheduleModeBinding) {
                        ForEach(AutoDeleteScheduleMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if autoDeleteSettingsStore.settings.scheduleMode == .preset {
                        Picker("固定时间", selection: presetIntervalBinding) {
                            ForEach(AutoDeletePresetInterval.allCases) { interval in
                                Text(interval.title).tag(interval)
                            }
                        }
                        .pickerStyle(.menu)
                    } else {
                        HStack(spacing: 10) {
                            TextField("数值", value: customIntervalValueBinding, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 90)

                            Picker("单位", selection: customIntervalUnitBinding) {
                                ForEach(AutoDeleteTimeUnit.allCases) { unit in
                                    Text(unit.title).tag(unit)
                                }
                            }
                            .pickerStyle(.menu)

                            Spacer()
                        }
                    }
                }
                .disabled(!autoDeleteSettingsStore.settings.isEnabled)

                VStack(alignment: .leading, spacing: 10) {
                    Text("删除逻辑")
                        .font(.system(size: 13, weight: .medium))

                    Picker("删除逻辑", selection: deletionActionBinding) {
                        ForEach(AutoDeleteAction.allCases) { action in
                            Text(action.title).tag(action)
                        }
                    }
                    .pickerStyle(.menu)

                    if autoDeleteSettingsStore.settings.deletionAction == .deleteOldestCustom {
                        HStack(spacing: 10) {
                            Text("删除最旧")
                            TextField("数量", value: customDeleteCountBinding, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 90)
                            Text("条")
                            Spacer()
                        }
                    }
                }
                .disabled(!autoDeleteSettingsStore.settings.isEnabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
    }

    private var historyCapacitySection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 14) {
                Text("历史容量")
                    .font(.system(size: 15, weight: .semibold))

                Text(historyCapacitySettingsStore.capacityDescription)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                Picker("容量模式", selection: historyCapacityModeBinding) {
                    ForEach(HistoryCapacityMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                switch historyCapacitySettingsStore.settings.mode {
                case .preset:
                    Picker("固定容量", selection: historyCapacityPresetBinding) {
                        ForEach(HistoryCapacityPreset.allCases) { preset in
                            Text(preset.title).tag(preset)
                        }
                    }
                    .pickerStyle(.menu)
                case .custom:
                    HStack(spacing: 10) {
                        Text("保留最近")
                        TextField("数量", value: customHistoryCapacityBinding, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 90)
                        Text("条非收藏历史")
                        Spacer()
                    }
                case .unlimited:
                    Text("无限制模式不会按数量删除历史；收藏项和非收藏项都会持续保留，直到手动删除或自动删除规则生效。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Text("容量清理只会移除最旧的非收藏历史，收藏项不会被容量限制删除。")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
    }

    private var lanSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 14) {
                Text("局域网访问")
                    .font(.system(size: 15, weight: .semibold))

                Toggle("开启 iPhone 局域网网页访问", isOn: lanEnabledBinding)
                    .toggleStyle(.switch)

                Text(lanAccessSettingsStore.statusMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                if let errorMessage = lanWebServer.lastErrorMessage {
                    Text(errorMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                }

                if let lanMessage {
                    Text(lanMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Divider()

                HStack(alignment: .top, spacing: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("端口")
                            .font(.system(size: 13, weight: .medium))

                        HStack(spacing: 10) {
                            TextField("端口", text: $lanPortDraft)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 120)

                            Button("保存端口") {
                                savePort()
                            }
                            .buttonStyle(.bordered)
                        }

                        Text("推荐保留默认端口；修改后 iPhone 访问地址也会变化。")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)

                        Text("访问口令")
                            .font(.system(size: 13, weight: .medium))
                            .padding(.top, 4)

                        Group {
                            if revealsPassword {
                                TextField("访问口令", text: $lanPasswordDraft)
                                    .textFieldStyle(.roundedBorder)
                            } else {
                                SecureField("访问口令", text: $lanPasswordDraft)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }

                        HStack(spacing: 10) {
                            Button(revealsPassword ? "隐藏口令" : "显示口令") {
                                revealsPassword.toggle()
                            }
                            .buttonStyle(.bordered)

                            Button("保存口令") {
                                savePassword()
                            }
                            .buttonStyle(.borderedProminent)

                            Button("重新生成") {
                                lanAccessSettingsStore.regeneratePassword()
                                lanPasswordDraft = lanAccessSettingsStore.settings.password
                                showLANMessage("已生成新的访问口令，旧登录状态已失效。")
                            }
                            .buttonStyle(.bordered)
                        }

                        Text("iPhone 首次访问需要输入这里的口令。修改后，之前已经登录的设备会立即失效。")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }

                    Divider()
                        .frame(maxHeight: .infinity)

                    VStack(alignment: .leading, spacing: 14) {
                        Text("访问地址")
                            .font(.system(size: 13, weight: .medium))

                        if let url = lanAccessSettingsStore.currentAccessURL {
                            CopyableField(
                                title: lanAccessSettingsStore.isUsingBonjourAccessURL
                                    ? "稳定网页地址（推荐）"
                                    : "当前 IP 地址",
                                value: url.absoluteString
                            )

                            if let ipv4URL = lanAccessSettingsStore.currentIPv4AccessURL,
                               ipv4URL != url {
                                CopyableField(title: "当前 IP 地址（备用）", value: ipv4URL.absoluteString)
                            }

                            CopyableField(title: "当前口令", value: lanAccessSettingsStore.settings.password)

                            LANQRCodeView(payload: url.absoluteString)
                                .frame(width: 168, height: 168)
                                .padding(.top, 4)

                            if lanAccessSettingsStore.isUsingBonjourAccessURL {
                                Text("iPhone 扫码后可收藏稳定地址；Mac 的 IP 变化时通常无需重新输入。首次从旧 IP 地址切换时需重新输入一次口令。若当前网络无法解析 .local，请使用当前 IP 备用地址。")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("暂时无法识别 Mac 的 .local 稳定地址，当前显示的是可能随 DHCP 变化的 IP 地址。地址失效时可点击下方按钮刷新。")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                            }

                            Button("刷新备用地址") {
                                lanAccessSettingsStore.updateCurrentAccessURL()
                                showLANMessage("访问地址已刷新。")
                            }
                            .buttonStyle(.bordered)
                        } else {
                            Text("开启局域网访问后，这里会显示 URL 和二维码。")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLoginStore.isEnabled },
            set: { launchAtLoginStore.setEnabled($0) }
        )
    }

    private var autoDeleteEnabledBinding: Binding<Bool> {
        Binding(
            get: { autoDeleteSettingsStore.settings.isEnabled },
            set: { autoDeleteSettingsStore.setEnabled($0) }
        )
    }

    private var scheduleModeBinding: Binding<AutoDeleteScheduleMode> {
        Binding(
            get: { autoDeleteSettingsStore.settings.scheduleMode },
            set: { autoDeleteSettingsStore.setScheduleMode($0) }
        )
    }

    private var presetIntervalBinding: Binding<AutoDeletePresetInterval> {
        Binding(
            get: { autoDeleteSettingsStore.settings.presetInterval },
            set: { autoDeleteSettingsStore.setPresetInterval($0) }
        )
    }

    private var customIntervalValueBinding: Binding<Int> {
        Binding(
            get: { autoDeleteSettingsStore.settings.customIntervalValue },
            set: { autoDeleteSettingsStore.setCustomIntervalValue($0) }
        )
    }

    private var customIntervalUnitBinding: Binding<AutoDeleteTimeUnit> {
        Binding(
            get: { autoDeleteSettingsStore.settings.customIntervalUnit },
            set: { autoDeleteSettingsStore.setCustomIntervalUnit($0) }
        )
    }

    private var deletionActionBinding: Binding<AutoDeleteAction> {
        Binding(
            get: { autoDeleteSettingsStore.settings.deletionAction },
            set: { autoDeleteSettingsStore.setDeletionAction($0) }
        )
    }

    private var customDeleteCountBinding: Binding<Int> {
        Binding(
            get: { autoDeleteSettingsStore.settings.customDeleteCount },
            set: { autoDeleteSettingsStore.setCustomDeleteCount($0) }
        )
    }

    private var historyCapacityModeBinding: Binding<HistoryCapacityMode> {
        Binding(
            get: { historyCapacitySettingsStore.settings.mode },
            set: { historyCapacitySettingsStore.setMode($0) }
        )
    }

    private var historyCapacityPresetBinding: Binding<HistoryCapacityPreset> {
        Binding(
            get: { historyCapacitySettingsStore.settings.preset },
            set: { historyCapacitySettingsStore.setPreset($0) }
        )
    }

    private var customHistoryCapacityBinding: Binding<Int> {
        Binding(
            get: { historyCapacitySettingsStore.settings.customCapacity },
            set: { historyCapacitySettingsStore.setCustomCapacity($0) }
        )
    }

    private var lanEnabledBinding: Binding<Bool> {
        Binding(
            get: { lanAccessSettingsStore.settings.isEnabled },
            set: { lanAccessSettingsStore.setEnabled($0) }
        )
    }

    private var autoDeleteDescription: String {
        guard autoDeleteSettingsStore.settings.isEnabled else {
            return "关闭后不会自动清理历史记录。"
        }

        return "当前配置：\(autoDeleteSettingsStore.intervalDescription)执行一次，\(autoDeleteSettingsStore.actionDescription)。"
    }

    private func savePort() {
        guard let port = Int(lanPortDraft.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            showLANMessage("端口必须是数字。")
            return
        }

        lanAccessSettingsStore.setPort(port)
        lanPortDraft = String(lanAccessSettingsStore.settings.port)
        showLANMessage("端口已保存。")
    }

    private func savePassword() {
        lanAccessSettingsStore.setPassword(lanPasswordDraft)
        lanPasswordDraft = lanAccessSettingsStore.settings.password
        showLANMessage("访问口令已更新，旧登录状态已失效。")
    }

    private func showLANMessage(_ message: String) {
        lanMessage = message
    }
}

private struct CopyableField: View {
    let title: String
    let value: String

    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Text(value)
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.primary.opacity(0.05))
                    )

                Button(copied ? "已复制" : "复制") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(value, forType: .string)
                    copied = true

                    Task {
                        try? await Task.sleep(for: .seconds(1.2))
                        copied = false
                    }
                }
                .buttonStyle(.bordered)
            }
        }
    }
}

private struct LANQRCodeView: View {
    let payload: String

    var body: some View {
        Group {
            if let image = qrImage {
                Image(nsImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                    )
            } else {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
                    .overlay {
                        Text("二维码生成失败")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
            }
        }
    }

    private var qrImage: NSImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(Data(payload.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")

        guard let outputImage = filter.outputImage else { return nil }
        let transformed = outputImage.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        let context = CIContext(options: nil)
        guard let cgImage = context.createCGImage(transformed, from: transformed.extent) else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: transformed.extent.width, height: transformed.extent.height))
    }
}

private struct ShortcutRecorderView: View {
    @ObservedObject var shortcutStore: ShortcutSettingsStore

    @State private var isRecording = false
    @State private var errorMessage: String?
    @State private var eventMonitor: Any?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Button(action: toggleRecording) {
                    Text(buttonTitle)
                        .frame(minWidth: 160)
                }
                .buttonStyle(.borderedProminent)

                Button("恢复默认") {
                    stopRecording()
                    shortcutStore.restoreDefault()
                }
                .buttonStyle(.bordered)

                Button("清空") {
                    stopRecording()
                    shortcutStore.clear()
                }
                .buttonStyle(.bordered)
            }

            Text(descriptionText)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(.red)
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    private var buttonTitle: String {
        if isRecording {
            return "请按下快捷键"
        }

        return shortcutStore.shortcut?.displayString ?? "未设置"
    }

    private var descriptionText: String {
        if isRecording {
            return "按下包含 Command / Shift / Option / Control 的组合键，按 Esc 取消。"
        }

        return "当前快捷键：\(shortcutStore.shortcut?.displayString ?? "未设置")"
    }

    private func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        errorMessage = nil
        isRecording = true

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
        }
    }

    private func stopRecording() {
        isRecording = false

        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
    }

    private func handle(_ event: NSEvent) -> NSEvent? {
        guard isRecording else { return event }

        if Int(event.keyCode) == kVK_Escape {
            stopRecording()
            return nil
        }

        guard let shortcut = KeyboardShortcut(event: event) else {
            errorMessage = "快捷键必须至少包含一个修饰键，且不能只按修饰键。"
            return nil
        }

        shortcutStore.shortcut = shortcut
        stopRecording()
        return nil
    }
}
