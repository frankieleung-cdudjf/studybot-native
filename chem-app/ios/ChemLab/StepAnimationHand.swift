import SceneKit
import UIKit

// MARK: - 形象手（丁腈手套手, 程序化骨骼建模, 非贴图）
//
// 构造: 手掌(压扁球+鱼际隆起) + 五指×三节指骨(胶囊段+关节球+
// 关节皱褶环) + 拇指对掌 + 腕/前臂 + 白大褂袖口。材质为丁腈
// 手套 PBR: 程序化噪点贴图作粗糙度/漫反射微变(磨砂橡胶感),
// 指尖加厚垫、掌纹压痕环。手势由 HandGripKind.fingerCurl 五指
// 弯曲表驱动, 关节角逐帧弹簧插值(抓取-握紧-松开连续, 不跳变);
// curlScale 按器材半径缩放弯曲量, 指尖止于器壁外侧防穿模。
// 局部坐标: 掌心朝 -Z(朝向装置), 手指初始 +Y, 弯曲向 -Z 环抱;
// 抓握点(器材轴线)约在掌心前方 (0, 0.18, -0.30)。

final class StepAnimationHand {
    let root = SCNNode()
    private var fingerJoints: [[SCNNode]] = []   // 4 指 × 3 关节
    private var thumbJoints: [SCNNode] = []
    private var currentCurl: [Double] = [0.3, 0.3, 0.3, 0.3, 0.3]
    private var targetCurl: [Double] = [0.3, 0.3, 0.3, 0.3, 0.3]
    private var curlScale: Double = 1
    private var basePosition = Vec3(x: 0, y: 0, z: 0)
    private(set) var grip: HandGripKind = .gripTube

    /// 抓握点偏移: 器材轴线相对手根的位置(动作层对位用)
    static let gripPoint = Vec3(x: 0, y: 0.20, z: -0.32)

    init(budget: StepAnimationBudget, mirrored: Bool = false) {
        build(budget: budget, mirrored: mirrored)
        applyCurl()
    }

    // MARK: 材质

    private func gloveMaterial(dark: Bool = false) -> SCNMaterial {
        // 程序化丁腈质感: 细噪点 + 指纹状弧纹, 同图作漫反射微变与粗糙度
        let tex = LabelKit.texture("nitrile-glove", size: CGSize(width: 256, height: 256)) { ctx, size in
            uiColor(0x3E8FB8).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            var seed: UInt64 = 88172645463325252
            func rand() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double((seed >> 33) & 0xFFFF) / 65535
            }
            for _ in 0..<5200 {
                let a = 0.05 + rand() * 0.10
                UIColor(white: rand() > 0.5 ? 1 : 0.55, alpha: CGFloat(a)).setFill()
                let r = 0.7 + rand() * 1.8
                ctx.fillEllipse(in: CGRect(x: rand() * Double(size.width),
                                           y: rand() * Double(size.height),
                                           width: r, height: r))
            }
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.07).cgColor)
            ctx.setLineWidth(1.1)
            for i in 0..<26 {
                let y = CGFloat(i) * 10 + 4
                ctx.move(to: CGPoint(x: 0, y: y))
                ctx.addCurve(to: CGPoint(x: size.width, y: y + 6),
                             control1: CGPoint(x: size.width * 0.3, y: y - 7),
                             control2: CGPoint(x: size.width * 0.7, y: y + 13))
                ctx.strokePath()
            }
        }
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = tex
        if dark { m.diffuse.contents = uiColor(0x2C6E91) }
        m.roughness.contents = 0.58
        m.metalness.contents = 0.0
        // 橡胶次表面感近似: 微弱同色自发光抬暗部, 不糊成塑料
        m.emission.contents = uiColor(0x1D4E66)
        m.emission.intensity = 0.16
        return m
    }

    // MARK: 建模

    private func build(budget: StepAnimationBudget, mirrored: Bool) {
        let seg = budget.handSegments
        let glove = gloveMaterial()
        let gloveDark = gloveMaterial(dark: true)
        let side: Double = mirrored ? -1 : 1

        // 手掌: 压扁球 + 鱼际(拇指根隆起) + 掌心微凹(暗色压痕盘)
        let palm = NodeKit.node(GeoCache.sphere(radius: 0.34, segments: seg),
                                glove, at: Vec3(x: 0, y: 0, z: 0))
        palm.scale = v3(0.92, 1.18, 0.52)
        root.addChildNode(palm)
        let thenar = NodeKit.node(GeoCache.sphere(radius: 0.19, segments: seg),
                                  glove, at: Vec3(x: -0.20 * side, y: -0.16, z: -0.07))
        thenar.scale = v3(0.85, 1.25, 0.72)
        thenar.eulerAngles = v3(0, 0, 0.5 * side)
        root.addChildNode(thenar)
        let palmPad = NodeKit.node(GeoCache.sphere(radius: 0.24, segments: seg),
                                   gloveDark, at: Vec3(x: 0.02, y: 0.02, z: -0.13))
        palmPad.scale = v3(0.95, 1.15, 0.34)
        root.addChildNode(palmPad)
        // 掌纹: 三道浅弧环压在掌面
        for (i, y) in [-0.16, 0.02, 0.20].enumerated() {
            let ring = NodeKit.node(
                GeoCache.torus(ring: 0.20 - Double(i) * 0.02, pipe: 0.008,
                               ringSeg: 40, pipeSeg: 6),
                gloveDark, at: Vec3(x: 0, y: y, z: -0.175), castShadow: false)
            ring.scale = v3(1.15, 0.55, 1)
            root.addChildNode(ring)
        }

        // 四指: 食/中/无名/小, 长度与粗细逐指不同, 基节带指蹼
        let fingers: [(x: Double, len: [Double], r: Double)] = [
            (-0.225, [0.30, 0.21, 0.16], 0.072),   // 食指
            (-0.075, [0.34, 0.24, 0.17], 0.076),   // 中指
            (0.075, [0.31, 0.22, 0.16], 0.072),    // 无名指
            (0.215, [0.24, 0.17, 0.13], 0.062),    // 小指
        ]
        for finger in fingers {
            var joints: [SCNNode] = []
            var parent = root
            var pos = Vec3(x: finger.x * side, y: 0.36, z: -0.03)
            for (j, len) in finger.len.enumerated() {
                let joint = SCNNode()
                joint.position = v3(pos)
                parent.addChildNode(joint)
                let r = finger.r * (1 - Double(j) * 0.13)
                let bone = NodeKit.node(
                    GeoCache.capsule(radius: r, height: len + r * 1.2),
                    glove, at: Vec3(x: 0, y: len / 2, z: 0))
                joint.addChildNode(bone)
                // 指腹垫(掌侧)与关节皱褶环
                let pad = NodeKit.node(
                    GeoCache.sphere(radius: r * 0.92, segments: seg),
                    gloveDark, at: Vec3(x: 0, y: len * 0.55, z: -r * 0.55))
                pad.scale = v3(0.9, 1.5, 0.55)
                joint.addChildNode(pad)
                if j < 2 {
                    let crease = NodeKit.node(
                        GeoCache.torus(ring: r * 0.98, pipe: 0.009,
                                       ringSeg: 32, pipeSeg: 6),
                        gloveDark, at: Vec3(x: 0, y: len, z: 0),
                        castShadow: false)
                    crease.eulerAngles = v3(.pi / 2, 0, 0)
                    joint.addChildNode(crease)
                } else {
                    // 指尖: 略扁的球收尾
                    let tip = NodeKit.node(
                        GeoCache.sphere(radius: r * 0.94, segments: seg),
                        glove, at: Vec3(x: 0, y: len + r * 0.35, z: 0))
                    tip.scale = v3(0.92, 1.12, 0.9)
                    joint.addChildNode(tip)
                }
                joints.append(joint)
                parent = joint
                pos = Vec3(x: 0, y: len, z: 0)
            }
            fingerJoints.append(joints)
        }

        // 拇指: 根部在鱼际, 朝掌心对握(两节+指尖)
        var thumbParent = root
        var thumbPos = Vec3(x: -0.30 * side, y: -0.20, z: -0.10)
        for (j, len) in [0.26, 0.20].enumerated() {
            let joint = SCNNode()
            joint.position = v3(thumbPos)
            // 拇指基节朝向: 斜向上内(对掌), 弯曲再向掌心收
            joint.eulerAngles = j == 0
                ? v3(-0.35, 0, -0.85 * side) : v3(0, 0, 0)
            thumbParent.addChildNode(joint)
            let r = 0.082 - Double(j) * 0.012
            let bone = NodeKit.node(
                GeoCache.capsule(radius: r, height: len + r * 1.2),
                glove, at: Vec3(x: 0, y: len / 2, z: 0))
            joint.addChildNode(bone)
            let pad = NodeKit.node(
                GeoCache.sphere(radius: r * 0.92, segments: seg),
                gloveDark, at: Vec3(x: 0, y: len * 0.55, z: -r * 0.55))
            pad.scale = v3(0.9, 1.5, 0.55)
            joint.addChildNode(pad)
            if j == 1 {
                let tip = NodeKit.node(
                    GeoCache.sphere(radius: r * 0.94, segments: seg),
                    glove, at: Vec3(x: 0, y: len + r * 0.35, z: 0))
                tip.scale = v3(0.92, 1.12, 0.9)
                joint.addChildNode(tip)
            }
            thumbJoints.append(joint)
            thumbParent = joint
            thumbPos = Vec3(x: 0, y: len, z: 0)
        }

        // 腕 + 前臂(向右下后方伸出画面) + 手套卷边 + 白大褂袖口
        let wrist = NodeKit.cylinderBetween(
            Vec3(x: 0.02 * side, y: -0.38, z: 0.02),
            Vec3(x: 0.30 * side, y: -0.86, z: 0.42),
            radius: 0.20, mat: glove)
        root.addChildNode(wrist)
        let forearm = NodeKit.cylinderBetween(
            Vec3(x: 0.30 * side, y: -0.86, z: 0.42),
            Vec3(x: 0.78 * side, y: -1.55, z: 1.05),
            radius: 0.235, mat: glove)
        root.addChildNode(forearm)
        let cuffMat = Chem3D.clone(Chem3D.colorMaterial(
            0xF1F5F9, roughness: 0.82))
        let cuff = NodeKit.cylinderBetween(
            Vec3(x: 0.52 * side, y: -1.18, z: 0.72),
            Vec3(x: 0.86 * side, y: -1.66, z: 1.14),
            radius: 0.30, mat: cuffMat)
        root.addChildNode(cuff)
        let roll = NodeKit.node(
            GeoCache.torus(ring: 0.235, pipe: 0.035, ringSeg: 40, pipeSeg: 10),
            gloveDark, at: Vec3(x: 0.40 * side, y: -1.02, z: 0.56))
        roll.eulerAngles = v3(0.9, 0, -0.55 * side)
        root.addChildNode(roll)
    }

    // MARK: 手势驱动

    /// 设定目标手势; curlScale 按器材半径调(粗器材少弯防穿模,
    /// 细器材多弯握紧), 关节在 update 中弹簧趋近不跳变。
    func setGrip(_ grip: HandGripKind, curlScale: Double = 1) {
        self.grip = grip
        self.curlScale = min(max(curlScale, 0.35), 1.25)
        targetCurl = grip.fingerCurl
    }
    /// 直接设定五指弯曲(拇/食/中/无名/小), 抓取过程逐帧驱动用
    func setCurl(_ values: [Double], curlScale: Double = 1) {
        self.curlScale = min(max(curlScale, 0.35), 1.25)
        targetCurl = (0..<5).map {
            values.indices.contains($0) ? min(max(values[$0], 0), 1) : 0.4
        }
    }
    func rememberBasePosition() { basePosition = Vec3(root.position) }

    /// 渲染循环调用: 关节弹簧插值 + 呼吸式微动(活手感, 幅度极小)
    func update(dt: Double, time: Double) {
        let k = min(1, dt * 7.5)
        for i in 0..<5 {
            currentCurl[i] += (targetCurl[i] - currentCurl[i]) * k
        }
        applyCurl()
        let sway = 0.006 * sin(time * 1.7)
        root.position = v3(basePosition.x + sway,
                           basePosition.y + 0.008 * sin(time * 2.3 + 1),
                           basePosition.z)
    }
    /// 立即落位(拖动进度跳帧时手势与帧严格一致, 不等弹簧)
    func snapToTarget() {
        currentCurl = targetCurl
        applyCurl()
    }

    private func applyCurl() {
        // 四指: 基节/中节/末节最大弯角(弧度), 乘弯曲量与器材缩放
        let maxAngles = [1.18, 1.42, 0.95]
        for (f, joints) in fingerJoints.enumerated() {
            let curl = currentCurl[min(f + 1, 4)] * curlScale
            for (j, joint) in joints.enumerated() {
                joint.eulerAngles = v3(-curl * maxAngles[j], 0, 0)
            }
        }
        // 拇指: 基节保留对掌朝向只叠加弯曲, 末节向掌心收
        let thumbCurl = currentCurl[0] * curlScale
        if thumbJoints.count == 2 {
            let sideSign: Double = thumbJoints[0].position.x < 0 ? 1 : -1
            thumbJoints[0].eulerAngles = v3(
                -0.35 - thumbCurl * 0.55, 0,
                -0.85 * sideSign + thumbCurl * 0.30 * sideSign)
            thumbJoints[1].eulerAngles = v3(-thumbCurl * 1.05, 0, 0)
        }
    }
}
