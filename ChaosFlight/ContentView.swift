import SwiftUI

struct ContentView: View {
    @StateObject private var engine = GameEngine()

    var body: some View {
        ZStack {
            SkyBackground(elapsed: engine.elapsed)
            switch engine.phase {
            case .menu:
                MenuView(engine: engine)
            case .flying:
                GameView(engine: engine)
            case .landed, .failed:
                SettlementView(engine: engine)
            }
        }
    }
}

// MARK: - 天空背景

struct SkyBackground: View {
    let elapsed: Double
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.15, green: 0.45, blue: 0.85),
                                    Color(red: 0.45, green: 0.75, blue: 1.0),
                                    Color(red: 0.85, green: 0.93, blue: 1.0)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            ForEach(0..<7, id: \.self) { i in
                CloudShape()
                    .offset(x: cloudX(i), y: cloudY(i))
                    .opacity(0.75)
            }
        }
    }
    private func cloudX(_ i: Int) -> CGFloat {
        let speed: Double = 14 + Double(i) * 5
        let raw: Double = (Double(i) * 137 + elapsed * speed).truncatingRemainder(dividingBy: 520)
        return CGFloat(raw - 260)
    }
    private func cloudY(_ i: Int) -> CGFloat {
        CGFloat(-320 + i * 105)
    }
}

struct CloudShape: View {
    var body: some View {
        ZStack {
            Ellipse().fill(Color.white).frame(width: 110, height: 36)
            Ellipse().fill(Color.white).frame(width: 70, height: 44).offset(x: -22, y: -12)
            Ellipse().fill(Color.white).frame(width: 60, height: 38).offset(x: 26, y: -8)
        }
    }
}

// MARK: - 主菜单

struct MenuView: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Text("✈️").font(.system(size: 76))
                .rotationEffect(.degrees(18))
            Text("胡闹客舱")
                .font(.system(size: 46, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 3)
            Text("一个人撑起整架飞机:送餐、灭火、稳姿态!")
                .font(.subheadline.bold())
                .foregroundColor(.white.opacity(0.92))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)

            VStack(spacing: 12) {
                ForEach(Difficulty.allCases) { d in
                    Button {
                        engine.start(d)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(d.name).font(.headline)
                                Text(d.desc).font(.caption).opacity(0.75)
                            }
                            Spacer()
                            Text("起飞 ▶").font(.headline)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 18).fill(Color.orange))
                        .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    }
                }
            }
            .padding(.horizontal, 34)

            Text("玩法:点底部道具 → 点冒需求的乘客交付\n行李/火情直接点座位处理 · 左右按钮修正飞机姿态")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.85))
                .multilineTextAlignment(.center)
            Spacer()
        }
    }
}

// MARK: - 游戏主界面

struct GameView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        VStack(spacing: 8) {
            StatusBar(engine: engine)
            if let ev = engine.activeEvent {
                Text(ev.title + (engine.eventTapsLeft > 0 ? " (还剩 \(engine.eventTapsLeft) 下 · \(Int(engine.eventTimeLeft))秒)" : " (\(Int(engine.eventTimeLeft))秒)"))
                    .font(.footnote.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Capsule().fill(Color.red.opacity(0.9)))
            } else {
                Text(engine.feedback.isEmpty ? " " : engine.feedback)
                    .font(.footnote.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Capsule().fill(Color.black.opacity(engine.feedback.isEmpty ? 0 : 0.35)))
            }
            CabinView(engine: engine)
                .offset(x: engine.shake > 0 ? CGFloat(sin(engine.elapsed * 55)) * 7 * engine.shake : 0,
                        y: engine.shake > 0 ? CGFloat(cos(engine.elapsed * 47)) * 5 * engine.shake : 0)
            TiltControl(engine: engine)
            ToolBar(engine: engine)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }
}

struct StatusBar: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                Label("¥\(engine.money)", systemImage: "yensign.circle.fill")
                Label("\(engine.score)", systemImage: "star.fill")
                if engine.combo >= 2 {
                    Text("🔥x\(engine.combo)").foregroundColor(.orange)
                }
                Spacer()
                Button("退出") { engine.backToMenu() }
                    .font(.caption.bold())
            }
            .font(.subheadline.bold())
            .foregroundColor(.white)
            .shadow(color: .black.opacity(0.3), radius: 2, y: 1)

            HStack(spacing: 12) {
                MeterView(icon: "😊", value: engine.satisfaction, color: .green)
                MeterView(icon: "🛡️", value: engine.hull, color: .cyan)
            }
            // 航班进度
            HStack(spacing: 6) {
                Text("🛫").font(.caption)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.35)).frame(height: 8)
                        Capsule().fill(Color.orange)
                            .frame(width: geo.size.width * CGFloat(engine.progress), height: 8)
                    }
                }
                .frame(height: 8)
                Text("🛬").font(.caption)
                Text("\(Int(engine.progress * 100))%")
                    .font(.caption.bold()).foregroundColor(.white)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.28)))
    }
}

struct MeterView: View {
    let icon: String
    let value: Double
    let color: Color
    var body: some View {
        HStack(spacing: 5) {
            Text(icon).font(.caption)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.35)).frame(height: 9)
                    Capsule().fill(value < 30 ? Color.red : color)
                        .frame(width: geo.size.width * CGFloat(max(0, min(100, value)) / 100), height: 9)
                }
            }
            .frame(height: 9)
            Text("\(Int(value))").font(.caption.bold()).foregroundColor(.white)
                .frame(width: 28, alignment: .leading)
        }
    }
}

// MARK: - 客舱

struct CabinView: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 10) {
            Text("🧑‍✈️ 驾驶舱")
                .font(.caption.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 14).padding(.vertical, 5)
                .background(Capsule().fill(Color.blue.opacity(0.85)))
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 10) {
                    SeatView(engine: engine, index: row * 4)
                    SeatView(engine: engine, index: row * 4 + 1)
                    Text("·").foregroundColor(.gray).frame(width: 14)
                    SeatView(engine: engine, index: row * 4 + 2)
                    SeatView(engine: engine, index: row * 4 + 3)
                }
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 90)
                .fill(LinearGradient(colors: [Color.white.opacity(0.96), Color(red: 0.88, green: 0.93, blue: 1.0)],
                                     startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.25), radius: 10, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 90)
                .stroke(Color.blue.opacity(0.5), lineWidth: 3)
        )
    }
}

struct SeatView: View {
    @ObservedObject var engine: GameEngine
    let index: Int
    var body: some View {
        let p: Passenger = engine.passengers[index]
        let isEventSeat: Bool = engine.eventSeat == index && engine.activeEvent != nil
        Button {
            engine.tapPassenger(index)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(seatFill(p, isEventSeat: isEventSeat))
                    .frame(width: 62, height: 78)
                VStack(spacing: 1) {
                    Text(p.emoji).font(.system(size: 30))
                    if let need = p.need {
                        Text(need.emoji).font(.system(size: 19))
                        PatienceBar(value: p.patience)
                    } else {
                        Text("💤").font(.system(size: 13)).opacity(0.55)
                        Spacer().frame(height: 12)
                    }
                }
                if isEventSeat, let ev = engine.activeEvent {
                    Text(ev == .fire ? "🔥" : (ev == .luggage ? "🧳" : "😤"))
                        .font(.system(size: 26))
                        .offset(x: 20, y: -30)
                }
                if p.happyFlash > 0 {
                    Text("💖").font(.system(size: 22)).offset(y: -34)
                }
                if p.angryFlash > 0 {
                    Text("💢").font(.system(size: 22)).offset(y: -34)
                }
            }
        }
        .buttonStyle(.plain)
    }
    private func seatFill(_ p: Passenger, isEventSeat: Bool) -> Color {
        if isEventSeat { return Color.red.opacity(0.45) }
        if p.need != nil {
            return p.patience < 0.3 ? Color.red.opacity(0.35) : Color.yellow.opacity(0.45)
        }
        return p.color.opacity(0.28)
    }
}

struct PatienceBar: View {
    let value: Double
    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.black.opacity(0.18)).frame(width: 42, height: 6)
            Capsule().fill(value < 0.3 ? Color.red : (value < 0.6 ? Color.orange : Color.green))
                .frame(width: 42 * CGFloat(max(0, min(1, value))), height: 6)
        }
    }
}

// MARK: - 姿态控制

struct TiltControl: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        HStack(spacing: 12) {
            Button { engine.correctTilt(-1) } label: {
                Text("◀ 左压").font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(Color.blue))
            }
            VStack(spacing: 3) {
                Text("✈️").font(.title3)
                    .rotationEffect(.degrees(engine.tilt * 32))
                GeometryReader { geo in
                    ZStack {
                        Capsule().fill(Color.white.opacity(0.4)).frame(height: 8)
                        Capsule().fill(Color.green.opacity(0.75))
                            .frame(width: geo.size.width * 0.55, height: 8)
                        Circle().fill(abs(engine.tilt) > 0.55 ? Color.red : Color.white)
                            .frame(width: 15, height: 15)
                            .offset(x: CGFloat(engine.tilt) * geo.size.width * 0.46)
                            .shadow(radius: 2)
                    }
                }
                .frame(height: 16)
                Text("保持姿态在绿色区").font(.caption2).foregroundColor(.white.opacity(0.9))
            }
            Button { engine.correctTilt(1) } label: {
                Text("右压 ▶").font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(Color.blue))
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.28)))
    }
}

// MARK: - 底部道具

struct ToolBar: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        HStack(spacing: 10) {
            ForEach(NeedType.allCases) { tool in
                Button {
                    engine.selectedTool = (engine.selectedTool == tool) ? nil : tool
                } label: {
                    VStack(spacing: 2) {
                        Text(tool.emoji).font(.system(size: 30))
                        Text(tool.name).font(.caption.bold())
                    }
                    .foregroundColor(engine.selectedTool == tool ? .white : .primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 16)
                        .fill(engine.selectedTool == tool ? Color.orange : Color.white.opacity(0.92)))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .stroke(engine.selectedTool == tool ? Color.white : Color.clear, lineWidth: 2.5))
                    .scaleEffect(engine.selectedTool == tool ? 1.07 : 1.0)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.spring(response: 0.25), value: engine.selectedTool)
    }
}

// MARK: - 结算

struct SettlementView: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text(engine.phase == .landed ? "🛬 安全降落!" : "💥 航班翻车了")
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 3)
            if engine.phase == .landed {
                Text(String(repeating: "⭐", count: engine.stars) + String(repeating: "☆", count: 3 - engine.stars))
                    .font(.system(size: 40))
            } else {
                Text(engine.failReason)
                    .font(.subheadline.bold()).foregroundColor(.white)
            }
            VStack(spacing: 9) {
                StatRow(label: "💰 本趟报酬", value: "¥\(engine.finalPay)")
                StatRow(label: "🏆 得分", value: "\(engine.score)")
                StatRow(label: "😊 满意度", value: "\(Int(engine.satisfaction))")
                StatRow(label: "🛡️ 机体完整", value: "\(Int(engine.hull))")
                StatRow(label: "🍱 服务乘客", value: "\(engine.servedCount) 次")
                StatRow(label: "😡 等太久发火", value: "\(engine.missedCount) 次")
                StatRow(label: "🔥 最高连击", value: "x\(engine.bestCombo)")
                StatRow(label: "🚨 事件处理 / 失败", value: "\(engine.eventsHandled) / \(engine.eventsFailed)")
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.94)))
            .padding(.horizontal, 36)

            Button {
                engine.start(engine.difficulty)
            } label: {
                Text("🔁 再飞一趟(\(engine.difficulty.name))")
                    .font(.headline).foregroundColor(.white)
                    .padding(.horizontal, 26).padding(.vertical, 14)
                    .background(Capsule().fill(Color.orange))
            }
            Button("回主菜单选航线") { engine.backToMenu() }
                .font(.subheadline.bold()).foregroundColor(.white)
            Spacer()
        }
    }
}

struct StatRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label).foregroundColor(.secondary)
            Spacer()
            Text(value).bold()
        }
        .font(.subheadline)
    }
}
