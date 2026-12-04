import SwiftUI

enum PadControlID: String, CaseIterable, Identifiable {
    case ls, rs
    case dpadUp, dpadDown, dpadLeft, dpadRight
    case lt, lb, rt, rb
    case l3, r3
    case a, b, x, y
    case view, xbox, menu

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .ls: return "左搖桿 (LS)"
        case .rs: return "右搖桿 (RS)"
        case .dpadUp: return "十字鍵 ▲"
        case .dpadDown: return "十字鍵 ▼"
        case .dpadLeft: return "十字鍵 ◀"
        case .dpadRight: return "十字鍵 ▶"
        case .lt: return "LT 扳機"
        case .lb: return "LB 肩鍵"
        case .rt: return "RT 扳機"
        case .rb: return "RB 肩鍵"
        case .l3: return "L3 (左搖桿下壓)"
        case .r3: return "R3 (右搖桿下壓)"
        case .a: return "A 鍵"
        case .b: return "B 鍵"
        case .x: return "X 鍵"
        case .y: return "Y 鍵"
        case .view: return "View 鍵"
        case .xbox: return "Xbox 西瓜鍵"
        case .menu: return "Menu 鍵"
        }
    }

    // 以相對螢幕寬高比例 (0.0~1.0) 定義預設位置，適配各種 iPad 尺寸
    func defaultRelativePosition() -> CGPoint {
        switch self {
        case .lt: return CGPoint(x: 0.11, y: 0.14)
        case .lb: return CGPoint(x: 0.11, y: 0.24)
        case .rt: return CGPoint(x: 0.89, y: 0.14)
        case .rb: return CGPoint(x: 0.89, y: 0.24)

        case .dpadUp: return CGPoint(x: 0.13, y: 0.48)
        case .dpadDown: return CGPoint(x: 0.13, y: 0.64)
        case .dpadLeft: return CGPoint(x: 0.08, y: 0.56)
        case .dpadRight: return CGPoint(x: 0.18, y: 0.56)

        case .ls: return CGPoint(x: 0.17, y: 0.82)
        case .l3: return CGPoint(x: 0.36, y: 0.88)

        case .view: return CGPoint(x: 0.44, y: 0.88)
        case .xbox: return CGPoint(x: 0.50, y: 0.88)
        case .menu: return CGPoint(x: 0.56, y: 0.88)

        case .r3: return CGPoint(x: 0.64, y: 0.88)
        case .rs: return CGPoint(x: 0.83, y: 0.82)

        case .y: return CGPoint(x: 0.86, y: 0.46)
        case .x: return CGPoint(x: 0.80, y: 0.54)
        case .b: return CGPoint(x: 0.92, y: 0.54)
        case .a: return CGPoint(x: 0.86, y: 0.62)
        }
    }
}

struct ButtonConfig: Codable, Equatable {
    var relX: Double
    var relY: Double
    var scale: Double
    var opacity: Double
}

final class PadSettings: ObservableObject {
    @AppStorage("padButtonConfigs_v2") private var configsData: Data = Data()
    @Published var configs: [String: ButtonConfig] = [:]
    @Published var isEditMode: Bool = false
    @Published var selectedID: PadControlID = .a

    init() {
        if let decoded = try? JSONDecoder().decode([String: ButtonConfig].self, from: configsData) {
            configs = decoded
        }
    }

    func config(for id: PadControlID) -> ButtonConfig {
        if let saved = configs[id.rawValue] {
            return saved
        }
        let rel = id.defaultRelativePosition()
        return ButtonConfig(relX: rel.x, relY: rel.y, scale: 1.0, opacity: 0.78)
    }

    func update(_ id: PadControlID, transform: (inout ButtonConfig) -> Void) {
        var current = config(for: id)
        transform(&current)
        configs[id.rawValue] = current
    }

    func save() {
        if let encoded = try? JSONEncoder().encode(configs) {
            configsData = encoded
        }
    }

    func resetSingle(_ id: PadControlID) {
        configs.removeValue(forKey: id.rawValue)
        save()
    }

    func resetAll() {
        configs.removeAll()
        configsData = Data()
    }
}
