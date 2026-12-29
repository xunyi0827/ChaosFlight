import SwiftUI
import Foundation

// 核心模型骨架参考 Codex(77625) 生成版, 参数与字段按实际玩法调整

enum NeedType: String, CaseIterable, Identifiable {
    case meal, drink, blanket, comfort
    var id: String { rawValue }
    var emoji: String {
        switch self {
        case .meal: return "🍱"
        case .drink: return "🥤"
        case .blanket: return "🧣"
        case .comfort: return "💬"
        }
    }
    var nameKey: String {
        switch self {
        case .meal: return "needMeal"
        case .drink: return "needDrink"
        case .blanket: return "needBlanket"
        case .comfort: return "needComfort"
        }
    }
    var reward: Int {
        switch self {
        case .meal: return 30
        case .drink: return 20
        case .blanket: return 25
        case .comfort: return 35
        }
    }
}

struct Passenger: Identifiable {
    let id: Int
    let emoji: String
    let color: Color
    // v2 卡通小人外观
    var skin: Color = Color(red: 1.0, green: 0.85, blue: 0.70)
    var hairColor: Color = .brown
    var shirtColor: Color = .teal
    var hairStyle: Int = 0   // 0短发 1丸子头 2刺猬头 3光头眼镜 4马尾 5卷发
    var need: NeedType? = nil
    var patience: Double = 1.0   // 1 -> 0
    var happyFlash: Double = 0   // 交付成功后的闪烁计时
    var angryFlash: Double = 0
}

enum EventType: String, CaseIterable {
    case turbulence, luggage, fire, rowdy
    var titleKey: String {
        switch self {
        case .turbulence: return "evTurbulence"
        case .luggage: return "evLuggage"
        case .fire: return "evFire"
        case .rowdy: return "evRowdy"
        }
    }
}

enum Difficulty: String, CaseIterable, Identifiable {
    case easy, normal, hard, crazy
    var id: String { rawValue }
    var nameKey: String {
        switch self {
        case .easy: return "diffEasy"
        case .normal: return "diffNormal"
        case .hard: return "diffHard"
        case .crazy: return "diffCrazy"
        }
    }
    var icon: String {
        switch self {
        case .easy: return "🛫"
        case .normal: return "✈️"
        case .hard: return "🔥"
        case .crazy: return "🚀"
        }
    }
    var descKey: String {
        switch self {
        case .easy: return "diffEasyDesc"
        case .normal: return "diffNormalDesc"
        case .hard: return "diffHardDesc"
        case .crazy: return "diffCrazyDesc"
        }
    }
    var flightDuration: Double {
        switch self {
        case .easy: return 90
        case .normal: return 150
        case .hard: return 180
        case .crazy: return 210
        }
    }
    var needInterval: Double {   // 平均每隔几秒冒一个需求
        switch self {
        case .easy: return 5.0
        case .normal: return 3.6
        case .hard: return 2.9
        case .crazy: return 2.5
        }
    }
    var patienceTime: Double {   // 需求耐心总时长(秒)
        switch self {
        case .easy: return 26
        case .normal: return 19
        case .hard: return 16
        case .crazy: return 14
        }
    }
    var eventInterval: Double {  // 平均每隔几秒一个突发事件
        switch self {
        case .easy: return 30
        case .normal: return 23
        case .hard: return 19
        case .crazy: return 17
        }
    }
    var payMultiplier: Double {
        switch self {
        case .easy: return 1.0
        case .normal: return 1.5
        case .hard: return 1.9
        case .crazy: return 2.2
        }
    }
}

enum Phase {
    case menu, flying, landed, failed
}

// MARK: - 地图/航线场景

enum GameMap: String, CaseIterable, Identifiable {
    case island, snow, cityNight, desert
    var id: String { rawValue }
    var nameKey: String {
        switch self {
        case .island: return "mapIsland"
        case .snow: return "mapSnow"
        case .cityNight: return "mapCity"
        case .desert: return "mapDesert"
        }
    }
    var icon: String {
        switch self {
        case .island: return "🏝️"
        case .snow: return "🏔️"
        case .cityNight: return "🌃"
        case .desert: return "🌵"
        }
    }
    var descKey: String {
        switch self {
        case .island: return "mapIslandDesc"
        case .snow: return "mapSnowDesc"
        case .cityNight: return "mapCityDesc"
        case .desert: return "mapDesertDesc"
        }
    }
    /// 偏爱的需求(出现权重 x3)
    var preferredNeed: NeedType {
        switch self {
        case .island: return .drink
        case .snow: return .blanket
        case .cityNight: return .meal
        case .desert: return .drink
        }
    }
    /// 事件权重池
    var eventPool: [EventType] {
        switch self {
        case .island: return [.turbulence, .luggage, .fire, .rowdy]
        case .snow: return [.turbulence, .turbulence, .luggage, .fire, .rowdy]
        case .cityNight: return [.turbulence, .luggage, .fire, .rowdy, .rowdy]
        case .desert: return [.turbulence, .luggage, .luggage, .fire, .fire, .rowdy]
        }
    }
    /// 事件间隔系数(<1 更频繁)
    var eventFactor: Double {
        switch self {
        case .snow: return 0.8
        case .desert: return 0.9
        default: return 1.0
        }
    }
    var skyColors: [Color] {
        switch self {
        case .island: return [Color(red:0.25,green:0.72,blue:0.92), Color(red:0.65,green:0.90,blue:1.0), Color(red:1.0,green:0.95,blue:0.82)]
        case .snow: return [Color(red:0.10,green:0.30,blue:0.48), Color(red:0.35,green:0.62,blue:0.78), Color(red:0.85,green:0.94,blue:1.0)]
        case .cityNight: return [Color(red:0.07,green:0.10,blue:0.30), Color(red:0.22,green:0.20,blue:0.50), Color(red:0.55,green:0.35,blue:0.62)]
        case .desert: return [Color(red:0.98,green:0.55,blue:0.32), Color(red:1.0,green:0.75,blue:0.42), Color(red:1.0,green:0.90,blue:0.66)]
        }
    }
    var accent: Color {
        switch self {
        case .island: return Color(red:0.12,green:0.72,blue:0.72)
        case .snow: return Color(red:0.45,green:0.75,blue:0.95)
        case .cityNight: return Color(red:0.95,green:0.40,blue:0.85)
        case .desert: return Color(red:0.95,green:0.55,blue:0.20)
        }
    }
}
