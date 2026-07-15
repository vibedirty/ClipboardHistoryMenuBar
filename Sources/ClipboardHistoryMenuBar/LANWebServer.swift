import AppKit
import Combine
import Foundation
import Network

@MainActor
final class LANWebServer: ObservableObject, @unchecked Sendable {
    @Published private(set) var isRunning = false
    @Published private(set) var lastErrorMessage: String?
    @Published private(set) var effectivePort: Int?

    private let store: ClipboardHistoryStore
    private let settingsStore: LANAccessSettingsStore
    private let queue = DispatchQueue(label: "ClipboardHistoryMenuBar.LANWebServer")
    private let maximumRequestSize = 16_000_000
    private var listener: NWListener?
    private var cancellables = Set<AnyCancellable>()
    private var lastAppliedEnabled = false
    private var lastAppliedPort: Int?

    init(store: ClipboardHistoryStore, settingsStore: LANAccessSettingsStore) {
        self.store = store
        self.settingsStore = settingsStore
        bindSettings()
    }

    deinit {
        listener?.cancel()
    }

    private func bindSettings() {
        settingsStore.$settings
            .receive(on: RunLoop.main)
            .sink { [weak self] settings in
                self?.applySettings(settings)
            }
            .store(in: &cancellables)
    }

    private func applySettings(_ settings: LANAccessSettings) {
        defer {
            lastAppliedEnabled = settings.isEnabled
            lastAppliedPort = settings.port
            settingsStore.refreshStatus(serverPort: effectivePort)
        }

        if !settings.isEnabled {
            stop()
            return
        }

        if !lastAppliedEnabled || lastAppliedPort != settings.port || listener == nil {
            start(port: settings.port)
            return
        }

        settingsStore.refreshStatus(serverPort: effectivePort)
    }

    private func start(port: Int) {
        stop()

        guard let nwPort = NWEndpoint.Port(rawValue: UInt16(port)) else {
            lastErrorMessage = "端口无效。"
            return
        }

        do {
            let listener = try NWListener(using: .tcp, on: nwPort)
            listener.newConnectionHandler = { [weak self] connection in
                Task { @MainActor [weak self] in
                    self?.handle(connection: connection)
                }
            }
            listener.stateUpdateHandler = { [weak self] state in
                Task { @MainActor [weak self] in
                    self?.handleListenerState(state, configuredPort: port)
                }
            }
            listener.start(queue: queue)
            self.listener = listener
        } catch {
            lastErrorMessage = "局域网服务启动失败：\(error.localizedDescription)"
            isRunning = false
            effectivePort = nil
        }
    }

    private func stop() {
        listener?.cancel()
        listener = nil
        isRunning = false
        effectivePort = nil
        lastErrorMessage = nil
    }

    private func handleListenerState(_ state: NWListener.State, configuredPort: Int) {
        switch state {
        case .ready:
            isRunning = true
            effectivePort = configuredPort
            lastErrorMessage = nil
            settingsStore.refreshStatus(serverPort: configuredPort)
        case .failed(let error):
            isRunning = false
            effectivePort = nil
            lastErrorMessage = "局域网服务启动失败：\(error.localizedDescription)"
        case .cancelled:
            isRunning = false
            effectivePort = nil
        default:
            break
        }
    }

    private func handle(connection: NWConnection) {
        connection.start(queue: queue)
        receiveRequest(on: connection, accumulated: Data())
    }

    private func receiveRequest(on connection: NWConnection, accumulated: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1_048_576) { [weak self] data, _, isComplete, error in
            Task { @MainActor [weak self] in
                guard let self else { return }

                if let error {
                    self.send(.plainText(error.localizedDescription, statusCode: 500), on: connection)
                    return
                }

                let combinedData = accumulated + (data ?? Data())
                switch Self.parseRequest(from: combinedData) {
                case .request(let request):
                    self.route(request, on: connection)
                case .invalid:
                    self.send(.plainText("Invalid request", statusCode: 400), on: connection)
                case .incomplete:
                    if isComplete {
                        self.send(.plainText("Incomplete request", statusCode: 400), on: connection)
                    } else if combinedData.count > self.maximumRequestSize {
                        self.send(.plainText("Payload too large", statusCode: 413), on: connection)
                    } else {
                        self.receiveRequest(on: connection, accumulated: combinedData)
                    }
                }
            }
        }
    }

    private func route(_ request: HTTPRequest, on connection: NWConnection) {
        Task {
            let response = await makeResponse(for: request)
            send(response, on: connection)
        }
    }

    private func send(_ response: HTTPResponse, on connection: NWConnection) {
        var headerLines = [
            "HTTP/1.1 \(response.statusCode) \(response.reasonPhrase)",
            "Content-Type: \(response.contentType)",
            "Content-Length: \(response.body.count)",
            "Cache-Control: no-store",
            "Connection: close"
        ]

        for (key, value) in response.headers {
            headerLines.append("\(key): \(value)")
        }

        let headerData = Data((headerLines.joined(separator: "\r\n") + "\r\n\r\n").utf8)
        let payload = headerData + response.body

        connection.send(content: payload, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }

    private func makeResponse(for request: HTTPRequest) async -> HTTPResponse {
        let isAuthenticated = await MainActor.run {
            settingsStore.isValidSessionCookie(Self.cookieValue(named: "lan_session", in: request.headers["cookie"]))
        }

        switch (request.method, request.path) {
        case ("GET", "/"):
            if isAuthenticated {
                return .html(appPageHTML())
            }
            return .html(loginPageHTML())

        case ("POST", "/login"):
            let password = Self.formURLEncodedBody(request.body)["password"] ?? ""
            let isValid = await MainActor.run {
                settingsStore.verifyPassword(password)
            }

            guard isValid else {
                return .html(loginPageHTML(errorMessage: "口令错误，请重试。"), statusCode: 401)
            }

            let cookieValue = await MainActor.run {
                settingsStore.makeSessionCookieValue()
            }
            let headers = [
                "Set-Cookie": "lan_session=\(cookieValue); Path=/; HttpOnly; SameSite=Lax; Max-Age=31536000"
            ]
            return .redirect(to: "/", headers: headers)

        case ("POST", "/logout"):
            let headers = [
                "Set-Cookie": "lan_session=deleted; Path=/; HttpOnly; SameSite=Lax; Max-Age=0"
            ]
            return .redirect(to: "/", headers: headers)

        case ("GET", "/favicon.png"):
            if let path = Bundle.main.path(forResource: "favicon", ofType: "png"),
               let data = try? Data(contentsOf: URL(fileURLWithPath: path)) {
                return HTTPResponse(statusCode: 200, reasonPhrase: "OK", contentType: "image/png", body: data)
            }
            return .plainText("Not found", statusCode: 404)

        default:
            break
        }

        guard isAuthenticated else {
            return .json(["error": "unauthorized"], statusCode: 401)
        }

        switch (request.method, request.path) {
        case ("GET", "/api/health"):
            return .json(["status": "ok"])

        case ("GET", "/api/items"):
            let items = await MainActor.run {
                store.webHistoryItems().map(WebHistoryItemPayload.init)
            }
            return .json(items)

        case ("POST", "/api/items/text"):
            guard let payload = try? JSONDecoder().decode(RemoteTextSubmission.self, from: request.body) else {
                return .json(["error": "invalid_text_payload"], statusCode: 400)
            }

            let inserted = await MainActor.run {
                store.insertRemoteText(payload.text)
            }
            if inserted {
                return .json(["status": "ok"])
            }
            return .json(["error": "empty_text"], statusCode: 400)

        case ("POST", "/api/items/image"):
            guard let payload = try? JSONDecoder().decode(RemoteImageSubmission.self, from: request.body) else {
                return .json(["error": "invalid_image_payload"], statusCode: 400)
            }

            guard payload.mimeType.lowercased().hasPrefix("image/") else {
                return .json(["error": "unsupported_image_type"], statusCode: 415)
            }

            guard !payload.fileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return .json(["error": "missing_file_name"], statusCode: 400)
            }

            guard let data = Data(base64Encoded: payload.base64Data) else {
                return .json(["error": "invalid_base64"], statusCode: 400)
            }

            let inserted = await MainActor.run {
                store.insertRemoteImage(data)
            }
            if inserted {
                return .json(["status": "ok"])
            }
            return .json(["error": "image_insert_failed"], statusCode: 400)

        case ("POST", "/api/items/delete"):
            guard let payload = try? JSONDecoder().decode(RemoteDeleteSubmission.self, from: request.body) else {
                return .json(["error": "invalid_delete_payload"], statusCode: 400)
            }

            guard let id = UUID(uuidString: payload.id) else {
                return .json(["error": "invalid_item_id"], statusCode: 400)
            }

            let removed = await MainActor.run {
                store.removeItem(id: id)
            }
            if removed {
                return .json(["status": "ok"])
            }
            return .json(["error": "item_not_found"], statusCode: 404)

        case ("POST", "/api/items/favorite"):
            guard let payload = try? JSONDecoder().decode(RemoteFavoriteSubmission.self, from: request.body) else {
                return .json(["error": "invalid_favorite_payload"], statusCode: 400)
            }

            guard let id = UUID(uuidString: payload.id) else {
                return .json(["error": "invalid_item_id"], statusCode: 400)
            }

            let updated = await MainActor.run {
                store.setFavorite(id: id, isFavorite: payload.isFavorite)
            }
            if updated {
                return .json(["status": "ok"])
            }
            return .json(["error": "item_not_found"], statusCode: 404)

        case ("GET", let path) where path.hasPrefix("/api/images/"):
            let fileName = String(path.dropFirst("/api/images/".count))
            guard fileName.hasSuffix(".png"), !fileName.contains(".."), !fileName.contains("/") else {
                return .plainText("Not found", statusCode: 404)
            }

            let data = await MainActor.run {
                store.imageData(fileName: fileName)
            }
            guard let data else {
                return .plainText("Not found", statusCode: 404)
            }
            return .png(data)

        default:
            return .plainText("Not found", statusCode: 404)
        }
    }
}
