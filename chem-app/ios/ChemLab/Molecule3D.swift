
import SwiftUI

// MARK: - 3D 基础（分子/晶体与实验装置共用真三维坐标；渲染见 SceneControllers3D 的 SceneKit 真 3D）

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
                                MoleculeScene3DView(model: m, mode: .ballStick,
                                                    showLabels: false, showBonds: true,
                                                    selected: nil, autoRotate: false,
                                                    zoom: 1, resetToken: 0, isActive: false,
                                                    interactive: false)
                                    .frame(height: 118)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .allowsHitTesting(false)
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
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("分子晶体 3D")
        .navigationBarTitleDisplayMode(.inline)
    }
}

enum MoleculeRenderMode: String, CaseIterable { case ballStick = "球棍模型", spaceFill = "空间填充", stick = "棍状模型" }

struct MoleculeDetailView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    var model: MoleculeModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var mode: MoleculeRenderMode = .ballStick
    @State private var zoom = 1.0
    @State private var resetToken = 0
    @State private var isActive = false
    @State private var autoRotate = true
    @State private var showLabels = true
    @State private var showBonds = true
    @State private var selected: Int? = nil
    @State private var fullscreen = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                ZStack(alignment: .topLeading) {
                    MoleculeScene3DView(model: model, mode: mode,
                                        showLabels: showLabels, showBonds: showBonds,
                                        selected: selected, autoRotate: autoRotate,
                                        zoom: zoom, resetToken: resetToken,
                                        isActive: isActive && scenePhase == .active,
                                        interactive: true,
                                        onSelectAtom: { idx in
                                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                                selected = idx
                                            }
                                        })
                        .frame(height: sizeClass == .regular ? 540 : 360)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(model.formula).font(.title2.bold()).foregroundStyle(.white)
                        Text("\(model.name) · \(model.geometry) · 真 3D").font(.footnote.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                    }.padding(16).allowsHitTesting(false)
                    VStack {
                        Spacer()
                        HStack {
                            Label("拖动旋转 · 双指缩放 · 点原子查看", systemImage: "rotate.3d")
                                .font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                            Spacer()
                            Text("\(model.atoms.count) 原子 · \(model.bonds.count) 键")
                                .font(.caption2.weight(.bold)).foregroundStyle(Theme.mint)
                        }.padding(14).allowsHitTesting(false)
                    }
                }
                .background(
                    LinearGradient(colors: [Color(red: 0.01, green: 0.10, blue: 0.13),
                                            Color(red: 0.02, green: 0.22, blue: 0.24)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Theme.teal.opacity(0.35), lineWidth: 1))
                Picker("显示模式", selection: $mode) {
                    Text("球棍").tag(MoleculeRenderMode.ballStick)
                    Text("空间填充").tag(MoleculeRenderMode.spaceFill)
                    Text("棍状").tag(MoleculeRenderMode.stick)
                }
                .pickerStyle(.segmented)
                .frame(minHeight: 48)
                .accessibilityLabel("模型显示模式：球棍、空间填充或棍状")
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: mode)

                VStack(spacing: 12) {
                    HStack {
                        Label("缩放", systemImage: "magnifyingglass").font(.subheadline.weight(.semibold))
                        Slider(value: $zoom, in: 0.45...3.2).tint(Theme.teal)
                        Text(String(format: "%.1f×", zoom)).font(.caption.monospacedDigit())
                            .frame(width: 42, alignment: .trailing)
                    }
                    ControlChipGrid {
                        ControlChip(title: "自动旋转", icon: "arrow.triangle.2.circlepath",
                                    isOn: autoRotate) { autoRotate.toggle() }
                        ControlChip(title: "元素标注", icon: "textformat",
                                    isOn: showLabels) { showLabels.toggle() }
                        ControlChip(title: "显示化学键", icon: "link",
                                    isOn: showBonds) { showBonds.toggle() }
                        ControlChip(title: "复位视角", icon: "scope") {
                            zoom = 1; selected = nil; resetToken += 1
                        }
                        ControlChip(title: "全屏横屏", icon: "arrow.up.left.and.arrow.down.right") {
                            fullscreen = true
                        }
                        ControlChip(title: "清除选中", icon: "xmark.circle",
                                    isOn: selected == nil) { selected = nil }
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

                atomPickerCard
                VStack(alignment: .leading, spacing: 10) {
                    Label("结构要点（高考）", systemImage: "target")
                        .font(.headline).foregroundStyle(Theme.teal)
                    readoutRow("空间构型", model.geometry)
                    readoutRow("键角 / 配位", model.angle)
                    readoutRow("杂化方式", model.hybrid)
                    readoutRow("模型类别", model.category + (model.isCrystal ? " · 显示晶胞棱边" : ""))
                    Text(model.note).font(.body).lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("图例：真 3D 球体/圆柱 PBR 渲染，环境反射与阴影实时计算；双键/三键以平行双棍/三棍表示，半键颜色对应所属原子；空间填充按范德华半径示意原子真实占位。")
                        .font(.footnote).foregroundStyle(.secondary)
                }.chemCard()
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
            .animation(.spring(response: 0.45, dampingFraction: 0.82), value: selected)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(model.name)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $fullscreen) { fullscreenView }
        .onAppear { isActive = true }
        .onDisappear { isActive = false }
    }

    private func fmt(_ v: Double) -> String { String(format: "%.2f", v) }
    private func readoutRow(_ k: String, _ v: String) -> some View {
        HStack { Text(k).font(.subheadline).foregroundStyle(.secondary)
            Spacer(); Text(v).font(.subheadline.weight(.bold)) }
    }
    /// 原子点选（不依赖 3D 点按精度）+ 元素图例
    private var atomPickerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("点选原子", systemImage: "hand.tap")
                .font(.headline).foregroundStyle(Theme.teal)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
                ForEach(Array(model.atoms.enumerated()), id: \.offset) { i, atom in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            selected = selected == i ? nil : i
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Circle().fill(hexColor(ElementStyle.hex(atom.el)))
                                .frame(width: 18, height: 18)
                                .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
                            Text("\(atom.el)\(i + 1)")
                                .font(.subheadline.weight(.bold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(selected == i ? Color.white : Color.primary)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(selected == i ? AnyShapeStyle(Theme.heroGradient)
                                    : AnyShapeStyle(Theme.teal.opacity(0.10)),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                    }.buttonStyle(PressableStyle(scale: 0.93))
                }
            }
            Text("图例颜色按元素区分（CPK 配色）：\(legendText)")
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }.chemCard()
    }

    private var legendText: String {
        var seen: [String] = []
        for atom in model.atoms where !seen.contains(atom.el) { seen.append(atom.el) }
        return seen.map { "\($0) \(ElementStyle.cn($0))" }.joined(separator: "、")
    }

    private var fullscreenView: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            MoleculeScene3DView(model: model, mode: mode,
                                showLabels: showLabels, showBonds: showBonds,
                                selected: selected, autoRotate: autoRotate,
                                zoom: zoom, resetToken: resetToken,
                                isActive: scenePhase == .active,
                                interactive: true,
                                onSelectAtom: { idx in selected = idx })
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 4) {
                Text("\(model.formula) \(model.name)").font(.headline).foregroundStyle(.white)
                Text("\(model.geometry) · 键角 \(model.angle) · 拖动旋转、双指缩放、点原子查看")
                    .font(.subheadline).foregroundStyle(Theme.mint)
            }
            .padding(14)
            .background(.black.opacity(0.45),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .allowsHitTesting(false)
            Button { fullscreen = false } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title).foregroundStyle(.white)
                    .frame(width: 52, height: 52).contentShape(Circle())
            }
            .accessibilityLabel("退出全屏")
            .padding()
        }
        .onAppear { Orientation.request(.landscape) }
        .onDisappear { Orientation.request(.portrait) }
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
