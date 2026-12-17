import SceneKit
import SwiftUI
import UIKit
import simd

// MARK: - 数境真 3D 引擎（SceneKit / PBR，复用 ChemX 引擎风格）
//  · SCNView + allowsCameraControl 自由视角/双指缩放，multisampling4X
//  · SCNCamera wantsHDR + bloom/vignetting，方向光 shadow map 阴影
//  · PBR 材质（lightingModel = .physicallyBased），半透明面/发光曲线
//  · 管线扫掠画曲线与棱（实线/虚线隐藏棱）、billboard 文字标注
//  · 参数滑杆拖动时只重建内容节点，相机与舞台保持不动（视角不跳）
//  · 离屏暂停渲染、帧率上限可调，防发烫（同 ChemX v2 标准）

func uiColor(_ hex: UInt32, alpha: CGFloat = 1) -> UIColor {
    UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

struct Vec3: Equatable {
    var x: Double
    var y: Double
    var z: Double
    init(_ x: Double, _ y: Double, _ z: Double) { self.x = x; self.y = y; self.z = z }
    static func + (a: Vec3, b: Vec3) -> Vec3 { Vec3(a.x + b.x, a.y + b.y, a.z + b.z) }
    static func - (a: Vec3, b: Vec3) -> Vec3 { Vec3(a.x - b.x, a.y - b.y, a.z - b.z) }
    static func * (a: Vec3, s: Double) -> Vec3 { Vec3(a.x * s, a.y * s, a.z * s) }
    var length: Double { sqrt(x * x + y * y + z * z) }
    var normalized: Vec3 {
        let l = length
        return l < 1e-9 ? Vec3(0, 1, 0) : Vec3(x / l, y / l, z / l)
    }
    var scn: SCNVector3 { SCNVector3(Float(x), Float(y), Float(z)) }
    var simd: SIMD3<Float> { SIMD3<Float>(Float(x), Float(y), Float(z)) }
}

/// 两向量的垂直方向（内部几何计算用）
func perpendicular(_ a: Vec3, _ b: Vec3) -> Vec3 {
    Vec3(a.y * b.z - a.z * b.y,
         a.z * b.x - a.x * b.z,
         a.x * b.y - a.y * b.x)
}

enum Math3D {
    static let indigoHex: UInt32 = 0x6366F1
    static let violetHex: UInt32 = 0xA855F7
    static let cyanHex: UInt32 = 0x22D3EE
    static let amberHex: UInt32 = 0xF59E0B
    static let mintHex: UInt32 = 0x34D399
    static let roseHex: UInt32 = 0xFB7185
    static let slateHex: UInt32 = 0x94A3B8
    static let whiteHex: UInt32 = 0xF1F5F9

    // MARK: 材质
    static func material(_ hex: UInt32, alpha: CGFloat = 1,
                         roughness: CGFloat = 0.42, metalness: CGFloat = 0.05,
                         emissive: CGFloat = 0) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = uiColor(hex, alpha: alpha)
        m.roughness.contents = roughness
        m.metalness.contents = metalness
        if emissive > 0 {
            m.emission.contents = uiColor(hex)
            m.emission.intensity = emissive
        }
        if alpha < 1 {
            m.transparency = alpha
            m.blendMode = .alpha
            m.isDoubleSided = true
            m.writesToDepthBuffer = false
            m.fresnelExponent = 1.6
        }
        return m
    }

    /// 玻璃感半透明面（球/截面/平面）
    static func glassMaterial(_ hex: UInt32, alpha: CGFloat = 0.22) -> SCNMaterial {
        let m = material(hex, alpha: alpha, roughness: 0.08, metalness: 0)
        m.clearCoat.contents = 0.9
        m.clearCoatRoughness.contents = 0.08
        return m
    }

    // MARK: 舞台（相机 + 灯光 + 地面网格阴影接收）
    struct Stage {
        var scene: SCNScene
        var content: SCNNode
        var cameraNode: SCNNode
    }

    static func makeStage(cameraDistance: Double = 11,
                          cameraHeight: Double = 4.2) -> Stage {
        let scene = SCNScene()
        scene.background.contents = uiColor(0x0B0E26)
        scene.fogStartDistance = 26
        scene.fogEndDistance = 46
        scene.fogColor = uiColor(0x0B0E26)

        let camera = SCNCamera()
        camera.fieldOfView = 42
        camera.zNear = 0.1
        camera.zFar = 80
        camera.wantsHDR = true
        camera.bloomIntensity = 0.55
        camera.bloomThreshold = 0.72
        camera.bloomBlurRadius = 6
        camera.vignettingIntensity = 0.42
        camera.vignettingPower = 0.9
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = Vec3(cameraDistance * 0.62, cameraHeight,
                                   cameraDistance * 0.80).scn
        cameraNode.look(at: Vec3(0, 0.2, 0).scn)
        scene.rootNode.addChildNode(cameraNode)

        // 主方向光（投影）+ 补光 + 环境光
        let key = SCNLight()
        key.type = .directional
        key.intensity = 1150
        key.color = uiColor(0xFFF4E0)
        key.castsShadow = true
        key.shadowMode = .deferred
        key.shadowRadius = 7
        key.shadowMapSize = CGSize(width: 2048, height: 2048)
        key.shadowSampleCount = 16
        key.orthographicScale = 8
        key.zNear = 1
        key.zFar = 40
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.position = Vec3(6, 10, 5).scn
        keyNode.look(at: Vec3(0, 0, 0).scn)
        scene.rootNode.addChildNode(keyNode)

        let fill = SCNLight()
        fill.type = .directional
        fill.intensity = 380
        fill.color = uiColor(0xB9C8FF)
        let fillNode = SCNNode()
        fillNode.light = fill
        fillNode.position = Vec3(-7, 4, -4).scn
        fillNode.look(at: Vec3(0, 0, 0).scn)
        scene.rootNode.addChildNode(fillNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 340
        ambient.color = uiColor(0x8FA3D9)
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        // 地面：深色圆盘接收阴影 + 发光网格环
        let floor = SCNNode(geometry: SCNCylinder(radius: 6.4, height: 0.08))
        // 地面半透明且不写深度：相机转到下方（360° 无受阻）时不遮挡模型
        let floorMat = material(0x141A3D, alpha: 0.55, roughness: 0.55, metalness: 0.15)
        floorMat.isDoubleSided = true
        floorMat.writesToDepthBuffer = false
        floor.geometry?.materials = [floorMat]
        floor.position = Vec3(0, -3.05, 0).scn
        scene.rootNode.addChildNode(floor)
        for radius in [2.0, 4.0, 6.0] {
            let ring = SCNNode(geometry: SCNTorus(ringRadius: CGFloat(radius),
                                                  pipeRadius: 0.012))
            ring.geometry?.materials = [material(cyanHex, alpha: 0.35, emissive: 0.5)]
            ring.position = Vec3(0, -3.0, 0).scn
            scene.rootNode.addChildNode(ring)
        }

        let content = SCNNode()
        content.name = "content"
        scene.rootNode.addChildNode(content)
        return Stage(scene: scene, content: content, cameraNode: cameraNode)
    }

    static func configure(_ view: SCNView, stage: Stage, interactive: Bool,
                          fpsCap: Int, highQuality: Bool) {
        view.scene = stage.scene
        view.pointOfView = stage.cameraNode
        view.allowsCameraControl = interactive
        view.autoenablesDefaultLighting = false
        view.antialiasingMode = highQuality ? .multisampling4X : .multisampling2X
        // 阴影降档明说：均衡 1024 / 高清 2048
        stage.scene.rootNode.enumerateChildNodes { node, _ in
            if let light = node.light, light.castsShadow {
                let side: CGFloat = highQuality ? 2048 : 1024
                light.shadowMapSize = CGSize(width: side, height: side)
            }
        }
        view.preferredFramesPerSecond = min(fpsCap, 60)
        view.rendersContinuously = true
        view.backgroundColor = uiColor(0x0B0E26)
        // 360° 旋转无受阻：竖直角放满近整圈（避开正上/正下奇点各 1°），
        // 缩放两极与平移都放行；地面半透明不写深度，从下方看不遮挡。
        view.defaultCameraController.interactionMode = .orbitTurntable
        view.defaultCameraController.minimumVerticalAngle = -89
        view.defaultCameraController.maximumVerticalAngle = 89
        view.defaultCameraController.inertiaEnabled = true
    }
}

// MARK: - 节点工厂

enum NodeKit {
    static func sphere(at p: Vec3, radius: Double, hex: UInt32,
                       emissive: CGFloat = 0.35) -> SCNNode {
        let node = SCNNode(geometry: SCNSphere(radius: CGFloat(radius)))
        node.geometry?.materials = [Math3D.material(hex, roughness: 0.3, emissive: emissive)]
        node.position = p.scn
        return node
    }

    static func box(center: Vec3, size: Vec3, hex: UInt32,
                    alpha: CGFloat = 1) -> SCNNode {
        let node = SCNNode(geometry: SCNBox(width: CGFloat(size.x),
                                            height: CGFloat(size.y),
                                            length: CGFloat(size.z),
                                            chamferRadius: 0.02))
        node.geometry?.materials = [alpha < 1
            ? Math3D.glassMaterial(hex, alpha: alpha)
            : Math3D.material(hex, roughness: 0.45)]
        node.position = center.scn
        return node
    }

    /// 两点间圆管（曲线段/棱/轴线）；dashed 时分段画虚线（隐藏棱）
    static func tube(from a: Vec3, to b: Vec3, radius: Double, hex: UInt32,
                     dashed: Bool = false, emissive: CGFloat = 0.3,
                     alpha: CGFloat = 1) -> SCNNode {
        let root = SCNNode()
        if dashed {
            let total = (b - a).length
            let dash = 0.22
            let gap = 0.15
            var t = 0.0
            while t < total {
                let end = min(t + dash, total)
                let p1 = a + (b - a) * (t / total)
                let p2 = a + (b - a) * (end / total)
                root.addChildNode(segment(from: p1, to: p2, radius: radius,
                                          hex: hex, emissive: emissive, alpha: alpha))
                t = end + gap
            }
        } else {
            root.addChildNode(segment(from: a, to: b, radius: radius,
                                      hex: hex, emissive: emissive, alpha: alpha))
        }
        return root
    }

    private static func segment(from a: Vec3, to b: Vec3, radius: Double,
                                hex: UInt32, emissive: CGFloat,
                                alpha: CGFloat) -> SCNNode {
        let dir = b - a
        let len = max(dir.length, 0.001)
        let node = SCNNode(geometry: SCNCylinder(radius: CGFloat(radius),
                                                 height: CGFloat(len)))
        node.geometry?.materials = [Math3D.material(hex, alpha: alpha,
                                                    roughness: 0.35,
                                                    emissive: emissive)]
        node.position = ((a + b) * 0.5).scn
        node.simdOrientation = simd_quatf(from: SIMD3<Float>(0, 1, 0),
                                          to: dir.normalized.simd)
        return node
    }

    /// 折线（采样曲线）
    static func polyline(_ points: [Vec3], radius: Double, hex: UInt32,
                         emissive: CGFloat = 0.55) -> SCNNode {
        let root = SCNNode()
        guard points.count > 1 else { return root }
        for i in 0..<(points.count - 1) {
            root.addChildNode(segment(from: points[i], to: points[i + 1],
                                      radius: radius, hex: hex,
                                      emissive: emissive, alpha: 1))
        }
        return root
    }

    /// 带箭头的向量
    static func arrow(from a: Vec3, to b: Vec3, hex: UInt32,
                      radius: Double = 0.045) -> SCNNode {
        let root = SCNNode()
        let dir = (b - a).normalized
        let headBase = b - dir * 0.34
        root.addChildNode(tube(from: a, to: headBase, radius: radius, hex: hex))
        let head = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.14,
                                             height: 0.38))
        head.geometry?.materials = [Math3D.material(hex, roughness: 0.3, emissive: 0.5)]
        head.position = (b - dir * 0.17).scn
        head.simdOrientation = simd_quatf(from: SIMD3<Float>(0, 1, 0), to: dir.simd)
        root.addChildNode(head)
        return root
    }

    /// 多边形面（扇形三角剖分，半透明双面）
    static func face(_ points: [Vec3], hex: UInt32, alpha: CGFloat = 0.30) -> SCNNode {
        guard points.count >= 3 else { return SCNNode() }
        var vertices: [SCNVector3] = []
        var indices: [Int32] = []
        for p in points { vertices.append(p.scn) }
        for i in 1..<(points.count - 1) {
            indices.append(contentsOf: [0, Int32(i), Int32(i + 1)])
        }
        let source = SCNGeometrySource(vertices: vertices)
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        let geometry = SCNGeometry(sources: [source], elements: [element])
        geometry.materials = [Math3D.glassMaterial(hex, alpha: alpha)]
        return SCNNode(geometry: geometry)
    }

    /// 参数曲面网格 y = f(x, z)（函数曲面/正态曲面）
    static func surface(xRange: ClosedRange<Double>, zRange: ClosedRange<Double>,
                        steps: Int = 36, hex: UInt32,
                        height: (Double, Double) -> Double) -> SCNNode {
        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var indices: [Int32] = []
        let dx = (xRange.upperBound - xRange.lowerBound) / Double(steps)
        let dz = (zRange.upperBound - zRange.lowerBound) / Double(steps)
        for j in 0...steps {
            for i in 0...steps {
                let x = xRange.lowerBound + dx * Double(i)
                let z = zRange.lowerBound + dz * Double(j)
                let y = height(x, z)
                vertices.append(Vec3(x, y, z).scn)
                let e = 0.02
                let dydx = (height(x + e, z) - height(x - e, z)) / (2 * e)
                let dydz = (height(x, z + e) - height(x, z - e)) / (2 * e)
                normals.append(Vec3(-dydx, 1, -dydz).normalized.scn)
            }
        }
        let row = steps + 1
        for j in 0..<steps {
            for i in 0..<steps {
                let a = Int32(j * row + i)
                let b = Int32(j * row + i + 1)
                let c = Int32((j + 1) * row + i)
                let d = Int32((j + 1) * row + i + 1)
                indices.append(contentsOf: [a, c, b, b, c, d])
            }
        }
        let sources = [SCNGeometrySource(vertices: vertices),
                       SCNGeometrySource(normals: normals)]
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        let geometry = SCNGeometry(sources: sources, elements: [element])
        let mat = Math3D.glassMaterial(hex, alpha: 0.55)
        mat.emission.contents = uiColor(hex)
        mat.emission.intensity = 0.18
        geometry.materials = [mat]
        return SCNNode(geometry: geometry)
    }

    /// 坐标轴（x 青 / y 紫 / z 琥珀）+ 网格
    static func axes(extent: Double = 4.2, grid: Bool = true) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(arrow(from: Vec3(-extent, 0, 0), to: Vec3(extent, 0, 0),
                                hex: Math3D.cyanHex, radius: 0.028))
        root.addChildNode(arrow(from: Vec3(0, -extent * 0.72, 0), to: Vec3(0, extent * 0.82, 0),
                                hex: Math3D.violetHex, radius: 0.028))
        root.addChildNode(arrow(from: Vec3(0, 0, -extent * 0.7), to: Vec3(0, 0, extent * 0.7),
                                hex: Math3D.amberHex, radius: 0.028))
        root.addChildNode(LabelKit.label("x", at: Vec3(extent + 0.35, 0, 0), hex: Math3D.cyanHex))
        root.addChildNode(LabelKit.label("y", at: Vec3(0, extent * 0.82 + 0.35, 0), hex: Math3D.violetHex))
        root.addChildNode(LabelKit.label("z", at: Vec3(0, 0, extent * 0.7 + 0.35), hex: Math3D.amberHex))
        if grid {
            var t = -extent
            while t <= extent + 0.01 {
                if abs(t) > 0.01 {
                    root.addChildNode(tube(from: Vec3(t, 0, -extent * 0.7),
                                           to: Vec3(t, 0, extent * 0.7),
                                           radius: 0.008, hex: Math3D.slateHex,
                                           emissive: 0, alpha: 0.35))
                    root.addChildNode(tube(from: Vec3(-extent, 0, t * 0.7),
                                           to: Vec3(extent, 0, t * 0.7),
                                           radius: 0.008, hex: Math3D.slateHex,
                                           emissive: 0, alpha: 0.35))
                }
                t += 1
            }
        }
        return root
    }
}

// MARK: - 文字标注（billboard，始终面向相机，顶点字母齐全）

enum LabelKit {
    private static var cache: [String: UIImage] = [:]

    static func label(_ text: String, at p: Vec3, hex: UInt32 = Math3D.whiteHex,
                      scale: Double = 1) -> SCNNode {
        let image = rendered(text, hex: hex)
        let aspect = image.size.width / max(image.size.height, 1)
        let height = 0.42 * scale
        let plane = SCNPlane(width: CGFloat(height * Double(aspect)),
                             height: CGFloat(height))
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = image
        mat.isDoubleSided = true
        mat.writesToDepthBuffer = false
        plane.materials = [mat]
        let node = SCNNode(geometry: plane)
        node.position = p.scn
        node.constraints = [SCNBillboardConstraint()]
        node.renderingOrder = 10
        return node
    }

    private static func rendered(_ text: String, hex: UInt32) -> UIImage {
        let key = "\(text)-\(hex)"
        if let cached = cache[key] { return cached }
        let font = UIFont.systemFont(ofSize: 64, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: uiColor(hex),
            .strokeColor: UIColor.black.withAlphaComponent(0.85),
            .strokeWidth: -4,
        ]
        let size = (text as NSString).size(withAttributes: attrs)
        let canvas = CGSize(width: size.width + 24, height: size.height + 16)
        let image = UIGraphicsImageRenderer(size: canvas).image { _ in
            (text as NSString).draw(at: CGPoint(x: 12, y: 8), withAttributes: attrs)
        }
        if cache.count > 128 { cache.removeAll() }
        cache[key] = image
        return image
    }
}
