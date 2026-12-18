import SwiftUI

// MARK: - 3D 下方「全过程详情解析区」（工业专区 / 实验 3D / 反应 3D 共用）
//
// 设计原则：3D 模型内只保留简短标注（仪器名 / 装置名牌），不堆文字、不拥挤；
// 仪器作用、操作、现象、产物、方程式全部放到 3D 下方的分步卡里逐条讲清，
// 并附「预想考场所有可能问题」的分析视角 examAngles：
//   考什么 / 易错点 / 条件理由 / 分离提纯 / 产率计算 / 绿色与循环 / 安全与守恒。
// 当前步与 3D 高亮同步，点分步卡可跳步（回调驱动 3D）。

/// 一步全过程解析（工业步骤 / 实验步骤 / 反应过程统一结构）
struct ProcessStepAnalysis: Identifiable, Hashable {
    var id: String
    var title: String
    var apparatus: String = ""        // 仪器 / 装置名（模型内简标对应物）
    var apparatusRole: String = ""    // 仪器作用
    var operation: String = ""        // 操作 / 进料与控制
    var phenomenon: String = ""       // 现象 / 观察点
    var product: String = ""          // 本步产物 / 去向
    var equation: String = ""         // 方程式文本（条件单独字段）
    var condition: String = ""        // 条件（渲染在等号上方）
    var note: String = ""             // 补充提醒

    init(id: String, title: String, apparatus: String = "",
         apparatusRole: String = "", operation: String = "",
         phenomenon: String = "", product: String = "",
         equation: String = "", condition: String = "", note: String = "") {
        self.id = id; self.title = title; self.apparatus = apparatus
        self.apparatusRole = apparatusRole; self.operation = operation
        self.phenomenon = phenomenon; self.product = product
        self.equation = equation; self.condition = condition; self.note = note
    }
}

/// 考场分析视角一条（examAngles）
struct ExamAngle: Identifiable, Hashable {
    var id: String { category + "|" + title }
    var category: String   // 考什么 / 易错点 / 条件理由 / 分离提纯 / 产率计算 / 绿色与循环 / 安全与守恒
    var title: String
    var detail: String

    init(_ category: String, _ title: String, _ detail: String) {
        self.category = category; self.title = title; self.detail = detail
    }

    static let categories = ["考什么", "易错点", "条件理由", "分离提纯",
                             "产率计算", "绿色与循环", "安全与守恒"]
    var icon: String {
        switch category {
        case "考什么": return "target"
        case "易错点": return "exclamationmark.triangle.fill"
        case "条件理由": return chemSymbol("thermometer.sun.fill")
        case "分离提纯": return "line.3.horizontal.decrease.circle.fill"
        case "产率计算": return "percent"
        case "绿色与循环": return "leaf.fill"
        default: return chemSymbol("shield.lefthalf.filled")
        }
    }
    var tint: Color {
        switch category {
        case "考什么": return Theme.teal
        case "易错点": return .red
        case "条件理由": return .orange
        case "分离提纯": return .blue
        case "产率计算": return .purple
        case "绿色与循环": return .green
        default: return Color(red: 0.55, green: 0.35, blue: 0.10)
        }
    }
}

// MARK: - 解析区视图（3D 正下方）

struct ProcessAnalysisSection: View {
    var title: String = "全过程详情解析"
    var subtitle: String = "模型内仅简标，仪器作用与产物标注都在这里逐条讲清"
    var steps: [ProcessStepAnalysis]
    var examAngles: [ExamAngle] = []
    /// 与 3D 当前步同步（nil 表示无 3D 联动，纯阅读）
    var currentStep: Int? = nil
    var onSelectStep: ((Int) -> Void)? = nil

    @State private var expanded: Set<String> = []
    @State private var angleFilter = "全部"
    @State private var showAllAngles = false

    private var angleCategories: [String] {
        let present = ExamAngle.categories.filter { cat in
            examAngles.contains { $0.category == cat }
        }
        let extra = examAngles.map(\.category).filter { !present.contains($0) }
        return ["全部"] + present + Array(Set(extra)).sorted()
    }
    private var visibleAngles: [ExamAngle] {
        let pool = angleFilter == "全部" ? examAngles
            : examAngles.filter { $0.category == angleFilter }
        return showAllAngles || angleFilter != "全部" ? pool : Array(pool.prefix(7))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Label(title, systemImage: chemSymbol("list.bullet.rectangle.portrait.fill"))
                    .font(.headline).foregroundStyle(Theme.teal)
                Text(subtitle)
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if steps.isEmpty {
                Text("暂无分步解析数据。")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                    stepCard(index: index, step: step)
                }
            }
            if !examAngles.isEmpty {
                Divider()
                examAnglesSection
            }
        }
        .chemCard()
        .animation(.spring(response: 0.45, dampingFraction: 0.85),
                   value: currentStep)
        .animation(.spring(response: 0.45, dampingFraction: 0.85),
                   value: expanded)
        .onChange(of: currentStep) { newValue in
            // 3D 推进到哪一步，下方自动展开哪一步的解析卡
            if let i = newValue, steps.indices.contains(i) {
                expanded.insert(steps[i].id)
            }
        }
        .onAppear {
            if let i = currentStep, steps.indices.contains(i) {
                expanded.insert(steps[i].id)
            } else if let first = steps.first {
                expanded.insert(first.id)
            }
        }
    }

    // MARK: 分步卡：仪器作用 / 操作 / 现象 / 产物 / 方程式

    private func stepCard(index: Int, step: ProcessStepAnalysis) -> some View {
        let isCurrent = currentStep == index
        let isOpen = expanded.contains(step.id) || isCurrent
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
                    if expanded.contains(step.id), !isCurrent {
                        expanded.remove(step.id)
                    } else {
                        expanded.insert(step.id)
                    }
                    onSelectStep?(index)
                }
            } label: {
                HStack(alignment: .center, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.subheadline.bold()).foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(isCurrent
                                    ? AnyShapeStyle(Theme.heroGradient)
                                    : AnyShapeStyle(Color.secondary.opacity(0.45)),
                                    in: Circle())
                        .scaleEffect(isCurrent ? 1.14 : 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.title)
                            .font(.body.weight(isCurrent ? .bold : .semibold))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        if !step.apparatus.isEmpty {
                            Text(step.apparatus)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.teal)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Spacer(minLength: 4)
                    if isCurrent {
                        TagChip(text: "3D 进行中", tint: .orange)
                    }
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 44)
                }
                .frame(minHeight: 52)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityLabel("第 \(index + 1) 步 \(step.title)")

            if isOpen {
                VStack(alignment: .leading, spacing: 10) {
                    if !step.equation.isEmpty {
                        EquationText(item: EquationItem(
                            equation: step.equation, condition: step.condition),
                            fontSize: 17)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.teal.opacity(0.08),
                                        in: RoundedRectangle(cornerRadius: 12,
                                                             style: .continuous))
                    }
                    fieldRow(icon: "wrench.and.screwdriver.fill", label: "仪器作用",
                             text: step.apparatusRole, tint: Theme.teal)
                    fieldRow(icon: "hand.tap.fill", label: "操作",
                             text: step.operation, tint: .blue)
                    fieldRow(icon: "eye.fill", label: "现象",
                             text: step.phenomenon, tint: .orange)
                    fieldRow(icon: "shippingbox.fill", label: "产物与去向",
                             text: step.product, tint: .green)
                    fieldRow(icon: "lightbulb.fill", label: "提醒",
                             text: step.note,
                             tint: Color(red: 0.55, green: 0.30, blue: 0.95))
                }
                .padding(.leading, 44)
                .padding(.bottom, 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 12)
        .background(isCurrent ? Theme.teal.opacity(0.10) : Theme.background.opacity(0.55),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(isCurrent ? Theme.teal.opacity(0.55) : Theme.cardStroke,
                    lineWidth: isCurrent ? 1.6 : 1))
    }

    @ViewBuilder
    private func fieldRow(icon: String, label: String, text: String,
                          tint: Color) -> some View {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: icon)
                    .font(.caption.weight(.bold)).foregroundStyle(tint)
                    .frame(width: 26, height: 26)
                    .background(tint.opacity(0.13), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(.caption.weight(.bold)).foregroundStyle(tint)
                    ChemText(text: subscriptedFormula(text), size: 16)
                }
                Spacer(minLength: 0)
            }
        }
    }

    // MARK: examAngles：预想考场所有可能问题

    private var examAnglesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Label("考场视角全解析（examAngles）",
                      systemImage: "graduationcap.fill")
                    .font(.headline).foregroundStyle(Theme.teal)
                Text("预想考场所有可能问法：考什么、易错、条件理由、分离、产率、绿色与循环逐项过。")
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ChipRow(options: angleCategories, selection: $angleFilter)
            ForEach(visibleAngles) { angle in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: angle.icon)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(angle.tint)
                        .frame(width: 38, height: 38)
                        .background(angle.tint.opacity(0.13),
                                    in: RoundedRectangle(cornerRadius: 11,
                                                         style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            TagChip(text: angle.category, tint: angle.tint)
                            Text(angle.title)
                                .font(.subheadline.weight(.bold))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        ChemText(text: subscriptedFormula(angle.detail), size: 16)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.background.opacity(0.55),
                            in: RoundedRectangle(cornerRadius: 14,
                                                 style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if angleFilter == "全部", examAngles.count > 7 {
                Button {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                        showAllAngles.toggle()
                    }
                } label: {
                    Label(showAllAngles ? "收起" : "展开全部 \(examAngles.count) 条考场视角",
                          systemImage: showAllAngles ? "chevron.up" : "chevron.down")
                        .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.heroGradient, in: Capsule())
                }
                .buttonStyle(PressableStyle(scale: 0.97))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85),
                   value: angleFilter)
        .animation(.spring(response: 0.45, dampingFraction: 0.85),
                   value: showAllAngles)
    }
}

// MARK: - 仪器作用词典（实验室仪器 + 工业装置，关键词匹配）

enum ApparatusRoleCatalog {
    /// (关键词, 作用) —— 顺序即优先级，长词在前避免误配
    static let table: [(String, String)] = [
        // 工业装置
        ("合成塔", "高压催化合成的核心反应器：气体在催化剂床层上反应，内设换热器回收反应热预热原料气。"),
        ("转化器", "催化氧化/转化反应器：气体通过多层催化剂床层分段转化，段间换热控温防催化剂烧结。"),
        ("接触室", "SO2 催化氧化为 SO3 的场所，V2O5 催化剂、约 400~500 ℃，分段转化提高转化率。"),
        ("吸收塔", "气液逆流接触吸收：气体自下而上、吸收液自上而下，增大接触面积使吸收更完全。"),
        ("碳化塔", "通 CO2 使溶液碳酸化析出 NaHCO3 晶体，塔内冷却带走反应热、控制结晶。"),
        ("氨化", "先通氨使盐水呈碱性并增大 CO2 吸收量，是碳化析晶的前提。"),
        ("电解槽", "电解反应场所：阳极氧化、阴极还原；隔膜/离子交换膜分隔两极产物防混合爆炸与副反应。"),
        ("离子交换膜", "只允许 Na⁺ 通过、阻止 Cl⁻ 与 OH⁻ 迁移，保证 NaOH 纯度并防 Cl2 与 H2 混合。"),
        ("高炉", "炼铁主体：焦炭燃烧供热并产生 CO，CO 在炉内逐层还原铁矿石，炉渣与铁水靠密度分层排出。"),
        ("沸腾炉", "硫铁矿粉末在空气流中沸腾焙烧，接触面积大、反应快而完全，产出 SO2 炉气。"),
        ("焙烧炉", "高温焙烧使矿石分解/氧化，产出气体或疏松固体便于后续处理。"),
        ("煅烧", "高温分解：如煅烧石灰石得 CaO 与 CO2、煅烧 NaHCO3 得纯碱。"),
        ("石灰窑", "煅烧石灰石制 CaO 与 CO2，CO2 供碳化、CaO 制石灰乳供蒸氨循环。"),
        ("蒸氨塔", "加热母液回收 NH3 循环使用，同时副产 CaCl2，是联碱/氨碱法氨循环的关键。"),
        ("冷凝器", "冷凝气体或蒸气：回收产物、分离气液，工业上兼作热回收。"),
        ("热交换器", "回收反应热预热原料，节能并维持反应温度（如合成氨、接触法）。"),
        ("换热器", "回收反应热预热原料，节能并维持反应温度（如合成氨、接触法）。"),
        ("分离器", "气液/气固分离：如氨分离器冷凝分离液氨，未反应气循环回塔。"),
        ("循环压缩机", "把未反应气体加压送回反应器循环，提高原料总利用率。"),
        ("压缩机", "加压气体以满足高压反应条件、增大反应速率与平衡转化率。"),
        ("过滤机", "固液分离：滤出晶体/沉淀，滤液送回循环或进一步处理。"),
        ("结晶器", "降温/蒸发使溶质过饱和析出晶体，控制粒度与纯度。"),
        ("干燥塔", "浓硫酸等干燥剂除去气体中水分，防腐蚀与副反应（如 SO2 炉气干燥）。"),
        ("净化", "除去气体/溶液中的杂质，防催化剂中毒、保证产品纯度。"),
        ("除尘", "除去炉气中矿尘，防堵塞与催化剂中毒。"),
        ("沉淀池", "加沉淀剂使目标离子沉淀富集，如石灰乳沉淀 Mg(OH)2。"),
        ("电解", "电解熔融盐/溶液制取活泼金属或气体，电能转化为化学能。"),
        ("阳极", "氧化反应发生的电极：阴离子失电子或金属溶解。"),
        ("阴极", "还原反应发生的电极：阳离子得电子析出金属或氢气。"),
        ("储罐", "储存原料/中间产物，缓冲流量、保证连续生产。"),
        ("塔", "气液接触与传质的主要设备：吸收、精馏、碳化、合成多在塔内完成。"),
        ("炉", "提供高温反应环境：焙烧、熔炼、裂解等。"),
        // 实验室仪器
        ("酸式滴定管", "盛装酸性/氧化性标准液并精确量取体积，玻璃活塞控制流速；不能盛碱液（腐蚀活塞）。"),
        ("碱式滴定管", "盛装碱性标准液，橡胶管+玻璃珠控制流速；不能盛酸性/氧化性溶液（腐蚀橡胶）。"),
        ("滴定管", "精确量取滴加液体体积，读数估读到 0.01 mL，滴定终点判读的关键仪器。"),
        ("容量瓶", "配制一定物质的量浓度溶液的定容仪器，只能定容不能溶解、加热或长期储存。"),
        ("分液漏斗", "分离互不相溶的液体（下层从下口放出、上层从上口倒出），也可控制滴加液体。"),
        ("长颈漏斗", "向反应器加液体，下端须伸入液面以下起液封作用防气体逸出。"),
        ("漏斗", "过滤时承托滤纸引流，或向小口容器转移液体。"),
        ("冷凝管", "冷凝蒸气：蒸馏时水下进上出（逆流冷却效果最佳），球形冷凝管用于回流。"),
        ("蒸馏烧瓶", "蒸馏时盛装待蒸液体，支管口导出蒸气，温度计水银球对准支管口。"),
        ("圆底烧瓶", "加热反应容器，受热均匀，须垫石棉网（或水浴/油浴）加热。"),
        ("锥形瓶", "滴定承接液、反应容器，振荡不易溅出；加热须垫石棉网。"),
        ("集气瓶", "收集、储存气体，磨砂口配毛玻璃片密封。"),
        ("酒精灯", "加热热源：外焰温度最高，用外焰加热；灯内酒精量为容积的 \\frac{1}{4}~\\frac{2}{3}。"),
        ("喷灯", "高温加热（如熔融、焰色、灼烧），温度远高于酒精灯。"),
        ("铁架台", "固定、支撑反应装置，调节仪器高度与位置。"),
        ("温度计", "测温度：蒸馏测蒸气温度（水银球对准支管口），反应测液体温度须浸入液面下。"),
        ("量筒", "粗略量取液体体积，不能加热、不能作反应或稀释容器，读数到 0.1 mL。"),
        ("移液管", "精确移取定量液体，配合洗耳球使用。"),
        ("滴管", "少量滴加试剂，悬空滴加防污染，不能伸入容器内。"),
        ("胶头滴管", "少量滴加试剂，悬空滴加防污染，不能伸入容器内。"),
        ("坩埚", "高温灼烧固体，可直接用火加热，取放用坩埚钳。"),
        ("蒸发皿", "蒸发浓缩溶液使溶质结晶，可直接加热，蒸发时用玻璃棒搅拌防飞溅。"),
        ("研钵", "研磨固体药品使颗粒变细、增大接触面积。"),
        ("天平", "称量固体质量：托盘天平读数到 0.1 g，左物右码。"),
        ("pH计", "精确测溶液 pH，使用前用标准缓冲液校准。"),
        ("电流表", "测电流：串联接入，判断原电池/电解池电流方向与大小。"),
        ("电压表", "测电压：并联接入，测原电池电动势等。"),
        ("盐桥", "连接两半电池、平衡电荷、形成闭合回路，同时避免两溶液直接混合。"),
        ("导管", "导出/导入气体：长进短出洗气、短进长出量气，注意防倒吸。"),
        ("导线", "连接电极与外电路，传导电子。"),
        ("水浴", "均匀温和加热并控温（如银镜、酯水解、溶解度测定），温度不超过 100 ℃。"),
        ("干燥器", "冷却、保存易吸水物质，底部放干燥剂。"),
        ("试纸", "检验气体/溶液酸碱性：湿润试纸粘在玻璃棒上靠近气体检验。"),
        ("滤纸", "过滤分离固液：一贴二低三靠；定量实验用无灰滤纸。"),
        ("玻璃棒", "搅拌、引流、转移固体：过滤引流、蒸发搅拌防飞溅、配溶液转移。"),
        ("沸石", "防暴沸：加热液体前加入，提供汽化中心使沸腾平稳。"),
        ("碎瓷片", "防暴沸：加热液体前加入，提供汽化中心使沸腾平稳。"),
        ("试管", "少量试剂反应容器，可直接加热，液体量不超过容积 \\frac{1}{3}（加热）或 \\frac{1}{2}。"),
        ("烧杯", "溶解、稀释、反应容器，加热须垫石棉网。"),
        ("水槽", "排水集气、冷却或盛水作液封。"),
        ("U形管", "装干燥剂/吸收剂干燥或吸收气体，也作电解、盐桥装置。"),
        ("燃烧管", "固体在气流中加热反应的场所。"),
        ("吸收管", "吸收气体产物、增重定量（如碱石灰吸收 CO2/H2O）。"),
        ("量气管", "量取气体体积，读数前调平液面消除压强差。"),
        ("电极", "电子进出与氧化/还原反应发生的场所。"),
        ("电源", "提供电解所需直流电，决定阴阳极。"),
        ("搅拌器", "搅拌使混合均匀、加快溶解与反应、使温度均匀。"),
        ("砂纸", "打磨金属表面除去氧化膜，露出新鲜表面保证反应/导电。"),
        ("镊子", "夹取固体药品（块状、金属钠等），防手接触污染。"),
        ("钴玻璃", "滤去钠的黄光，观察钾的紫色焰色。"),
        ("棉花", "堵管口防固体粉末堵塞导管（如加热 KMnO4 制 O2），或作隔热/保温。"),
        ("催化剂", "降低活化能、加快反应速率，反应前后质量与化学性质不变。"),
        ("干燥剂", "吸收水分干燥气体/固体，选用时注意不能与被干燥物反应。"),
        ("量热计", "测反应热：保温隔热减少热量散失，测温差算 ΔH。"),
        ("注射器", "量取/注入气体或液体，测气体体积变化。"),
        ("层析缸", "纸层析分离混合物，密闭防溶剂挥发。"),
        ("比色卡", "与溶液颜色对照估测浓度/pH。"),
        ("秒表", "计时测反应速率。"),
    ]

    static func role(for apparatus: String) -> String {
        let name = apparatus.trimmingCharacters(in: .whitespaces)
        if name.isEmpty { return "" }
        for (key, role) in table where name.contains(key) { return role }
        return "本步的反应/盛装场所，配合上下游装置完成物料传递与转化（具体作用结合步骤说明理解）。"
    }
}

// MARK: - 由实验 / 反应数据生成解析（推广到实验与反应 3D 详情）

enum ProcessAnalysisFactory {

    /// 实验：步骤逐条成卡，仪器按步骤进度对应（与 3D 高亮同映射）
    static func forExperiment(_ item: Experiment,
                              equations: ExperimentEquations)
        -> (steps: [ProcessStepAnalysis], angles: [ExamAngle]) {
        let rawSteps = item.steps.isEmpty
            ? ["观察装置与仪器", "进行反应", "记录现象与结论"] : item.steps
        let steps = rawSteps.enumerated().map { i, text -> ProcessStepAnalysis in
            let apparatus = apparatusForStep(i, stepCount: rawSteps.count,
                                             apparatus: item.apparatus)
            let eq = equationForStep(i, stepCount: rawSteps.count,
                                     equations: equations.chemical)
            return ProcessStepAnalysis(
                id: "exp-step-\(i)",
                title: stepTitle(text, index: i),
                apparatus: apparatus,
                apparatusRole: ApparatusRoleCatalog.role(for: apparatus),
                operation: text,
                phenomenon: phenomenonHint(for: text, fallback: item.phenomena),
                product: productHint(for: text, conclusion: item.conclusion,
                                     isLast: i == rawSteps.count - 1),
                equation: eq?.equation ?? "",
                condition: eq?.condition ?? "")
        }
        return (steps, examAngles(context: item.name + item.category
                                  + item.principle + item.purpose,
                                  examPoints: item.examPoints,
                                  safety: item.safety, errors: item.errors,
                                  equations: equations.chemical.map(\.equation)))
    }

    /// 反应：准备 → 条件启动 → 现象 → 产物确认四步全过程
    static func forReaction(_ item: Reaction, apparatus: [String])
        -> (steps: [ProcessStepAnalysis], angles: [ExamAngle]) {
        let condition = item.condition.isEmpty ? "常温常压" : item.condition
        let phenomenon = item.phenomenon.isEmpty ? item.description : item.phenomenon
        let mainApparatus = apparatus.first ?? "反应容器"
        let steps = [
            ProcessStepAnalysis(
                id: "rxn-step-0", title: "准备装置与反应物",
                apparatus: apparatus.joined(separator: "、"),
                apparatusRole: ApparatusRoleCatalog.role(for: mainApparatus),
                operation: "核对反应物化学式与配平系数，检查装置气密性（涉气反应），按系数比准备用量。",
                phenomenon: "反应尚未启动，无明显现象；先记录反应物颜色、状态作对照。",
                product: "无产物，反应物就位。"),
            ProcessStepAnalysis(
                id: "rxn-step-1", title: "满足条件启动反应",
                apparatus: mainApparatus,
                apparatusRole: ApparatusRoleCatalog.role(for: mainApparatus),
                operation: "条件：\(condition)（写在等号上方）。条件决定速率与能否发生，改变条件可能改变产物。",
                phenomenon: phenomenon,
                product: "产物开始生成，注意气体/沉淀/颜色变化与方程式一一对应。",
                equation: item.equation, condition: item.condition),
            ProcessStepAnalysis(
                id: "rxn-step-2", title: "观察现象并确认产物",
                apparatus: apparatus.dropFirst().first ?? mainApparatus,
                apparatusRole: ApparatusRoleCatalog.role(
                    for: apparatus.dropFirst().first ?? mainApparatus),
                operation: "对照现象判断反应是否进行完全；气体用检验方法确认，沉淀/溶液颜色与离子反应对应。",
                phenomenon: phenomenon,
                product: "确认产物种类与状态（↑/↓标注），未反应完的原料考虑分离回收。",
                equation: item.equation, condition: item.condition),
            ProcessStepAnalysis(
                id: "rxn-step-3", title: "守恒核对与定量",
                apparatus: "—",
                apparatusRole: "用配平系数做物质的量比换算，检查原子守恒、电荷守恒（离子式）与电子守恒（氧化还原）。",
                operation: "系数之比 = 物质的量之比；过量判断先算恰好反应所需量，再定限量反应物。",
                phenomenon: "—",
                product: "按限量反应物计算理论产量，实际产量与理论产量之比为产率。",
                equation: item.equation, condition: item.condition),
        ]
        return (steps, examAngles(context: item.category + item.type
                                  + item.description + item.equation,
                                  examPoints: item.examPoints,
                                  safety: "", errors: "",
                                  equations: [item.equation]))
    }

    // MARK: 内部映射与提示

    static func apparatusForStep(_ index: Int, stepCount: Int,
                                 apparatus: [String]) -> String {
        guard !apparatus.isEmpty else { return "主反应器" }
        let mapped = min(apparatus.count - 1,
                         index * apparatus.count / max(stepCount, 1))
        return apparatus[mapped]
    }

    private static func equationForStep(_ index: Int, stepCount: Int,
                                        equations: [EquationItem]) -> EquationItem? {
        guard !equations.isEmpty else { return nil }
        if equations.count == 1 {
            // 只有一条主方程式时放在中段（反应发生步），避免每卡重复
            return index == stepCount / 2 ? equations[0] : nil
        }
        return equations[min(index, equations.count - 1)]
    }

    private static func stepTitle(_ text: String, index: Int) -> String {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let head = cleaned.split(whereSeparator: { "，。；：、".contains($0) })
            .first.map(String.init) ?? cleaned
        return head.count > 18 ? String(head.prefix(18)) + "…" : head
    }

    private static func phenomenonHint(for step: String, fallback: String) -> String {
        let rules: [(String, String)] = [
            ("加热", "受热后观察气泡、颜色、状态变化；加热均匀防暴沸/试管破裂。"),
            ("滴加", "逐滴加入并振荡，观察颜色/沉淀出现与消失的临界点。"),
            ("过滤", "滤液应澄清，沉淀留在滤纸上；洗涤沉淀至洗出液检验无目标离子。"),
            ("蒸发", "溶液浓缩、晶膜出现时停火，用余热蒸干防晶体飞溅/分解。"),
            ("冷却", "降温析出晶体，观察晶体量与母液颜色。"),
            ("通入", "气体通入后观察溶液颜色/沉淀/温度变化，尾气注意吸收。"),
            ("点燃", "观察火焰颜色、燃烧剧烈程度与产物检验现象。"),
            ("称量", "称量前后质量差即生成/消耗量，冷却到室温再称。"),
            ("读数", "视线与凹液面最低处相平，估读一位。"),
            ("振荡", "振荡使反应充分，观察分层/颜色均匀程度。"),
        ]
        for (key, hint) in rules where step.contains(key) { return hint }
        return fallback.isEmpty
            ? "观察颜色、气体、沉淀、温度等变化，并与原理方程式对应。"
            : fallback
    }

    private static func productHint(for step: String, conclusion: String,
                                    isLast: Bool) -> String {
        if isLast, !conclusion.isEmpty { return conclusion }
        if step.contains("过滤") { return "沉淀（滤渣）与滤液分离，分别进入下一步或检验。" }
        if step.contains("蒸发") || step.contains("结晶") {
            return "析出晶体，母液含未析出溶质可循环利用。"
        }
        if step.contains("收集") { return "收集到的气体/液体即本步产物，注意纯度与尾气处理。" }
        return "中间产物进入下一步继续转化，注意物料去向与守恒。"
    }

    /// 通用考场视角生成：七类全覆盖，结合上下文关键词定制
    static func examAngles(context: String, examPoints: [String],
                           safety: String, errors: String,
                           equations: [String]) -> [ExamAngle] {
        var out: [ExamAngle] = []
        let ctx = context
        // 考什么
        if examPoints.isEmpty {
            out.append(ExamAngle("考什么", "核心考查点",
                "方程式书写（配平、条件、状态标注）、现象与产物对应、仪器作用与操作顺序，是这类题的固定得分点。"))
        } else {
            for point in examPoints.prefix(3) {
                out.append(ExamAngle("考什么", "考点", point))
            }
        }
        // 易错点
        out.append(ExamAngle("易错点", "方程式与标注",
            "条件写等号上方（加热用 △）、气体 ↑ 与沉淀 ↓ 不漏标、离子方程式只写实际参加反应的离子并查电荷守恒。"))
        if !errors.isEmpty {
            out.append(ExamAngle("易错点", "误差与操作误区", errors))
        }
        if ctx.contains("滴定") {
            out.append(ExamAngle("易错点", "滴定误差判断",
                "仰视/俯视读数、气泡未排、终点颜色判读过头，都会使待测浓度偏高或偏低，先分清标准液体积读大还是读小。"))
        }
        if ctx.contains("电解") || ctx.contains("原电池") || ctx.contains("电极") {
            out.append(ExamAngle("易错点", "电极判断",
                "先分清原电池与电解池：原电池负极氧化、电解池阳极氧化；电子流向、离子迁移方向与电极反应式必须一致。"))
        }
        if ctx.contains("平衡") || ctx.contains("可逆") || equations.contains(where: { $0.contains("⇌") }) {
            out.append(ExamAngle("易错点", "平衡移动方向",
                "改变条件先判断平衡移动方向再说转化率/浓度变化；催化剂只改速率不改平衡，惰性气体分恒容恒压讨论。"))
        }
        // 条件理由
        out.append(ExamAngle("条件理由", "为什么选这个条件",
            "从速率、平衡、副反应、能耗与安全五角度答：温度/压强/浓度/催化剂的选择都是速率与转化率（或产率）的折中，答题须落到具体反应。"))
        if ctx.contains("加热") || ctx.contains("高温") || ctx.contains("△") {
            out.append(ExamAngle("条件理由", "加热的作用",
                "加热提高反应速率、促进吸热反应正向进行或使气体逸出推动平衡；但过热可能引起分解、挥发或副反应。"))
        }
        if ctx.contains("催化") {
            out.append(ExamAngle("条件理由", "催化剂的作用",
                "催化剂降低活化能、加快到达平衡，但不改变平衡转化率；工业选温常由催化剂活性温度决定。"))
        }
        // 分离提纯
        out.append(ExamAngle("分离提纯", "分离方法选择",
            "按状态与性质选方法：固液过滤、互溶液体蒸馏、互不相溶分液、溶解度差异结晶、气体用洗气/吸收；除杂原则是不增新杂质、不损耗目标物。"))
        if ctx.contains("结晶") || ctx.contains("蒸发") {
            out.append(ExamAngle("分离提纯", "结晶方式",
                "溶解度随温度变化大用冷却结晶、变化小用蒸发结晶；含结晶水或易分解物质不能蒸干，趁热过滤防析晶堵塞。"))
        }
        // 产率计算
        out.append(ExamAngle("产率计算", "产率与转化率",
            "转化率 = 已转化原料/投入原料；产率 = 实际产量/理论产量。计算先找限量反应物，用守恒法（原子/电子/电荷）列关系式，注意循环物料不重复计入。"))
        // 绿色与循环
        out.append(ExamAngle("绿色与循环", "循环利用与绿色化学",
            "未反应原料、母液、副产物气体（如 CO2、NH3、HCl）循环回流程既提高原子利用率又减排；尾气吸收、废液处理是绿色化学的固定问法。"))
        // 安全与守恒
        out.append(ExamAngle("安全与守恒", "安全与防倒吸/防污染",
            safety.isEmpty
                ? "涉气装置防倒吸（安全瓶/倒置漏斗）、有毒气体尾气吸收、加热防暴沸、腐蚀性试剂防溅；顺序上先通气后加热、先撤导管后熄灯。"
                : safety))
        return out
    }
}
