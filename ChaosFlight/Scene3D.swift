import SwiftUI
import SceneKit
import UIKit

// MARK: - 3D 客舱(SceneKit 低多边形卡通, 无外部引擎/素材)

struct CabinSceneView: UIViewRepresentable {
    @ObservedObject var engine: GameEngine

    func makeCoordinator() -> Coordinator { Coordinator(engine: engine) }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = context.coordinator.scene
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling2X
        view.preferredFramesPerSecond = 60
        view.showsStatistics = false
        let tap = UITapGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coordinator.handleTap(_:)))
        view.addGestureRecognizer(tap)
        context.coordinator.view = view
        context.coordinator.buildIfNeeded()
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.sync()
    }

    final class Coordinator: NSObject {
        let engine: GameEngine
        let scene = SCNScene()
        weak var view: SCNView?
        private var built = false
        private var cabinNode = SCNNode()
        private var sceneryNode = SCNNode()
        private var seatNodes: [SCNNode] = []
        private var passengerNodes: [SCNNode] = []
        private var bubbleNodes: [SCNNode] = []
        private var bubbleKeys: [String] = Array(repeating: "", count: 12)
        private var eventNode: SCNNode?
        private var eventKey = ""
        private var currentMap: GameMap?
        private var lastHappy: [Double] = Array(repeating: 0, count: 12)
        private var lastAngry: [Double] = Array(repeating: 0, count: 12)
        private var lastElapsed: Double = -1

        init(engine: GameEngine) { self.engine = engine }

        // 座位坐标: x 横向(过道在中间), z 纵向(驾驶舱在 -z)
        static func seatPos(_ i: Int) -> SCNVector3 {
            let col = i % 4
            let row = i / 4
            let xs: [Float] = [-1.72, -0.62, 0.62, 1.72]
            return SCNVector3(xs[col], 0, -1.55 + Float(row) * 1.55)
        }

        func buildIfNeeded() {
            guard !built else { return }
            built = true
            scene.background.contents = UIColor.clear
            scene.fogStartDistance = 26
            scene.fogEndDistance = 60

            // 相机: 俯斜看进剖面客舱
            let camera = SCNCamera()
            camera.fieldOfView = 46
            camera.zNear = 0.1
            camera.zFar = 120
            let camNode = SCNNode()
            camNode.camera = camera
            camNode.position = SCNVector3(0, 8.6, 8.8)
            camNode.look(at: SCNVector3(0, 0.1, -0.4))
            scene.rootNode.addChildNode(camNode)

            // 光照: 环境 + 平行光(关阴影保性能, 用扁平配色)
            let ambient = SCNLight()
            ambient.type = .ambient
            ambient.intensity = 780
            ambient.color = UIColor.white
            let ambientNode = SCNNode()
            ambientNode.light = ambient
            scene.rootNode.addChildNode(ambientNode)

            let sun = SCNLight()
            sun.type = .directional
            sun.intensity = 950
            sun.castsShadow = false
            let sunNode = SCNNode()
            sunNode.light = sun
            sunNode.position = SCNVector3(6, 12, 7)
            sunNode.look(at: SCNVector3Zero)
            scene.rootNode.addChildNode(sunNode)

            scene.rootNode.addChildNode(sceneryNode)
            scene.rootNode.addChildNode(cabinNode)
            buildCabin()
            sync()
        }

        // MARK: 材质小工具
        private func mat(_ color: UIColor) -> SCNMaterial {
            let m = SCNMaterial()
            m.diffuse.contents = color
            m.lightingModel = .lambert
            return m
        }
        private func box(_ w: CGFloat, _ h: CGFloat, _ d: CGFloat, _ color: UIColor,
                         chamfer: CGFloat = 0.04) -> SCNNode {
            let g = SCNBox(width: w, height: h, length: d, chamferRadius: chamfer)
            g.materials = [mat(color)]
            return SCNNode(geometry: g)
        }
        private func sphere(_ r: CGFloat, _ color: UIColor) -> SCNNode {
            let g = SCNSphere(radius: r)
            g.segmentCount = 18
            g.materials = [mat(color)]
            return SCNNode(geometry: g)
        }
        private func cyl(_ r: CGFloat, _ h: CGFloat, _ color: UIColor) -> SCNNode {
            let g = SCNCylinder(radius: r, height: h)
            g.radialSegmentCount = 14
            g.materials = [mat(color)]
            return SCNNode(geometry: g)
        }
        private func cone(_ r: CGFloat, _ h: CGFloat, _ color: UIColor) -> SCNNode {
            let g = SCNCone(topRadius: 0, bottomRadius: r, height: h)
            g.radialSegmentCount = 14
            g.materials = [mat(color)]
            return SCNNode(geometry: g)
        }
        private func capsule(_ r: CGFloat, _ h: CGFloat, _ color: UIColor) -> SCNNode {
            let g = SCNCapsule(capRadius: r, height: h)
            g.radialSegmentCount = 14
            g.materials = [mat(color)]
            return SCNNode(geometry: g)
        }

        private let cream = UIColor(red: 1.0, green: 0.95, blue: 0.84, alpha: 1)
        private let coral = UIColor(red: 1.0, green: 0.42, blue: 0.36, alpha: 1)
        private let teal = UIColor(red: 0.16, green: 0.66, blue: 0.70, alpha: 1)
        private let tealDark = UIColor(red: 0.10, green: 0.52, blue: 0.57, alpha: 1)
        private let navy = UIColor(red: 0.13, green: 0.25, blue: 0.37, alpha: 1)
        private let sunny = UIColor(red: 1.0, green: 0.78, blue: 0.28, alpha: 1)

        // MARK: 客舱
        private func buildCabin() {
            // 地板 + 过道地毯
            let floor = box(5.3, 0.22, 7.6, cream, chamfer: 0.09)
            floor.position = SCNVector3(0, -0.42, 0.1)
            cabinNode.addChildNode(floor)
            let carpet = box(0.78, 0.06, 6.4, coral, chamfer: 0.02)
            carpet.position = SCNVector3(0, -0.28, 0.35)
            cabinNode.addChildNode(carpet)
            // 机身下半壳(珊瑚腰线)
            let belly = cyl(2.75, 7.4, coral)
            belly.rotation = SCNVector4(1, 0, 0, Float.pi / 2)
            belly.scale = SCNVector3(1, 1, 0.42)
            belly.position = SCNVector3(0, -1.05, 0.1)
            cabinNode.addChildNode(belly)
            // 两侧低墙 + 舷窗
            for side: Float in [-1, 1] {
                let wall = box(0.16, 1.05, 7.2, cream, chamfer: 0.05)
                wall.position = SCNVector3(side * 2.58, 0.18, 0.1)
                cabinNode.addChildNode(wall)
                for i in 0..<5 {
                    let win = cyl(0.27, 0.1, UIColor(red: 0.62, green: 0.88, blue: 1.0, alpha: 1))
                    win.rotation = SCNVector4(0, 0, 1, Float.pi / 2)
                    win.position = SCNVector3(side * 2.6, 0.42, -2.7 + Float(i) * 1.4)
                    cabinNode.addChildNode(win)
                    let rim = SCNTorus(ringRadius: 0.28, pipeRadius: 0.045)
                    rim.materials = [mat(navy)]
                    let rimNode = SCNNode(geometry: rim)
                    rimNode.rotation = SCNVector4(0, 1, 0, Float.pi / 2)
                    rimNode.position = win.position
                    cabinNode.addChildNode(rimNode)
                }
                // 行李架
                let rack = box(0.72, 0.42, 5.6, UIColor(red: 1.0, green: 0.88, blue: 0.66, alpha: 1), chamfer: 0.09)
                rack.position = SCNVector3(side * 2.18, 1.78, 0.25)
                cabinNode.addChildNode(rack)
                for i in 0..<4 {
                    let bag = box(0.5, 0.3, 0.72, [coral, sunny, teal, navy][i], chamfer: 0.06)
                    bag.position = SCNVector3(side * 2.18, 1.76, -1.85 + Float(i) * 1.35)
                    cabinNode.addChildNode(bag)
                }
            }
            // 机尾墙
            let tail = box(5.3, 2.1, 0.18, cream, chamfer: 0.08)
            tail.position = SCNVector3(0, 0.6, 3.85)
            cabinNode.addChildNode(tail)
            let tailFin = box(0.18, 1.7, 1.15, coral, chamfer: 0.06)
            tailFin.position = SCNVector3(0, 2.15, 4.15)
            tailFin.rotation = SCNVector4(1, 0, 0, -0.35)
            cabinNode.addChildNode(tailFin)

            buildCockpit()
            buildCart()
            // 座椅 + 乘客 + 气泡
            for i in 0..<12 {
                let seat = buildSeat(index: i)
                seat.position = Coordinator.seatPos(i)
                seat.name = "seat_\(i)"
                cabinNode.addChildNode(seat)
                seatNodes.append(seat)
                let pax = buildPassenger(index: i)
                pax.position = SCNVector3(0, 0.02, 0.08)
                seat.addChildNode(pax)
                passengerNodes.append(pax)
                let bubble = SCNNode(geometry: SCNPlane(width: 0.95, height: 0.95))
                bubble.position = SCNVector3(0, 1.95, 0)
                bubble.constraints = [SCNBillboardConstraint()]
                bubble.isHidden = true
                bubble.name = "seat_\(i)"
                seat.addChildNode(bubble)
                bubbleNodes.append(bubble)
                // 待机上下浮动
                let bob = SCNAction.sequence([
                    SCNAction.moveBy(x: 0, y: 0.045, z: 0, duration: 0.9),
                    SCNAction.moveBy(x: 0, y: -0.045, z: 0, duration: 0.9)
                ])
                pax.runAction(SCNAction.repeatForever(bob))
            }
        }

        private func buildCockpit() {
            let base = box(5.3, 0.9, 1.15, teal, chamfer: 0.1)
            base.position = SCNVector3(0, 0.05, -3.35)
            cabinNode.addChildNode(base)
            // 挡风玻璃
            let shield = box(4.5, 1.05, 0.12, UIColor(red: 0.16, green: 0.32, blue: 0.52, alpha: 1), chamfer: 0.05)
            shield.position = SCNVector3(0, 1.05, -3.72)
            shield.rotation = SCNVector4(1, 0, 0, -0.42)
            cabinNode.addChildNode(shield)
            // 机头
            let nose = sphere(1.55, cream)
            nose.scale = SCNVector3(1.65, 0.78, 1.15)
            nose.position = SCNVector3(0, -0.25, -4.35)
            cabinNode.addChildNode(nose)
            // 机长
            let pilot = SCNNode()
            let body = capsule(0.30, 0.72, navy); body.position = SCNVector3(0, 0.55, 0); pilot.addChildNode(body)
            let head = sphere(0.31, UIColor(red: 1, green: 0.85, blue: 0.70, alpha: 1))
            head.position = SCNVector3(0, 1.18, 0); pilot.addChildNode(head)
            let cap = cyl(0.34, 0.16, navy); cap.position = SCNVector3(0, 1.42, 0); pilot.addChildNode(cap)
            let brim = box(0.5, 0.06, 0.3, sunny, chamfer: 0.02)
            brim.position = SCNVector3(0, 1.34, -0.36); pilot.addChildNode(brim)
            for sx: Float in [-0.11, 0.11] {
                let eye = sphere(0.045, navy)
                eye.position = SCNVector3(sx, 1.22, 0.28); pilot.addChildNode(eye)
            }
            pilot.position = SCNVector3(-0.85, 0.35, -3.25)
            cabinNode.addChildNode(pilot)
            // 副驾
            let co = pilot.clone()
            co.position = SCNVector3(0.85, 0.35, -3.25)
            cabinNode.addChildNode(co)
            // 仪表台小灯
            for i in 0..<6 {
                let lamp = sphere(0.07, [coral, sunny, teal][i % 3])
                lamp.position = SCNVector3(-1.25 + Float(i) * 0.5, 0.62, -3.72)
                cabinNode.addChildNode(lamp)
            }
        }

        private func buildCart() {
            let cart = SCNNode()
            let body = box(0.62, 0.85, 0.95, UIColor(red: 0.85, green: 0.88, blue: 0.92, alpha: 1), chamfer: 0.06)
            body.position = SCNVector3(0, 0.45, 0); cart.addChildNode(body)
            let top = box(0.68, 0.09, 1.0, coral, chamfer: 0.03)
            top.position = SCNVector3(0, 0.92, 0); cart.addChildNode(top)
            for (dx, dz) in [(Float(-0.24), Float(-0.36)), (0.24, -0.36), (-0.24, 0.36), (0.24, 0.36)] {
                let wheel = cyl(0.11, 0.07, navy)
                wheel.rotation = SCNVector4(0, 0, 1, Float.pi / 2)
                wheel.position = SCNVector3(dx, 0.02, dz)
                cart.addChildNode(wheel)
            }
            let meal = box(0.34, 0.16, 0.34, sunny, chamfer: 0.03)
            meal.position = SCNVector3(0, 1.05, -0.2); cart.addChildNode(meal)
            let cup = cyl(0.11, 0.26, coral)
            cup.position = SCNVector3(0.12, 1.1, 0.26); cart.addChildNode(cup)
            cart.position = SCNVector3(0, -0.28, 2.95)
            cabinNode.addChildNode(cart)
            let roll = SCNAction.sequence([
                SCNAction.moveBy(x: 0, y: 0, z: -0.55, duration: 2.6),
                SCNAction.moveBy(x: 0, y: 0, z: 0.55, duration: 2.6)
            ])
            cart.runAction(SCNAction.repeatForever(roll))
        }

        private func buildSeat(index: Int) -> SCNNode {
            let seat = SCNNode()
            let color = index % 2 == 0 ? teal : tealDark
            let cushion = box(0.92, 0.24, 0.88, color, chamfer: 0.08)
            cushion.position = SCNVector3(0, 0.12, 0)
            seat.addChildNode(cushion)
            let back = box(0.92, 1.25, 0.22, color, chamfer: 0.09)
            back.position = SCNVector3(0, 0.72, 0.44)
            back.rotation = SCNVector4(1, 0, 0, 0.10)
            seat.addChildNode(back)
            let headrest = box(0.58, 0.34, 0.16, cream, chamfer: 0.06)
            headrest.position = SCNVector3(0, 1.28, 0.50)
            seat.addChildNode(headrest)
            for sx: Float in [-0.5, 0.5] {
                let arm = box(0.13, 0.13, 0.72, navy, chamfer: 0.04)
                arm.position = SCNVector3(sx, 0.52, 0)
                seat.addChildNode(arm)
            }
            return seat
        }

        private func buildPassenger(index: Int) -> SCNNode {
            let p = engine.passengers.indices.contains(index)
                ? engine.passengers[index]
                : Passenger(id: index, emoji: "", color: .gray)
            let node = SCNNode()
            let skin = UIColor(p.skin)
            let shirt = UIColor(p.shirtColor)
            let hair = UIColor(p.hairColor)
            // 坐姿: 躯干 + 大腿向前 + 小腿向下
            let torso = capsule(0.30, 0.78, shirt)
            torso.position = SCNVector3(0, 0.62, 0.10)
            node.addChildNode(torso)
            for sx: Float in [-0.17, 0.17] {
                let thigh = capsule(0.13, 0.52, navy)
                thigh.rotation = SCNVector4(1, 0, 0, Float.pi / 2.3)
                thigh.position = SCNVector3(sx, 0.28, -0.22)
                node.addChildNode(thigh)
                let shin = capsule(0.11, 0.44, navy)
                shin.position = SCNVector3(sx, -0.02, -0.48)
                node.addChildNode(shin)
                let shoe = box(0.2, 0.12, 0.32, coral, chamfer: 0.04)
                shoe.position = SCNVector3(sx, -0.26, -0.56)
                node.addChildNode(shoe)
                let arm = capsule(0.11, 0.55, shirt)
                arm.rotation = SCNVector4(0, 0, 1, sx < 0 ? 0.5 : -0.5)
                arm.position = SCNVector3(sx * 2.1, 0.62, -0.02)
                arm.name = "arm"
                node.addChildNode(arm)
                let hand = sphere(0.11, skin)
                hand.position = SCNVector3(sx * 2.55, 0.36, -0.05)
                node.addChildNode(hand)
            }
            // 头
            let head = sphere(0.34, skin)
            head.position = SCNVector3(0, 1.22, 0.06)
            node.addChildNode(head)
            for sx: Float in [-0.13, 0.13] {
                let eyeW = sphere(0.085, .white)
                eyeW.scale = SCNVector3(1, 1.25, 0.55)
                eyeW.position = SCNVector3(sx, 1.28, 0.36)
                node.addChildNode(eyeW)
                let pupil = sphere(0.042, navy)
                pupil.position = SCNVector3(sx, 1.27, 0.43)
                node.addChildNode(pupil)
                let blush = sphere(0.075, coral)
                blush.scale = SCNVector3(1.25, 0.7, 0.4)
                blush.position = SCNVector3(sx * 1.75, 1.12, 0.33)
                node.addChildNode(blush)
            }
            let mouth = sphere(0.07, UIColor(red: 0.55, green: 0.18, blue: 0.16, alpha: 1))
            mouth.scale = SCNVector3(1.35, 0.75, 0.5)
            mouth.position = SCNVector3(0, 1.08, 0.38)
            mouth.name = "mouth"
            node.addChildNode(mouth)
            // 发型
            switch p.hairStyle {
            case 1:
                let bun = sphere(0.17, hair); bun.position = SCNVector3(0, 1.62, 0.02); node.addChildNode(bun)
                let cap = sphere(0.36, hair); cap.scale = SCNVector3(1, 0.72, 1)
                cap.position = SCNVector3(0, 1.38, 0.0); node.addChildNode(cap)
            case 2:
                for i in 0..<5 {
                    let spike = cone(0.11, 0.34, hair)
                    spike.position = SCNVector3(-0.24 + Float(i) * 0.12, 1.56, 0.05)
                    spike.rotation = SCNVector4(0, 0, 1, Float(i - 2) * -0.28)
                    node.addChildNode(spike)
                }
            case 3:
                for sx: Float in [-0.14, 0.14] {
                    let ring = SCNTorus(ringRadius: 0.13, pipeRadius: 0.028)
                    ring.materials = [mat(navy)]
                    let rn = SCNNode(geometry: ring)
                    rn.position = SCNVector3(sx, 1.28, 0.40)
                    node.addChildNode(rn)
                }
            case 4:
                let cap = sphere(0.36, hair); cap.scale = SCNVector3(1, 0.75, 1)
                cap.position = SCNVector3(0, 1.38, 0.0); node.addChildNode(cap)
                let tail = capsule(0.13, 0.62, hair)
                tail.rotation = SCNVector4(0, 0, 1, 0.35)
                tail.position = SCNVector3(0.40, 1.12, -0.05); node.addChildNode(tail)
                let tie = sphere(0.08, coral); tie.position = SCNVector3(0.31, 1.42, 0.0); node.addChildNode(tie)
            case 5:
                for i in 0..<7 {
                    let curl = sphere(0.15, hair)
                    let a = Float(i) / 6.0 * Float.pi
                    curl.position = SCNVector3(cos(a) * 0.30, 1.40 + sin(a) * 0.16, 0.04)
                    node.addChildNode(curl)
                }
            default:
                let cap = sphere(0.365, hair); cap.scale = SCNVector3(1, 0.74, 1)
                cap.position = SCNVector3(0, 1.39, -0.01); node.addChildNode(cap)
            }
            node.name = "seat_\(index)"
            return node
        }

        // MARK: 地图风景
        private func buildScenery(map: GameMap) {
            sceneryNode.childNodes.forEach { $0.removeFromParentNode() }
            scene.fogColor = UIColor(map.skyColors[1])
            let groundColor: UIColor
            switch map {
            case .island: groundColor = UIColor(red: 0.16, green: 0.66, blue: 0.82, alpha: 1)
            case .snow: groundColor = UIColor(red: 0.92, green: 0.96, blue: 1.0, alpha: 1)
            case .cityNight: groundColor = UIColor(red: 0.10, green: 0.12, blue: 0.30, alpha: 1)
            case .desert: groundColor = UIColor(red: 0.98, green: 0.78, blue: 0.46, alpha: 1)
            }
            let ground = SCNPlane(width: 90, height: 90)
            ground.materials = [mat(groundColor)]
            let groundNode = SCNNode(geometry: ground)
            groundNode.rotation = SCNVector4(1, 0, 0, -Float.pi / 2)
            groundNode.position = SCNVector3(0, -3.4, -6)
            sceneryNode.addChildNode(groundNode)

            // 云朵飘过(所有地图)
            for i in 0..<8 {
                let cloud = SCNNode()
                let cm = UIColor.white.withAlphaComponent(map == .cityNight ? 0.35 : 0.95)
                let puffs: [(Float, CGFloat)] = [(-0.9, 0.75), (0, 1.05), (0.95, 0.8)]
                for (dx, r) in puffs {
                    let puff = sphere(r, cm)
                    puff.scale = SCNVector3(1.25, 0.62, 1)
                    puff.position = SCNVector3(dx, 0, 0)
                    cloud.addChildNode(puff)
                }
                let cx: Float = -16 + Float(i) * 4
                let cy: Float = 2.5 + Float(i % 3) * 2
                let cz: Float = -13 - Float(i % 4) * 3
                cloud.position = SCNVector3(cx, cy, cz)
                sceneryNode.addChildNode(cloud)
                let drift = SCNAction.sequence([
                    SCNAction.moveBy(x: 34, y: 0, z: 0, duration: Double(46 + i * 7)),
                    SCNAction.moveBy(x: -34, y: 0, z: 0, duration: 0.01)
                ])
                cloud.runAction(SCNAction.repeatForever(drift))
            }

            switch map {
            case .island:
                let isles: [(Float, Float, Float)] = [(-9, -11, 1.2), (10, -14, 1.5), (-13, -5, 0.9), (13, -6, 1.0)]
                for (x, z, s) in isles {
                    let isle = cyl(2.6 * CGFloat(s), 0.5, UIColor(red: 1.0, green: 0.89, blue: 0.62, alpha: 1))
                    isle.position = SCNVector3(x, -3.2, z)
                    sceneryNode.addChildNode(isle)
                    for k in 0..<3 {
                        sceneryNode.addChildNode(palm(x: x + Float(k - 1) * 1.1, z: z + Float(k % 2) * 0.8, s: s))
                    }
                }
                let sunBall = sphere(1.6, sunny)
                sunBall.position = SCNVector3(13, 8.5, -24)
                sceneryNode.addChildNode(sunBall)
            case .snow:
                for i in 0..<7 {
                    let h = CGFloat(5 + (i % 3) * 2)
                    let mtn = cone(3.4, h, UIColor(red: 0.62, green: 0.78, blue: 0.90, alpha: 1))
                    mtn.position = SCNVector3(Float(-18 + i * 6), -3.4 + Float(h) / 2, -19 - Float(i % 2) * 4)
                    sceneryNode.addChildNode(mtn)
                    let capTop = cone(1.25, h * 0.34, .white)
                    capTop.position = SCNVector3(mtn.position.x, -3.4 + Float(h) * 0.83, mtn.position.z)
                    sceneryNode.addChildNode(capTop)
                }
                for i in 0..<10 {
                    sceneryNode.addChildNode(pine(x: Float(-15 + i * 3), z: Float(-9 - (i % 3) * 2)))
                }
                // 极光带
                for i in 0..<3 {
                    let band = SCNPlane(width: 46, height: 2.6)
                    let m = SCNMaterial()
                    m.diffuse.contents = UIColor(red: 0.35, green: 0.95, blue: 0.65, alpha: 0.34)
                    m.isDoubleSided = true
                    m.lightingModel = .constant
                    band.materials = [m]
                    let bn = SCNNode(geometry: band)
                    bn.position = SCNVector3(0, Float(10 + i * 2), -27 - Float(i * 2))
                    bn.rotation = SCNVector4(0, 0, 1, -0.16 + Float(i) * 0.07)
                    sceneryNode.addChildNode(bn)
                    let sway = SCNAction.sequence([
                        SCNAction.rotateBy(x: 0, y: 0, z: 0.05, duration: 3.2),
                        SCNAction.rotateBy(x: 0, y: 0, z: -0.05, duration: 3.2)
                    ])
                    bn.runAction(SCNAction.repeatForever(sway))
                }
            case .cityNight:
                let moon = sphere(1.35, cream)
                moon.position = SCNVector3(13, 9, -25)
                sceneryNode.addChildNode(moon)
                for i in 0..<26 {
                    let star = sphere(0.09, .white)
                    star.position = SCNVector3(Float((i * 37) % 44 - 22), Float(6 + (i * 13) % 9), -28)
                    sceneryNode.addChildNode(star)
                }
                for i in 0..<16 {
                    let h = CGFloat(2.6 + Double((i * 23) % 50) / 10.0)
                    let b = box(1.9, h, 1.9, UIColor(red: 0.13, green: 0.16, blue: 0.38, alpha: 1), chamfer: 0.05)
                    b.position = SCNVector3(-19 + Float(i) * 2.55, -3.4 + Float(h) / 2, -13 - Float(i % 3) * 3.2)
                    sceneryNode.addChildNode(b)
                    for w in 0..<4 {
                        let winMat = SCNMaterial()
                        winMat.diffuse.contents = (i + w) % 3 == 0 ? coral : sunny
                        winMat.lightingModel = .constant
                        let win = SCNPlane(width: 0.34, height: 0.42)
                        win.materials = [winMat]
                        let wn = SCNNode(geometry: win)
                        wn.position = SCNVector3(b.position.x + Float(w % 2 == 0 ? -0.45 : 0.45),
                                                 -2.6 + Float(w / 2) * 1.05 + Float(h) * 0.22,
                                                 b.position.z + 0.97)
                        sceneryNode.addChildNode(wn)
                    }
                }
            case .desert:
                let sunBall = sphere(2.3, coral)
                sunBall.position = SCNVector3(-12, 4.6, -25)
                sceneryNode.addChildNode(sunBall)
                let dunes: [(Float, Float, Float)] = [(-11, -14, 1.4), (9, -16, 1.8), (0, -21, 2.2), (-17, -8, 1.0), (16, -9, 1.1)]
                for (x, z, s) in dunes {
                    let dune = sphere(4.2 * CGFloat(s), UIColor(red: 0.98, green: 0.76, blue: 0.44, alpha: 1))
                    dune.scale = SCNVector3(1.35, 0.34, 1)
                    dune.position = SCNVector3(x, -3.7, z)
                    sceneryNode.addChildNode(dune)
                }
                let cacti: [(Float, Float)] = [(-8, -8), (8.5, -9), (-12, -11), (12, -12)]
                for (x, z) in cacti {
                    sceneryNode.addChildNode(cactus(x: x, z: z))
                }
                let oasis = cyl(2.1, 0.18, UIColor(red: 0.30, green: 0.80, blue: 0.85, alpha: 1))
                oasis.position = SCNVector3(6.5, -3.3, -7.5)
                sceneryNode.addChildNode(oasis)
                sceneryNode.addChildNode(palm(x: 5.2, z: -8.2, s: 0.95))
            }
        }

        private func palm(x: Float, z: Float, s: Float) -> SCNNode {
            let node = SCNNode()
            let trunk = cyl(0.14, 2.3, UIColor(red: 0.62, green: 0.42, blue: 0.25, alpha: 1))
            trunk.rotation = SCNVector4(0, 0, 1, 0.16)
            trunk.position = SCNVector3(0, 1.1, 0)
            node.addChildNode(trunk)
            for i in 0..<6 {
                let leaf = cone(0.34, 1.9, UIColor(red: 0.25, green: 0.72, blue: 0.38, alpha: 1))
                let a = Float(i) / 6.0 * Float.pi * 2
                leaf.position = SCNVector3(cos(a) * 0.75 + 0.36, 2.42, sin(a) * 0.75)
                leaf.rotation = SCNVector4(sin(a), 0, -cos(a), 1.15)
                node.addChildNode(leaf)
            }
            node.position = SCNVector3(x, -3.35, z)
            node.scale = SCNVector3(s, s, s)
            return node
        }
        private func pine(x: Float, z: Float) -> SCNNode {
            let node = SCNNode()
            let trunk = cyl(0.13, 0.7, UIColor(red: 0.50, green: 0.34, blue: 0.20, alpha: 1))
            trunk.position = SCNVector3(0, 0.35, 0); node.addChildNode(trunk)
            for i in 0..<3 {
                let layer = cone(CGFloat(0.95 - Double(i) * 0.24), 1.25,
                                 UIColor(red: 0.15, green: 0.50, blue: 0.42, alpha: 1))
                layer.position = SCNVector3(0, (1.0 + Float(i)) * 0.72, 0)
                node.addChildNode(layer)
            }
            node.position = SCNVector3(x, -3.4, z)
            return node
        }
        private func cactus(x: Float, z: Float) -> SCNNode {
            let node = SCNNode()
            let green = UIColor(red: 0.28, green: 0.68, blue: 0.38, alpha: 1)
            let trunk = capsule(0.30, 2.1, green)
            trunk.position = SCNVector3(0, 1.05, 0); node.addChildNode(trunk)
            for sx: Float in [-1, 1] {
                let arm = capsule(0.19, 0.95, green)
                arm.position = SCNVector3(sx * 0.52, 1.25, 0)
                node.addChildNode(arm)
                let join = cyl(0.17, 0.55, green)
                join.rotation = SCNVector4(0, 0, 1, Float.pi / 2)
                join.position = SCNVector3(sx * 0.34, 0.92, 0)
                node.addChildNode(join)
            }
            let flower = sphere(0.17, coral)
            flower.position = SCNVector3(0, 2.18, 0); node.addChildNode(flower)
            node.position = SCNVector3(x, -3.4, z)
            return node
        }

        // MARK: 同步游戏状态
        func sync() {
            buildIfNeeded()
            if currentMap != engine.map {
                currentMap = engine.map
                buildScenery(map: engine.map)
                rebuildPassengers()
            }
            if engine.elapsed < lastElapsed { rebuildPassengers() }  // 新开一局
            lastElapsed = engine.elapsed
            // 姿态倾斜 + 颠簸抖动
            cabinNode.rotation = SCNVector4(0, 0, 1, Float(engine.tilt) * -0.20)
            if engine.shake > 0 {
                cabinNode.position = SCNVector3(Float.random(in: -0.07...0.07) * Float(engine.shake),
                                                Float.random(in: -0.05...0.05) * Float(engine.shake), 0)
            } else {
                cabinNode.position = SCNVector3Zero
            }
            // 气泡 + 表情动画
            for i in 0..<12 where engine.passengers.indices.contains(i) {
                let p = engine.passengers[i]
                updateBubble(i: i, p: p)
                if p.happyFlash > 0 && lastHappy[i] <= 0 {
                    let jump = SCNAction.sequence([
                        SCNAction.moveBy(x: 0, y: 0.34, z: 0, duration: 0.16),
                        SCNAction.moveBy(x: 0, y: -0.34, z: 0, duration: 0.20)
                    ])
                    passengerNodes[i].runAction(jump)
                }
                if p.angryFlash > 0 && lastAngry[i] <= 0 {
                    let shakeA = SCNAction.repeat(SCNAction.sequence([
                        SCNAction.moveBy(x: 0.07, y: 0, z: 0, duration: 0.05),
                        SCNAction.moveBy(x: -0.14, y: 0, z: 0, duration: 0.05),
                        SCNAction.moveBy(x: 0.07, y: 0, z: 0, duration: 0.05)
                    ]), count: 3)
                    passengerNodes[i].runAction(shakeA)
                }
                lastHappy[i] = p.happyFlash
                lastAngry[i] = p.angryFlash
            }
            updateEventNode()
        }

        private func rebuildPassengers() {
            guard seatNodes.count == 12 else { return }
            for i in 0..<12 {
                passengerNodes[i].removeFromParentNode()
                let pax = buildPassenger(index: i)
                pax.position = SCNVector3(0, 0.02, 0.08)
                seatNodes[i].addChildNode(pax)
                passengerNodes[i] = pax
                let bob = SCNAction.sequence([
                    SCNAction.moveBy(x: 0, y: 0.045, z: 0, duration: 0.9),
                    SCNAction.moveBy(x: 0, y: -0.045, z: 0, duration: 0.9)
                ])
                pax.runAction(SCNAction.repeatForever(bob))
            }
        }

        private func updateBubble(i: Int, p: Passenger) {
            let node = bubbleNodes[i]
            guard let need = p.need else {
                node.isHidden = true
                bubbleKeys[i] = ""
                return
            }
            node.isHidden = false
            let bucket = Int(p.patience * 10)
            let key = "\(need.rawValue)-\(bucket)"
            if bubbleKeys[i] != key {
                bubbleKeys[i] = key
                let m = SCNMaterial()
                m.diffuse.contents = bubbleImage(emoji: need.emoji, patience: p.patience)
                m.lightingModel = .constant
                m.isDoubleSided = true
                node.geometry?.materials = [m]
            }
            let pulse: Float = p.patience < 0.3 ? 1.18 : 1.0
            node.scale = SCNVector3(pulse, pulse, pulse)
        }

        private func bubbleImage(emoji: String, patience: Double) -> UIImage {
            let size = CGSize(width: 160, height: 160)
            let renderer = UIGraphicsImageRenderer(size: size)
            return renderer.image { ctx in
                let rect = CGRect(x: 14, y: 8, width: 132, height: 118)
                let path = UIBezierPath(roundedRect: rect, cornerRadius: 34)
                UIColor.white.setFill()
                path.fill()
                (patience < 0.3 ? coral : navy).setStroke()
                path.lineWidth = 7
                path.stroke()
                // 小尾巴
                let tail = UIBezierPath()
                tail.move(to: CGPoint(x: 66, y: 124))
                tail.addLine(to: CGPoint(x: 94, y: 124))
                tail.addLine(to: CGPoint(x: 80, y: 150))
                tail.close()
                UIColor.white.setFill()
                tail.fill()
                // emoji
                let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 62)]
                let text = emoji as NSString
                let ts = text.size(withAttributes: attrs)
                text.draw(at: CGPoint(x: (size.width - ts.width) / 2, y: 22), withAttributes: attrs)
                // 耐心条
                let barBg = UIBezierPath(roundedRect: CGRect(x: 38, y: 102, width: 84, height: 13), cornerRadius: 6)
                UIColor(white: 0.88, alpha: 1).setFill()
                barBg.fill()
                let frac = max(0, min(1, patience))
                let barColor = patience < 0.3 ? coral
                    : (patience < 0.6 ? sunny : UIColor(red: 0.35, green: 0.78, blue: 0.42, alpha: 1))
                barColor.setFill()
                UIBezierPath(roundedRect: CGRect(x: 38, y: 102, width: 84 * frac, height: 13),
                             cornerRadius: 6).fill()
                _ = ctx
            }
        }

        private func updateEventNode() {
            let key: String
            if let ev = engine.activeEvent, engine.eventSeat >= 0, ev == .fire || ev == .luggage {
                key = "\(ev.rawValue)-\(engine.eventSeat)"
            } else {
                key = ""
            }
            guard key != eventKey else { return }
            eventKey = key
            eventNode?.removeFromParentNode()
            eventNode = nil
            guard !key.isEmpty, let ev = engine.activeEvent else { return }
            let node = SCNNode()
            if ev == .fire {
                for (dx, h, c) in [(Float(0), CGFloat(0.95), coral), (-0.22, 0.65, sunny), (0.22, 0.72, UIColor.orange)] {
                    let flame = cone(0.30, h, c)
                    flame.position = SCNVector3(dx, Float(h) / 2, 0)
                    node.addChildNode(flame)
                    let flick = SCNAction.repeatForever(SCNAction.sequence([
                        SCNAction.scale(to: 1.22, duration: 0.16),
                        SCNAction.scale(to: 0.88, duration: 0.16)
                    ]))
                    flame.runAction(flick)
                }
                let glow = SCNLight()
                glow.type = .omni
                glow.color = UIColor.orange
                glow.intensity = 500
                glow.attenuationEndDistance = 4
                let glowNode = SCNNode()
                glowNode.light = glow
                glowNode.position = SCNVector3(0, 0.7, 0)
                node.addChildNode(glowNode)
                node.position = SCNVector3(0, 0.55, 0.45)
            } else {
                let bag = box(0.78, 0.58, 0.34, coral, chamfer: 0.07)
                node.addChildNode(bag)
                let strap = box(0.82, 0.14, 0.38, sunny, chamfer: 0.03)
                node.addChildNode(strap)
                let handle = SCNTorus(ringRadius: 0.17, pipeRadius: 0.04)
                handle.materials = [mat(navy)]
                let hn = SCNNode(geometry: handle)
                hn.position = SCNVector3(0, 0.38, 0)
                node.addChildNode(hn)
                node.position = SCNVector3(0, 1.05, 0.1)
                node.rotation = SCNVector4(0, 0, 1, 0.4)
                let wobble = SCNAction.repeatForever(SCNAction.sequence([
                    SCNAction.rotateBy(x: 0, y: 0, z: 0.14, duration: 0.22),
                    SCNAction.rotateBy(x: 0, y: 0, z: -0.14, duration: 0.22)
                ]))
                node.runAction(wobble)
            }
            node.name = "seat_\(engine.eventSeat)"
            seatNodes[engine.eventSeat].addChildNode(node)
            eventNode = node
        }

        // MARK: 点选(hitTest + 最近乘客兜底)
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view = view else { return }
            let point = gesture.location(in: view)
            let hits = view.hitTest(point, options: [.boundingBoxOnly: false])
            for hit in hits {
                var node: SCNNode? = hit.node
                while let n = node {
                    if let name = n.name, name.hasPrefix("seat_"),
                       let idx = Int(name.dropFirst(5)) {
                        engine.tapPassenger(idx)
                        return
                    }
                    node = n.parent
                }
            }
            // 兜底: 点最近的乘客(宽容判定, 小屏好点)
            var best: (Int, CGFloat) = (-1, 90)
            for i in 0..<12 {
                let world = seatNodes[i].worldPosition
                let projected = view.projectPoint(SCNVector3(world.x, world.y + 0.9, world.z))
                let dx = CGFloat(projected.x) - point.x
                let dy = CGFloat(projected.y) - point.y
                let dist = sqrt(dx * dx + dy * dy)
                if dist < best.1 { best = (i, dist) }
            }
            if best.0 >= 0 { engine.tapPassenger(best.0) }
        }
    }
}
