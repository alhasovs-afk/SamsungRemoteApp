import Foundation
import Observation

@Observable
@MainActor
final class SamsungTVClient: NSObject {
    // Предзаполненные данные вашего ТВ UE49M6500
    var tvIP: String {
        didSet { UserDefaults.standard.set(tvIP, forKey: "tv_ip") }
    }
    var tvMAC: String {
        didSet { UserDefaults.standard.set(tvMAC, forKey: "tv_mac") }
    }
    var tvModel: String {
        didSet { UserDefaults.standard.set(tvModel, forKey: "tv_model") }
    }
    var useSecureWSS: Bool {
        didSet { UserDefaults.standard.set(useSecureWSS, forKey: "tv_use_wss") }
    }
    var pairingToken: String {
        didSet { UserDefaults.standard.set(pairingToken, forKey: "tv_token") }
    }
    var mouseSensitivity: Double {
        didSet { UserDefaults.standard.set(mouseSensitivity, forKey: "tv_mouse_sens") }
    }

    var connectionState: ConnectionState = .disconnected
    var installedApps: [TVAppItem] = []
    var statusMessage: String = ""

    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private let appNameBase64 = Data("iPhone Air Remote".utf8).base64EncodedString()

    override init() {
        self.tvIP = UserDefaults.standard.string(forKey: "tv_ip") ?? "192.168.0.110"
        self.tvMAC = UserDefaults.standard.string(forKey: "tv_mac") ?? "64:1C:B0:35:8B:B3"
        self.tvModel = UserDefaults.standard.string(forKey: "tv_model") ?? "UE49M6500"
        if UserDefaults.standard.object(forKey: "tv_use_wss") == nil {
            self.useSecureWSS = true
        } else {
            self.useSecureWSS = UserDefaults.standard.bool(forKey: "tv_use_wss")
        }
        self.pairingToken = UserDefaults.standard.string(forKey: "tv_token") ?? ""
        let savedSens = UserDefaults.standard.double(forKey: "tv_mouse_sens")
        self.mouseSensitivity = savedSens > 0 ? savedSens : 0.7
        super.init()
    }

    func connect() {
        let ip = tvIP.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !ip.isEmpty else {
            connectionState = .error("Укажите IP телевизора в Настройках")
            return
        }

        disconnect()
        connectionState = .connecting

        let scheme = useSecureWSS ? "wss" : "ws"
        let port = useSecureWSS ? 8002 : 8001
        var urlString = "\(scheme)://\(ip):\(port)/api/v2/channels/samsung.remote.control?name=\(appNameBase64)"
        if useSecureWSS, !pairingToken.isEmpty {
            urlString += "&token=\(pairingToken)"
        }

        guard let url = URL(string: urlString) else {
            connectionState = .error("Некорректный IP адрес")
            return
        }

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 8
        let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        self.urlSession = session

        let task = session.webSocketTask(with: url)
        self.webSocketTask = task
        task.resume()
        receiveLoop()
    }

    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        urlSession?.invalidateAndCancel()
        urlSession = nil
        connectionState = .disconnected
    }

    func powerButtonTapped() {
        Haptics.tap(.medium)
        if connectionState.isConnected {
            sendKey(.power)
        } else {
            let ok = WakeOnLAN.send(macAddress: tvMAC, ipAddress: tvIP)
            statusMessage = ok ? "Сигнал включения (WoL) отправлен" : "Проверьте MAC-адрес в Настройках"
            if !tvIP.isEmpty {
                Task {
                    try? await Task.sleep(for: .seconds(3))
                    connect()
                }
            }
        }
    }

    func sendKey(_ key: TVKey) {
        sendRawKey(key.rawValue)
    }

    func sendRawKey(_ keyCode: String) {
        Haptics.tap(.light)
        let payload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": "Click",
                "DataOfCmd": keyCode,
                "Option": "false",
                "TypeOfRemote": "SendRemoteKey"
            ]
        ]
        sendJSON(payload)
    }

    func moveMouse(dx: Int, dy: Int) {
        guard dx != 0 || dy != 0 else { return }
        let payload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": "Move",
                "Position": [
                    "x": dx,
                    "y": dy,
                    "Time": "0"
                ],
                "TypeOfRemote": "ProcessMouseDevice"
            ]
        ]
        sendJSON(payload)
    }

    func mouseLeftClick() {
        Haptics.tap(.medium)
        let payload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": "LeftClick",
                "TypeOfRemote": "ProcessMouseDevice"
            ]
        ]
        sendJSON(payload)
    }

    func mouseRightClick() {
        Haptics.tap(.light)
        let payload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": "RightClick",
                "TypeOfRemote": "ProcessMouseDevice"
            ]
        ]
        sendJSON(payload)
    }

    func sendText(_ text: String) {
        guard !text.isEmpty else { return }
        let b64 = Data(text.utf8).base64EncodedString()
        let inputPayload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": b64,
                "DataOfCmd": "base64",
                "TypeOfRemote": "SendInputString"
            ]
        ]
        sendJSON(inputPayload)

        let endPayload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": "",
                "TypeOfRemote": "SendInputEnd"
            ]
        ]
        sendJSON(endPayload)
        Haptics.success()
    }

    func fetchInstalledApps() {
        let payload: [String: Any] = [
            "method": "ms.channel.emit",
            "params": [
                "event": "ed.installedApp.get",
                "to": "host"
            ]
        ]
        sendJSON(payload)
    }

    func launchApp(appId: String) {
        Haptics.tap(.medium)
        let payload: [String: Any] = [
            "method": "ms.channel.emit",
            "params": [
                "event": "ed.apps.launch",
                "to": "host",
                "data": [
                    "appId": appId,
                    "action_type": "DEEP_LINK"
                ]
            ]
        ]
        sendJSON(payload)
    }

    private func sendJSON(_ dict: [String: Any]) {
        guard let webSocketTask else {
            connect()
            return
        }
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let text = String(data: data, encoding: .utf8) else { return }

        webSocketTask.send(.string(text)) { [weak self] error in
            if let error {
                Task { @MainActor in
                    self?.connectionState = .error(error.localizedDescription)
                }
            }
        }
    }

    private func receiveLoop() {
        webSocketTask?.receive { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let message):
                if case .string(let text) = message {
                    Task { @MainActor in
                        self.handleServerMessage(text)
                    }
                }
                Task { @MainActor in
                    self.receiveLoop()
                }
            case .failure(let error):
                Task { @MainActor in
                    if case .disconnected = self.connectionState { return }
                    self.connectionState = .error(error.localizedDescription)
                }
            }
        }
    }

    private func handleServerMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let event = json["event"] as? String else { return }

        switch event {
        case "ms.channel.connect":
            if let eventData = json["data"] as? [String: Any],
               let token = eventData["token"] as? String, !token.isEmpty {
                self.pairingToken = token
            }
            self.connectionState = .connected
            Haptics.success()
            self.fetchInstalledApps()

        case "ms.channel.unauthorized":
            self.connectionState = .waitingForApproval

        case "ms.channel.timeOut":
            self.connectionState = .error("Время ожидания подтверждения истекло")

        case "ed.installedApp.get":
            if let eventData = json["data"] as? [String: Any],
               let list = eventData["data"] as? [[String: Any]] {
                let parsed = list.compactMap { item -> TVAppItem? in
                    guard let appId = item["appId"] as? String,
                          let name = item["name"] as? String else { return nil }
                    let icon = item["icon"] as? String
                    return TVAppItem(appId: appId, name: name, icon: icon)
                }
                self.installedApps = parsed.sorted { $0.name < $1.name }
            }

        default:
            break
        }
    }
}

extension SamsungTVClient: URLSessionDelegate {
    nonisolated func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        // Принимаем самоподписанный сертификат локального ТВ Samsung (порт 8002)
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}
