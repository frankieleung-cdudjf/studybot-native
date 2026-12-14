
import SwiftUI

// MARK: - 3D 基础（分子/晶体与实验装置共用：真三维坐标 → 透视投影 → 深度排序绘制）

struct Vec3 {
    var x: Double; var y: Double; var z: Double
    static func + (a: Vec3, b: Vec3) -> Vec3 { Vec3(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z) }
    static func - (a: Vec3, b: Vec3) -> Vec3 { Vec3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z) }
    static func * (a: Vec3, s: Double) -> Vec3 { Vec3(x: a.x * s, y: a.y * s, z: a.z * s) }
    var length: Double { sqrt(x * x + y * y + z * z) }
    var normalized: Vec3 { let l = max(length, 1e-9); return Vec3(x: x / l, y: y / l, z: z / l) }
    func dot(_ o: Vec3) -> Double { x * o.x + y * o.y + z * o.z }
    func cross(_ o: Vec3) -> Vec3 {
        Vec3(x: y * o.z - z * o.y, y: z * o.x - x * o.z, z: x * o.y - y * o.x)
    }
}

struct Projector {
    var yaw: Double; var pitch: Double; var scale: Double; var center: CGPoint
    /// 旋转（偏航/俯仰）+ 弱透视投影，返回屏幕点与深度（越大越靠前）
    func project(_ p: Vec3) -> (point: CGPoint, depth: Double) {
        let cy = cos(yaw), sy = sin(yaw), cp = cos(pitch), sp = sin(pitch)
        let x1 = p.x * cy + p.z * sy
        let z1 = -p.x * sy + p.z * cy
        let y2 = p.y * cp - z1 * sp
        let z2 = p.y * sp + z1 * cp
        let persp = 1.0 / (1.0 + max(-0.6, -z2) * 0.06)
        return (CGPoint(x: center.x + x1 * scale * persp,
                        y: center.y - y2 * scale * persp), z2)
    }
}

func hexColor(_ hex: UInt32, opacity: Double = 1) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255,
          green: Double((hex >> 8) & 0xFF) / 255,
          blue: Double(hex & 0xFF) / 255).opacity(opacity)
}
func lerpHex(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
    let t = min(max(t, 0), 1)
    func ch(_ s: UInt32) -> UInt32 {
        let va = Double((a >> s) & 0xFF), vb = Double((b >> s) & 0xFF)
        return UInt32((va + (vb - va) * t).rounded())
    }
    return (ch(16) << 16) | (ch(8) << 8) | ch(0)
}

// MARK: - 分子 / 晶体模型

struct Atom3D { var el: String; var x: Double; var y: Double; var z: Double
    var pos: Vec3 { Vec3(x: x, y: y, z: z) } }
struct Bond3D { var a: Int; var b: Int; var order: Int }
struct MoleculeModel: Identifiable {
    var id: String; var name: String; var formula: String; var category: String
    var geometry: String; var angle: String; var hybrid: String; var note: String
    var isCrystal: Bool; var atoms: [Atom3D]; var bonds: [Bond3D]
}

/// CPK 配色 + 共价半径（示意）+ 中文名/电负性（点选原子读数用）
enum ElementStyle {
    static let table: [String: (hex: UInt32, radius: Double, cn: String, en: String)] = [
        "H": (0xF8FAFC, 0.34, "氢", "2.20"), "C": (0x334155, 0.55, "碳", "2.55"),
        "N": (0x2563EB, 0.53, "氮", "3.04"), "O": (0xDC2626, 0.53, "氧", "3.44"),
        "F": (0x4ADE80, 0.50, "氟", "3.98"), "Cl": (0x22C55E, 0.68, "氯", "3.16"),
        "S": (0xFACC15, 0.70, "硫", "2.58"), "P": (0xF97316, 0.72, "磷", "2.19"),
        "B": (0xF9A8D4, 0.60, "硼", "2.04"), "Si": (0xD6B48C, 0.78, "硅", "1.90"),
        "Na": (0xA855F7, 0.82, "钠", "0.93"), "Cs": (0x7C3AED, 1.05, "铯", "0.79"),
        "Ca": (0x65A30D, 0.90, "钙", "1.00"), "Zn": (0x94A3B8, 0.78, "锌", "1.65"),
        "Cu": (0xD97706, 0.80, "铜", "1.90"), "Fe": (0xB45309, 0.82, "铁", "1.83"),
        "Mg": (0x34D399, 0.86, "镁", "1.31"),
    ]
    static func hex(_ el: String) -> UInt32 { table[el]?.hex ?? 0x94A3B8 }
    static func radius(_ el: String) -> Double { table[el]?.radius ?? 0.55 }
    static func cn(_ el: String) -> String { table[el]?.cn ?? el }
    static func en(_ el: String) -> String { table[el]?.en ?? "—" }
}

struct MoleculeLabView: View {
    @State private var category = "全部"
    @State private var query = ""
    private var categories: [String] {
        ["全部"] + Array(Set(MoleculeCatalog.all.map(\.category))).sorted()
    }
    private var filtered: [MoleculeModel] {
        MoleculeCatalog.all.filter {
            (category == "全部" || $0.category == category)
                && (query.isEmpty || $0.name.contains(query) || $0.formula.contains(query))
        }
    }
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("分子 / 晶体 3D 模型库").font(.title3.bold()).foregroundStyle(.white)
                    Text("\(MoleculeCatalog.all.count) 个高中重要模型 · 拖动旋转 · 双指缩放 · 球棍 / 空间填充切换 · 点选原子看电负性")
                        .font(.footnote).foregroundStyle(.white.opacity(0.88))
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                CapsuleSearchField(placeholder: "搜模型，如 苯 / NaCl / 金刚石", text: $query)
                ChipRow(options: categories, selection: $category)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { index, m in
                        NavigationLink { MoleculeDetailView(model: m) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                MoleculeCanvas(model: m, mode: .ballStick, yaw: 0.7, pitch: 0.45,
                                               zoom: 1, autoAngle: 0, showLabels: false,
                                               showBonds: true, selected: nil)
                                    .frame(height: 118)
                                    .background(Theme.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                Text(m.formula).font(.headline).foregroundStyle(Theme.teal)
                                Text(m.name).font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary).lineLimit(1)
                                HStack(spacing: 6) {
                                    TagChip(text: m.category)
                                    TagChip(text: m.geometry, tint: Color.blue)
                                }
                            }
                            .chemCard(padding: 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle(scale: 0.95))
                        .staggered(index)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .navigationTitle("分子晶体 3D")
        .navigationBarTitleDisplayMode(.inline)
    }
}

enum MoleculeRenderMode: String, CaseIterable { case ballStick = "球棍模型", spaceFill = "空间填充", stick = "棍状模型" }

struct MoleculeDetailView: View {
    var model: MoleculeModel
    @State private var mode: MoleculeRenderMode = .ballStick
    @State private var yaw = 0.7; @State private var pitch = 0.45
    @State private var dragYaw = 0.7; @State private var dragPitch = 0.45
    @State private var zoom = 1.0; @State private var baseZoom = 1.0
    @State private var autoRotate = true
    @State private var showLabels = true
    @State private var showBonds = true
    @State private var selected: Int? = nil

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !autoRotate)) { tl in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    ZStack(alignment: .topLeading) {
                        MoleculeCanvas(model: model, mode: mode,
                                       yaw: yaw + (autoRotate ? t * 0.45 : 0), pitch: pitch,
                                       zoom: zoom, autoAngle: 0, showLabels: showLabels,
                                       showBonds: showBonds, selected: selected)
                            .frame(height: 360)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(model.formula).font(.title2.bold()).foregroundStyle(.white)
                            Text("\(model.name) · \(model.geometry)").font(.footnote.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))
                        }.padding(16)
                        VStack {
                            Spacer()
                            HStack {
                                Label("拖动旋转 · 双指缩放 · 点原子查看", systemImage: "rotate.3d")
                                    .font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                                Spacer()
                                Text("\(model.atoms.count) 原子 · \(model.bonds.count) 键")
                                    .font(.caption2.weight(.bold)).foregroundStyle(Theme.mint)
                            }.padding(14)
                        }
                    }
                    .background(
                        LinearGradient(colors: [Color(red: 0.01, green: 0.10, blue: 0.13),
                                                Color(red: 0.02, green: 0.22, blue: 0.24)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Theme.teal.opacity(0.35), lineWidth: 1))
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 2)
                        .onChanged { v in
                            autoRotate = false
                            yaw = dragYaw + Double(v.translation.width) * 0.012
                            pitch = min(max(dragPitch + Double(v.translation.height) * 0.010, -1.35), 1.35)
                        }
                        .onEnded { _ in dragYaw = yaw; dragPitch = pitch })
                    .simultaneousGesture(MagnificationGesture()
                        .onChanged { v in zoom = min(max(baseZoom * Double(v), 0.45), 3.2) }
                        .onEnded { _ in baseZoom = zoom })
                    .onTapGesture { location in pickAtom(at: location) }
                }
                Picker("显示模式", selection: $mode) {
                    ForEach(MoleculeRenderMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: mode)

                VStack(spacing: 12) {
                    HStack {
                        Label("缩放", systemImage: "magnifyingglass").font(.subheadline.weight(.semibold))
                        Slider(value: $zoom, in: 0.45...3.2).tint(Theme.teal)
                            .onChange(of: zoom) { _, v in baseZoom = v }
                        Text(String(format: "%.1f×", zoom)).font(.caption.monospacedDigit())
                            .frame(width: 42, alignment: .trailing)
                    }
                    HStack(spacing: 10) {
                        toggleChip("自动旋转", "arrow.triangle.2.circlepath", $autoRotate)
                        toggleChip("元素标注", "textformat", $showLabels)
                        toggleChip("显示化学键", "link", $showBonds)
                        Button {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                                yaw = 0.7; dragYaw = 0.7; pitch = 0.45; dragPitch = 0.45
                                zoom = 1; baseZoom = 1; selected = nil
                            }
                        } label: {
                            Label("复位视角", systemImage: "scope").font(.caption.weight(.bold))
                                .padding(.horizontal, 12).frame(minHeight: 44)
                                .background(Theme.card, in: Capsule())
                                .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
                        }.buttonStyle(PressableStyle(scale: 0.92))
                    }
                }.chemCard()

                if let s = selected, model.atoms.indices.contains(s) {
                    let a = model.atoms[s]
                    HStack(spacing: 14) {
                        Circle().fill(hexColor(ElementStyle.hex(a.el)))
                            .frame(width: 46, height: 46)
                            .overlay(Text(a.el).font(.headline.bold())
                                .foregroundStyle(a.el == "H" || a.el == "S" ? Color.black : Color.white))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(ElementStyle.cn(a.el))（\(a.el)）· 第 \(s + 1) 号原子")
                                .font(.headline)
                            Text("电负性 \(ElementStyle.en(a.el)) · 成键数 \(model.bonds.filter { $0.a == s || $0.b == s }.count) · 坐标 (\(fmt(a.x)), \(fmt(a.y)), \(fmt(a.z)))")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }.chemCard()
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                VStack(alignment: .leading, spacing: 10) {
                    Label("结构要点（高考）", systemImage: "target")
                        .font(.headline).foregroundStyle(Theme.teal)
                    readoutRow("空间构型", model.geometry)
                    readoutRow("键角 / 配位", model.angle)
                    readoutRow("杂化方式", model.hybrid)
                    readoutRow("模型类别", model.category + (model.isCrystal ? " · 显示晶胞棱边" : ""))
                    Text(model.note).font(.body).lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("图例：球面高光示光照方向；双键/三键以平行双线/三线表示；空间填充按范德华半径示意原子真实占位。")
                        .font(.footnote).foregroundStyle(.secondary)
                }.chemCard()
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.82), value: selected)
        }
        .pageBackground()
        .navigationTitle(model.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func fmt(_ v: Double) -> String { String(format: "%.2f", v) }
    private func readoutRow(_ k: String, _ v: String) -> some View {
        HStack { Text(k).font(.subheadline).foregroundStyle(.secondary)
            Spacer(); Text(v).font(.subheadline.weight(.bold)) }
    }
    private func toggleChip(_ title: String, _ icon: String, _ binding: Binding<Bool>) -> some View {
        Button {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.7)) { binding.wrappedValue.toggle() }
        } label: {
            Label(title, systemImage: icon).font(.caption.weight(.bold))
                .foregroundStyle(binding.wrappedValue ? Color.white : Color.primary)
                .padding(.horizontal, 10).frame(minHeight: 44)
                .background(binding.wrappedValue ? AnyShapeStyle(Theme.heroGradient) : AnyShapeStyle(Theme.card),
                            in: Capsule())
                .overlay(Capsule().stroke(Theme.cardStroke, lineWidth: 1))
        }.buttonStyle(PressableStyle(scale: 0.92))
    }
    /// 点选：把当前投影下最近的原子选中（与画布同投影参数，近似画布尺寸 360 高）
    private func pickAtom(at location: CGPoint) {
        // 画布宽度未知时以点选位置为中心做相对匹配：用固定参考尺寸投影再缩放比对
        let size = CGSize(width: 360, height: 360)
        let proj = MoleculeCanvas.projector(model: model, size: size, yaw: yaw, pitch: pitch, zoom: zoom)
        var best: (Int, Double)? = nil
        for (i, a) in model.atoms.enumerated() {
            let p = proj.project(a.pos).point
            let d = hypot(Double(p.x - location.x), Double(p.y - location.y))
            if best == nil || d < best!.1 { best = (i, d) }
        }
        if let b = best, b.1 < 90 { withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selected = b.0 } }
    }
}

struct MoleculeCanvas: View {
    var model: MoleculeModel; var mode: MoleculeRenderMode
    var yaw: Double; var pitch: Double; var zoom: Double; var autoAngle: Double
    var showLabels: Bool; var showBonds: Bool; var selected: Int?

    static func projector(model: MoleculeModel, size: CGSize, yaw: Double, pitch: Double, zoom: Double) -> Projector {
        let extent = max(model.atoms.map { max(abs($0.x), abs($0.y), abs($0.z)) }.max() ?? 1, 0.6)
        let scale = Double(min(size.width, size.height)) * 0.36 / extent * zoom
        return Projector(yaw: yaw, pitch: pitch, scale: scale,
                         center: CGPoint(x: size.width / 2, y: size.height / 2))
    }

    var body: some View {
        Canvas { ctx, size in
            let proj = Self.projector(model: model, size: size, yaw: yaw, pitch: pitch, zoom: zoom)
            // 地面投影椭圆 + 网格（空间感）
            let groundY = size.height * 0.88
            ctx.fill(Path(ellipseIn: CGRect(x: size.width * 0.18, y: groundY - 14,
                                            width: size.width * 0.64, height: 28)),
                     with: .color(.black.opacity(0.35)))
            for i in 0...6 {
                let x = size.width * (0.14 + 0.12 * Double(i))
                var p = Path(); p.move(to: CGPoint(x: x, y: groundY - 16)); p.addLine(to: CGPoint(x: x - 18, y: groundY + 16))
                ctx.stroke(p, with: .color(Theme.teal.opacity(0.13)), lineWidth: 1)
            }
            // 晶胞棱边
            if model.isCrystal {
                let e = 1.08
                let corners = [Vec3(x:-e,y:-e,z:-e),Vec3(x:e,y:-e,z:-e),Vec3(x:e,y:e,z:-e),Vec3(x:-e,y:e,z:-e),
                               Vec3(x:-e,y:-e,z:e),Vec3(x:e,y:-e,z:e),Vec3(x:e,y:e,z:e),Vec3(x:-e,y:e,z:e)]
                let edges = [(0,1),(1,2),(2,3),(3,0),(4,5),(5,6),(6,7),(7,4),(0,4),(1,5),(2,6),(3,7)]
                for (a, b) in edges {
                    var p = Path()
                    p.move(to: proj.project(corners[a]).point)
                    p.addLine(to: proj.project(corners[b]).point)
                    ctx.stroke(p, with: .color(Theme.mint.opacity(0.55)),
                               style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                }
            }
            let projected = model.atoms.map { proj.project($0.pos) }
            // 化学键（按深度排序，双/三键平行偏移，圆柱高光）
            if showBonds && mode != .spaceFill {
                let sortedBonds = model.bonds.sorted {
                    (projected[$0.a].depth + projected[$0.b].depth) < (projected[$1.a].depth + projected[$1.b].depth)
                }
                for bond in sortedBonds {
                    let pa = projected[bond.a].point, pb = projected[bond.b].point
                    let dx = pb.x - pa.x, dy = pb.y - pa.y
                    let len = max(hypot(dx, dy), 1)
                    let nx = -dy / len, ny = dx / len
                    let offsets: [Double] = bond.order == 1 ? [0] : (bond.order == 2 ? [-3.2, 3.2] : [-4.4, 0, 4.4])
                    for off in offsets {
                        var p = Path()
                        p.move(to: CGPoint(x: pa.x + nx * off, y: pa.y + ny * off))
                        p.addLine(to: CGPoint(x: pb.x + nx * off, y: pb.y + ny * off))
                        ctx.stroke(p, with: .color(Color(white: 0.82).opacity(0.92)),
                                   style: StrokeStyle(lineWidth: mode == .stick ? 5 : 4.2, lineCap: .round))
                        var hi = Path()
                        hi.move(to: CGPoint(x: pa.x + nx * (off - 1.1), y: pa.y + ny * (off - 1.1)))
                        hi.addLine(to: CGPoint(x: pb.x + nx * (off - 1.1), y: pb.y + ny * (off - 1.1)))
                        ctx.stroke(hi, with: .color(.white.opacity(0.55)), lineWidth: 1.2)
                    }
                }
            }
            // 原子球（深度排序 + 径向高光 + 描边 + 选中光环）
            let order = model.atoms.indices.sorted { projected[$0].depth < projected[$1].depth }
            for i in order {
                let a = model.atoms[i]
                let base = ElementStyle.radius(a.el)
                let r: Double = mode == .spaceFill ? base * 34 * zoom
                    : (mode == .stick ? 7 * zoom : base * 21 * zoom)
                let c = projected[i].point
                let rect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
                let col = hexColor(ElementStyle.hex(a.el))
                ctx.fill(Path(ellipseIn: rect),
                         with: .radialGradient(Gradient(colors: [.white.opacity(0.95), col, col.opacity(0.55)]),
                                               center: CGPoint(x: c.x - r * 0.38, y: c.y - r * 0.42),
                                               startRadius: 1, endRadius: r * 1.55))
                ctx.stroke(Path(ellipseIn: rect), with: .color(.black.opacity(0.35)), lineWidth: 0.8)
                if selected == i {
                    ctx.stroke(Path(ellipseIn: rect.insetBy(dx: -6, dy: -6)),
                               with: .color(Theme.amber), style: StrokeStyle(lineWidth: 2.4, dash: [6, 4]))
                }
                if showLabels && r > 11 {
                    let dark = ["H", "S", "F"].contains(a.el)
                    ctx.draw(Text(a.el).font(.system(size: min(15, r * 0.85), weight: .bold))
                                .foregroundStyle(dark ? Color.black : Color.white),
                             at: c, anchor: .center)
                }
            }
        }
    }
}


// 分子/晶体 3D 模型数据（原创坐标建模，键长为示意比例）
enum MoleculeCatalog {
    static let all: [MoleculeModel] = [
        MoleculeModel(id: "h2o", name: "水", formula: "H₂O", category: "分子", geometry: "V形（弯曲形）", angle: "104.5°", hybrid: "O: sp³", note: "两对孤电子对压缩键角，极性分子，分子间氢键使沸点反常高。", isCrystal: false, atoms: [Atom3D(el: "O", x: 0, y: 0.25, z: 0), Atom3D(el: "H", x: -0.78, y: -0.35, z: 0), Atom3D(el: "H", x: 0.78, y: -0.35, z: 0)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1)]),
        MoleculeModel(id: "nh3", name: "氨", formula: "NH₃", category: "分子", geometry: "三角锥形", angle: "107°", hybrid: "N: sp³", note: "一对孤电子对，极性分子，易溶于水并与水形成氢键。", isCrystal: false, atoms: [Atom3D(el: "N", x: 0, y: 0.45, z: 0), Atom3D(el: "H", x: -0.85, y: -0.35, z: 0.3), Atom3D(el: "H", x: 0.85, y: -0.35, z: 0.3), Atom3D(el: "H", x: 0, y: -0.35, z: -0.85)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1)]),
        MoleculeModel(id: "ch4", name: "甲烷", formula: "CH₄", category: "分子", geometry: "正四面体", angle: "109°28′", hybrid: "C: sp³", note: "非极性分子，键角为四面体角。", isCrystal: false, atoms: [Atom3D(el: "C", x: 0, y: 0, z: 0), Atom3D(el: "H", x: 0.606, y: 0.606, z: 0.606), Atom3D(el: "H", x: 0.606, y: -0.606, z: -0.606), Atom3D(el: "H", x: -0.606, y: 0.606, z: -0.606), Atom3D(el: "H", x: -0.606, y: -0.606, z: 0.606)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1)]),
        MoleculeModel(id: "co2", name: "二氧化碳", formula: "CO₂", category: "分子", geometry: "直线形", angle: "180°", hybrid: "C: sp", note: "含两个碳氧双键，分子非极性但键有极性。", isCrystal: false, atoms: [Atom3D(el: "O", x: -1.15, y: 0, z: 0), Atom3D(el: "C", x: 0, y: 0, z: 0), Atom3D(el: "O", x: 1.15, y: 0, z: 0)], bonds: [Bond3D(a: 0, b: 1, order: 2), Bond3D(a: 1, b: 2, order: 2)]),
        MoleculeModel(id: "so2", name: "二氧化硫", formula: "SO₂", category: "分子", geometry: "V形", angle: "约119°", hybrid: "S: sp²", note: "一对孤电子对，极性分子，漂白与还原性是高考重点。", isCrystal: false, atoms: [Atom3D(el: "S", x: 0, y: 0.3, z: 0), Atom3D(el: "O", x: -0.95, y: -0.4, z: 0), Atom3D(el: "O", x: 0.95, y: -0.4, z: 0)], bonds: [Bond3D(a: 0, b: 1, order: 2), Bond3D(a: 0, b: 2, order: 2)]),
        MoleculeModel(id: "bf3", name: "三氟化硼", formula: "BF₃", category: "分子", geometry: "平面三角形", angle: "120°", hybrid: "B: sp²", note: "缺电子分子，非极性。", isCrystal: false, atoms: [Atom3D(el: "B", x: 0, y: 0, z: 0), Atom3D(el: "F", x: 0.0, y: 1.0, z: 0), Atom3D(el: "F", x: -0.866, y: -0.5, z: 0), Atom3D(el: "F", x: 0.866, y: -0.5, z: 0)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1)]),
        MoleculeModel(id: "pcl5", name: "五氯化磷", formula: "PCl₅", category: "分子", geometry: "三角双锥", angle: "120° / 90°", hybrid: "P: sp³d", note: "轴向与赤道键不等同。", isCrystal: false, atoms: [Atom3D(el: "P", x: 0, y: 0, z: 0), Atom3D(el: "Cl", x: 0, y: 1.15, z: 0), Atom3D(el: "Cl", x: 0, y: -1.15, z: 0), Atom3D(el: "Cl", x: 1.0, y: 0, z: 0.0), Atom3D(el: "Cl", x: -0.5, y: 0, z: 0.866), Atom3D(el: "Cl", x: -0.5, y: 0, z: -0.866)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1), Bond3D(a: 0, b: 5, order: 1)]),
        MoleculeModel(id: "sf6", name: "六氟化硫", formula: "SF₆", category: "分子", geometry: "正八面体", angle: "90° / 180°", hybrid: "S: sp³d²", note: "高度对称、化学性质稳定。", isCrystal: false, atoms: [Atom3D(el: "S", x: 0, y: 0, z: 0), Atom3D(el: "F", x: 1.05, y: 0, z: 0), Atom3D(el: "F", x: -1.05, y: 0, z: 0), Atom3D(el: "F", x: 0, y: 1.05, z: 0), Atom3D(el: "F", x: 0, y: -1.05, z: 0), Atom3D(el: "F", x: 0, y: 0, z: 1.05), Atom3D(el: "F", x: 0, y: 0, z: -1.05)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1), Bond3D(a: 0, b: 5, order: 1), Bond3D(a: 0, b: 6, order: 1)]),
        MoleculeModel(id: "hcl", name: "氯化氢", formula: "HCl", category: "分子", geometry: "直线形", angle: "—", hybrid: "—", note: "极性共价键，水溶液为强酸。", isCrystal: false, atoms: [Atom3D(el: "H", x: -0.55, y: 0, z: 0), Atom3D(el: "Cl", x: 0.55, y: 0, z: 0)], bonds: [Bond3D(a: 0, b: 1, order: 1)]),
        MoleculeModel(id: "h2s", name: "硫化氢", formula: "H₂S", category: "分子", geometry: "V形", angle: "约92°", hybrid: "S: sp³（近似）", note: "弱酸，键角小于水。", isCrystal: false, atoms: [Atom3D(el: "S", x: 0, y: 0.3, z: 0), Atom3D(el: "H", x: -0.8, y: -0.4, z: 0), Atom3D(el: "H", x: 0.8, y: -0.4, z: 0)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1)]),
        MoleculeModel(id: "c2h4", name: "乙烯", formula: "C₂H₄", category: "有机分子", geometry: "平面形", angle: "约120°", hybrid: "C: sp²", note: "碳碳双键含一个σ键和一个π键，可加成、聚合。", isCrystal: false, atoms: [Atom3D(el: "C", x: -0.55, y: 0, z: 0), Atom3D(el: "C", x: 0.55, y: 0, z: 0), Atom3D(el: "H", x: -1.15, y: 0.75, z: 0), Atom3D(el: "H", x: -1.15, y: -0.75, z: 0), Atom3D(el: "H", x: 1.15, y: 0.75, z: 0), Atom3D(el: "H", x: 1.15, y: -0.75, z: 0)], bonds: [Bond3D(a: 0, b: 1, order: 2), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 1, b: 4, order: 1), Bond3D(a: 1, b: 5, order: 1)]),
        MoleculeModel(id: "c2h2", name: "乙炔", formula: "C₂H₂", category: "有机分子", geometry: "直线形", angle: "180°", hybrid: "C: sp", note: "碳碳三键，酸性弱于水但可与银氨溶液反应。", isCrystal: false, atoms: [Atom3D(el: "H", x: -1.45, y: 0, z: 0), Atom3D(el: "C", x: -0.55, y: 0, z: 0), Atom3D(el: "C", x: 0.55, y: 0, z: 0), Atom3D(el: "H", x: 1.45, y: 0, z: 0)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 1, b: 2, order: 3), Bond3D(a: 2, b: 3, order: 1)]),
        MoleculeModel(id: "benzene", name: "苯", formula: "C₆H₆", category: "有机分子", geometry: "平面正六边形", angle: "120°", hybrid: "C: sp²", note: "大π键，键长均等，易取代、难加成。", isCrystal: false, atoms: [Atom3D(el: "C", x: 0.95, y: 0.0, z: 0), Atom3D(el: "C", x: 0.475, y: 0.823, z: 0), Atom3D(el: "C", x: -0.475, y: 0.823, z: 0), Atom3D(el: "C", x: -0.95, y: 0.0, z: 0), Atom3D(el: "C", x: -0.475, y: -0.823, z: 0), Atom3D(el: "C", x: 0.475, y: -0.823, z: 0), Atom3D(el: "H", x: 1.55, y: 0.0, z: 0), Atom3D(el: "H", x: 0.775, y: 1.342, z: 0), Atom3D(el: "H", x: -0.775, y: 1.342, z: 0), Atom3D(el: "H", x: -1.55, y: 0.0, z: 0), Atom3D(el: "H", x: -0.775, y: -1.342, z: 0), Atom3D(el: "H", x: 0.775, y: -1.342, z: 0)], bonds: [Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 0, b: 1, order: 2), Bond3D(a: 1, b: 7, order: 1), Bond3D(a: 1, b: 2, order: 1), Bond3D(a: 2, b: 8, order: 1), Bond3D(a: 2, b: 3, order: 2), Bond3D(a: 3, b: 9, order: 1), Bond3D(a: 3, b: 4, order: 1), Bond3D(a: 4, b: 10, order: 1), Bond3D(a: 4, b: 5, order: 2), Bond3D(a: 5, b: 11, order: 1), Bond3D(a: 5, b: 0, order: 1)]),
        MoleculeModel(id: "ethanol", name: "乙醇", formula: "C₂H₅OH", category: "有机分子", geometry: "链状（羟基）", angle: "约109°", hybrid: "C: sp³", note: "羟基决定与钠反应、催化氧化、酯化等性质。", isCrystal: false, atoms: [Atom3D(el: "C", x: -1.25, y: -0.35, z: 0), Atom3D(el: "C", x: -0.15, y: 0.35, z: 0), Atom3D(el: "O", x: 0.95, y: -0.25, z: 0), Atom3D(el: "H", x: 1.55, y: 0.35, z: 0), Atom3D(el: "H", x: -1.75, y: 0.45, z: 0.35), Atom3D(el: "H", x: -1.75, y: -0.85, z: -0.4), Atom3D(el: "H", x: -1.15, y: -0.35, z: 0.9), Atom3D(el: "H", x: -0.15, y: 0.95, z: 0.65), Atom3D(el: "H", x: -0.15, y: 0.75, z: -0.75)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 1, b: 2, order: 1), Bond3D(a: 2, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1), Bond3D(a: 0, b: 5, order: 1), Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 1, b: 7, order: 1), Bond3D(a: 1, b: 8, order: 1)]),
        MoleculeModel(id: "acetic", name: "乙酸", formula: "CH₃COOH", category: "有机分子", geometry: "平面羧基", angle: "约120°", hybrid: "羧基C: sp²", note: "羧基显酸性，可酯化；二聚时形成氢键。", isCrystal: false, atoms: [Atom3D(el: "C", x: -1.15, y: 0, z: 0), Atom3D(el: "C", x: 0, y: 0.25, z: 0), Atom3D(el: "O", x: 0.75, y: 0.95, z: 0), Atom3D(el: "O", x: 0.75, y: -0.55, z: 0), Atom3D(el: "H", x: 1.45, y: -0.75, z: 0), Atom3D(el: "H", x: -1.55, y: 0.8, z: 0.3), Atom3D(el: "H", x: -1.55, y: -0.65, z: -0.45), Atom3D(el: "H", x: -1.35, y: 0.05, z: 0.9)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 1, b: 2, order: 2), Bond3D(a: 1, b: 3, order: 1), Bond3D(a: 3, b: 4, order: 1), Bond3D(a: 0, b: 5, order: 1), Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 0, b: 7, order: 1)]),
        MoleculeModel(id: "glucose", name: "葡萄糖（吡喃环式）", formula: "C₆H₁₂O₆", category: "有机分子", geometry: "六元环（椅式近似）", angle: "约109°", hybrid: "C: sp³", note: "多羟基醛的环式结构；模型省略碳上氢以便看清骨架。", isCrystal: false, atoms: [Atom3D(el: "C", x: 1.0, y: 0, z: 0.25), Atom3D(el: "C", x: 0.5, y: 0.85, z: -0.25), Atom3D(el: "C", x: -0.5, y: 0.85, z: 0.25), Atom3D(el: "C", x: -1.0, y: 0, z: -0.25), Atom3D(el: "C", x: -0.5, y: -0.85, z: 0.25), Atom3D(el: "O", x: 0.5, y: -0.85, z: -0.25), Atom3D(el: "O", x: 1.75, y: 0.45, z: 0.7), Atom3D(el: "H", x: 2.065, y: 0.531, z: 1.05), Atom3D(el: "O", x: 0.75, y: 1.6, z: -0.7), Atom3D(el: "H", x: 0.885, y: 1.888, z: -0.35), Atom3D(el: "O", x: -0.75, y: 1.6, z: 0.7), Atom3D(el: "H", x: -0.885, y: 1.888, z: 1.05), Atom3D(el: "O", x: -1.75, y: -0.45, z: -0.7), Atom3D(el: "H", x: -2.065, y: -0.531, z: -0.35), Atom3D(el: "C", x: -0.85, y: -1.65, z: 0.75), Atom3D(el: "O", x: -1.65, y: -2.15, z: 0.35), Atom3D(el: "H", x: -2.2, y: -2.5, z: 0.7)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 1, b: 2, order: 1), Bond3D(a: 2, b: 3, order: 1), Bond3D(a: 3, b: 4, order: 1), Bond3D(a: 4, b: 5, order: 1), Bond3D(a: 5, b: 0, order: 1), Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 6, b: 7, order: 1), Bond3D(a: 1, b: 8, order: 1), Bond3D(a: 8, b: 9, order: 1), Bond3D(a: 2, b: 10, order: 1), Bond3D(a: 10, b: 11, order: 1), Bond3D(a: 3, b: 12, order: 1), Bond3D(a: 12, b: 13, order: 1), Bond3D(a: 4, b: 14, order: 1), Bond3D(a: 14, b: 15, order: 1), Bond3D(a: 15, b: 16, order: 1)]),
        MoleculeModel(id: "nh4", name: "铵根离子", formula: "NH₄⁺", category: "离子", geometry: "正四面体", angle: "109°28′", hybrid: "N: sp³", note: "含配位键，与甲烷等电子。", isCrystal: false, atoms: [Atom3D(el: "N", x: 0, y: 0, z: 0), Atom3D(el: "H", x: 0.548, y: 0.548, z: 0.548), Atom3D(el: "H", x: 0.548, y: -0.548, z: -0.548), Atom3D(el: "H", x: -0.548, y: 0.548, z: -0.548), Atom3D(el: "H", x: -0.548, y: -0.548, z: 0.548)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1)]),
        MoleculeModel(id: "so4", name: "硫酸根离子", formula: "SO₄²⁻", category: "离子", geometry: "正四面体", angle: "109°28′", hybrid: "S: sp³", note: "四条硫氧键等同。", isCrystal: false, atoms: [Atom3D(el: "S", x: 0, y: 0, z: 0), Atom3D(el: "O", x: 0.606, y: 0.606, z: 0.606), Atom3D(el: "O", x: 0.606, y: -0.606, z: -0.606), Atom3D(el: "O", x: -0.606, y: 0.606, z: -0.606), Atom3D(el: "O", x: -0.606, y: -0.606, z: 0.606)], bonds: [Bond3D(a: 0, b: 1, order: 2), Bond3D(a: 0, b: 2, order: 2), Bond3D(a: 0, b: 3, order: 2), Bond3D(a: 0, b: 4, order: 2)]),
        MoleculeModel(id: "nacl", name: "氯化钠晶体", formula: "NaCl", category: "离子晶体", geometry: "面心立方晶胞", angle: "配位数 6:6", hybrid: "—", note: "Na⁺与Cl⁻交替排列，每个离子周围6个异性离子；晶胞中Na⁺、Cl⁻各4个。", isCrystal: true, atoms: [Atom3D(el: "Cl", x: -1, y: -1, z: -1), Atom3D(el: "Cl", x: -1, y: -1, z: 1), Atom3D(el: "Cl", x: -1, y: 1, z: -1), Atom3D(el: "Cl", x: -1, y: 1, z: 1), Atom3D(el: "Cl", x: 1, y: -1, z: -1), Atom3D(el: "Cl", x: 1, y: -1, z: 1), Atom3D(el: "Cl", x: 1, y: 1, z: -1), Atom3D(el: "Cl", x: 1, y: 1, z: 1), Atom3D(el: "Na", x: 0, y: 0, z: 1), Atom3D(el: "Na", x: 0, y: 0, z: -1), Atom3D(el: "Na", x: 0, y: 1, z: 0), Atom3D(el: "Na", x: 0, y: -1, z: 0), Atom3D(el: "Na", x: 1, y: 0, z: 0), Atom3D(el: "Na", x: -1, y: 0, z: 0), Atom3D(el: "Cl", x: 0, y: 0, z: 0)], bonds: [Bond3D(a: 8, b: 14, order: 1), Bond3D(a: 9, b: 14, order: 1), Bond3D(a: 10, b: 14, order: 1), Bond3D(a: 11, b: 14, order: 1), Bond3D(a: 12, b: 14, order: 1), Bond3D(a: 13, b: 14, order: 1)]),
        MoleculeModel(id: "cscl", name: "氯化铯晶体", formula: "CsCl", category: "离子晶体", geometry: "简单立方型晶胞", angle: "配位数 8:8", hybrid: "—", note: "Cs⁺位于立方体中心，8个Cl⁻位于顶角。", isCrystal: true, atoms: [Atom3D(el: "Cs", x: 0, y: 0, z: 0), Atom3D(el: "Cl", x: -1, y: -1, z: -1), Atom3D(el: "Cl", x: -1, y: -1, z: 1), Atom3D(el: "Cl", x: -1, y: 1, z: -1), Atom3D(el: "Cl", x: -1, y: 1, z: 1), Atom3D(el: "Cl", x: 1, y: -1, z: -1), Atom3D(el: "Cl", x: 1, y: -1, z: 1), Atom3D(el: "Cl", x: 1, y: 1, z: -1), Atom3D(el: "Cl", x: 1, y: 1, z: 1)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1), Bond3D(a: 0, b: 5, order: 1), Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 0, b: 7, order: 1), Bond3D(a: 0, b: 8, order: 1)]),
        MoleculeModel(id: "caf2", name: "氟化钙（萤石）", formula: "CaF₂", category: "离子晶体", geometry: "萤石型晶胞", angle: "Ca²⁺配位8，F⁻配位4", hybrid: "—", note: "Ca²⁺作面心立方排列，F⁻填充全部四面体空隙。", isCrystal: true, atoms: [Atom3D(el: "Ca", x: -1, y: -1, z: -1), Atom3D(el: "Ca", x: -1, y: -1, z: 1), Atom3D(el: "Ca", x: -1, y: 1, z: -1), Atom3D(el: "Ca", x: -1, y: 1, z: 1), Atom3D(el: "Ca", x: 1, y: -1, z: -1), Atom3D(el: "Ca", x: 1, y: -1, z: 1), Atom3D(el: "Ca", x: 1, y: 1, z: -1), Atom3D(el: "Ca", x: 1, y: 1, z: 1), Atom3D(el: "Ca", x: 0, y: 0, z: 1), Atom3D(el: "Ca", x: 0, y: 0, z: -1), Atom3D(el: "Ca", x: 0, y: 1, z: 0), Atom3D(el: "Ca", x: 0, y: -1, z: 0), Atom3D(el: "Ca", x: 1, y: 0, z: 0), Atom3D(el: "Ca", x: -1, y: 0, z: 0), Atom3D(el: "F", x: -0.5, y: -0.5, z: -0.5), Atom3D(el: "F", x: -0.5, y: -0.5, z: 0.5), Atom3D(el: "F", x: -0.5, y: 0.5, z: -0.5), Atom3D(el: "F", x: -0.5, y: 0.5, z: 0.5), Atom3D(el: "F", x: 0.5, y: -0.5, z: -0.5), Atom3D(el: "F", x: 0.5, y: -0.5, z: 0.5), Atom3D(el: "F", x: 0.5, y: 0.5, z: -0.5), Atom3D(el: "F", x: 0.5, y: 0.5, z: 0.5)], bonds: [Bond3D(a: 0, b: 14, order: 1), Bond3D(a: 1, b: 15, order: 1), Bond3D(a: 2, b: 16, order: 1), Bond3D(a: 3, b: 17, order: 1), Bond3D(a: 4, b: 18, order: 1), Bond3D(a: 5, b: 19, order: 1), Bond3D(a: 6, b: 20, order: 1), Bond3D(a: 7, b: 21, order: 1), Bond3D(a: 8, b: 15, order: 1), Bond3D(a: 8, b: 17, order: 1), Bond3D(a: 8, b: 19, order: 1), Bond3D(a: 8, b: 21, order: 1), Bond3D(a: 9, b: 14, order: 1), Bond3D(a: 9, b: 16, order: 1), Bond3D(a: 9, b: 18, order: 1), Bond3D(a: 9, b: 20, order: 1), Bond3D(a: 10, b: 16, order: 1), Bond3D(a: 10, b: 17, order: 1), Bond3D(a: 10, b: 20, order: 1), Bond3D(a: 10, b: 21, order: 1), Bond3D(a: 11, b: 14, order: 1), Bond3D(a: 11, b: 15, order: 1), Bond3D(a: 11, b: 18, order: 1), Bond3D(a: 11, b: 19, order: 1), Bond3D(a: 12, b: 18, order: 1), Bond3D(a: 12, b: 19, order: 1), Bond3D(a: 12, b: 20, order: 1), Bond3D(a: 12, b: 21, order: 1), Bond3D(a: 13, b: 14, order: 1), Bond3D(a: 13, b: 15, order: 1), Bond3D(a: 13, b: 16, order: 1), Bond3D(a: 13, b: 17, order: 1)]),
        MoleculeModel(id: "zns", name: "硫化锌（闪锌矿）", formula: "ZnS", category: "离子/共价晶体", geometry: "闪锌矿型晶胞", angle: "配位数 4:4", hybrid: "Zn/S: sp³", note: "与金刚石结构相似，Zn²⁺填充一半四面体空隙。", isCrystal: true, atoms: [Atom3D(el: "S", x: -1, y: -1, z: -1), Atom3D(el: "S", x: -1, y: -1, z: 1), Atom3D(el: "S", x: -1, y: 1, z: -1), Atom3D(el: "S", x: -1, y: 1, z: 1), Atom3D(el: "S", x: 1, y: -1, z: -1), Atom3D(el: "S", x: 1, y: -1, z: 1), Atom3D(el: "S", x: 1, y: 1, z: -1), Atom3D(el: "S", x: 1, y: 1, z: 1), Atom3D(el: "S", x: 0, y: 0, z: 1), Atom3D(el: "S", x: 0, y: 0, z: -1), Atom3D(el: "S", x: 0, y: 1, z: 0), Atom3D(el: "S", x: 0, y: -1, z: 0), Atom3D(el: "S", x: 1, y: 0, z: 0), Atom3D(el: "S", x: -1, y: 0, z: 0), Atom3D(el: "Zn", x: -0.5, y: -0.5, z: -0.5), Atom3D(el: "Zn", x: 0.5, y: 0.5, z: -0.5), Atom3D(el: "Zn", x: 0.5, y: -0.5, z: 0.5), Atom3D(el: "Zn", x: -0.5, y: 0.5, z: 0.5)], bonds: [Bond3D(a: 0, b: 14, order: 1), Bond3D(a: 3, b: 17, order: 1), Bond3D(a: 5, b: 16, order: 1), Bond3D(a: 6, b: 15, order: 1), Bond3D(a: 8, b: 16, order: 1), Bond3D(a: 8, b: 17, order: 1), Bond3D(a: 9, b: 14, order: 1), Bond3D(a: 9, b: 15, order: 1), Bond3D(a: 10, b: 15, order: 1), Bond3D(a: 10, b: 17, order: 1), Bond3D(a: 11, b: 14, order: 1), Bond3D(a: 11, b: 16, order: 1), Bond3D(a: 12, b: 15, order: 1), Bond3D(a: 12, b: 16, order: 1), Bond3D(a: 13, b: 14, order: 1), Bond3D(a: 13, b: 17, order: 1)]),
        MoleculeModel(id: "diamond", name: "金刚石", formula: "C", category: "共价晶体", geometry: "四面体网络", angle: "109°28′", hybrid: "C: sp³", note: "每个碳与4个碳共价相连，三维网状，硬度大、不导电。", isCrystal: true, atoms: [Atom3D(el: "C", x: 0, y: 0, z: 0), Atom3D(el: "C", x: 0.75, y: 0.75, z: 0.75), Atom3D(el: "C", x: 0.75, y: -0.75, z: -0.75), Atom3D(el: "C", x: -0.75, y: 0.75, z: -0.75), Atom3D(el: "C", x: -0.75, y: -0.75, z: 0.75), Atom3D(el: "C", x: 1.3, y: 1.1, z: 0.4), Atom3D(el: "C", x: 1.3, y: 0.4, z: 1.1), Atom3D(el: "C", x: 1.3, y: 1.1, z: 1.1), Atom3D(el: "C", x: 1.3, y: -0.4, z: -1.1), Atom3D(el: "C", x: 1.3, y: -1.1, z: -0.4), Atom3D(el: "C", x: 1.3, y: -0.4, z: -0.4), Atom3D(el: "C", x: -1.3, y: 1.1, z: -1.1), Atom3D(el: "C", x: -1.3, y: 0.4, z: -0.4), Atom3D(el: "C", x: -1.3, y: 1.1, z: -0.4), Atom3D(el: "C", x: -1.3, y: -0.4, z: 0.4), Atom3D(el: "C", x: -1.3, y: -1.1, z: 1.1), Atom3D(el: "C", x: -1.3, y: -0.4, z: 1.1)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1), Bond3D(a: 1, b: 5, order: 1), Bond3D(a: 1, b: 6, order: 1), Bond3D(a: 1, b: 7, order: 1), Bond3D(a: 5, b: 8, order: 1), Bond3D(a: 5, b: 9, order: 1), Bond3D(a: 5, b: 10, order: 1), Bond3D(a: 9, b: 11, order: 1), Bond3D(a: 9, b: 12, order: 1), Bond3D(a: 9, b: 13, order: 1), Bond3D(a: 13, b: 14, order: 1), Bond3D(a: 13, b: 15, order: 1), Bond3D(a: 13, b: 16, order: 1)]),
        MoleculeModel(id: "graphite", name: "石墨（双层片段）", formula: "C", category: "混合晶体", geometry: "层状六边形", angle: "120°", hybrid: "C: sp²", note: "层内共价键与大π键，层间范德华力；导电、质软。", isCrystal: true, atoms: [Atom3D(el: "C", x: 1.15, y: 0.0, z: -0.55), Atom3D(el: "C", x: 0.575, y: 0.996, z: -0.55), Atom3D(el: "C", x: -0.575, y: 0.996, z: -0.55), Atom3D(el: "C", x: -1.15, y: 0.0, z: -0.55), Atom3D(el: "C", x: -0.575, y: -0.996, z: -0.55), Atom3D(el: "C", x: 0.575, y: -0.996, z: -0.55), Atom3D(el: "C", x: 0, y: 0, z: -0.55), Atom3D(el: "C", x: 1.6, y: 0.0, z: 0.55), Atom3D(el: "C", x: 1.025, y: 0.996, z: 0.55), Atom3D(el: "C", x: -0.125, y: 0.996, z: 0.55), Atom3D(el: "C", x: -0.7, y: 0.0, z: 0.55), Atom3D(el: "C", x: -0.125, y: -0.996, z: 0.55), Atom3D(el: "C", x: 1.025, y: -0.996, z: 0.55), Atom3D(el: "C", x: 0.45, y: 0, z: 0.55)], bonds: [Bond3D(a: 0, b: 1, order: 2), Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 1, b: 2, order: 1), Bond3D(a: 1, b: 6, order: 1), Bond3D(a: 2, b: 3, order: 2), Bond3D(a: 2, b: 6, order: 1), Bond3D(a: 3, b: 4, order: 1), Bond3D(a: 3, b: 6, order: 1), Bond3D(a: 4, b: 5, order: 2), Bond3D(a: 4, b: 6, order: 1), Bond3D(a: 5, b: 0, order: 1), Bond3D(a: 5, b: 6, order: 1), Bond3D(a: 7, b: 8, order: 2), Bond3D(a: 7, b: 13, order: 1), Bond3D(a: 8, b: 9, order: 1), Bond3D(a: 8, b: 13, order: 1), Bond3D(a: 9, b: 10, order: 2), Bond3D(a: 9, b: 13, order: 1), Bond3D(a: 10, b: 11, order: 1), Bond3D(a: 10, b: 13, order: 1), Bond3D(a: 11, b: 12, order: 2), Bond3D(a: 11, b: 13, order: 1), Bond3D(a: 12, b: 7, order: 1), Bond3D(a: 12, b: 13, order: 1)]),
        MoleculeModel(id: "sio2", name: "二氧化硅（网络片段）", formula: "SiO₂", category: "共价晶体", geometry: "硅氧四面体网络", angle: "109°28′", hybrid: "Si: sp³", note: "每个Si连4个O、每个O连2个Si，化学式由原子个数比得出。", isCrystal: true, atoms: [Atom3D(el: "Si", x: 0, y: 0, z: 0), Atom3D(el: "O", x: 0.548, y: 0.548, z: 0.548), Atom3D(el: "O", x: 0.548, y: -0.548, z: -0.548), Atom3D(el: "O", x: -0.548, y: 0.548, z: -0.548), Atom3D(el: "O", x: -0.548, y: -0.548, z: 0.548), Atom3D(el: "Si", x: 1.014, y: 1.014, z: 1.014), Atom3D(el: "Si", x: 1.014, y: -1.014, z: -1.014), Atom3D(el: "Si", x: -1.014, y: 1.014, z: -1.014), Atom3D(el: "Si", x: -1.014, y: -1.014, z: 1.014)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1), Bond3D(a: 1, b: 5, order: 1), Bond3D(a: 2, b: 6, order: 1), Bond3D(a: 3, b: 7, order: 1), Bond3D(a: 4, b: 8, order: 1)]),
        MoleculeModel(id: "ice", name: "冰（氢键网络片段）", formula: "H₂O(s)", category: "分子晶体", geometry: "四面体氢键网络", angle: "约109°", hybrid: "O: sp³", note: "氢键使冰中水分子排列疏松，密度小于液态水。", isCrystal: true, atoms: [Atom3D(el: "O", x: 1.15, y: 0.0, z: 0.35), Atom3D(el: "O", x: 0.575, y: 0.996, z: -0.35), Atom3D(el: "O", x: -0.575, y: 0.996, z: 0.35), Atom3D(el: "O", x: -1.15, y: 0.0, z: -0.35), Atom3D(el: "O", x: -0.575, y: -0.996, z: 0.35), Atom3D(el: "O", x: 0.575, y: -0.996, z: -0.35), Atom3D(el: "H", x: 0.793, y: 0.458, z: 0.0), Atom3D(el: "H", x: 1.75, y: 0.0, z: 0.8), Atom3D(el: "H", x: 0.0, y: 0.916, z: 0.0), Atom3D(el: "H", x: 0.875, y: 1.516, z: 0.1), Atom3D(el: "H", x: -0.793, y: 0.458, z: 0.0), Atom3D(el: "H", x: -0.875, y: 1.516, z: 0.8), Atom3D(el: "H", x: -0.793, y: -0.458, z: 0.0), Atom3D(el: "H", x: -1.75, y: 0.0, z: 0.1), Atom3D(el: "H", x: 0.0, y: -0.916, z: 0.0), Atom3D(el: "H", x: -0.875, y: -1.516, z: 0.8), Atom3D(el: "H", x: 0.793, y: -0.458, z: 0.0), Atom3D(el: "H", x: 0.875, y: -1.516, z: 0.1)], bonds: [Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 0, b: 7, order: 1), Bond3D(a: 1, b: 8, order: 1), Bond3D(a: 1, b: 9, order: 1), Bond3D(a: 2, b: 10, order: 1), Bond3D(a: 2, b: 11, order: 1), Bond3D(a: 3, b: 12, order: 1), Bond3D(a: 3, b: 13, order: 1), Bond3D(a: 4, b: 14, order: 1), Bond3D(a: 4, b: 15, order: 1), Bond3D(a: 5, b: 16, order: 1), Bond3D(a: 5, b: 17, order: 1)]),
        MoleculeModel(id: "cu", name: "铜晶体", formula: "Cu", category: "金属晶体", geometry: "面心立方（A1）", angle: "配位数12", hybrid: "—", note: "晶胞含4个Cu原子，堆积密度高、延展性好。", isCrystal: true, atoms: [Atom3D(el: "Cu", x: -1, y: -1, z: -1), Atom3D(el: "Cu", x: -1, y: -1, z: 1), Atom3D(el: "Cu", x: -1, y: 1, z: -1), Atom3D(el: "Cu", x: -1, y: 1, z: 1), Atom3D(el: "Cu", x: 1, y: -1, z: -1), Atom3D(el: "Cu", x: 1, y: -1, z: 1), Atom3D(el: "Cu", x: 1, y: 1, z: -1), Atom3D(el: "Cu", x: 1, y: 1, z: 1), Atom3D(el: "Cu", x: 0, y: 0, z: 1), Atom3D(el: "Cu", x: 0, y: 0, z: -1), Atom3D(el: "Cu", x: 0, y: 1, z: 0), Atom3D(el: "Cu", x: 0, y: -1, z: 0), Atom3D(el: "Cu", x: 1, y: 0, z: 0), Atom3D(el: "Cu", x: -1, y: 0, z: 0)], bonds: [Bond3D(a: 0, b: 9, order: 1), Bond3D(a: 0, b: 11, order: 1), Bond3D(a: 0, b: 13, order: 1), Bond3D(a: 1, b: 8, order: 1), Bond3D(a: 1, b: 11, order: 1), Bond3D(a: 1, b: 13, order: 1), Bond3D(a: 2, b: 9, order: 1), Bond3D(a: 2, b: 10, order: 1), Bond3D(a: 2, b: 13, order: 1), Bond3D(a: 3, b: 8, order: 1), Bond3D(a: 3, b: 10, order: 1), Bond3D(a: 3, b: 13, order: 1), Bond3D(a: 4, b: 9, order: 1), Bond3D(a: 4, b: 11, order: 1), Bond3D(a: 4, b: 12, order: 1), Bond3D(a: 5, b: 8, order: 1), Bond3D(a: 5, b: 11, order: 1), Bond3D(a: 5, b: 12, order: 1), Bond3D(a: 6, b: 9, order: 1), Bond3D(a: 6, b: 10, order: 1), Bond3D(a: 6, b: 12, order: 1), Bond3D(a: 7, b: 8, order: 1), Bond3D(a: 7, b: 10, order: 1), Bond3D(a: 7, b: 12, order: 1), Bond3D(a: 8, b: 10, order: 1), Bond3D(a: 8, b: 11, order: 1), Bond3D(a: 8, b: 12, order: 1), Bond3D(a: 8, b: 13, order: 1), Bond3D(a: 9, b: 10, order: 1), Bond3D(a: 9, b: 11, order: 1), Bond3D(a: 9, b: 12, order: 1), Bond3D(a: 9, b: 13, order: 1), Bond3D(a: 10, b: 12, order: 1), Bond3D(a: 10, b: 13, order: 1), Bond3D(a: 11, b: 12, order: 1), Bond3D(a: 11, b: 13, order: 1)]),
        MoleculeModel(id: "fe", name: "铁晶体（α-Fe）", formula: "Fe", category: "金属晶体", geometry: "体心立方（A2）", angle: "配位数8", hybrid: "—", note: "晶胞含2个Fe原子。", isCrystal: true, atoms: [Atom3D(el: "Fe", x: 0, y: 0, z: 0), Atom3D(el: "Fe", x: -1, y: -1, z: -1), Atom3D(el: "Fe", x: -1, y: -1, z: 1), Atom3D(el: "Fe", x: -1, y: 1, z: -1), Atom3D(el: "Fe", x: -1, y: 1, z: 1), Atom3D(el: "Fe", x: 1, y: -1, z: -1), Atom3D(el: "Fe", x: 1, y: -1, z: 1), Atom3D(el: "Fe", x: 1, y: 1, z: -1), Atom3D(el: "Fe", x: 1, y: 1, z: 1)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 2, order: 1), Bond3D(a: 0, b: 3, order: 1), Bond3D(a: 0, b: 4, order: 1), Bond3D(a: 0, b: 5, order: 1), Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 0, b: 7, order: 1), Bond3D(a: 0, b: 8, order: 1)]),
        MoleculeModel(id: "mg", name: "镁晶体（片段）", formula: "Mg", category: "金属晶体", geometry: "六方最密堆积（A3）", angle: "配位数12", hybrid: "—", note: "ABAB…层状堆积，晶胞为六棱柱。", isCrystal: true, atoms: [Atom3D(el: "Mg", x: 1.05, y: 0.0, z: -0.8), Atom3D(el: "Mg", x: 0.525, y: 0.909, z: -0.8), Atom3D(el: "Mg", x: -0.525, y: 0.909, z: -0.8), Atom3D(el: "Mg", x: -1.05, y: 0.0, z: -0.8), Atom3D(el: "Mg", x: -0.525, y: -0.909, z: -0.8), Atom3D(el: "Mg", x: 0.525, y: -0.909, z: -0.8), Atom3D(el: "Mg", x: 0, y: 0, z: -0.8), Atom3D(el: "Mg", x: 1.014, y: 0.272, z: 0), Atom3D(el: "Mg", x: 0.272, y: 1.014, z: 0), Atom3D(el: "Mg", x: -0.742, y: 0.742, z: 0), Atom3D(el: "Mg", x: -1.014, y: -0.272, z: 0), Atom3D(el: "Mg", x: -0.272, y: -1.014, z: 0), Atom3D(el: "Mg", x: 0.742, y: -0.742, z: 0), Atom3D(el: "Mg", x: 0, y: 0, z: 0), Atom3D(el: "Mg", x: 1.05, y: 0.0, z: 0.8), Atom3D(el: "Mg", x: 0.525, y: 0.909, z: 0.8), Atom3D(el: "Mg", x: -0.525, y: 0.909, z: 0.8), Atom3D(el: "Mg", x: -1.05, y: 0.0, z: 0.8), Atom3D(el: "Mg", x: -0.525, y: -0.909, z: 0.8), Atom3D(el: "Mg", x: 0.525, y: -0.909, z: 0.8), Atom3D(el: "Mg", x: 0, y: 0, z: 0.8)], bonds: [Bond3D(a: 0, b: 1, order: 1), Bond3D(a: 0, b: 5, order: 1), Bond3D(a: 0, b: 6, order: 1), Bond3D(a: 0, b: 7, order: 1), Bond3D(a: 0, b: 12, order: 1), Bond3D(a: 1, b: 2, order: 1), Bond3D(a: 1, b: 6, order: 1), Bond3D(a: 1, b: 7, order: 1), Bond3D(a: 1, b: 8, order: 1), Bond3D(a: 2, b: 3, order: 1), Bond3D(a: 2, b: 6, order: 1), Bond3D(a: 2, b: 8, order: 1), Bond3D(a: 2, b: 9, order: 1), Bond3D(a: 3, b: 4, order: 1), Bond3D(a: 3, b: 6, order: 1), Bond3D(a: 3, b: 9, order: 1), Bond3D(a: 3, b: 10, order: 1), Bond3D(a: 4, b: 5, order: 1), Bond3D(a: 4, b: 6, order: 1), Bond3D(a: 4, b: 10, order: 1), Bond3D(a: 4, b: 11, order: 1), Bond3D(a: 5, b: 6, order: 1), Bond3D(a: 5, b: 11, order: 1), Bond3D(a: 5, b: 12, order: 1), Bond3D(a: 6, b: 13, order: 1), Bond3D(a: 7, b: 8, order: 1), Bond3D(a: 7, b: 12, order: 1), Bond3D(a: 7, b: 13, order: 1), Bond3D(a: 7, b: 14, order: 1), Bond3D(a: 7, b: 15, order: 1), Bond3D(a: 8, b: 9, order: 1), Bond3D(a: 8, b: 13, order: 1), Bond3D(a: 8, b: 15, order: 1), Bond3D(a: 8, b: 16, order: 1), Bond3D(a: 9, b: 10, order: 1), Bond3D(a: 9, b: 13, order: 1), Bond3D(a: 9, b: 16, order: 1), Bond3D(a: 9, b: 17, order: 1), Bond3D(a: 10, b: 11, order: 1), Bond3D(a: 10, b: 13, order: 1), Bond3D(a: 10, b: 17, order: 1), Bond3D(a: 10, b: 18, order: 1), Bond3D(a: 11, b: 12, order: 1), Bond3D(a: 11, b: 13, order: 1), Bond3D(a: 11, b: 18, order: 1), Bond3D(a: 11, b: 19, order: 1), Bond3D(a: 12, b: 13, order: 1), Bond3D(a: 12, b: 14, order: 1), Bond3D(a: 12, b: 19, order: 1), Bond3D(a: 13, b: 20, order: 1), Bond3D(a: 14, b: 15, order: 1), Bond3D(a: 14, b: 19, order: 1), Bond3D(a: 14, b: 20, order: 1), Bond3D(a: 15, b: 16, order: 1), Bond3D(a: 15, b: 20, order: 1), Bond3D(a: 16, b: 17, order: 1), Bond3D(a: 16, b: 20, order: 1), Bond3D(a: 17, b: 18, order: 1), Bond3D(a: 17, b: 20, order: 1), Bond3D(a: 18, b: 19, order: 1), Bond3D(a: 18, b: 20, order: 1), Bond3D(a: 19, b: 20, order: 1)]),
    ]
}
