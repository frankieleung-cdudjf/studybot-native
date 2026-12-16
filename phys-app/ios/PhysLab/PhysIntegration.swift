import SwiftUI
import WebKit

// MARK: - 五线集成适配层
//
// 数据线 phys-data.json（51 个 sceneKind 枚举）→ 3D 线 Phys3D.swift
// （25 个真 3D 场景）在此映射；例题/考场解析按 topicKey 关键词映射到
// 实验/模型/专区/考点/公式详情；DIY 入口与步骤编排在此接线。
// 骨架线 Phys3DPlaceholder.swift 已由本文件 + Phys3D.swift +
// PhysDiy.swift 整体替换。

// MARK: - sceneKind 映射（数据 51 枚举 → 3D 25 场景）

enum PhysSceneMap {
    /// 3D 线已实现的 25 个场景
    static let implemented: Set<String> = [
        "incline", "projectile", "uniformAccel", "circular", "orbit",
        "orbitTransfer", "collision", "pendulum", "spring", "wave",
        "friction", "atwood", "damped", "circuit", "capacitor",
        "electricField", "magneticField", "compositeField", "induction",
        "acGenerator", "transformer", "opticsLens", "interference",
        "gas", "photoelectric",
    ]

    /// 未直接实现的枚举 → 物理上最接近的已实现场景（不崩、不空台）
    static let approx: [String: String] = [
        "atomic": "photoelectric",        // 原子结构 → 光子/能级微观台
        "boardBlock": "friction",         // 板块相对滑动 → 传送带摩擦台
        "connectedBodies": "atwood",      // 连接体 → 阿特伍德机
        "conveyorBelt": "friction",       // 传送带 → 摩擦台
        "cyclotron": "magneticField",     // 回旋加速 → 磁场圆周
        "doppler": "wave",                // 多普勒 → 机械波
        "doubleRod": "induction",         // 双棒 → 电磁感应
        "electronDrift": "circuit",       // 电子漂移 → 电路微观视角
        "emWave": "wave",                 // 电磁波 → 波传播台
        "energy": "spring",               // 能量转化 → 弹簧能量柱台
        "forceSynthesis": "incline",      // 力的合成 → 斜面受力台
        "frameField": "compositeField",   // 等效重力/参考系场 → 复合场
        "freeFall": "uniformAccel",       // 自由落体 → 匀变速纸带台
        "hallEffect": "compositeField",   // 霍尔效应 → 复合场电荷分离
        "lcOscillation": "spring",        // LC 振荡 → 振子能量交换类比
        "magneticCircle": "magneticField",// 磁聚焦圆 → 磁场圆周
        "massSpectrometer": "compositeField", // 质谱仪 → 速度选择+磁偏转
        "nuclear": "photoelectric",       // 原子核 → 微观粒子台
        "polarization": "interference",   // 偏振 → 光波动台
        "powerSource": "circuit",         // 电源电动势 → 直流电路台
        "reactance": "acGenerator",       // 感抗容抗 → 交流台
        "rectifier": "acGenerator",       // 整流 → 交流台
        "resonance": "damped",            // 共振 → 阻尼共振台
        "sensor": "circuit",              // 传感器 → 电路台
        "shielding": "electricField",     // 静电屏蔽 → 电场台
        "standingWave": "wave",           // 驻波 → 机械波
        "thermal": "gas",                 // 热学 → 气体分子台
        "tickerTape": "uniformAccel",     // 打点纸带 → 匀变速台
        "totalReflection": "opticsLens",  // 全反射 → 几何光学台
        "velocitySelector": "compositeField", // 速度选择器 → 复合场
    ]

    static func mapped(_ raw: String, title: String = "") -> String {
        // 标题细化：变轨/双星用霍曼转移台，竖直圆周用圆周台双视角
        if raw == "orbit", title.contains("变轨") || title.contains("双星") {
            return "orbitTransfer"
        }
        if implemented.contains(raw) { return raw }
        return approx[raw] ?? "incline"
    }
}

/// 3D 舞台容器：真 3D 场景（Phys3D.swift）+ 双视角（宏观↔微观/场/分离）
struct PhysStageView: View {
    var sceneKind: String
    var title: String = ""

    var body: some View {
        PhysSceneView(sceneKind: PhysSceneMap.mapped(sceneKind, title: title),
                      params: [:], dualView: true)
            // 3D 仪表盘控件封顶字号，AX 大字体下不撑宽整页（正文不受限）
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                        style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner,
                                 style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1))
    }
}

// MARK: - 横线分数公式渲染
//
// 数据线表达式分数用分数斜线 ⁄ 标记，此处排为真横线分数：
// 分子在上、分母在下、横线只覆盖分子分母宽度（手写规范）。

struct PhysFormulaText: View {
    var expression: String
    var fontSize: CGFloat = 17
    var weight: Font.Weight = .semibold

    private enum Segment {
        case text(String)
        case fraction(String, String)
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .center, spacing: 1) {
                ForEach(Array(segments.enumerated()), id: \.offset) { _, seg in
                    switch seg {
                    case .text(let t):
                        Text(t)
                            .font(.system(size: fontSize, weight: weight,
                                          design: .monospaced))
                    case .fraction(let num, let den):
                        VStack(spacing: 1) {
                            Text(num)
                                .font(.system(size: fontSize * 0.82,
                                              weight: weight,
                                              design: .monospaced))
                            Rectangle()
                                .frame(height: max(1.2, fontSize * 0.07))
                            Text(den)
                                .font(.system(size: fontSize * 0.82,
                                              weight: weight,
                                              design: .monospaced))
                        }
                        .fixedSize()
                        .padding(.horizontal, 2)
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .accessibilityLabel(expression.replacingOccurrences(of: "⁄",
                                                            with: "分之"))
    }

    /// 按 ⁄ 切分：分子向左扩到上一个顶层运算符/未配对左括号，
    /// 分母向右扩到下一个顶层运算符/未配对右括号（括号配平感知）。
    private var segments: [Segment] {
        let chars = Array(expression)
        let ops: Set<Character> = ["＝", "=", "＋", "+", "－", "-", "×", "·",
                                   "，", ",", "；", ";", " "]
        var result: [Segment] = []
        var i = 0
        var pendingStart = 0
        while i < chars.count {
            if chars[i] == "⁄" {
                // 分子左界
                var left = i - 1
                var depth = 0
                while left >= pendingStart {
                    let c = chars[left]
                    if c == "）" || c == ")" { depth += 1 }
                    else if c == "（" || c == "(" {
                        if depth == 0 { break }
                        depth -= 1
                    } else if depth == 0 && ops.contains(c) { break }
                    left -= 1
                }
                let numStart = left + 1
                // 分母右界
                var right = i + 1
                depth = 0
                while right < chars.count {
                    let c = chars[right]
                    if c == "（" || c == "(" {
                        // 分母后跟注释括号（如 Δt（Δt→0））不并入分母
                        if depth == 0 && right > i + 1 { break }
                        depth += 1
                    }
                    else if c == "）" || c == ")" {
                        if depth == 0 { break }
                        depth -= 1
                    } else if depth == 0 && ops.contains(c) { break }
                    right += 1
                }
                if numStart > pendingStart {
                    result.append(.text(String(chars[pendingStart..<numStart])))
                }
                let num = String(chars[numStart..<i])
                let den = String(chars[(i + 1)..<right])
                if num.isEmpty || den.isEmpty {
                    result.append(.text(String(chars[pendingStart..<right])))
                } else {
                    result.append(.fraction(num, den))
                }
                i = right
                pendingStart = right
            } else {
                i += 1
            }
        }
        if pendingStart < chars.count {
            result.append(.text(String(chars[pendingStart...])))
        }
        return result.isEmpty ? [.text(expression)] : result
    }
}

// MARK: - 例题 / 考场解析 topicKey 映射
//
// 例题线 50 个 topicKey（296 题 / 300 条解析）与数据线实验/模型/考点
// 无共享 id，按标题关键词打分映射（别名表经脚本验证：实验 91/91、
// 模型 84/84、考点标题+章名 372/372、公式 158/158 均有命中）。

enum PhysTopicMap {
    static let aliases: [String: [String]] = [
        "emf-dc-ac": ["电动势", "发电机", "内阻", "电源"],
        "compound-field": ["复合场", "速度选择", "质谱", "回旋", "电磁流量", "磁流体", "霍尔", "三场"],
        "ticker-timer": ["打点", "纸带"],
        "newton-second-experiment": ["牛顿第二定律实验", "加速度与力", "验证牛顿"],
        "mechanical-energy-experiment": ["机械能守恒实验", "验证机械能"],
        "pendulum-gravity": ["单摆", "测重力加速度", "摆长", "摆钟"],
        "resistance-measurement": ["电阻测量", "测电阻", "电阻率", "伏安", "多用电表", "电表改装", "欧姆表"],
        "sensor": ["传感器", "热敏", "光敏"],
        "conveyor-belt": ["传送带", "板块"],
        "vertical-circle": ["竖直面圆周", "竖直圆", "绳模型", "杆模型", "圆锥摆", "汽车过桥", "火车转弯"],
        "double-star-satellite": ["双星", "卫星", "变轨", "同步卫星", "宇宙速度"],
        "collision": ["碰撞", "动量守恒验证", "斜槽"],
        "projectile": ["平抛", "斜抛", "抛体", "曲线运动", "运动合成", "运动分解", "小船渡河", "绳拉船", "合成与分解"],
        "inclined-plane": ["斜面"],
        "spring-elastic": ["弹簧", "胡克", "弹性势能"],
        "connected-bodies": ["连接体", "整体法", "隔离法"],
        "kinematics-graph": ["图像", "位移时间", "速度时间", "追及", "相遇", "频闪"],
        "uniform-acceleration": ["匀变速", "匀加速", "刹车", "匀速直线", "速度随时间", "加速度", "速度", "位移", "质点", "参考系", "逐差法", "比例规律", "时刻", "相对运动", "多过程"],
        "free-fall": ["自由落体", "竖直上抛", "落体"],
        "friction": ["摩擦"],
        "force-equilibrium": ["受力分析", "共点力", "力的合成", "力的分解", "相互作用", "弹力", "重力", "平衡条件", "矢量", "标量", "正交分解", "动态平衡", "叠放", "合力", "分力"],
        "newton-laws": ["牛顿运动定律", "牛顿第一", "牛顿第三", "超重", "失重", "惯性", "作用力与反作用力", "牛顿第二定律", "单位制", "临界"],
        "circular-motion": ["圆周", "向心力", "角速度", "线速度", "向心加速度", "离心"],
        "gravitation": ["万有引力", "天体", "开普勒", "引力", "行星", "多星", "黑洞", "逃逸", "环绕"],
        "work-power": ["功与功率", "功率", "做功", "功的", "功与速度", "机车启动", "功能关系", "能源", "太阳能", "风能", "节能", "储能", "碳中和", "电能输送", "耗散"],
        "kinetic-energy": ["动能定理", "动能"],
        "mechanical-energy": ["机械能", "势能", "能量守恒"],
        "momentum": ["动量", "冲量", "反冲", "人船", "爆炸"],
        "vibration": ["振动", "简谐", "共振", "受迫振动", "弹簧振子", "频率与周期", "圆频率", "振幅", "相位"],
        "mechanical-wave": ["机械波", "波长", "波速", "驻波", "多普勒", "水波", "声波", "横波", "纵波", "绳波", "波的叠加"],
        "electric-field": ["电场", "场强", "电场线", "静电", "点电荷", "库仑", "尖端放电", "电荷"],
        "electric-potential": ["电势", "电势能", "电势差", "等势"],
        "capacitor": ["电容器", "电容"],
        "charged-particle-electric": ["带电粒子在电场", "示波管", "偏转电极", "类平抛", "电场加速", "电场偏转", "带电粒子"],
        "dc-circuit": ["直流电路", "闭合电路", "串联", "并联", "滑动变阻器", "路端电压", "焦耳", "电功", "电功率", "电路", "电阻", "电流", "电压", "欧姆定律", "能量转化效率"],
        "magnetic-field": ["磁场", "安培力", "磁感应强度", "磁感线", "电流磁效应", "磁现象", "通电导线", "磁聚焦", "螺旋运动"],
        "lorentz-force": ["洛伦兹", "带电粒子在磁场", "电子束"],
        "electromagnetic-induction": ["电磁感应", "感应电流", "楞次", "自感", "互感", "导体棒", "磁通量", "涡流", "切割磁感线", "法拉第", "双棒"],
        "alternating-current": ["交流电", "交变电流", "有效值", "正弦", "感抗", "容抗", "整流", "二极管", "电网", "智能电表", "直流与交流"],
        "transformer": ["变压器", "远距离输电", "输电"],
        "electromagnetic-wave": ["电磁振荡", "电磁波", "无线通信", "调制", "传感器应用"],
        "geometric-optics": ["折射", "全反射", "透镜", "光纤", "棱镜", "玻璃砖", "反射"],
        "wave-optics": ["干涉", "衍射", "偏振", "双缝", "薄膜", "惠更斯", "激光", "色散", "全息"],
        "molecular-theory": ["分子", "布朗", "油膜", "表面张力", "毛细", "扩散", "阿伏伽德罗"],
        "ideal-gas": ["气体", "等温", "等容", "等压", "理想气体", "压强", "玻意耳", "查理", "盖吕萨克", "克拉珀龙"],
        "thermodynamics": ["热力学", "内能", "热机", "比热容", "熵"],
        "photoelectric": ["光电效应", "光电管", "光子", "截止频率"],
        "atomic-structure": ["原子结构", "玻尔", "能级", "氢原子", "光谱", "原子"],
        "nuclear": ["原子核", "衰变", "放射性", "核反应", "裂变", "聚变", "半衰期", "射线", "质能", "结合能", "质量亏损", "核能"],
        "wave-particle": ["波粒二象性", "物质波", "德布罗意", "康普顿", "黑体", "量子", "不确定"],
    ]

    /// 专区/今日例题等固定主题串的直达映射（优先于关键词打分）
    static func specialKeys(for topic: String) -> [String]? {
        if topic.contains("电学双层") {
            return ["emf-dc-ac", "dc-circuit", "alternating-current",
                    "electric-field"]
        }
        if topic.contains("天体圆周") {
            return ["gravitation", "circular-motion",
                    "double-star-satellite", "vertical-circle"]
        }
        if topic.contains("波动单摆") {
            return ["pendulum-gravity", "mechanical-wave", "vibration",
                    "wave-optics"]
        }
        if topic.contains("电动势与闭合电路") {
            return ["emf-dc-ac", "dc-circuit"]
        }
        if topic.contains("洛伦兹力与复合场") {
            return ["compound-field", "lorentz-force"]
        }
        if topic.contains("天体圆周与变轨") {
            return ["gravitation", "double-star-satellite"]
        }
        if topic.contains("单摆与机械波") {
            return ["pendulum-gravity", "mechanical-wave"]
        }
        return nil
    }

    static func topicKeys(for topic: String) -> [String] {
        if let special = specialKeys(for: topic) { return special }
        var scored: [(Int, String)] = []
        for (key, words) in aliases {
            let score = words.filter { topic.contains($0) }
                .reduce(0) { $0 + $1.count }
            if score > 0 { scored.append((score, key)) }
        }
        scored.sort { $0.0 > $1.0 }
        return scored.prefix(2).map { $0.1 }
    }
}

// MARK: - 例题数据（phys-examples.json，296 题）

struct PhysExampleItem: Decodable, Identifiable, Hashable {
    var id: String
    var topicKey: String
    var topicTitle: String
    var stem: String
    var options: [String]
    var answer: String
    var analysis: String
    var figure: String?
    var source: String
    var difficulty: Int

    var isChoice: Bool { !options.isEmpty }
    /// 正确答案字母集合（支持多选，如 "BC"）
    var answerLetters: Set<String> {
        Set(answer.uppercased().filter { $0.isLetter }.map { String($0) })
    }
}

private struct PhysExamplesFile: Decodable {
    var examples: [PhysExampleItem]
}

struct PhysExamEntry: Decodable, Identifiable, Hashable {
    var id: String
    var topicKey: String
    var topicTitle: String
    var type: String
    var question: String
    var answer: String
    var principle: String
    var pitfall: String
    var variant: String
}

private struct PhysExamFile: Decodable {
    var entries: [PhysExamEntry]
}

enum PhysExampleStore {
    static let examples: [PhysExampleItem] = loadExamples()
    static let examEntries: [PhysExamEntry] = loadExam()

    private static func loadExamples() -> [PhysExampleItem] {
        guard let url = Bundle.main.url(forResource: "phys-examples",
                                        withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(PhysExamplesFile.self,
                                                      from: raw)
        else { return [] }
        return decoded.examples
    }

    private static func loadExam() -> [PhysExamEntry] {
        guard let url = Bundle.main.url(forResource: "phys-exam-analysis",
                                        withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(PhysExamFile.self,
                                                      from: raw)
        else { return [] }
        return decoded.entries
    }

    static func examples(forTopic topic: String,
                         limit: Int = 4) -> [PhysExampleItem] {
        let keys = PhysTopicMap.topicKeys(for: topic)
        var seen: Set<String> = []
        var result: [PhysExampleItem] = []
        for key in keys {
            for item in examples where item.topicKey == key {
                if seen.insert(item.id).inserted { result.append(item) }
                if result.count >= limit { return result }
            }
        }
        return result
    }

    static func examEntries(forTopic topic: String,
                            limit: Int = 6) -> [PhysExamEntry] {
        let keys = PhysTopicMap.topicKeys(for: topic)
        var seen: Set<String> = []
        var result: [PhysExamEntry] = []
        for key in keys {
            for entry in examEntries where entry.topicKey == key {
                if seen.insert(entry.id).inserted { result.append(entry) }
                if result.count >= limit { return result }
            }
        }
        return result
    }
}

// MARK: - 题图 SVG 渲染（题库原图，187 题带图）

struct PhysSVGFigureView: View {
    var svg: String

    private var aspect: CGFloat {
        // viewBox="0 0 w h" → h/w
        guard let range = svg.range(of: "viewBox=\""),
              let end = svg[range.upperBound...].firstIndex(of: "\"")
        else { return 0.66 }
        let parts = svg[range.upperBound..<end]
            .split(separator: " ").compactMap { Double($0) }
        guard parts.count == 4, parts[2] > 0 else { return 0.66 }
        return CGFloat(parts[3] / parts[2])
    }

    var body: some View {
        PhysSVGWebView(svg: svg)
            .aspectRatio(1 / max(aspect, 0.3), contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: 360)
        .background(Color.white,
                    in: RoundedRectangle(cornerRadius: 12,
                                         style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityLabel("题目配图")
    }
}

private struct PhysSVGWebView: UIViewRepresentable {
    var svg: String

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .white
        web.scrollView.isScrollEnabled = false
        web.scrollView.bounces = false
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        let html = """
        <!DOCTYPE html><html><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>html,body{margin:0;padding:0;background:#fff}
        svg{display:block;width:100%;height:auto}</style></head>
        <body>\(svg)</body></html>
        """
        web.loadHTMLString(html, baseURL: nil)
    }
}

// MARK: - 例题区（真题/模拟 296 题按 topicKey 映射，提交后揭晓）

struct PhysExampleSectionView: View {
    var topic: String
    var exampleIds: [String] = []
    @State private var picked: [String: Set<Int>] = [:]
    @State private var revealed: Set<String> = []

    private var items: [PhysExampleItem] {
        PhysExampleStore.examples(forTopic: topic)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(
                title: "例题练一练",
                subtitle: items.isEmpty
                    ? "点选作答，提交后揭晓解析"
                    : "\(items.first?.topicTitle ?? "") · 点选作答，提交后揭晓解析",
                color: Color(red: 0.15, green: 0.72, blue: 0.40))
            if items.isEmpty {
                Text("本主题例题正在整理，可先看上方原理与考场解析。")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(items) { q in
                exampleCard(q)
                if q.id != items.last?.id { Divider() }
            }
        }
        .physCard()
    }

    @ViewBuilder
    private func exampleCard(_ q: PhysExampleItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                TagPill(text: q.isChoice ? "选择题" : "解答题",
                        color: Theme.accent)
                TagPill(text: ["", "基础", "中档", "较难"][min(max(q.difficulty, 0), 3)],
                        color: Theme.amber)
                Spacer(minLength: 0)
            }
            Text(q.stem).font(.subheadline.weight(.medium))
            if let figure = q.figure, !figure.isEmpty {
                PhysSVGFigureView(svg: figure)
            }
            if q.isChoice {
                ForEach(Array(q.options.enumerated()), id: \.offset) { i, option in
                    optionRow(q: q, index: i, text: option)
                }
            }
            if revealed.contains(q.id) {
                VStack(alignment: .leading, spacing: 8) {
                    if q.isChoice {
                        let pickedLetters = Set((picked[q.id] ?? [])
                            .map { ["A", "B", "C", "D", "E"][min($0, 4)] })
                        let correct = pickedLetters == q.answerLetters
                        Label(correct ? "答对了" : "再想想，正确答案 \(q.answer)",
                              systemImage: correct
                                  ? "checkmark.circle.fill"
                                  : "xmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(correct ? Color.green : Color.red)
                    } else {
                        Text("参考答案").font(.subheadline.weight(.semibold))
                        Text(q.answer).font(.subheadline)
                    }
                    Text(q.analysis).font(.subheadline)
                    if !q.source.isEmpty {
                        Text(q.source)
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.cardMuted,
                            in: RoundedRectangle(cornerRadius: 12,
                                                 style: .continuous))
            } else {
                Button {
                    revealed.insert(q.id)
                } label: {
                    Label(q.isChoice ? "提交并看解析" : "查看参考答案与解析",
                          systemImage: "paperplane.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .disabled(q.isChoice && (picked[q.id] ?? []).isEmpty)
            }
        }
    }

    private func optionRow(q: PhysExampleItem, index: Int,
                           text: String) -> some View {
        let letter = ["A", "B", "C", "D", "E"][min(index, 4)]
        let isPicked = (picked[q.id] ?? []).contains(index)
        let isAnswer = revealed.contains(q.id)
            && q.answerLetters.contains(letter)
        return Button {
            guard !revealed.contains(q.id) else { return }
            var set = picked[q.id] ?? []
            if set.contains(index) { set.remove(index) }
            else { set.insert(index) }
            picked[q.id] = set
        } label: {
            HStack(spacing: 10) {
                Text(letter)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isPicked || isAnswer
                                     ? Color.white : Theme.accent)
                    .frame(width: 24, height: 24)
                    .background(isAnswer ? Color.green
                                : (isPicked ? Theme.accent
                                   : Theme.accent.opacity(0.14)),
                                in: Circle())
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background(Theme.cardMuted,
                        in: RoundedRectangle(cornerRadius: 12,
                                             style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 考场解析区（300 条五段式按 topicKey 映射，点开揭晓）

struct PhysExamAnalysisSectionView: View {
    var title: String
    var points: [String] = []
    @State private var opened: Set<String> = []

    private var entries: [PhysExamEntry] {
        PhysExampleStore.examEntries(forTopic: title)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "考场解析",
                          subtitle: "这个主题在考场上怎么问、怎么答",
                          color: Color(red: 0.85, green: 0.35, blue: 0.90))
            if entries.isEmpty {
                let shown = points.isEmpty
                    ? ["实验原理与公式推导：先写原理式，再代入数据，注意单位与有效数字。",
                       "误差分析：区分系统误差与偶然误差，指出减小误差的具体操作。",
                       "图像处理：斜率、截距的物理意义是高频得分点。"]
                    : points
                ForEach(Array(shown.enumerated()), id: \.offset) { i, point in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(i + 1)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(Color(red: 0.85, green: 0.35,
                                              blue: 0.90), in: Circle())
                        Text(point).font(.subheadline)
                        Spacer(minLength: 0)
                    }
                }
            } else {
                ForEach(entries) { entry in
                    entryCard(entry)
                }
                if !points.isEmpty {
                    Text("本实验要点：\(points.joined(separator: "；"))")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .physCard()
    }

    @ViewBuilder
    private func entryCard(_ entry: PhysExamEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                TagPill(text: entry.type,
                        color: Color(red: 0.85, green: 0.35, blue: 0.90))
                Spacer(minLength: 0)
                Image(systemName: opened.contains(entry.id)
                      ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(entry.question).font(.subheadline.weight(.medium))
            if opened.contains(entry.id) {
                VStack(alignment: .leading, spacing: 6) {
                    labeled("答", entry.answer)
                    labeled("理", entry.principle)
                    labeled("坑", entry.pitfall)
                    labeled("变", entry.variant)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.cardMuted,
                            in: RoundedRectangle(cornerRadius: 12,
                                                 style: .continuous))
            } else {
                Text("点一下揭晓回答、原理、易错与变式")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(Theme.cardMuted.opacity(0.55),
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            if opened.contains(entry.id) { opened.remove(entry.id) }
            else { opened.insert(entry.id) }
        }
    }

    private func labeled(_ tag: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(tag)
                .font(.caption2.weight(.bold)).foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color(red: 0.85, green: 0.35, blue: 0.90),
                            in: Circle())
            Text(text).font(.subheadline)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - DIY 实验台入口（69 实验 / 290 槽位，PhysDiy.swift）

struct PhysDIYSectionView: View {
    var experimentTitle: String
    var apparatus: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "DIY 实验台",
                          subtitle: "亲手搭建：选器材、调条件、选错看真实后果",
                          color: Theme.amber)
            Text("69 个实验、290 个槽位、1160 个选项。重点台面：电路交直流、复合场、单摆测 g、波长测量。")
                .font(.subheadline).foregroundStyle(.secondary)
            NavigationLink {
                PhysDiyView()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                    Text("进入 DIY 实验台")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(Theme.tileGradient(3),
                            in: RoundedRectangle(cornerRadius: 14,
                                                 style: .continuous))
            }
            .buttonStyle(PressableStyle())
            if !apparatus.isEmpty {
                Text("本实验器材：\(apparatus.joined(separator: "、"))")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .physCard()
    }
}

// MARK: - 步骤编排（phys-steps.json 69 实验 367 步，实验室自动化叙事）

struct PhysStepsSectionView: View {
    var experimentTitle: String
    @State private var index = 0
    @State private var autoPlay = false

    private var matched: (topic: String, steps: [PhysStep])? {
        PhysStepsMatcher.match(title: experimentTitle)
    }

    var body: some View {
        if let matched, !matched.steps.isEmpty {
            let steps = matched.steps
            let step = steps[min(index, steps.count - 1)]
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "步骤编排演示",
                              subtitle: "\(matched.topic) · 共 \(steps.count) 步，夹具与器材自演",
                              color: Color(red: 0.05, green: 0.62, blue: 0.75))
                HStack(spacing: 6) {
                    TagPill(text: "第 \(min(index, steps.count - 1) + 1)/\(steps.count) 步",
                            color: Theme.accent)
                    TagPill(text: PhysStepsMatcher.actionName(step.action),
                            color: Theme.amber)
                    Spacer(minLength: 0)
                }
                Text(step.title).font(.headline)
                Text(step.description).font(.subheadline)
                Text(step.narration)
                    .font(.caption).foregroundStyle(.secondary)
                Text("镜头：\(step.cameraHint)")
                    .font(.caption).foregroundStyle(.secondary)
                ProgressView(value: Double(min(index, steps.count - 1) + 1),
                             total: Double(steps.count))
                    .tint(Theme.accent)
                HStack(spacing: 12) {
                    Button {
                        autoPlay = false
                        index = max(0, index - 1)
                    } label: {
                        Label("上一步", systemImage: "chevron.left")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .disabled(index == 0)
                    Button {
                        autoPlay.toggle()
                    } label: {
                        Label(autoPlay ? "暂停" : "自动播放",
                              systemImage: autoPlay ? "pause.fill" : "play.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    Button {
                        autoPlay = false
                        index = min(steps.count - 1, index + 1)
                    } label: {
                        Label("下一步", systemImage: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .disabled(index >= steps.count - 1)
                }
            }
            .physCard()
            .task(id: autoPlay) {
                guard autoPlay else { return }
                while autoPlay && index < steps.count - 1 {
                    try? await Task.sleep(nanoseconds: 2_600_000_000)
                    if !autoPlay { break }
                    index += 1
                }
                autoPlay = false
            }
        }
    }
}

enum PhysStepsMatcher {
    private struct File: Decodable {
        struct Item: Decodable {
            var experimentId: String
            var experimentTopic: String
            var steps: [PhysStep]
        }
        var experiments: [Item]
    }

    static let items: [(topic: String, steps: [PhysStep])] = {
        guard let url = Bundle.main.url(forResource: "phys-steps",
                                        withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(File.self, from: raw)
        else { return [] }
        return decoded.experiments.map { ($0.experimentTopic, $0.steps) }
    }()

    /// 标题二元组重叠打分匹配（数据线实验名与 DIY 步骤名不完全一致）
    static func match(title: String) -> (topic: String, steps: [PhysStep])? {
        func bigrams(_ s: String) -> Set<String> {
            let chars = Array(s.filter { !$0.isWhitespace })
            guard chars.count > 1 else { return [s] }
            return Set((0..<(chars.count - 1)).map {
                String(chars[$0...($0 + 1)])
            })
        }
        let target = bigrams(title)
        var best: (score: Double, topic: String, steps: [PhysStep])?
        for item in items {
            let grams = bigrams(item.topic)
            let overlap = target.intersection(grams).count
            guard overlap > 0 else { continue }
            let score = Double(overlap)
                / Double(max(min(target.count, grams.count), 1))
            if best == nil || score > best!.score {
                best = (score, item.topic, item.steps)
            }
        }
        guard let best, best.score >= 0.34 else { return nil }
        return (best.topic, best.steps)
    }

    static func actionName(_ action: String) -> String {
        switch action {
        case "assemble": return "组装就位"
        case "adjust": return "调节机构"
        case "measure": return "测量"
        case "read": return "读数"
        case "ignite": return "点火加热"
        case "release": return "释放运动"
        case "connect": return "接线连接"
        case "clampLift": return "夹具升降"
        case "pour": return "倾倒液体"
        case "weigh": return "称量"
        default: return "演示"
        }
    }
}
