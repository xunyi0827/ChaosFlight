import SwiftUI

// v2: 明亮卡通剖面客舱风(天空蓝/奶油黄/珊瑚红/深蓝粗描边), 一步操作
enum Palette {
    static let sky = Color(red: 0.31, green: 0.71, blue: 0.91)
    static let skyLight = Color(red: 0.72, green: 0.90, blue: 1.0)
    static let cream = Color(red: 1.0, green: 0.95, blue: 0.84)
    static let creamDark = Color(red: 1.0, green: 0.88, blue: 0.66)
    static let coral = Color(red: 1.0, green: 0.42, blue: 0.36)
    static let coralDark = Color(red: 0.92, green: 0.30, blue: 0.26)
    static let navy = Color(red: 0.13, green: 0.25, blue: 0.37)
    static let teal = Color(red: 0.16, green: 0.66, blue: 0.70)
    static let tealDark = Color(red: 0.10, green: 0.52, blue: 0.57)
    static let sunny = Color(red: 1.0, green: 0.78, blue: 0.28)
}

struct ContentView: View {
    @StateObject private var engine = GameEngine()
    var body: some View {
        ZStack {
            SkyBackground(elapsed: engine.elapsed, map: engine.map)
            switch engine.phase {
            case .menu: MenuView(engine: engine)
            case .flying: GameView(engine: engine)
            case .landed, .failed: SettlementView(engine: engine)
            }
        }
        .environment(\.layoutDirection, engine.lang.isRTL ? .rightToLeft : .leftToRight)
    }
}

// MARK: - 背景: 天空/太阳/云/远山城市

struct SkyBackground: View {
    let elapsed: Double
    let map: GameMap
    var body: some View {
        ZStack {
            LinearGradient(colors: map.skyColors, startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            if map == .cityNight {
                StarsView(elapsed: elapsed)
                // 月亮
                ZStack {
                    Circle().fill(Palette.cream).frame(width: 62, height: 62)
                    Circle().stroke(Palette.navy, lineWidth: 3).frame(width: 62, height: 62)
                    Circle().fill(Palette.creamDark).frame(width: 13, height: 13).offset(x: -12, y: -8)
                    Circle().fill(Palette.creamDark).frame(width: 9, height: 9).offset(x: 10, y: 12)
                }
                .offset(x: 132, y: -322)
            } else if map == .snow {
                AuroraView(elapsed: elapsed)
            } else {
                // 太阳(沙漠更大更低)
                ZStack {
                    Circle().fill(map == .desert ? Palette.coral : Palette.sunny)
                        .frame(width: map == .desert ? 104 : 74, height: map == .desert ? 104 : 74)
                    Circle().stroke(Palette.navy, lineWidth: 3)
                        .frame(width: map == .desert ? 104 : 74, height: map == .desert ? 104 : 74)
                    Circle().fill(Color.white.opacity(0.55)).frame(width: 22, height: 22).offset(x: -16, y: -16)
                }
                .offset(x: 132, y: map == .desert ? -238 : -330)
            }
            ForEach(0..<6, id: \.self) { i in
                CloudShape(scale: 0.75 + Double(i % 3) * 0.22)
                    .offset(x: cloudX(i), y: CGFloat(-300 + i * 92))
                    .opacity(map == .cityNight ? 0.35 : 0.95)
            }
            // 窗外风景随地图变化
            VStack {
                Spacer()
                Group {
                    switch map {
                    case .island: IslandScenery(elapsed: elapsed)
                    case .snow: SnowScenery(elapsed: elapsed)
                    case .cityNight: NightCityScenery(elapsed: elapsed)
                    case .desert: DesertScenery(elapsed: elapsed)
                    }
                }
                .frame(height: 104)
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }
    private func cloudX(_ i: Int) -> CGFloat {
        let speed: Double = 16 + Double(i) * 6
        let raw: Double = (Double(i) * 151 + elapsed * speed).truncatingRemainder(dividingBy: 560)
        return CGFloat(raw - 280)
    }
}

struct StarsView: View {
    let elapsed: Double
    var body: some View {
        ZStack {
            ForEach(0..<36, id: \.self) { i in
                Circle().fill(Color.white)
                    .frame(width: CGFloat(2 + i % 3), height: CGFloat(2 + i % 3))
                    .opacity(0.45 + 0.55 * abs(sin(elapsed * 1.7 + Double(i))))
                    .offset(x: CGFloat((i * 67) % 360 - 180), y: CGFloat((i * 43) % 330 - 340))
            }
        }
    }
}

struct AuroraView: View {
    let elapsed: Double
    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(LinearGradient(colors: [Color.green.opacity(0.0), Color.green.opacity(0.55),
                                                  Color(red:0.4,green:0.9,blue:0.85).opacity(0.55), Color.purple.opacity(0.0)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: 430, height: 34)
                    .rotationEffect(.degrees(-13 + Double(i) * 5 + sin(elapsed * 0.6 + Double(i)) * 3))
                    .offset(y: CGFloat(-318 + i * 34))
                    .blur(radius: 5)
            }
        }
    }
}

struct CloudShape: View {
    var scale: Double = 1
    var body: some View {
        ZStack {
            Ellipse().fill(Color.white).frame(width: 112, height: 38)
            Ellipse().stroke(Palette.navy.opacity(0.35), lineWidth: 2.5).frame(width: 112, height: 38)
            Ellipse().fill(Color.white).frame(width: 68, height: 48).offset(x: -24, y: -13)
            Ellipse().fill(Color.white).frame(width: 56, height: 40).offset(x: 27, y: -9)
            Ellipse().fill(Palette.cream).frame(width: 84, height: 20).offset(y: 10).opacity(0.8)
        }
        .scaleEffect(scale)
    }
}

struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

struct MountainRow: View {
    let elapsed: Double
    var body: some View {
        HStack(spacing: -26) {
            ForEach(0..<7, id: \.self) { i in
                ZStack {
                    TriangleShape().fill(Color(red: 0.45, green: 0.72, blue: 0.78))
                        .frame(width: 130, height: CGFloat(58 + (i % 3) * 18))
                    TriangleShape().fill(Color.white)
                        .frame(width: 34, height: 20)
                        .offset(y: CGFloat(-24 - (i % 3) * 9))
                }
            }
        }
        .offset(x: CGFloat(-(elapsed * 7).truncatingRemainder(dividingBy: 104)))
        .opacity(0.85)
    }
}

struct CityRow: View {
    let elapsed: Double
    var body: some View {
        HStack(alignment: .bottom, spacing: 7) {
            ForEach(0..<12, id: \.self) { i in
                RoundedRectangle(cornerRadius: 4)
                    .fill(i % 2 == 0 ? Palette.tealDark : Palette.navy.opacity(0.75))
                    .frame(width: 34, height: CGFloat(26 + (i * 13) % 34))
                    .overlay(
                        VStack(spacing: 5) {
                            ForEach(0..<3, id: \.self) { _ in
                                HStack(spacing: 6) {
                                    Rectangle().fill(Palette.sunny).frame(width: 6, height: 7)
                                    Rectangle().fill(Palette.cream).frame(width: 6, height: 7)
                                }
                            }
                        }
                        .padding(.top, 7), alignment: .top)
            }
        }
        .offset(x: CGFloat(-(elapsed * 13).truncatingRemainder(dividingBy: 82)))
        .opacity(0.9)
    }
}

// MARK: - 各地图窗外风景

struct PalmTree: View {
    var body: some View {
        ZStack {
            Capsule().fill(Color(red:0.62,green:0.42,blue:0.25)).frame(width: 10, height: 58)
                .rotationEffect(.degrees(9)).offset(y: 22)
            ForEach(0..<5, id: \.self) { i in
                Ellipse().fill(Color(red:0.25,green:0.72,blue:0.38)).frame(width: 52, height: 15)
                    .rotationEffect(.degrees(Double(-52 + i * 27)))
                    .offset(x: CGFloat(sin(Double(i) * 1.2) * 18), y: -12)
            }
            Circle().fill(Color(red:0.62,green:0.42,blue:0.25)).frame(width: 10, height: 10).offset(x: 4, y: -4)
        }
        .frame(width: 74, height: 92)
    }
}

struct IslandScenery: View {
    let elapsed: Double
    var body: some View {
        ZStack(alignment: .bottom) {
            // 海面
            Rectangle().fill(LinearGradient(colors: [Color(red:0.20,green:0.78,blue:0.85), Color(red:0.10,green:0.55,blue:0.78)],
                                            startPoint: .top, endPoint: .bottom))
                .frame(height: 62)
            HStack(spacing: 34) {
                ForEach(0..<6, id: \.self) { _ in
                    Capsule().fill(Color.white.opacity(0.75)).frame(width: 34, height: 6)
                }
            }
            .offset(x: CGFloat(-(elapsed * 22).truncatingRemainder(dividingBy: 68)), y: -38)
            // 沙滩岛
            Ellipse().fill(Color(red:1.0,green:0.89,blue:0.62)).frame(width: 330, height: 62).offset(y: 26)
            Ellipse().stroke(Palette.navy.opacity(0.35), lineWidth: 2.5).frame(width: 330, height: 62).offset(y: 26)
            HStack(spacing: 128) {
                PalmTree()
                PalmTree().scaleEffect(x: -1, y: 1)
            }
            .offset(y: -16)
            Text("⛱️").font(.system(size: 30)).offset(x: 58, y: -22)
            Text("⛵").font(.system(size: 28))
                .offset(x: CGFloat(-150 + (elapsed * 9).truncatingRemainder(dividingBy: 300)), y: -46)
        }
    }
}

struct PineTree: View {
    var body: some View {
        VStack(spacing: -9) {
            TriangleShape().fill(Color(red:0.16,green:0.50,blue:0.42)).frame(width: 30, height: 34)
            TriangleShape().fill(Color(red:0.13,green:0.44,blue:0.38)).frame(width: 40, height: 38)
            Rectangle().fill(Color(red:0.50,green:0.34,blue:0.20)).frame(width: 8, height: 13)
        }
    }
}

struct SnowScenery: View {
    let elapsed: Double
    var body: some View {
        ZStack(alignment: .bottom) {
            HStack(spacing: -30) {
                ForEach(0..<6, id: \.self) { i in
                    ZStack {
                        TriangleShape().fill(Color(red:0.62,green:0.78,blue:0.90))
                            .frame(width: 150, height: CGFloat(76 + (i % 3) * 20))
                        TriangleShape().fill(Color.white)
                            .frame(width: 48, height: 30)
                            .offset(y: CGFloat(-32 - (i % 3) * 10))
                    }
                }
            }
            .offset(x: CGFloat(-(elapsed * 8).truncatingRemainder(dividingBy: 120)))
            Rectangle().fill(Color.white).frame(height: 30)
            HStack(spacing: 42) {
                ForEach(0..<6, id: \.self) { _ in PineTree() }
            }
            .offset(x: CGFloat(-(elapsed * 17).truncatingRemainder(dividingBy: 72)), y: -6)
            // 飘雪
            ForEach(0..<22, id: \.self) { i in
                Circle().fill(Color.white).frame(width: 5, height: 5)
                    .offset(x: CGFloat((i * 53) % 370 - 185),
                            y: CGFloat(-96 + Int(elapsed * 26 + Double(i * 29)) % 96))
            }
        }
    }
}

struct NightCityScenery: View {
    let elapsed: Double
    var body: some View {
        ZStack(alignment: .bottom) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<11, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color(red:0.13,green:0.16,blue:0.38))
                        .frame(width: 38, height: CGFloat(44 + (i * 23) % 56))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Palette.navy, lineWidth: 2))
                        .overlay(
                            VStack(spacing: 6) {
                                ForEach(0..<4, id: \.self) { r in
                                    HStack(spacing: 6) {
                                        Rectangle().fill((i + r) % 3 == 0 ? Palette.coral : Palette.sunny).frame(width: 7, height: 8)
                                        Rectangle().fill((i + r) % 2 == 0 ? Color(red:0.45,green:0.95,blue:1.0) : Palette.cream).frame(width: 7, height: 8)
                                    }
                                }
                            }
                            .padding(.top, 8), alignment: .top)
                }
            }
            .offset(x: CGFloat(-(elapsed * 15).truncatingRemainder(dividingBy: 88)))
            Rectangle().fill(Color(red:0.10,green:0.12,blue:0.30)).frame(height: 16)
            HStack(spacing: 26) {
                ForEach(0..<8, id: \.self) { i in
                    Circle().fill(i % 2 == 0 ? Palette.sunny : Color(red:0.95,green:0.40,blue:0.85))
                        .frame(width: 7, height: 7)
                }
            }
            .offset(x: CGFloat(-(elapsed * 30).truncatingRemainder(dividingBy: 66)), y: -8)
        }
    }
}

struct Cactus: View {
    var body: some View {
        ZStack {
            Capsule().fill(Color(red:0.28,green:0.68,blue:0.38)).frame(width: 20, height: 62)
            Capsule().stroke(Palette.navy, lineWidth: 2.2).frame(width: 20, height: 62)
            Capsule().fill(Color(red:0.28,green:0.68,blue:0.38)).frame(width: 13, height: 30)
                .rotationEffect(.degrees(38)).offset(x: -17, y: -8)
            Capsule().fill(Color(red:0.28,green:0.68,blue:0.38)).frame(width: 13, height: 26)
                .rotationEffect(.degrees(-38)).offset(x: 17, y: -14)
            Circle().fill(Palette.coral).frame(width: 11, height: 11).offset(y: -34)
        }
        .frame(width: 52, height: 76)
    }
}

struct DesertScenery: View {
    let elapsed: Double
    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse().fill(Color(red:0.96,green:0.72,blue:0.40)).frame(width: 460, height: 110).offset(x: -90, y: 52)
            Ellipse().fill(Color(red:1.0,green:0.82,blue:0.52)).frame(width: 460, height: 110).offset(x: 110, y: 66)
            Ellipse().stroke(Palette.navy.opacity(0.30), lineWidth: 2.5).frame(width: 460, height: 110).offset(x: 110, y: 66)
            // 绿洲小湖
            Ellipse().fill(Color(red:0.30,green:0.80,blue:0.85)).frame(width: 118, height: 30).offset(x: 66, y: -12)
            Ellipse().stroke(Palette.navy, lineWidth: 2.2).frame(width: 118, height: 30).offset(x: 66, y: -12)
            HStack(spacing: 150) {
                Cactus()
                Cactus().scaleEffect(0.78)
            }
            .offset(x: CGFloat(-(elapsed * 11).truncatingRemainder(dividingBy: 60)), y: -18)
            Text("🐪").font(.system(size: 30))
                .offset(x: CGFloat(140 - (elapsed * 7).truncatingRemainder(dividingBy: 280)), y: -26)
        }
    }
}

// MARK: - 卡通飞机插画(菜单/结算)

struct PolygonShape: Shape {
    let points: [CGPoint]  // 0...1 归一化
    func path(in rect: CGRect) -> Path {
        var p = Path()
        for (i, pt) in points.enumerated() {
            let c = CGPoint(x: rect.minX + pt.x * rect.width, y: rect.minY + pt.y * rect.height)
            if i == 0 { p.move(to: c) } else { p.addLine(to: c) }
        }
        p.closeSubpath()
        return p
    }
}

struct PlaneIllustration: View {
    var body: some View {
        ZStack {
            // 尾翼
            PolygonShape(points: [CGPoint(x: 0.05, y: 1), CGPoint(x: 0.55, y: 0), CGPoint(x: 0.95, y: 0.05), CGPoint(x: 0.75, y: 1)])
                .fill(Palette.coral)
                .overlay(PolygonShape(points: [CGPoint(x: 0.05, y: 1), CGPoint(x: 0.55, y: 0), CGPoint(x: 0.95, y: 0.05), CGPoint(x: 0.75, y: 1)])
                    .stroke(Palette.navy, lineWidth: 3))
                .frame(width: 62, height: 66)
                .offset(x: -118, y: -34)
            // 机身
            Capsule().fill(Palette.cream).frame(width: 292, height: 82)
            Capsule().stroke(Palette.navy, lineWidth: 3.5).frame(width: 292, height: 82)
            // 珊瑚色腰线
            Capsule().fill(Palette.coral).frame(width: 292, height: 20).offset(y: 24)
                .clipShape(Capsule().frame(width: 292, height: 82).offset(y: -24))
            // 舷窗
            HStack(spacing: 13) {
                ForEach(0..<6, id: \.self) { _ in
                    ZStack {
                        RoundedRectangle(cornerRadius: 8).fill(Palette.skyLight).frame(width: 23, height: 27)
                        RoundedRectangle(cornerRadius: 8).stroke(Palette.navy, lineWidth: 2.5).frame(width: 23, height: 27)
                        Circle().fill(Color.white.opacity(0.8)).frame(width: 7, height: 7).offset(x: -4, y: -6)
                    }
                }
            }
            .offset(x: -18, y: -10)
            // 驾驶舱窗
            PolygonShape(points: [CGPoint(x: 0, y: 0.15), CGPoint(x: 0.75, y: 0), CGPoint(x: 1, y: 0.55), CGPoint(x: 0.25, y: 1), CGPoint(x: 0, y: 0.85)])
                .fill(Palette.navy)
                .frame(width: 40, height: 30)
                .offset(x: 112, y: -14)
            // 机翼
            PolygonShape(points: [CGPoint(x: 0.1, y: 0), CGPoint(x: 0.72, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0.42, y: 1)])
                .fill(Palette.teal)
                .overlay(PolygonShape(points: [CGPoint(x: 0.1, y: 0), CGPoint(x: 0.72, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0.42, y: 1)])
                    .stroke(Palette.navy, lineWidth: 3))
                .frame(width: 96, height: 58)
                .offset(x: 6, y: 52)
            // 发动机
            ZStack {
                Capsule().fill(Palette.sunny).frame(width: 52, height: 30)
                Capsule().stroke(Palette.navy, lineWidth: 3).frame(width: 52, height: 30)
                Ellipse().fill(Palette.navy).frame(width: 15, height: 24).offset(x: 17)
            }
            .offset(x: 34, y: 62)
        }
        .frame(width: 320, height: 168)
    }
}

// MARK: - 主菜单

struct MenuView: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 9) {
            Spacer(minLength: 2)
            ZStack {
                Text(engine.t("title")).font(.system(size: 46, weight: .black, design: .rounded))
                    .foregroundColor(Palette.navy).offset(y: 4)
                Text(engine.t("title")).font(.system(size: 46, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            Text(engine.t("subtitle"))
                .font(.headline).foregroundColor(Palette.navy)
                .padding(.horizontal, 16).padding(.vertical, 6)
                .background(Capsule().fill(Palette.sunny))
                .overlay(Capsule().stroke(Palette.navy, lineWidth: 2.5))
            PlaneIllustration()
                .scaleEffect(0.54)
                .frame(height: 82)
                .offset(y: CGFloat(sin(engine.elapsed * 1.6)) * 5)
                .rotationEffect(.degrees(sin(engine.elapsed * 1.6) * 1.6))
            // 地图选择
            VStack(spacing: 8) {
                Text(engine.t("chooseMap")).font(.subheadline.bold()).foregroundColor(Palette.navy)
                    .frame(maxWidth: .infinity, alignment: .leading)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(GameMap.allCases) { m in
                        Button { engine.map = m } label: {
                            VStack(spacing: 3) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 13)
                                        .fill(LinearGradient(colors: m.skyColors, startPoint: .top, endPoint: .bottom))
                                        .frame(height: 30)
                                    Text(m.icon).font(.system(size: 27))
                                    if engine.map == m {
                                        Text("✓").font(.caption.bold()).foregroundColor(.white)
                                            .frame(width: 20, height: 20)
                                            .background(Circle().fill(Palette.coral))
                                            .overlay(Circle().stroke(Palette.navy, lineWidth: 2))
                                            .offset(x: 58, y: -13)
                                    }
                                }
                                Text(engine.t(m.nameKey)).font(.subheadline.bold()).foregroundColor(Palette.navy)
                                Text(engine.t(m.descKey)).font(.caption2).foregroundColor(Palette.navy.opacity(0.65))
                                    .multilineTextAlignment(.center)
                            }
                            .padding(9)
                            .background(RoundedRectangle(cornerRadius: 19)
                                .fill(engine.map == m ? Palette.sunny : Palette.cream))
                            .overlay(RoundedRectangle(cornerRadius: 19)
                                .stroke(engine.map == m ? Palette.coral : Palette.navy,
                                        lineWidth: engine.map == m ? 3.5 : 2.5))
                            .shadow(color: Palette.navy.opacity(0.35), radius: 0, y: 3)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 30)
            // 难度选择(每张地图通用四档, 点了直接起飞)
            VStack(spacing: 8) {
                Text(engine.t("chooseDifficulty")).font(.subheadline.bold()).foregroundColor(Palette.navy)
                    .frame(maxWidth: .infinity, alignment: .leading)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(Difficulty.allCases) { d in
                        Button { engine.start(d, map: engine.map) } label: {
                            HStack(spacing: 8) {
                                Text(d.icon).font(.title3)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(engine.t(d.nameKey)).font(.headline).foregroundColor(Palette.navy)
                                    Text("\(Int(d.flightDuration))\(engine.t("seconds")) · \(engine.t(d.descKey))")
                                        .font(.caption2).foregroundColor(Palette.navy.opacity(0.65))
                                        .lineLimit(1).minimumScaleFactor(0.75)
                                }
                                Spacer()
                                Text("▶").font(.headline).foregroundColor(.white)
                                    .frame(width: 30, height: 30)
                                    .background(Circle().fill(Palette.coral))
                                    .overlay(Circle().stroke(Palette.navy, lineWidth: 2.2))
                            }
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 19).fill(Palette.cream))
                            .overlay(RoundedRectangle(cornerRadius: 19).stroke(Palette.navy, lineWidth: 3))
                            .shadow(color: Palette.navy.opacity(0.35), radius: 0, y: 3)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 30)
            Text(engine.t("howto"))
                .font(.caption.bold()).foregroundColor(Palette.navy)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Capsule().fill(Color.white.opacity(0.88)))
                .overlay(Capsule().stroke(Palette.navy, lineWidth: 2.5))
            LanguagePicker(engine: engine)
            Spacer(minLength: 2)
            if AdConfig.bannerEnabled { AdBannerView(engine: engine) }
        }
        .padding(.bottom, 14)
    }
}

struct HowToChip: View {
    let icon: String
    let text: String
    var body: some View {
        VStack(spacing: 3) {
            Text(icon).font(.subheadline)
            Text(text).font(.caption2.bold()).foregroundColor(Palette.navy)
                .multilineTextAlignment(.center)
        }
        .frame(width: 92)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.88)))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.navy, lineWidth: 2.5))
    }
}

// MARK: - 游戏主界面

struct GameView: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 7) {
            StatusBar(engine: engine)
            BannerView(engine: engine)
            CabinView(engine: engine)
                .offset(x: engine.shake > 0 ? CGFloat(sin(engine.elapsed * 55)) * 7 * engine.shake : 0,
                        y: engine.shake > 0 ? CGFloat(cos(engine.elapsed * 47)) * 5 * engine.shake : 0)
            TiltControl(engine: engine)
            CartBar(engine: engine)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .overlay(alignment: .center) {
            if engine.servedCount == 0 && engine.passengers.contains(where: { $0.need != nil }) {
                TutorialBubble(engine: engine)
                    .offset(y: 118)
                    .allowsHitTesting(false)
            }
        }
    }
}

struct TutorialBubble: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 2) {
            Text(engine.t("tutorialTitle")).font(.headline).foregroundColor(Palette.navy)
            Text(engine.t("tutorialSub")).font(.caption.bold()).foregroundColor(Palette.coralDark)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 20).fill(Palette.sunny))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.navy, lineWidth: 3))
        .shadow(color: Palette.navy.opacity(0.4), radius: 0, y: 4)
    }
}

struct BannerView: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        Group {
            if let ev = engine.activeEvent {
                Text(engine.t(ev.titleKey) + (engine.eventTapsLeft > 0 ? " · " + engine.t("tapsLeft", engine.eventTapsLeft) : "") + " · \(Int(engine.eventTimeLeft))" + engine.t("seconds"))
                    .background(Capsule().fill(Palette.coral))
            } else {
                Text(engine.feedback.isEmpty ? " " : engine.feedback)
                    .background(Capsule().fill(Palette.navy.opacity(engine.feedback.isEmpty ? 0 : 0.85)))
            }
        }
        .font(.footnote.bold())
        .foregroundColor(.white)
        .padding(.horizontal, 14).padding(.vertical, 7)
        .overlay(Capsule().stroke(Palette.navy, lineWidth: 2))
        .frame(height: 30)
    }
}

struct StatusBar: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                Text("💰 ¥\(engine.money)")
                Text("⭐ \(engine.score)")
                if engine.combo >= 2 {
                    Text(engine.t("comboMsg", engine.combo)).foregroundColor(Palette.coralDark)
                }
                Spacer()
                Button(engine.t("quit")) { engine.backToMenu() }
                    .font(.caption.bold()).foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Capsule().fill(Palette.navy))
            }
            .font(.subheadline.bold())
            .foregroundColor(Palette.navy)
            HStack(spacing: 12) {
                MeterView(icon: "😊", value: engine.satisfaction, color: Color(red: 0.35, green: 0.78, blue: 0.42))
                MeterView(icon: "🛡️", value: engine.hull, color: Palette.teal)
            }
            HStack(spacing: 6) {
                Text("🛫").font(.caption)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white).frame(height: 10)
                        Capsule().stroke(Palette.navy, lineWidth: 2).frame(height: 10)
                        Capsule().fill(Palette.coral)
                            .frame(width: max(10, geo.size.width * CGFloat(engine.progress)), height: 10)
                    }
                }
                .frame(height: 10)
                Text("🛬").font(.caption)
                Text("\(Int(engine.progress * 100))%")
                    .font(.caption.bold()).foregroundColor(Palette.navy)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 20).fill(Palette.cream))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.navy, lineWidth: 3))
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
                    Capsule().fill(Color.white).frame(height: 11)
                    Capsule().stroke(Palette.navy, lineWidth: 2).frame(height: 11)
                    Capsule().fill(value < 30 ? Palette.coral : color)
                        .frame(width: max(11, geo.size.width * CGFloat(max(0, min(100, value)) / 100)), height: 11)
                }
            }
            .frame(height: 11)
            Text("\(Int(value))").font(.caption.bold()).foregroundColor(Palette.navy)
                .frame(width: 28, alignment: .leading)
        }
    }
}

// MARK: - 客舱剖面

struct CabinView: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        VStack(spacing: 3) {
            CockpitStrip(engine: engine)
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 7) {
                    SeatView(engine: engine, index: row * 4)
                    SeatView(engine: engine, index: row * 4 + 1)
                    AisleCarpet()
                    SeatView(engine: engine, index: row * 4 + 2)
                    SeatView(engine: engine, index: row * 4 + 3)
                }
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 12)
        .padding(.horizontal, 12)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 46).fill(Palette.cream)
                // 机身珊瑚腰线(底部)
                VStack {
                    Spacer()
                    Rectangle().fill(Palette.coral).frame(height: 16)
                }
                .clipShape(RoundedRectangle(cornerRadius: 46))
                // 舷窗排(两侧)
                HStack {
                    VStack(spacing: 26) {
                        ForEach(0..<3, id: \.self) { _ in WindowDot() }
                    }
                    Spacer()
                    VStack(spacing: 26) {
                        ForEach(0..<3, id: \.self) { _ in WindowDot() }
                    }
                }
                .padding(.horizontal, 5)
                .padding(.top, 44)
            }
        )
        .overlay(RoundedRectangle(cornerRadius: 46).stroke(Palette.navy, lineWidth: 3.5))
        .shadow(color: Palette.navy.opacity(0.35), radius: 0, y: 5)
    }
}

struct WindowDot: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6).fill(Palette.skyLight).frame(width: 13, height: 20)
            RoundedRectangle(cornerRadius: 6).stroke(Palette.navy, lineWidth: 2).frame(width: 13, height: 20)
        }
    }
}

struct AisleCarpet: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8).fill(Palette.coral.opacity(0.85)).frame(width: 17, height: 92)
            RoundedRectangle(cornerRadius: 8).stroke(Palette.navy, lineWidth: 2).frame(width: 17, height: 92)
            VStack(spacing: 9) {
                ForEach(0..<4, id: \.self) { _ in
                    Circle().fill(Palette.cream).frame(width: 5, height: 5)
                }
            }
        }
    }
}

struct CockpitStrip: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        HStack(spacing: 10) {
            // 行李架
            HStack(spacing: 4) {
                Text("🧳").font(.caption)
                Text("🎒").font(.caption)
            }
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 10).fill(Palette.creamDark))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Palette.navy, lineWidth: 2))
            Spacer()
            // 机长 + 驾驶舱窗
            HStack(spacing: 7) {
                MiniPilot()
                VStack(alignment: .leading, spacing: 0) {
                    Text(engine.t("cockpit")).font(.caption.bold()).foregroundColor(.white)
                    Text(engine.t(engine.activeEvent == .turbulence ? "holdOn" : "allGood")).font(.caption2).foregroundColor(.white.opacity(0.85))
                }
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 4).fill(Palette.skyLight).frame(width: 15, height: 18)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Palette.navy, lineWidth: 1.8))
                    }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(Capsule().fill(Palette.teal))
            .overlay(Capsule().stroke(Palette.navy, lineWidth: 2.5))
            Spacer()
            Text("🍱🥤").font(.caption)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 10).fill(Palette.creamDark))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Palette.navy, lineWidth: 2))
        }
        .padding(.horizontal, 8)
    }
}

struct MiniPilot: View {
    var body: some View {
        ZStack {
            Circle().fill(Color(red: 1, green: 0.85, blue: 0.70)).frame(width: 30, height: 30)
            Circle().stroke(Palette.navy, lineWidth: 2).frame(width: 30, height: 30)
            // 机长帽
            Ellipse().fill(Palette.navy).frame(width: 32, height: 15).offset(y: -11)
            Rectangle().fill(Palette.sunny).frame(width: 32, height: 4).offset(y: -5)
            HStack(spacing: 7) {
                Circle().fill(Palette.navy).frame(width: 4, height: 5)
                Circle().fill(Palette.navy).frame(width: 4, height: 5)
            }
            .offset(y: 2)
            Capsule().fill(Palette.coral).frame(width: 10, height: 4).offset(y: 9)
        }
        .frame(width: 34, height: 34)
    }
}

// MARK: - 座位 + 卡通乘客

struct SeatView: View {
    @ObservedObject var engine: GameEngine
    let index: Int
    var body: some View {
        let p: Passenger = engine.passengers[index]
        let isEventSeat: Bool = engine.eventSeat == index && engine.activeEvent != nil
        Button { engine.tapPassenger(index) } label: {
            ZStack(alignment: .bottom) {
                // 座椅靠背
                RoundedRectangle(cornerRadius: 17)
                    .fill(isEventSeat ? Palette.coral : (index % 2 == 0 ? Palette.teal : Palette.tealDark))
                    .frame(width: 66, height: 74)
                RoundedRectangle(cornerRadius: 17)
                    .stroke(Palette.navy, lineWidth: 3)
                    .frame(width: 66, height: 74)
                // 头枕
                RoundedRectangle(cornerRadius: 9).fill(Palette.cream)
                    .frame(width: 42, height: 20).offset(y: -50)
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(Palette.navy, lineWidth: 2).offset(y: -50))
                CartoonPassenger(p: p, elapsed: engine.elapsed, index: index)
                    .offset(y: -4)
                // 需求气泡(点它/点乘客都行, 整座都是按钮)
                if let need = p.need {
                    NeedBubble(need: need, patience: p.patience,
                               bounce: sin(engine.elapsed * 5 + Double(index)) * 2.5)
                        .offset(y: -88)
                }
                if isEventSeat, let ev = engine.activeEvent, ev == .fire || ev == .luggage {
                    Text(ev == .fire ? "🔥" : "🧳")
                        .font(.system(size: 30))
                        .offset(x: 24, y: -62)
                        .scaleEffect(1 + sin(engine.elapsed * 9) * 0.12)
                }
                if p.happyFlash > 0 {
                    Text("💖").font(.system(size: 22)).offset(x: -22, y: -76)
                }
                if p.angryFlash > 0 {
                    Text("💢").font(.system(size: 22)).offset(x: 22, y: -76)
                }
            }
            .frame(width: 70, height: 98)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct NeedBubble: View {
    let need: NeedType
    let patience: Double
    let bounce: Double
    var body: some View {
        ZStack {
            VStack(spacing: 2) {
                Text(need.emoji).font(.system(size: 21))
                PatienceBar(value: patience)
            }
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 15).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 15)
                .stroke(patience < 0.3 ? Palette.coral : Palette.navy, lineWidth: 2.8))
            // 气泡小尾巴
            Rectangle().fill(Color.white).frame(width: 11, height: 11)
                .rotationEffect(.degrees(45))
                .overlay(Rectangle().stroke(patience < 0.3 ? Palette.coral : Palette.navy, lineWidth: 2.2)
                    .frame(width: 11, height: 11).rotationEffect(.degrees(45)))
                .offset(y: 24)
            Rectangle().fill(Color.white).frame(width: 16, height: 7).offset(y: 19)
        }
        .offset(y: CGFloat(bounce))
        .scaleEffect(patience < 0.3 ? 1.12 : 1.0)
    }
}

struct PatienceBar: View {
    let value: Double
    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Palette.navy.opacity(0.15)).frame(width: 38, height: 6)
            Capsule().fill(value < 0.3 ? Palette.coral : (value < 0.6 ? Palette.sunny : Color(red: 0.35, green: 0.78, blue: 0.42)))
                .frame(width: 38 * CGFloat(max(0, min(1, value))), height: 6)
        }
    }
}

struct MouthShape: Shape {
    let smile: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        if smile {
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY),
                           control: CGPoint(x: rect.midX, y: rect.maxY * 1.7))
        } else {
            p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY),
                           control: CGPoint(x: rect.midX, y: -rect.height * 0.7))
        }
        return p
    }
}

struct CartoonPassenger: View {
    let p: Passenger
    let elapsed: Double
    let index: Int
    var body: some View {
        let worried: Bool = p.need != nil && p.patience < 0.45
        let angry: Bool = p.angryFlash > 0
        let happy: Bool = p.happyFlash > 0
        let bob: Double = sin(elapsed * 2.4 + Double(index) * 1.3) * 1.6
        ZStack {
            // 身体/衣服
            RoundedRectangle(cornerRadius: 14).fill(p.shirtColor)
                .frame(width: 46, height: 34).offset(y: 24)
            RoundedRectangle(cornerRadius: 14).stroke(Palette.navy, lineWidth: 2.8)
                .frame(width: 46, height: 34).offset(y: 24)
            // 衣领
            TriangleShape().fill(Color.white).frame(width: 16, height: 11)
                .rotationEffect(.degrees(180)).offset(y: 13)
            // 手臂(开心时举手)
            Capsule().fill(p.skin).frame(width: 11, height: 24)
                .rotationEffect(.degrees(happy ? -52 : 24)).offset(x: -26, y: happy ? 8 : 24)
                .overlay(Capsule().stroke(Palette.navy, lineWidth: 2).frame(width: 11, height: 24)
                    .rotationEffect(.degrees(happy ? -52 : 24)).offset(x: -26, y: happy ? 8 : 24))
            Capsule().fill(p.skin).frame(width: 11, height: 24)
                .rotationEffect(.degrees(happy ? 52 : -24)).offset(x: 26, y: happy ? 8 : 24)
                .overlay(Capsule().stroke(Palette.navy, lineWidth: 2).frame(width: 11, height: 24)
                    .rotationEffect(.degrees(happy ? 52 : -24)).offset(x: 26, y: happy ? 8 : 24))
            // 头
            Circle().fill(p.skin).frame(width: 42, height: 42).offset(y: -12)
            Circle().stroke(Palette.navy, lineWidth: 2.8).frame(width: 42, height: 42).offset(y: -12)
            // 耳朵
            Circle().fill(p.skin).frame(width: 11, height: 11).offset(x: -21, y: -10)
            Circle().fill(p.skin).frame(width: 11, height: 11).offset(x: 21, y: -10)
            HairView(style: p.hairStyle, color: p.hairColor)
                .offset(y: -12)
            // 腮红
            Ellipse().fill(Palette.coral.opacity(0.55)).frame(width: 11, height: 7).offset(x: -13, y: -4)
            Ellipse().fill(Palette.coral.opacity(0.55)).frame(width: 11, height: 7).offset(x: 13, y: -4)
            // 大眼睛
            HStack(spacing: 9) {
                EyeView(closed: happy, wide: worried || angry)
                EyeView(closed: happy, wide: worried || angry)
            }
            .offset(y: -14)
            // 眉毛(生气/担心时)
            if angry || worried {
                Capsule().fill(Palette.navy).frame(width: 11, height: 3)
                    .rotationEffect(.degrees(angry ? 28 : -18)).offset(x: -10, y: -24)
                Capsule().fill(Palette.navy).frame(width: 11, height: 3)
                    .rotationEffect(.degrees(angry ? -28 : 18)).offset(x: 10, y: -24)
            }
            // 嘴: 开心张嘴笑 / 担心小圆嘴 / 平时微笑
            if happy {
                Ellipse().fill(Color(red: 0.55, green: 0.18, blue: 0.16)).frame(width: 15, height: 11).offset(y: -1)
                Ellipse().fill(Palette.coral).frame(width: 9, height: 5).offset(y: 2)
            } else if worried || angry {
                Circle().fill(Color(red: 0.55, green: 0.18, blue: 0.16)).frame(width: 8, height: 8).offset(y: 0)
            } else {
                MouthShape(smile: true).stroke(Palette.navy, style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                    .frame(width: 16, height: 8).offset(y: -3)
            }
            if p.need == nil && !happy && !angry {
                Text("💤").font(.system(size: 13)).offset(x: 24, y: -30).opacity(0.75)
            }
        }
        .frame(width: 64, height: 78)
        .offset(y: CGFloat(bob))
        .rotationEffect(.degrees(angry ? sin(elapsed * 30) * 3 : 0))
    }
}

struct EyeView: View {
    let closed: Bool
    let wide: Bool
    var body: some View {
        if closed {
            MouthShape(smile: false).stroke(Palette.navy, style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                .frame(width: 11, height: 6)
        } else {
            ZStack {
                Ellipse().fill(Color.white).frame(width: wide ? 12 : 10, height: wide ? 15 : 13)
                Ellipse().stroke(Palette.navy, lineWidth: 1.8).frame(width: wide ? 12 : 10, height: wide ? 15 : 13)
                Circle().fill(Palette.navy).frame(width: 5, height: 6).offset(y: 1)
                Circle().fill(Color.white).frame(width: 2, height: 2).offset(x: 1.5, y: -1)
            }
        }
    }
}

struct HairView: View {
    let style: Int
    let color: Color
    var body: some View {
        switch style {
        case 1: // 丸子头
            ZStack {
                Circle().fill(color).frame(width: 18, height: 18).offset(y: -27)
                Circle().stroke(Palette.navy, lineWidth: 2.2).frame(width: 18, height: 18).offset(y: -27)
                Ellipse().fill(color).frame(width: 44, height: 27).offset(y: -15)
            }
        case 2: // 刺猬头
            HStack(spacing: -4) {
                ForEach(0..<5, id: \.self) { i in
                    TriangleShape().fill(color)
                        .frame(width: 15, height: CGFloat(17 + (i == 2 ? 7 : 0)))
                        .rotationEffect(.degrees(Double(i - 2) * 17))
                }
            }
            .offset(y: -25)
        case 3: // 光头 + 眼镜
            HStack(spacing: 3) {
                Circle().stroke(Palette.navy, lineWidth: 2.6).frame(width: 17, height: 17)
                Circle().stroke(Palette.navy, lineWidth: 2.6).frame(width: 17, height: 17)
            }
            .offset(y: -2)
        case 4: // 马尾
            ZStack {
                Ellipse().fill(color).frame(width: 17, height: 38).offset(x: 25, y: -4)
                    .rotationEffect(.degrees(-14))
                Ellipse().fill(color).frame(width: 44, height: 28).offset(y: -15)
                Circle().fill(Palette.coral).frame(width: 9, height: 9).offset(x: 19, y: -21)
            }
        case 5: // 卷发
            ZStack {
                ForEach(0..<6, id: \.self) { i in
                    Circle().fill(color).frame(width: 17, height: 17)
                        .offset(x: CGFloat(-19 + i * 8), y: CGFloat(-20 - (i == 2 || i == 3 ? 5 : 0)))
                }
                Circle().fill(color).frame(width: 16, height: 16).offset(x: -22, y: -9)
                Circle().fill(color).frame(width: 16, height: 16).offset(x: 22, y: -9)
            }
        default: // 短发刘海
            ZStack {
                Ellipse().fill(color).frame(width: 45, height: 29).offset(y: -15)
                Ellipse().fill(color).frame(width: 20, height: 16).offset(x: -13, y: -7)
            }
        }
    }
}

// MARK: - 姿态控制(左右大按钮)

struct TiltControl: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        HStack(spacing: 12) {
            TiltButton(label: engine.t("leftPress"), color: Palette.teal) { engine.correctTilt(-1) }
            VStack(spacing: 3) {
                Text("✈️").font(.title3)
                    .rotationEffect(.degrees(engine.tilt * 32))
                GeometryReader { geo in
                    ZStack {
                        Capsule().fill(Color.white).frame(height: 11)
                        Capsule().stroke(Palette.navy, lineWidth: 2).frame(height: 11)
                        Capsule().fill(Color(red: 0.45, green: 0.85, blue: 0.50))
                            .frame(width: geo.size.width * 0.55, height: 11)
                        Circle().fill(abs(engine.tilt) > 0.55 ? Palette.coral : Palette.sunny)
                            .frame(width: 17, height: 17)
                            .overlay(Circle().stroke(Palette.navy, lineWidth: 2.2))
                            .offset(x: CGFloat(engine.tilt) * geo.size.width * 0.46)
                    }
                }
                .frame(height: 18)
                Text(engine.t("keepGreen")).font(.caption2.bold()).foregroundColor(Palette.navy)
            }
            TiltButton(label: engine.t("rightPress"), color: Palette.teal) { engine.correctTilt(1) }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 20).fill(Palette.cream))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.navy, lineWidth: 3))
    }
}

struct TiltButton: View {
    let label: String
    let color: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(label).font(.headline).foregroundColor(.white)
                .frame(width: 82, height: 52)
                .background(RoundedRectangle(cornerRadius: 18).fill(color))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.navy, lineWidth: 3))
                .shadow(color: Palette.navy.opacity(0.4), radius: 0, y: 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 餐车展示栏(不用选, 点乘客自动送达)

struct CartBar: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        HStack(spacing: 10) {
            Text("🛒").font(.title2)
            ForEach(NeedType.allCases) { item in
                let waiting: Int = engine.passengers.filter { $0.need == item }.count
                VStack(spacing: 1) {
                    Text(item.emoji).font(.system(size: 25))
                    Text(waiting > 0 ? "\(engine.t(item.nameKey)) ×\(waiting)" : engine.t(item.nameKey))
                        .font(.caption2.bold())
                        .foregroundColor(waiting > 0 ? Palette.coralDark : Palette.navy.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 14)
                    .fill(waiting > 0 ? Palette.sunny : Color.white.opacity(0.75)))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .stroke(Palette.navy, lineWidth: waiting > 0 ? 2.8 : 2))
                .scaleEffect(waiting > 0 ? 1.05 : 1.0)
            }
            VStack(spacing: 1) {
                Text("👆").font(.system(size: 20))
                Text(engine.t("cartHint")).font(.caption2.bold()).foregroundColor(Palette.navy)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 20).fill(Palette.cream))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.navy, lineWidth: 3))
        .animation(.spring(response: 0.3), value: engine.servedCount)
    }
}

// MARK: - 结算

struct SettlementView: View {
    @ObservedObject var engine: GameEngine
    @State private var adAction: String? = nil  // "double" / "revive"
    var body: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 4)
            PlaneIllustration().scaleEffect(0.82)
                .frame(height: 128)
                .rotationEffect(.degrees(engine.phase == .landed ? 0 : 9))
            ZStack {
                Text(engine.t(engine.phase == .landed ? "landed" : "failed"))
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundColor(Palette.navy).offset(y: 3)
                Text(engine.t(engine.phase == .landed ? "landed" : "failed"))
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            if engine.phase == .landed {
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { i in
                        Text(i < engine.stars ? "⭐" : "☆")
                            .font(.system(size: 44))
                            .scaleEffect(i < engine.stars ? 1.15 : 0.9)
                    }
                }
            } else {
                Text(engine.failReason)
                    .font(.subheadline.bold()).foregroundColor(Palette.navy)
                    .padding(.horizontal, 16).padding(.vertical, 7)
                    .background(Capsule().fill(Palette.sunny))
                    .overlay(Capsule().stroke(Palette.navy, lineWidth: 2.5))
            }
            VStack(spacing: 9) {
                StatRow(label: "\(engine.map.icon) \(engine.t("route"))", value: engine.t(engine.map.nameKey))
                StatRow(label: engine.t("pay"), value: "¥\(engine.finalPay)")
                StatRow(label: engine.t("score"), value: "\(engine.score)")
                StatRow(label: engine.t("satisfaction"), value: "\(Int(engine.satisfaction))")
                StatRow(label: engine.t("hullLabel"), value: "\(Int(engine.hull))")
                StatRow(label: engine.t("servedCount"), value: "\(engine.servedCount) \(engine.t("times"))")
                StatRow(label: engine.t("missedCount"), value: "\(engine.missedCount) \(engine.t("times"))")
                StatRow(label: engine.t("bestCombo"), value: "x\(engine.bestCombo)")
                StatRow(label: engine.t("eventsLabel"), value: "\(engine.eventsHandled) / \(engine.eventsFailed)")
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 24).fill(Palette.cream))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Palette.navy, lineWidth: 3))
            .shadow(color: Palette.navy.opacity(0.35), radius: 0, y: 5)
            .padding(.horizontal, 38)

            if AdConfig.rewardedEnabled && engine.phase == .landed && !engine.payDoubled {
                Button { adAction = "double" } label: {
                    Text(engine.t("adDouble"))
                        .font(.headline).foregroundColor(Palette.navy)
                        .padding(.horizontal, 26).padding(.vertical, 13)
                        .background(Capsule().fill(Palette.sunny))
                        .overlay(Capsule().stroke(Palette.navy, lineWidth: 3))
                        .shadow(color: Palette.navy.opacity(0.4), radius: 0, y: 4)
                }
                .buttonStyle(.plain)
            }
            if AdConfig.rewardedEnabled && engine.phase == .failed {
                Button { adAction = "revive" } label: {
                    Text(engine.t("adRevive"))
                        .font(.headline).foregroundColor(Palette.navy)
                        .padding(.horizontal, 26).padding(.vertical, 13)
                        .background(Capsule().fill(Palette.sunny))
                        .overlay(Capsule().stroke(Palette.navy, lineWidth: 3))
                        .shadow(color: Palette.navy.opacity(0.4), radius: 0, y: 4)
                }
                .buttonStyle(.plain)
            }
            Button { engine.start(engine.difficulty) } label: {
                Text("\(engine.t("playAgain")) (\(engine.t(engine.difficulty.nameKey)))")
                    .font(.headline).foregroundColor(.white)
                    .padding(.horizontal, 28).padding(.vertical, 15)
                    .background(Capsule().fill(Palette.coral))
                    .overlay(Capsule().stroke(Palette.navy, lineWidth: 3))
                    .shadow(color: Palette.navy.opacity(0.4), radius: 0, y: 4)
            }
            .buttonStyle(.plain)
            Button(engine.t("backMenu")) { engine.backToMenu() }
                .font(.subheadline.bold()).foregroundColor(Palette.navy)
                .padding(.horizontal, 18).padding(.vertical, 9)
                .background(Capsule().fill(Color.white.opacity(0.9)))
                .overlay(Capsule().stroke(Palette.navy, lineWidth: 2.5))
            Spacer(minLength: 2)
            if AdConfig.bannerEnabled { AdBannerView(engine: engine) }
        }
        .padding(.bottom, 14)
        .sheet(item: Binding(get: { adAction.map { AdActionBox(id: $0) } },
                             set: { adAction = $0?.id })) { box in
            SimulatedAdSheet(engine: engine) {
                AdService.manager.showRewarded { rewarded in
                    guard rewarded else { return }
                    if box.id == "double" { engine.applyDoublePay() }
                    if box.id == "revive" { engine.revive() }
                }
            }
        }
    }
}

struct StatRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label).foregroundColor(Palette.navy.opacity(0.7))
            Spacer()
            Text(value).bold().foregroundColor(Palette.navy)
        }
        .font(.subheadline)
    }
}

// MARK: - 语言选择 / 广告占位 UI

struct LanguagePicker: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        Menu {
            ForEach(Lang.allCases) { l in
                Button {
                    engine.lang = l
                } label: {
                    if engine.lang == l {
                        Label(l.nativeName, systemImage: "checkmark")
                    } else {
                        Text(l.nativeName)
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text("🌐")
                Text("\(engine.t("language")): \(engine.lang.nativeName)")
                    .font(.subheadline.bold()).foregroundColor(Palette.navy)
                Text("▾").foregroundColor(Palette.navy)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(Capsule().fill(Color.white.opacity(0.92)))
            .overlay(Capsule().stroke(Palette.navy, lineWidth: 2.5))
        }
    }
}

struct AdBannerView: View {
    @ObservedObject var engine: GameEngine
    var body: some View {
        HStack(spacing: 8) {
            Text("📣").font(.subheadline)
            Text(engine.t("adBanner")).font(.caption.bold()).foregroundColor(Palette.navy.opacity(0.65))
            Text("320×50").font(.caption2).foregroundColor(Palette.navy.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 12)
            .stroke(Palette.navy.opacity(0.45), style: StrokeStyle(lineWidth: 2, dash: [7, 5])))
        .padding(.horizontal, 24)
    }
}

struct AdActionBox: Identifiable { let id: String }

/// 激励广告占位: 明说模拟倒计时, 不假装真广告
struct SimulatedAdSheet: View {
    @ObservedObject var engine: GameEngine
    let onReward: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var countdown: Int = 3
    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("📺").font(.system(size: 64))
            Text(engine.t("adComingSoon"))
                .font(.title3.bold()).foregroundColor(Palette.navy)
            Text(engine.t("adSimulating", countdown))
                .font(.headline).foregroundColor(Palette.coralDark)
            ProgressView(value: Double(3 - countdown), total: 3)
                .tint(Palette.coral)
                .padding(.horizontal, 50)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.cream)
        .interactiveDismissDisabled(countdown > 0)
        .task {
            while countdown > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                countdown -= 1
            }
            onReward()
            dismiss()
        }
    }
}
