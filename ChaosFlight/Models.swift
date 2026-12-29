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
    var name: String {
        switch self {
        case .meal: return "餐食"
        case .drink: return "饮料"
        case .blanket: return "毛毯"
        case .comfort: return "安抚"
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
    var need: NeedType? = nil
    var patience: Double = 1.0   // 1 -> 0
    var happyFlash: Double = 0   // 交付成功后的闪烁计时
    var angryFlash: Double = 0
}

enum EventType: String, CaseIterable {
    case turbulence, luggage, fire, rowdy
    var title: String {
        switch self {
        case .turbulence: return "🌪️ 气流颠簸!"
        case .luggage: return "🧳 行李掉下来了!点它塞回去"
        case .fire: return "🔥 小火情!连点灭火"
        case .rowdy: return "😤 有乘客闹事!快去安抚"
        }
    }
}

enum Difficulty: String, CaseIterable, Identifiable {
    case easy, normal, crazy
    var id: String { rawValue }
    var name: String {
        switch self {
        case .easy: return "短途 · 简单"
        case .normal: return "中途 · 普通"
        case .crazy: return "长途 · 疯狂"
        }
    }
    var desc: String {
        switch self {
        case .easy: return "90 秒 · 乘客很佛系"
        case .normal: return "150 秒 · 有点忙"
        case .crazy: return "210 秒 · 全员暴躁"
        }
    }
    var flightDuration: Double {
        switch self {
        case .easy: return 90
        case .normal: return 150
        case .crazy: return 210
        }
    }
    var needInterval: Double {   // 平均每隔几秒冒一个需求
        switch self {
        case .easy: return 4.5
        case .normal: return 3.2
        case .crazy: return 2.2
        }
    }
    var patienceTime: Double {   // 需求耐心总时长(秒)
        switch self {
        case .easy: return 22
        case .normal: return 16
        case .crazy: return 12
        }
    }
    var eventInterval: Double {  // 平均每隔几秒一个突发事件
        switch self {
        case .easy: return 26
        case .normal: return 20
        case .crazy: return 15
        }
    }
    var payMultiplier: Double {
        switch self {
        case .easy: return 1.0
        case .normal: return 1.5
        case .crazy: return 2.2
        }
    }
}

enum Phase {
    case menu, flying, landed, failed
}
