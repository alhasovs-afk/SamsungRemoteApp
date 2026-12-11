import Foundation

enum ConnectionState: Equatable {
    case disconnected
    case connecting
    case waitingForApproval
    case connected
    case error(String)

    var title: String {
        switch self {
        case .disconnected: return "Отключено"
        case .connecting: return "Подключение..."
        case .waitingForApproval: return "Подтвердите на ТВ"
        case .connected: return "Подключено"
        case .error(let msg): return "Ошибка: \(msg)"
        }
    }

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}

struct DiscoveredTV: Identifiable, Hashable {
    var id: String { ip }
    let ip: String
    let name: String
    let model: String
    let mac: String
    let tokenAuthSupported: Bool
}

struct TVAppItem: Identifiable, Hashable {
    var id: String { appId }
    let appId: String
    let name: String
    let icon: String?
}

enum TVKey: String {
    // Power & Source
    case power = "KEY_POWER"
    case source = "KEY_SOURCE"

    // Navigation
    case up = "KEY_UP"
    case down = "KEY_DOWN"
    case left = "KEY_LEFT"
    case right = "KEY_RIGHT"
    case enter = "KEY_ENTER"
    case `return` = "KEY_RETURN"
    case exit = "KEY_EXIT"
    case home = "KEY_HOME"
    case menu = "KEY_MENU"
    case info = "KEY_INFO"
    case guide = "KEY_GUIDE"
    case tools = "KEY_TOOLS"

    // Volume & Channels
    case volUp = "KEY_VOLUP"
    case volDown = "KEY_VOLDOWN"
    case mute = "KEY_MUTE"
    case chUp = "KEY_CHUP"
    case chDown = "KEY_CHDOWN"
    case chList = "KEY_CH_LIST"
    case preCh = "KEY_PRECH"

    // Media
    case play = "KEY_PLAY"
    case pause = "KEY_PAUSE"
    case stop = "KEY_STOP"
    case rewind = "KEY_REWIND"
    case fastForward = "KEY_FF"
    case record = "KEY_REC"

    // Colors & Extras
    case red = "KEY_RED"
    case green = "KEY_GREEN"
    case yellow = "KEY_YELLOW"
    case blue = "KEY_BLUE"
    case caption = "KEY_CAPTION"
    case sleep = "KEY_SLEEP"
    case pictureSize = "KEY_PICTURE_SIZE"

    // Numbers
    case num0 = "KEY_0"
    case num1 = "KEY_1"
    case num2 = "KEY_2"
    case num3 = "KEY_3"
    case num4 = "KEY_4"
    case num5 = "KEY_5"
    case num6 = "KEY_6"
    case num7 = "KEY_7"
    case num8 = "KEY_8"
    case num9 = "KEY_9"
}
