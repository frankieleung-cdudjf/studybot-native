import SwiftUI
import SceneKit
import UIKit

// MARK: - 物质结构双视角 3D（线C：378 单质+化合物详情内嵌）
//
// 数据：Resources/substance-structures.json（tools/generate_substance_structures.py
// 生成，tools/validate_substance_structures.py 校验 378/378）。每物质一份结构
// 定义：原子坐标/键级/键型（共价·配位·离域·离子·金属·氢键）/电负性差/
// 孤对电子/形式电荷/氧化数/离子电荷/构型依据。坐标为化学合理模型
// （VSEPR 几何/典型晶胞/SMILES 连接+松弛），非实验坐标；界面按数据
// schematic 标记「结构示意」，只有白名单课本键长才显示数值。
//
// 双视角（同一结构、同一原子位置，一键切换带过渡）：
//  ① 键视角：单/双/叁键以 1/2/3 股呈现、离域键一实一虚、配位键箭头、
//     离子/金属接触虚线、键极性半键着色+δ 标注、已知键长/键角读数。
//  ② 共用电子视角：键柱淡出，每对共用电子以发光电子对呈现（极性键
//     电子对偏向电负性大的一端），孤对电子显形，离子显示电荷与得失
//     电子，金属显示自由电子海，稀有气体显示满壳层电子。
// 性能：懒加载（卡片出现才建场景）、离屏/后台暂停、dismantle 释放、
// 60fps 与 MSAA 封顶走 Chem3D.configure；原子≤150（数据封顶，超限省略
// 非极性 C—H 氢并在界面明说）、电子点≤260、离子接触线≤72、标签≤48。

struct StructureElementInfo: Decodable {
    var z: Int
    var cn: String
    var en: Double?
    var valence: Int?
    var radius: Double
    var hex: String
    var metal: Bool
    var hexValue: UInt32 { UInt32(hex, radix: 16) ?? 0x94A3B8 }
}

struct StructureAtom: Decodable {
    var el: String
    var x: Double
    var y: Double
    var z: Double
    var charge: Int
    var formal: Int
    var lone: Double?
    var oxidation: Double?
    var label: String
    var radical: Int
    var pos: Vec3 { Vec3(x: x, y: y, z: z) }
}

struct StructureBond: Decodable {
    var a: Int
    var b: Int
    var order: Double
    var kind: String        // covalent/coordinate/delocalized/ionic/metallic/hydrogen
    var coordFrom: Int?
    var length: Double?     // 仅课本白名单键长（Å），其余 nil 不标数值
    var deltaEN: Double?
}

struct StructureIon: Decodable {
    var label: String
    var charge: Int?   // 混合价（如 Fe₃O₄ 的 Fe²⁺/³⁺）为 null
    var count: Int
}

struct SubstanceStructure: Decodable, Identifiable {
    var id: String
    var name: String
    var formula: String
    var category: String
    var kind: String
    var geometry: String
    var basis: String
    var note: String
    var angle: String
    var hybrid: String
    var schematic: Bool
    var fragment: String
    var ions: [StructureIon]
    var transfer: String
    var omittedHydrogens: Int
    var atoms: [StructureAtom]
    var bonds: [StructureBond]

    var covalentBonds: [StructureBond] {
        bonds.filter { ["covalent", "coordinate", "delocalized"].contains($0.kind) }
    }
    var sharedPairs: Double { covalentBonds.reduce(0) { $0 + $1.order } }
    var lonePairs: Double { atoms.reduce(0) { $0 + ($1.lone ?? 0) } }
    var extent: Double {
        max(atoms.map { $0.pos.length }.max() ?? 1, 0.8)
    }
}

private struct StructureFile: Decodable {
    var version: Int
    var elements: [String: StructureElementInfo]
    var structures: [SubstanceStructure]
}

/// 结构数据仓库：首次进物质详情才解码（懒加载），378 条常驻字典约 1.6MB JSON。
enum SubstanceStructureStore {
    private static var cache: [String: SubstanceStructure]?
    private static var elementCache: [String: StructureElementInfo] = [:]

    static func structure(for compoundID: String) -> SubstanceStructure? {
        loadIfNeeded()
        return cache?[compoundID]
    }
    static func element(_ symbol: String) -> StructureElementInfo? {
        loadIfNeeded()
        return elementCache[symbol]
    }
    static var loadedCount: Int {
        loadIfNeeded()
        return cache?.count ?? 0
    }
    private static func loadIfNeeded() {
        guard cache == nil else { return }
        var found: URL?
        for sub in [nil, "Resources"] as [String?] {
            if let url = Bundle.main.url(forResource: "substance-structures",
                                         withExtension: "json", subdirectory: sub) {
                found = url
                break
            }
        }
        guard let found, let data = try? Data(contentsOf: found),
              let file = try? JSONDecoder().decode(StructureFile.self, from: data)
        else {
            cache = [:]
            return
        }
        elementCache = file.elements
        cache = Dictionary(uniqueKeysWithValues: file.structures.map { ($0.id, $0) })
    }
}

enum StructurePerspective: String, CaseIterable {
    case bonds = "键视角"
    case electrons = "共用电子视角"
}

enum StructureFillMode: String, CaseIterable {
    case ballStick = "球棍"
    case spaceFill = "空间填充"
}

// MARK: - 详情页结构卡（378 物质逐个可达，搜索直达同一详情页）

struct SubstanceStructureCard: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    var compound: Compound
    var expanded: Bool = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var perspective: StructurePerspective

    init(compound: Compound, expanded: Bool = false,
         initialPerspective: StructurePerspective = .bonds) {
        self.compound = compound
        self.expanded = expanded
        _perspective = State(initialValue: initialPerspective)
    }
    @State private var fillMode: StructureFillMode = .ballStick
    @State private var autoRotate = true
    @State private var showLabels = true
    @State private var selected: Int? = nil
    @State private var resetToken = 0
    @State private var appeared = false

    private var structure: SubstanceStructure? {
        SubstanceStructureStore.structure(for: compound.id)
    }

    var body: some View {
        Group {
            if let structure {
                card(structure)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Label("原子 / 分子结构 3D", systemImage: "atom")
                        .font(.headline).foregroundStyle(Theme.teal)
                    Text("结构数据未载入，请重新安装或联系维护者。")
                        .font(.subheadline).foregroundStyle(.secondary)
                }.chemCard()
            }
        }
        .onAppear { appeared = true }
        .onDisappear { appeared = false }
    }

    private func card(_ s: SubstanceStructure) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Label("原子 / 分子结构", systemImage: "atom")
                    .font(.headline).foregroundStyle(Theme.teal)
                Spacer()
                TagChip(text: s.kind)
                TagChip(text: s.schematic ? "结构示意" : "典型结构",
                        tint: s.schematic ? Color.orange : Color.green)
            }
            Text("\(s.geometry)\(s.fragment.isEmpty ? "" : " · \(s.fragment)")")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)

            Picker("视角", selection: $perspective) {
                ForEach(StructurePerspective.allCases, id: \.self) { p in
                    Text(p.rawValue).tag(p)
                }
            }
            .pickerStyle(.segmented)
            .frame(minHeight: 48)
            .accessibilityLabel("结构视角：键视角或共用电子视角")
            .animation(.spring(response: 0.45, dampingFraction: 0.82), value: perspective)

            ZStack(alignment: .bottomLeading) {
                if appeared {
                    SubstanceStructureSceneView(
                        structure: s, perspective: perspective, fillMode: fillMode,
                        showLabels: showLabels, selected: selected,
                        autoRotate: autoRotate, resetToken: resetToken,
                        isActive: scenePhase == .active,
                        onSelectAtom: { idx in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                selected = idx
                            }
                        })
                } else {
                    Color(red: 0.01, green: 0.10, blue: 0.13)
                }
                Text(perspective == .bonds
                     ? "拖动旋转 · 双指缩放 · 点原子查看 · 键股数=键级"
                     : "发光点=共用/孤对电子 · 偏向电负性大的一端")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(10)
                    .allowsHitTesting(false)
            }
            .frame(height: sizeClass == .regular
                   ? (expanded ? 680 : 520)
                   : (expanded ? 460 : 330))
            .background(
                LinearGradient(colors: [Color(red: 0.01, green: 0.10, blue: 0.13),
                                        Color(red: 0.02, green: 0.22, blue: 0.24)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Theme.teal.opacity(0.35), lineWidth: 1))

            ControlChipGrid {
                ControlChip(title: fillMode == .ballStick ? "空间填充" : "球棍模型",
                            icon: "circle.grid.3x3", isOn: fillMode == .spaceFill) {
                    fillMode = fillMode == .ballStick ? .spaceFill : .ballStick
                }
                ControlChip(title: autoRotate ? "暂停旋转" : "自动旋转",
                            icon: "arrow.triangle.2.circlepath", isOn: autoRotate) {
                    autoRotate.toggle()
                }
                ControlChip(title: "元素标注", icon: "textformat", isOn: showLabels) {
                    showLabels.toggle()
                }
                ControlChip(title: "复位视角", icon: "scope") {
                    selected = nil
                    resetToken += 1
                }
            }

            if let sel = selected, s.atoms.indices.contains(sel) {
                selectedAtomCard(s, index: sel)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            readout(s)

            if !expanded {
                NavigationLink {
                    SubstanceStructurePage(compound: compound)
                } label: {
                    HStack {
                        Label("放大查看结构与键表", systemImage: "arrow.up.left.and.arrow.down.right")
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .foregroundStyle(Theme.teal)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.97))
            }
        }
        .chemCard()
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: selected)
    }

    private func selectedAtomCard(_ s: SubstanceStructure, index: Int) -> some View {
        let atom = s.atoms[index]
        let info = SubstanceStructureStore.element(atom.el)
        let bondCount = s.bonds.filter { $0.a == index || $0.b == index }.count
        return HStack(spacing: 14) {
            Circle().fill(hexColor(info?.hexValue ?? 0x94A3B8))
                .frame(width: 46, height: 46)
                .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
                .overlay(Text(atom.el).font(.headline.bold())
                    .foregroundStyle(atom.el == "H" || atom.el == "S"
                                     ? Color.black : Color.white))
            VStack(alignment: .leading, spacing: 3) {
                Text("\(info?.cn ?? atom.el)（\(atom.el)）\(atom.label.isEmpty ? "" : " · \(atom.label)")")
                    .font(.headline)
                Text(atomDetailText(atom, info: info, bondCount: bondCount))
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .padding(12)
        .background(Theme.teal.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func atomDetailText(_ atom: StructureAtom,
                                info: StructureElementInfo?,
                                bondCount: Int) -> String {
        var parts: [String] = []
        if let info {
            parts.append("原子序数 \(info.z)")
            if let en = info.en { parts.append("电负性 \(String(format: "%.2f", en))") }
            if let v = info.valence { parts.append("价电子 \(v)") }
            parts.append("电子排布 \(BuiltinElements.electronConfig(forZ: info.z))")
        }
        parts.append("成键/接触 \(bondCount)")
        if let lone = atom.lone, lone > 0 {
            parts.append("孤对电子 \(trimNumber(lone)) 对")
        }
        if atom.radical > 0 { parts.append("含单电子（自由基）") }
        if atom.charge != 0 { parts.append("离子电荷 \(signed(atom.charge))") }
        if atom.formal != 0 { parts.append("形式电荷 \(signed(atom.formal))") }
        if let ox = atom.oxidation { parts.append("氧化数 \(signedNumber(ox))") }
        return parts.joined(separator: " · ")
    }

    private func readout(_ s: SubstanceStructure) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            readoutRow("空间构型", s.geometry)
            if !s.angle.isEmpty { readoutRow("键角 / 配位", s.angle) }
            if !s.hybrid.isEmpty && s.hybrid != "—" { readoutRow("杂化方式", s.hybrid) }
            readoutRow("原子 / 键", "\(s.atoms.count) 原子 · \(s.bonds.count) 键/接触"
                       + (s.omittedHydrogens > 0 ? " · 省略 \(s.omittedHydrogens) 个 C—H 氢（封顶）" : ""))
            if perspective == .bonds {
                Text(bondSummary(s)).font(.subheadline).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(electronSummary(s)).font(.subheadline).lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("依据：\(s.basis)")
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if !s.note.isEmpty {
                Text(s.note).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(s.schematic
                 ? "结构示意：连接关系与构型类型按化学规律建模，坐标与键长为模型比例，不是实验测定的精确数值；只有标注数值的键长为课本常见值。"
                 : "典型结构：构型与配位为教材标准结构；坐标为模型比例，标注数值的键长/键角为课本常见值。")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func readoutRow(_ key: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(key).font(.subheadline).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            Text(value).font(.subheadline.weight(.bold))
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func bondSummary(_ s: SubstanceStructure) -> String {
        var counts: [String: Int] = [:]
        for b in s.bonds {
            let key: String
            switch b.kind {
            case "covalent": key = b.order >= 3 ? "叁键" : (b.order >= 2 ? "双键" : "单键")
            case "coordinate": key = "配位键（箭头由供体指向受体）"
            case "delocalized": key = "离域键（一实一虚）"
            case "ionic": key = "离子接触（虚线）"
            case "metallic": key = "金属接触（虚线）"
            case "hydrogen": key = "氢键（虚线）"
            default: key = b.kind
            }
            counts[key, default: 0] += 1
        }
        var text = counts.sorted { $0.value > $1.value }
            .map { "\($0.key) ×\($0.value)" }.joined(separator: "、")
        let polar = s.covalentBonds.filter { ($0.deltaEN ?? 0) >= 0.4 }
        if !polar.isEmpty {
            text += "。其中 \(polar.count) 条为极性键（电负性差≥0.4，δ⁻ 在电负性大的一端）"
        }
        let known = s.bonds.compactMap { b -> String? in
            guard let len = b.length else { return nil }
            return "\(s.atoms[b.a].el)—\(s.atoms[b.b].el) \(Int((len * 100).rounded())) pm"
        }
        if !known.isEmpty {
            text += "。课本键长：" + Array(Set(known)).sorted().joined(separator: "、")
        }
        return text + "。"
    }

    private func electronSummary(_ s: SubstanceStructure) -> String {
        var parts: [String] = []
        if s.sharedPairs > 0 {
            parts.append("共用电子对 \(trimNumber(s.sharedPairs)) 对（发光电子对位于键区，极性键偏向电负性大的原子）")
        }
        if s.lonePairs > 0 {
            parts.append("孤对电子共 \(trimNumber(s.lonePairs)) 对（原子周围发光点）")
        }
        if !s.ions.isEmpty {
            parts.append("离子组成：" + s.ions.map {
                "\($0.label)×\($0.count)"
            }.joined(separator: "、"))
        }
        parts.append(s.transfer)
        return parts.joined(separator: "。") + "。"
    }

    private func signed(_ v: Int) -> String { v > 0 ? "+\(v)" : "\(v)" }
    private func signedNumber(_ v: Double) -> String {
        let t = trimNumber(v)
        return v > 0 ? "+\(t)" : t
    }
    private func trimNumber(_ v: Double) -> String {
        v == v.rounded() ? String(format: "%.0f", v)
            : String(format: "%.2f", v).replacingOccurrences(of: "0+$", with: "",
                                                             options: .regularExpression)
    }
}

/// 放大页：大场景 + 逐键表（键型/键级/极性/已知键长）。
struct SubstanceStructurePage: View {
    var compound: Compound
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                SubstanceStructureCard(compound: compound, expanded: true)
                if let s = SubstanceStructureStore.structure(for: compound.id) {
                    bondTable(s)
                }
            }
            .readableContentWidth()
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("\(compound.name) · 结构")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func bondTable(_ s: SubstanceStructure) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("键表（前 40 条）", systemImage: "list.bullet")
                .font(.headline).foregroundStyle(Theme.teal)
            ForEach(Array(s.bonds.prefix(40).enumerated()), id: \.offset) { _, b in
                HStack(spacing: 8) {
                    Text("\(s.atoms[b.a].el)\(b.a + 1) — \(s.atoms[b.b].el)\(b.b + 1)")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 104, alignment: .leading)
                    Text(bondKindText(b)).font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    if let d = b.deltaEN, b.kind == "covalent" || b.kind == "coordinate" {
                        Text("Δχ \(String(format: "%.2f", d))")
                            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    if let len = b.length {
                        Text("\(Int((len * 100).rounded())) pm")
                            .font(.caption.weight(.bold)).foregroundStyle(Theme.teal)
                    }
                }
                .frame(minHeight: 32)
            }
            if s.bonds.count > 40 {
                Text("其余 \(s.bonds.count - 40) 条键/接触在 3D 场景中呈现，键表只列前 40 条防长列表。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }.chemCard()
    }

    private func bondKindText(_ b: StructureBond) -> String {
        switch b.kind {
        case "covalent":
            return b.order >= 3 ? "共价叁键" : (b.order >= 2 ? "共价双键" : "共价单键")
        case "coordinate": return "配位键"
        case "delocalized": return "离域键（键级 \(b.order)）"
        case "ionic": return "离子键接触"
        case "metallic": return "金属键接触"
        case "hydrogen": return "氢键"
        default: return b.kind
        }
    }
}

// MARK: - SceneKit 渲染（PBR 球棍/空间填充 + 双视角过渡）

final class SubstanceStructureSceneController: ChemSceneController {
    let structure: SubstanceStructure
    private let group = SCNNode()
    private let bondGroup = SCNNode()
    private let electronGroup = SCNNode()
    private let labelGroup = SCNNode()
    private var atomSpheres: [SCNNode] = []
    private var atomMaterials: [SCNMaterial] = []
    private var bondMaterials: [SCNMaterial] = []
    private var electronNodes: [(node: SCNNode, base: Vec3, phase: Double)] = []
    private var seaNodes: [(node: SCNNode, center: Vec3, radius: Double, phase: Double)] = []
    private var perspective: StructurePerspective = .bonds
    private var fillMode: StructureFillMode = .ballStick
    private var selected: Int?
    private var labelsVisible = true

    init(structure: SubstanceStructure) {
        self.structure = structure
        super.init(worldOffsetY: 0, preset: .molecule)
        let extent = structure.extent
        defaultAzimuth = 0.7
        defaultElevation = 0.42
        defaultDistance = extent * 2.6 + 3.4
        contentHalfWidth = extent + 0.8
        contentHalfHeight = extent + 0.8
        rotateNode = group
        build(extent: extent)
        placeDefaultCamera()
        applyPerspective(animated: false)
    }

    private func elementInfo(_ el: String) -> StructureElementInfo? {
        SubstanceStructureStore.element(el)
    }
    private func atomRadius(_ el: String, mode: StructureFillMode) -> Double {
        let base = elementInfo(el)?.radius ?? 0.55
        let countScale = structure.atoms.count > 80 ? 0.72
            : (structure.atoms.count > 40 ? 0.86 : 1.0)
        switch mode {
        case .ballStick: return base * 0.62 * countScale
        case .spaceFill: return base * 1.45 * countScale
        }
    }

    private func build(extent: Double) {
        let groundY = -(extent + 1.05)
        let discMat = Chem3D.clone(Chem3D.colorMaterial(0x10262B, roughness: 0.95))
        let disc = NodeKit.node(
            GeoCache.cylinder(radius: extent + 0.85, height: 0.07, radial: 72),
            discMat, at: Vec3(x: 0, y: groundY, z: 0), castShadow: false)
        world.addChildNode(disc)
        world.addChildNode(group)
        group.addChildNode(bondGroup)
        group.addChildNode(electronGroup)
        group.addChildNode(labelGroup)
        buildBonds()
        buildAtoms()
        buildElectrons()
        buildLabels()
    }

    // MARK: 键视角几何
    private func buildBonds() {
        var mats: [String: SCNMaterial] = [:]
        func bondMat(_ el: String) -> SCNMaterial {
            if let m = mats[el] { return m }
            let hex = elementInfo(el)?.hexValue ?? 0x94A3B8
            let m = Chem3D.clone(Chem3D.colorMaterial(hex, roughness: 0.34, metalness: 0.25))
            mats[el] = m
            bondMaterials.append(m)
            return m
        }
        let contactMat = Chem3D.clone(Chem3D.colorMaterial(
            0x7DD3CE, roughness: 0.6, alpha: 0.5, emissive: 0.15))
        contactMat.blendMode = .alpha
        bondMaterials.append(contactMat)
        let radial = structure.atoms.count > 60 ? 14 : 24
        var contactCount = 0
        // 离子/金属接触线封顶 72（按距中心近优先），数据全量保留在键表/读数
        let sortedBonds = structure.bonds.sorted { lhs, rhs in
            let lc = (structure.atoms[lhs.a].pos + structure.atoms[lhs.b].pos).length
            let rc = (structure.atoms[rhs.a].pos + structure.atoms[rhs.b].pos).length
            return lc < rc
        }
        for bond in sortedBonds {
            let a = structure.atoms[bond.a], b = structure.atoms[bond.b]
            let pa = a.pos, pb = b.pos
            switch bond.kind {
            case "ionic", "metallic", "hydrogen":
                guard contactCount < 72 else { continue }
                contactCount += 1
                addDashed(from: pa, to: pb, radius: bond.kind == "hydrogen" ? 0.03 : 0.035,
                          mat: contactMat, radial: 10)
            case "coordinate":
                addStrands(pa: pa, pb: pb, elA: a.el, elB: b.el, offsets: [0],
                           radius: 0.075, radial: radial, mat: bondMat)
                // 配位箭头：锥体指向受体（非供体端）
                let donor = bond.coordFrom ?? bond.a
                let acceptorPos = donor == bond.a ? pb : pa
                let donorPos = donor == bond.a ? pa : pb
                let dir = (acceptorPos - donorPos).normalized
                let arrowMat = Chem3D.clone(Chem3D.colorMaterial(
                    Chem3D.amberHex, roughness: 0.35, emissive: 0.5))
                bondMaterials.append(arrowMat)
                let cone = NodeKit.node(
                    GeoCache.cone(top: 0, bottom: 0.16, height: 0.42, radial: 24),
                    arrowMat, at: acceptorPos - dir * 0.42, castShadow: false)
                cone.orientation = NodeKit.quaternion(
                    from: Vec3(x: 0, y: 1, z: 0), to: dir)
                bondGroup.addChildNode(cone)
            case "delocalized":
                // 离域键：一股实线 + 一股细虚线（键级 1.33/1.5）
                let perp = perpendicular(pa, pb)
                addStrands(pa: pa, pb: pb, elA: a.el, elB: b.el, offsets: [-0.085],
                           radius: 0.075, radial: radial, mat: bondMat, perp: perp)
                addDashed(from: pa + perp * 0.105, to: pb + perp * 0.105,
                          radius: 0.04, mat: bondMat(a.el), radial: 12)
            default: // covalent：股数 = 键级
                let offsets: [Double] = bond.order >= 3 ? [-0.15, 0, 0.15]
                    : (bond.order >= 2 ? [-0.11, 0.11] : [0])
                let radius = bond.order >= 2 ? 0.068 : 0.085
                addStrands(pa: pa, pb: pb, elA: a.el, elB: b.el, offsets: offsets,
                           radius: radius, radial: radial, mat: bondMat)
            }
        }
    }

    private func perpendicular(_ pa: Vec3, _ pb: Vec3) -> Vec3 {
        let axis = (pb - pa).normalized
        let ref = abs(axis.y) > 0.9 ? Vec3(x: 1, y: 0, z: 0) : Vec3(x: 0, y: 1, z: 0)
        return axis.cross(ref).normalized
    }

    private func addStrands(pa: Vec3, pb: Vec3, elA: String, elB: String,
                            offsets: [Double], radius: Double, radial: Int,
                            mat: (String) -> SCNMaterial, perp: Vec3? = nil) {
        let p = perp ?? perpendicular(pa, pb)
        let mid = (pa + pb) * 0.5
        for off in offsets {
            let shift = p * off
            for (from, to, el) in [(pa + shift, mid + shift, elA),
                                   (mid + shift, pb + shift, elB)] {
                bondGroup.addChildNode(NodeKit.cylinderBetween(
                    from, to, radius: radius, mat: mat(el), radial: radial))
            }
        }
    }

    private func addDashed(from pa: Vec3, to pb: Vec3, radius: Double,
                           mat: SCNMaterial, radial: Int) {
        let segments = 5
        for i in 0..<segments where i % 2 == 0 {
            let t0 = Double(i) / Double(segments)
            let t1 = Double(i + 1) / Double(segments)
            bondGroup.addChildNode(NodeKit.cylinderBetween(
                pa + (pb - pa) * t0, pa + (pb - pa) * t1,
                radius: radius, mat: mat, radial: radial))
        }
    }

    // MARK: 原子球（PBR + 清漆高光，对齐光泽原子核质感）
    private func buildAtoms() {
        let segments = structure.atoms.count > 80 ? 28
            : (structure.atoms.count > 40 ? 40 : 56)
        for (i, atom) in structure.atoms.enumerated() {
            let info = elementInfo(atom.el)
            let hex = info?.hexValue ?? 0x94A3B8
            let mat = Chem3D.clone(Chem3D.colorMaterial(
                hex, roughness: 0.28, metalness: (info?.metal ?? false) ? 0.85 : 0.05))
            mat.clearCoat.contents = 0.7
            mat.clearCoatRoughness.contents = 0.2
            mat.emission.contents = uiColor(hex)
            mat.emission.intensity = 0.05
            let r = atomRadius(atom.el, mode: fillMode)
            let sphere = NodeKit.node(GeoCache.unitSphere(segments: segments), mat,
                                      at: atom.pos, name: "atom-\(i)")
            sphere.scale = v3(r, r, r)
            group.addChildNode(sphere)
            atomSpheres.append(sphere)
            atomMaterials.append(mat)
        }
    }

    // MARK: 共用电子视角几何
    private func buildElectrons() {
        let dotMat = Chem3D.clone(Chem3D.colorMaterial(
            0xFDE68A, roughness: 0.3, emissive: 1.6))
        let loneMat = Chem3D.clone(Chem3D.colorMaterial(
            0x5EEAD4, roughness: 0.3, emissive: 1.3))
        var dotBudget = 260
        // 每对共用电子 2 个发光点；超预算时每对 1 点（界面明说封顶）
        let pairCount = structure.covalentBonds.reduce(0.0) { $0 + $1.order }
        let dotsPerPair = pairCount * 2 + structure.lonePairs * 2 > 260 ? 1 : 2
        for bond in structure.covalentBonds {
            let a = structure.atoms[bond.a], b = structure.atoms[bond.b]
            let pa = a.pos, pb = b.pos
            let axis = (pb - pa).normalized
            let perp = perpendicular(pa, pb)
            let perp2 = axis.cross(perp).normalized
            // 极性偏移：电子对中心偏向电负性大的原子（Δχ 越大偏得越多）
            let enA = elementInfo(a.el)?.en ?? 2.2
            let enB = elementInfo(b.el)?.en ?? 2.2
            let shift = min(max((enB - enA) * 0.09, -0.22), 0.22)
            let center = (pa + pb) * 0.5 + axis * shift * (pb - pa).length
            let pairs = max(Int(bond.order.rounded()), 1)
            for pair in 0..<pairs {
                let angle = Double(pair) * 2 * Double.pi / Double(max(pairs, 1))
                    + (pairs == 1 ? Double.pi / 2 : 0)
                let ringDir = perp * cos(angle) + perp2 * sin(angle)
                let pairCenter = center + ringDir * (pairs == 1 ? 0 : 0.17)
                for d in 0..<dotsPerPair {
                    guard dotBudget > 0 else { break }
                    dotBudget -= 1
                    let offset = dotsPerPair == 2
                        ? ringDir * (d == 0 ? 0.075 : -0.075) : Vec3(x: 0, y: 0, z: 0)
                    addElectronDot(at: pairCenter + offset, radius: 0.085,
                                   mat: dotMat, phase: Double(pair * 2 + d))
                }
            }
        }
        // 孤对电子：沿远离成键方向排布
        var loneBudget = 120
        for (i, atom) in structure.atoms.enumerated() {
            guard let lone = atom.lone, lone > 0 else { continue }
            let pairCount = Int(lone.rounded())
            let bondDirs = structure.bonds
                .filter { $0.a == i || $0.b == i }
                .map { bond -> Vec3 in
                    let other = structure.atoms[bond.a == i ? bond.b : bond.a]
                    return (other.pos - atom.pos).normalized
                }
            for pair in 0..<pairCount {
                guard loneBudget > 0, dotBudget > 0 else { break }
                loneBudget -= 1
                let dir = loneDirection(bondDirs: bondDirs, index: pair,
                                        total: pairCount)
                let r = atomRadius(atom.el, mode: .ballStick) + 0.30
                let center = atom.pos + dir * r
                let side = perpendicular(atom.pos, center)
                for d in 0..<dotsPerPair {
                    guard dotBudget > 0 else { break }
                    dotBudget -= 1
                    let offset = dotsPerPair == 2
                        ? side * (d == 0 ? 0.07 : -0.07) : Vec3(x: 0, y: 0, z: 0)
                    addElectronDot(at: center + offset, radius: 0.08,
                                   mat: loneMat, phase: Double(i + pair))
                }
            }
            if atom.radical > 0, dotBudget > 0 {
                dotBudget -= 1
                let dir = loneDirection(bondDirs: bondDirs, index: 0, total: 1)
                let r = atomRadius(atom.el, mode: .ballStick) + 0.30
                addElectronDot(at: atom.pos + dir * r, radius: 0.09,
                               mat: dotMat, phase: Double(i))
            }
        }
        // 金属自由电子海
        if structure.kind.hasPrefix("金属") {
            let seaMat = Chem3D.clone(Chem3D.colorMaterial(
                0xFDE68A, roughness: 0.3, emissive: 1.5))
            let extent = structure.extent
            for i in 0..<70 {
                let seed = Double(i) * 2.399963
                let center = Vec3(x: cos(seed) * extent * 0.72,
                                  y: sin(seed * 1.7) * extent * 0.62,
                                  z: sin(seed) * extent * 0.72)
                let node = NodeKit.node(GeoCache.unitSphere(segments: 16), seaMat,
                                        at: center, castShadow: false)
                node.scale = v3(0.07, 0.07, 0.07)
                electronGroup.addChildNode(node)
                seaNodes.append((node, center, 0.22 + Double(i % 5) * 0.05, seed))
            }
        }
    }

    private func addElectronDot(at pos: Vec3, radius: Double,
                                mat: SCNMaterial, phase: Double) {
        let node = NodeKit.node(GeoCache.unitSphere(segments: 20), mat,
                                at: pos, castShadow: false)
        node.scale = v3(radius, radius, radius)
        electronGroup.addChildNode(node)
        electronNodes.append((node, pos, phase))
    }

    private func loneDirection(bondDirs: [Vec3], index: Int, total: Int) -> Vec3 {
        // 在球面上找与成键方向夹角最大的方向（确定性采样）
        var best = Vec3(x: 0, y: 1, z: 0)
        var bestScore = -Double.infinity
        for k in 0..<42 {
            let t = Double(k) * 2.399963 + Double(index) * 1.7
            let y = 1 - Double(k) / 20.5
            let r = sqrt(max(1 - y * y, 0))
            let dir = Vec3(x: cos(t) * r, y: y, z: sin(t) * r)
            let score = bondDirs.map { dir.dot($0) }.max() ?? -1
            if -score > bestScore {
                bestScore = -score
                best = dir
            }
        }
        return best.normalized
    }

    // MARK: 标签（元素符号/离子电荷/δ 极性，封顶 48）
    private func buildLabels() {
        var budget = 48
        let heavyFirst = structure.atoms.indices.sorted {
            structure.atoms[$0].el != "H" && structure.atoms[$1].el == "H"
        }
        for i in heavyFirst {
            guard budget > 0 else { break }
            let atom = structure.atoms[i]
            if structure.atoms.count > 40 && atom.el == "H" { continue }
            budget -= 1
            let text = atom.label.isEmpty ? atom.el : atom.label
            let r = atomRadius(atom.el, mode: .ballStick)
            let label = LabelKit.plateNode(text, active: false, height: 0.24)
            label.position = v3(atom.x, atom.y + r + 0.22, atom.z)
            labelGroup.addChildNode(label)
        }
        // δ 极性标注：小分子极性键两端（键视角）
        if structure.atoms.count <= 14 {
            for bond in structure.covalentBonds where (bond.deltaEN ?? 0) >= 0.5 {
                let a = structure.atoms[bond.a], b = structure.atoms[bond.b]
                let enA = elementInfo(a.el)?.en ?? 0
                let enB = elementInfo(b.el)?.en ?? 0
                let neg = enA > enB ? a : b
                let posAtom = enA > enB ? b : a
                for (atom, text) in [(neg, "δ⁻"), (posAtom, "δ⁺")] {
                    let label = LabelKit.plateNode(text, active: true, height: 0.20)
                    label.position = v3(atom.x, atom.y - atomRadius(atom.el, mode: .ballStick) - 0.24, atom.z)
                    label.name = "delta-label"
                    labelGroup.addChildNode(label)
                }
            }
        }
    }

    // MARK: 状态应用
    func apply(perspective: StructurePerspective, fillMode: StructureFillMode,
               showLabels: Bool, selected: Int?) {
        if perspective != self.perspective {
            self.perspective = perspective
            applyPerspective(animated: true)
        }
        if fillMode != self.fillMode {
            self.fillMode = fillMode
            for (i, atom) in structure.atoms.enumerated() {
                let r = atomRadius(atom.el, mode: fillMode)
                atomSpheres[i].runAction(.scale(to: CGFloat(r), duration: 0.45))
            }
        }
        if showLabels != labelsVisible {
            labelsVisible = showLabels
            labelGroup.isHidden = !showLabels
        }
        if selected != self.selected {
            self.selected = selected
            for (i, mat) in atomMaterials.enumerated() {
                if i == selected {
                    mat.emission.contents = uiColor(Chem3D.amberHex)
                    mat.emission.intensity = 0.55
                } else {
                    mat.emission.contents = uiColor(
                        elementInfo(structure.atoms[i].el)?.hexValue ?? 0x94A3B8)
                    mat.emission.intensity = 0.05
                }
            }
        }
    }

    private func applyPerspective(animated: Bool) {
        let electronMode = perspective == .electrons
        let duration = animated ? 0.55 : 0.0
        electronGroup.isHidden = false
        bondGroup.isHidden = false
        SCNTransaction.begin()
        SCNTransaction.animationDuration = duration
        SCNTransaction.animationTimingFunction =
            CAMediaTimingFunction(name: .easeInEaseOut)
        // 键柱：电子视角淡到半透明细影，保留骨架参照；键视角全不透明
        for mat in bondMaterials {
            mat.transparency = electronMode ? 0.22 : 1.0
        }
        electronGroup.opacity = electronMode ? 1.0 : 0.0
        let scale: CGFloat = electronMode ? 1.0 : 0.55
        electronGroup.scale = SCNVector3(scale, scale, scale)
        // δ 标签只在键视角
        for node in labelGroup.childNodes where node.name == "delta-label" {
            node.opacity = electronMode ? 0 : 1
        }
        SCNTransaction.commit()
        if !electronMode {
            DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.05) { [weak self] in
                guard let self, self.perspective == .bonds else { return }
                self.electronGroup.isHidden = true
            }
        }
    }

    override func tick(time: Double, dt: Double) {
        guard perspective == .electrons else { return }
        // 电子对轻微呼吸/漂移（只动电子点，不动原子骨架）
        for item in electronNodes {
            let w = sin(time * 2.2 + item.phase * 1.37) * 0.018
            item.node.position = v3(item.base.x, item.base.y + w, item.base.z)
        }
        for item in seaNodes {
            let t = time * 0.9 + item.phase
            item.node.position = v3(
                item.center.x + cos(t) * item.radius,
                item.center.y + sin(t * 1.3) * item.radius * 0.6,
                item.center.z + sin(t) * item.radius)
        }
    }

    func pickAtom(at point: CGPoint, in view: SCNView) -> Int? {
        let hits = view.hitTest(point, options: [
            SCNHitTestOption.rootNode: group,
            SCNHitTestOption.ignoreHiddenNodes: true,
        ])
        for hit in hits {
            var node: SCNNode? = hit.node
            while let n = node {
                if let name = n.name, name.hasPrefix("atom-"),
                   let idx = Int(name.dropFirst(5)) {
                    return idx
                }
                node = n.parent
            }
        }
        return nil
    }
}

final class SubstanceStructureCoordinator: NSObject {
    var controller: SubstanceStructureSceneController?
    var onSelectAtom: ((Int?) -> Void)?
    weak var sceneView: SCNView?

    @objc func handleTap(_ gesture: UITapGestureRecognizer) {
        guard let view = sceneView, let controller else { return }
        if let idx = controller.pickAtom(at: gesture.location(in: view), in: view) {
            onSelectAtom?(idx)
        }
    }
}

struct SubstanceStructureSceneView: UIViewRepresentable {
    var structure: SubstanceStructure
    var perspective: StructurePerspective
    var fillMode: StructureFillMode
    var showLabels: Bool
    var selected: Int?
    var autoRotate: Bool
    var resetToken: Int
    var isActive: Bool
    var onSelectAtom: ((Int?) -> Void)? = nil

    func makeCoordinator() -> SubstanceStructureCoordinator {
        SubstanceStructureCoordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let controller = SubstanceStructureSceneController(structure: structure)
        context.coordinator.controller = controller
        context.coordinator.onSelectAtom = onSelectAtom
        let view = SCNView()
        Chem3D.configure(view, stage: controller.stage, interactive: true)
        view.delegate = controller
        context.coordinator.sceneView = view
        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(SubstanceStructureCoordinator.handleTap(_:)))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.onSelectAtom = onSelectAtom
        var controller = context.coordinator.controller
        if controller == nil || controller?.structure.id != structure.id {
            controller = SubstanceStructureSceneController(structure: structure)
            context.coordinator.controller = controller
            Chem3D.configure(view, stage: controller!.stage, interactive: true)
            view.delegate = controller
        }
        guard let controller else { return }
        controller.autoRotate = autoRotate
        controller.apply(perspective: perspective, fillMode: fillMode,
                         showLabels: showLabels, selected: selected)
        controller.applyCamera(zoom: 1, resetToken: resetToken)
        if view.bounds.height > 1 {
            controller.adaptFOV(aspect: Double(view.bounds.width / view.bounds.height))
        }
        view.isPlaying = isActive
        view.rendersContinuously = isActive
    }

    static func dismantleUIView(_ view: SCNView,
                                coordinator: SubstanceStructureCoordinator) {
        view.isPlaying = false
        view.rendersContinuously = false
        view.delegate = nil
        view.scene = nil
        view.pointOfView = nil
        coordinator.controller = nil
        coordinator.onSelectAtom = nil
        coordinator.sceneView = nil
    }
}
