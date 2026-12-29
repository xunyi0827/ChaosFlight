import SwiftUI
import Foundation

final class GameEngine: ObservableObject {
    @Published var phase: Phase = .menu
    @Published var difficulty: Difficulty = .normal
    @Published var map: GameMap = .island
    @Published var passengers: [Passenger] = []
    @Published var selectedTool: NeedType? = nil
    @Published var score: Int = 0
    @Published var money: Int = 0
    @Published var combo: Int = 0
    @Published var bestCombo: Int = 0
    @Published var satisfaction: Double = 80   // 0...100
    @Published var hull: Double = 100          // 0...100
    @Published var progress: Double = 0        // 0...1
    @Published var tilt: Double = 0            // -1...1, 安全区 |x|<0.55
    @Published var feedback: String = ""
    @Published var activeEvent: EventType? = nil
    @Published var eventSeat: Int = -1         // 事件发生在哪个座位
    @Published var eventTapsLeft: Int = 0
    @Published var eventTimeLeft: Double = 0
    @Published var shake: Double = 0
    @Published var servedCount: Int = 0
    @Published var missedCount: Int = 0
    @Published var eventsHandled: Int = 0
    @Published var eventsFailed: Int = 0
    @Published var elapsed: Double = 0
    @Published var failReason: String = ""

    private var timer: Timer? = nil
    private var needTimer: Double = 0
    private var eventTimer: Double = 0
    private var feedbackTimer: Double = 0
    private var tiltVelocity: Double = 0

    private let faces: [String] = ["😀","😎","🥸","😴","🤠","👵","👴","🧒","👩","👨","🧑‍🦰","👱‍♀️"]
    private let seatColors: [Color] = [.blue, .purple, .teal, .orange, .pink, .green,
                                       .indigo, .red, .cyan, .mint, .brown, .gray]
    private let skins: [Color] = [Color(red:1,green:0.85,blue:0.70), Color(red:0.98,green:0.76,blue:0.60),
                                  Color(red:0.85,green:0.60,blue:0.42), Color(red:0.62,green:0.42,blue:0.30)]
    private let hairs: [Color] = [.black, .brown, Color(red:0.85,green:0.45,blue:0.15), .gray,
                                  Color(red:0.95,green:0.75,blue:0.25), Color(red:0.45,green:0.25,blue:0.55)]
    private let shirts: [Color] = [Color(red:1,green:0.42,blue:0.36), Color(red:0.15,green:0.65,blue:0.70),
                                   Color(red:1,green:0.75,blue:0.25), Color(red:0.45,green:0.75,blue:0.40),
                                   Color(red:0.95,green:0.55,blue:0.75), Color(red:0.35,green:0.50,blue:0.95)]

    func start(_ d: Difficulty, map selectedMap: GameMap? = nil) {
        difficulty = d
        if let selectedMap { map = selectedMap }
        passengers = (0..<12).map { i in
            var pax = Passenger(id: i, emoji: faces[i], color: seatColors[i])
            pax.skin = skins[i % skins.count]
            pax.hairColor = hairs[(i * 2 + 1) % hairs.count]
            pax.shirtColor = shirts[i % shirts.count]
            pax.hairStyle = i % 6
            return pax
        }
        selectedTool = nil
        score = 0; money = 0; combo = 0; bestCombo = 0
        satisfaction = 80; hull = 100; progress = 0; tilt = 0
        feedback = "✈️ 起飞!点冒气泡的乘客就能送达"
        activeEvent = nil; eventSeat = -1; eventTapsLeft = 0; eventTimeLeft = 0
        shake = 0; servedCount = 0; missedCount = 0
        eventsHandled = 0; eventsFailed = 0; elapsed = 0; failReason = ""
        needTimer = 1.2
        eventTimer = d.eventInterval * map.eventFactor * Double.random(in: 0.7...1.1)
        feedbackTimer = 2.5
        tiltVelocity = 0
        phase = .flying
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.tick(0.1)
        }
    }

    func backToMenu() {
        timer?.invalidate(); timer = nil
        phase = .menu
    }

    // MARK: 玩家操作

    func tapPassenger(_ index: Int) {
        guard phase == .flying, passengers.indices.contains(index) else { return }
        // 事件座位优先: 行李1下 / 火情3下, 点座位处理
        if let ev = activeEvent, (ev == .luggage || ev == .fire), eventSeat == index {
            eventTapsLeft -= 1
            if eventTapsLeft <= 0 {
                resolveEvent(success: true)
            } else {
                showFeedback("🧯 滋滋…再点 \(eventTapsLeft) 下")
            }
            return
        }
        // 一步操作: 点乘客/需求气泡, 自动从餐车取对应物品交付
        guard let need = passengers[index].need else {
            passengers[index].happyFlash = 0.5
            showFeedback("这位乘客很满意 🙂")
            return
        }
        combo += 1
        bestCombo = max(bestCombo, combo)
        let comboBonus: Int = min(combo - 1, 10) * 5
        let gain: Int = Int(Double(need.reward + comboBonus) * difficulty.payMultiplier)
        money += gain
        score += 100 + comboBonus * 2
        satisfaction = min(100, satisfaction + 2.5)
        servedCount += 1
        passengers[index].need = nil
        passengers[index].patience = 1
        passengers[index].happyFlash = 0.8
        showFeedback(combo >= 3 ? "🔥 连击 x\(combo)! +¥\(gain)" : "\(need.emoji) 送达 +¥\(gain)")
        // 闹事乘客被安抚 = 事件解决
        if activeEvent == .rowdy && eventSeat == index {
            resolveEvent(success: true)
        }
    }

    func correctTilt(_ direction: Double) {
        guard phase == .flying else { return }
        tiltVelocity += direction * 0.55
    }

    // MARK: 主循环

    private func tick(_ dt: Double) {
        guard phase == .flying else { return }
        elapsed += dt
        progress = min(1, elapsed / difficulty.flightDuration)

        // 姿态漂移
        tiltVelocity += Double.random(in: -0.16...0.16) * dt * 3.2
        tiltVelocity *= 0.92
        tilt = max(-1.15, min(1.15, tilt + tiltVelocity * dt * 2.2))
        if abs(tilt) > 0.85 {
            satisfaction = max(0, satisfaction - dt * 2.2)
            hull = max(0, hull - dt * 0.8)
            shake = max(shake, 0.35)
        } else if abs(tilt) > 0.55 {
            satisfaction = max(0, satisfaction - dt * 0.7)
        }

        // 需求生成
        needTimer -= dt
        if needTimer <= 0 {
            spawnNeed()
            needTimer = difficulty.needInterval * Double.random(in: 0.65...1.35)
        }

        // 耐心消耗
        let drainMultiplier: Double = (activeEvent == .turbulence) ? 2.0 : 1.0
        for i in passengers.indices {
            if passengers[i].happyFlash > 0 { passengers[i].happyFlash -= dt }
            if passengers[i].angryFlash > 0 { passengers[i].angryFlash -= dt }
            if passengers[i].need != nil {
                passengers[i].patience -= dt / difficulty.patienceTime * drainMultiplier
                if passengers[i].patience <= 0 {
                    passengers[i].need = nil
                    passengers[i].patience = 1
                    passengers[i].angryFlash = 0.9
                    missedCount += 1
                    combo = 0
                    satisfaction = max(0, satisfaction - 6)
                    showFeedback("😡 有乘客等太久发火了!")
                }
            }
        }

        // 突发事件
        if activeEvent == nil {
            eventTimer -= dt
            if eventTimer <= 0 { spawnEvent() }
        } else {
            eventTimeLeft -= dt
            if activeEvent == .turbulence { shake = 1 }
            if eventTimeLeft <= 0 {
                if activeEvent == .turbulence {
                    resolveEvent(success: true)  // 熬过去了
                } else {
                    resolveEvent(success: false)
                }
            }
        }
        if shake > 0 { shake = max(0, shake - dt * 1.6) }

        if feedbackTimer > 0 {
            feedbackTimer -= dt
            if feedbackTimer <= 0 { feedback = "" }
        }

        // 结束判定
        if satisfaction <= 0 {
            endFlight(success: false, reason: "乘客满意度归零,全员投诉 😱")
        } else if hull <= 0 {
            endFlight(success: false, reason: "机体撑不住了,紧急迫降 🛬")
        } else if progress >= 1 {
            endFlight(success: true, reason: "")
        }
    }

    private func spawnNeed() {
        let idle: [Int] = passengers.indices.filter { passengers[$0].need == nil }
        guard let seat = idle.randomElement() else { return }
        var pool: [NeedType] = NeedType.allCases
        pool.append(contentsOf: [map.preferredNeed, map.preferredNeed])
        passengers[seat].need = pool.randomElement()
        passengers[seat].patience = 1
    }

    private func spawnEvent() {
        let ev: EventType = map.eventPool.randomElement() ?? .turbulence
        activeEvent = ev
        switch ev {
        case .turbulence:
            eventSeat = -1; eventTapsLeft = 0; eventTimeLeft = 6
            showFeedback("🌪️ 气流颠簸!乘客耐心掉得飞快,稳住姿态!")
        case .luggage:
            eventSeat = Int.random(in: 0..<12); eventTapsLeft = 1; eventTimeLeft = 9
            showFeedback("🧳 行李掉下来了!点一下塞回去")
        case .fire:
            eventSeat = Int.random(in: 0..<12); eventTapsLeft = 3; eventTimeLeft = 10
            showFeedback("🔥 小火情!点着火座位 3 下灭火")
        case .rowdy:
            let seat: Int = Int.random(in: 0..<12)
            eventSeat = seat; eventTapsLeft = 0; eventTimeLeft = 12
            passengers[seat].need = .comfort
            passengers[seat].patience = 0.55
            showFeedback("😤 有乘客闹事!点他安抚一下")
        }
    }

    private func resolveEvent(success: Bool) {
        guard let ev = activeEvent else { return }
        if success {
            eventsHandled += 1
            let bonus: Int = Int(60.0 * difficulty.payMultiplier)
            money += bonus
            score += 200
            satisfaction = min(100, satisfaction + 3)
            showFeedback(ev == .turbulence ? "✅ 颠簸过去了 +¥\(bonus)" : "✅ 事件处理好了 +¥\(bonus)")
        } else {
            eventsFailed += 1
            combo = 0
            switch ev {
            case .fire:
                hull = max(0, hull - 14); satisfaction = max(0, satisfaction - 8)
                showFeedback("🔥 火没灭掉!机体受损")
            case .luggage:
                hull = max(0, hull - 7); satisfaction = max(0, satisfaction - 6)
                showFeedback("🧳 行李砸到人了!")
            case .rowdy:
                satisfaction = max(0, satisfaction - 10)
                if passengers.indices.contains(eventSeat) {
                    passengers[eventSeat].need = nil
                    passengers[eventSeat].patience = 1
                }
                showFeedback("😤 闹事乘客把全舱都惹毛了")
            case .turbulence:
                break
            }
        }
        activeEvent = nil
        eventSeat = -1
        eventTapsLeft = 0
        eventTimer = difficulty.eventInterval * map.eventFactor * Double.random(in: 0.75...1.25)
    }

    private func endFlight(success: Bool, reason: String) {
        timer?.invalidate(); timer = nil
        failReason = reason
        phase = success ? .landed : .failed
    }

    private func showFeedback(_ text: String) {
        feedback = text
        feedbackTimer = 2.2
    }

    // MARK: 结算

    var stars: Int {
        guard phase == .landed else { return 0 }
        var s: Int = 1
        if satisfaction >= 55 { s += 1 }
        if satisfaction >= 80 && hull >= 80 { s += 1 }
        return s
    }

    var finalPay: Int {
        guard phase == .landed else { return money / 2 }
        return money + Int(satisfaction) * 2 + Int(hull)
    }
}
