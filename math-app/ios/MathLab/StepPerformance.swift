import SwiftUI
import Combine

// MARK: - 步骤自动化演出（线C）
// 展开折叠 / 补形 / 截面切割 / 轨迹描点 / 切线滑动 / 截平面倾斜
// 无大手：图形自演分步生成；进度是唯一状态源（确定性函数），
// 暂停 / 拖进度 / 单步 / 重播 / 调速都只是改进度，不看文字能看懂全过程。
// 舞台为 Canvas 2.5D 示意演出（与模型页真 3D 互补），标签正读不镜像。

enum StepKind: String, CaseIterable {
    case unfold = "展开折叠"
    case complement = "补形生成"
    case section = "截面切割"
    case locus = "轨迹描点"
    case tangent = "切线滑动"
    case conicTilt = "截平面倾斜"

    var icon: String {
        switch self {
        case .unfold: return safeSymbolName("square.on.square.dashed", fallback: "square.on.square")
        case .complement: return "cube.transparent"
        case .section: return "scissors"
        case .locus: return safeSymbolName("point.topleft.down.curvedto.point.bottomright.up", fallback: "waveform.path")
        case .tangent: return safeSymbolName("line.diagonal", fallback: "arrow.up.right")
        case .conicTilt: return "cone"
        }
    }
}

struct StepBeat: Identifiable {
    var title: String
    var narration: String
    var formula: String
    var id: String { title }
}

struct StepPerformance: Identifiable, Hashable {
    var id: String
    var title: String
    var subtitle: String
    var kind: StepKind
    var variant: String
    var beats: [StepBeat]
    var takeaway: String
    static func == (lhs: StepPerformance, rhs: StepPerformance) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

private func beat(_ t: String, _ n: String, _ f: String = "") -> StepBeat {
    StepBeat(title: t, narration: n, formula: f)
}

enum StepCatalog {
    static let all: [StepPerformance] = [
        // MARK: 展开折叠（6）
        StepPerformance(id: "unfold-cube", title: "正方体展开图", subtitle: "六个面摊平 · 相对面判定",
            kind: .unfold, variant: "cube", beats: [
                beat("先看立体", "正方体六个面全等，隐藏棱用虚线，先数清面与棱。"),
                beat("侧面摊平", "四个侧面绕底边依次翻下，排成一列，边长不变。"),
                beat("上下盖翻开", "顶面与底面分别向两侧翻开，得到十字形展开图。"),
                beat("相对面定位", "展开图中隔一个面的两个面是相对面，永不相邻。", "S = 6a²"),
                beat("折回验证", "沿折痕反向折回，相对面正对，表面积逐面相加。", "S = 6a²"),
            ], takeaway: "展开图判相对面：同行隔一面、异行错一格。"),
        StepPerformance(id: "unfold-cuboid", title: "长方体展开图", subtitle: "三组对面 · 表面积逐面算",
            kind: .unfold, variant: "cuboid", beats: [
                beat("三组对面", "长方体长 a、宽 b、高 c，三组对面分别全等。"),
                beat("侧面成带", "四个侧面摊成一条带，长为底面周长。", "侧面积 = 2(a+b)c"),
                beat("底面就位", "上下底面翻到带的两侧，面积各为 ab。", "S = 2(ab+bc+ca)"),
                beat("折回核对", "折回时等长的棱重合，检查没有多面少面。"),
            ], takeaway: "表面积先展开再逐面加，别漏底面。"),
        StepPerformance(id: "unfold-prism", title: "三棱柱展开图", subtitle: "两个三角形 + 三个矩形",
            kind: .unfold, variant: "prism", beats: [
                beat("认清结构", "三棱柱两底是全等三角形，侧棱互相平行。"),
                beat("侧面摊平", "三个侧面都是矩形，摊平排成一列。", "侧面积 = 底面周长 × 侧棱长"),
                beat("底面翻开", "两个三角形底面翻到中间矩形的两侧。"),
                beat("表面积合成", "侧面积加两底面积，棱长逐条对齐。", "S = S_{侧} + 2S_{底}"),
            ], takeaway: "直棱柱侧面积 = 底面周长乘高，一步到位。"),
        StepPerformance(id: "unfold-pyramid", title: "正四棱锥展开图", subtitle: "四个全等三角形围底面",
            kind: .unfold, variant: "pyramid", beats: [
                beat("顶点居中", "正四棱锥顶点投影落在底面中心，四条侧棱相等。"),
                beat("侧面翻下", "四个全等三角形绕底边翻下，斜高是三角形的高。", "S_{侧} = \\frac{1}{2} × 底面周长 × 斜高"),
                beat("斜高辨认", "斜高、侧棱、高构成直角三角形，别混用。", "斜高² = 高² + (\\frac{a}{2})²"),
                beat("折回验证", "四个三角形顶点重合于一点，验证展开无误。"),
            ], takeaway: "正棱锥侧面积用斜高，不用侧棱。"),
        StepPerformance(id: "unfold-cylinder", title: "圆柱侧面展开", subtitle: "曲面摊成矩形 · 长是底面周长",
            kind: .unfold, variant: "cylinder", beats: [
                beat("沿母线剪开", "沿一条母线剪开侧面，曲面开始摊平。"),
                beat("摊成矩形", "侧面恰好是矩形：宽为高 h，长为底面周长。", "S_{侧} = 2πrh"),
                beat("底面圆就位", "上下两个圆翻到矩形上下，半径同为 r。", "S = 2πrh + 2πr²"),
                beat("卷回验证", "矩形长边卷回恰好围满一圈，没有重叠没有缺口。"),
            ], takeaway: "圆柱展开矩形的长永远是 2πr，不是直径。"),
        StepPerformance(id: "unfold-cone", title: "圆锥侧面展开", subtitle: "扇形半径是母线 l",
            kind: .unfold, variant: "cone", beats: [
                beat("沿母线剪开", "沿一条母线剪开，侧面摊成扇形。"),
                beat("扇形半径", "扇形半径等于母线长 l，不是底面半径 r。", "S_{侧} = πrl"),
                beat("弧长对齐", "扇形弧长恰等于底面圆周长，圆心角由此定。", "弧长 = 2πr"),
                beat("卷回验证", "扇形两直边重合卷回圆锥，底面圆严丝合缝。"),
            ], takeaway: "圆锥展开是扇形：半径 l、弧长 2πr。"),

        // MARK: 补形生成（4）
        StepPerformance(id: "comp-corner", title: "墙角型补长方体", subtitle: "三侧棱两两垂直 → 外接球",
            kind: .complement, variant: "corner", beats: [
                beat("识别墙角", "三条侧棱两两垂直，像墙角的三条棱，长 a、b、c。"),
                beat("补成长方体", "缺失的面与棱逐个补齐，三棱锥的顶点都是长方体顶点。"),
                beat("球心定位", "外接球球心就是长方体中心，到各顶点等距。"),
                beat("半径读数", "直径等于体对角线，一步出半径。", "2R = \\sqrt{a²+b²+c²}"),
                beat("回代检查", "球面过四个顶点，补形没有改变原三棱锥。"),
            ], takeaway: "墙角型外接球：补长方体，体对角线即直径。"),
        StepPerformance(id: "comp-opposite", title: "对棱相等补长方体", subtitle: "三组对棱分别相等",
            kind: .complement, variant: "opposite", beats: [
                beat("识别对棱", "三组对棱分别相等，这是补长方体的信号。"),
                beat("嵌入长方体", "把三棱锥放进长方体，六条棱恰是六个面的对角线。"),
                beat("列方程", "设长方体三边 x、y、z，由面对角线列三式。", "x²+y² = m²，y²+z² = n²，z²+x² = p²"),
                beat("球心与半径", "球心为长方体中心，体对角线为直径。", "4R² = x²+y²+z²"),
            ], takeaway: "对棱相等先补形，再用面对角线反解三边。"),
        StepPerformance(id: "comp-prism", title: "直三棱柱外接球", subtitle: "补形 + 球心在两底面外心连线中点",
            kind: .complement, variant: "prism", beats: [
                beat("底面外心", "先找底面三角形外心，它到三个底顶点等距。"),
                beat("垂线滑动", "球心在过外心的垂线上滑动，到上下底顶点距离相等时停下。"),
                beat("停在中点", "球心恰在两底面外心连线的中点。", "R² = r底² + (\\frac{h}{2})²"),
                beat("半径合成", "半径是直角三角形斜边：底面外接圆半径与半高。"),
            ], takeaway: "直棱柱外接球：R² = 底面外接圆半径² + 半高²。"),
        StepPerformance(id: "comp-tetra", title: "正四面体补正方体", subtitle: "棱长 a → 外接球半径",
            kind: .complement, variant: "tetra", beats: [
                beat("正四面体", "六条棱全相等 a，四个面都是正三角形。"),
                beat("补正方体", "把正四面体嵌入正方体，棱恰是面对角线。", "面对角线 = a"),
                beat("反解边长", "正方体边长由面对角线反解。", "边长 = \\frac{a}{√2}"),
                beat("球心半径", "球心为正方体中心，体对角线为直径。", "R = \\frac{√6}{4}a"),
            ], takeaway: "正四面体外接球 R = \\frac{√6}{4}a，补正方体一步得。"),

        // MARK: 截面切割（4）
        StepPerformance(id: "sec-cube", title: "正方体截面形状", subtitle: "三角形 → 四边形 → 五边形 → 六边形",
            kind: .section, variant: "cube", beats: [
                beat("切一角", "平面切过一个顶点附近，截面是三角形。"),
                beat("切深一层", "平面再深入，截面边数增加为四边形。"),
                beat("切过五面", "平面与五个面相交，截面是五边形。"),
                beat("六边形上限", "正方体只有六个面，截面至多六边形，不可能七边形。"),
                beat("平行线规律", "截面与相对面的交线互相平行，这是作图依据。"),
            ], takeaway: "截面边数 = 平面交到的面数，正方体至多六边形。"),
        StepPerformance(id: "sec-sphere", title: "球的截面圆", subtitle: "截面圆半径随距离变化",
            kind: .section, variant: "sphere", beats: [
                beat("平面切球", "平面截球，截面永远是圆面。"),
                beat("过球心最大", "平面过球心时截面圆最大，半径等于球半径 R。"),
                beat("偏离球心", "平面离球心距离 d 越大，截面圆越小。", "r² + d² = R²"),
                beat("勾股关系", "球半径、截面半径、球心距构成直角三角形。", "r = \\sqrt{R²−d²}"),
            ], takeaway: "球截面三量勾股：r² + d² = R²。"),
        StepPerformance(id: "sec-cylinder", title: "圆柱斜截面", subtitle: "斜切得椭圆 · 直切得圆",
            kind: .section, variant: "cylinder", beats: [
                beat("垂直轴切", "平面垂直于轴截圆柱，截面是圆。"),
                beat("倾斜切割", "平面逐渐倾斜，截面拉长成椭圆。"),
                beat("长短轴", "短轴等于底面直径，长轴随倾角增大。", "短轴 = 2r"),
                beat("平行轴切", "平面平行于轴时截面退化为矩形（两条母线）。"),
            ], takeaway: "圆柱截面：圆、椭圆、矩形由倾角决定。"),
        StepPerformance(id: "sec-pyramid", title: "棱锥平行截面", subtitle: "截面与底面相似 · 面积比是平方",
            kind: .section, variant: "pyramid", beats: [
                beat("平行底面切", "平面平行于底面截棱锥，截面与底面相似。"),
                beat("相似比", "相似比等于截得小棱锥高与原高之比。", "k = \\frac{h小}{h}"),
                beat("面积比平方", "截面面积与底面积之比是相似比的平方。", "\\frac{S_{截}}{S_{底}} = k²"),
                beat("台体出现", "截去小棱锥，剩下的是棱台，体积用大减小。"),
            ], takeaway: "平行截面：线比 k、面比 k²、体比 k³。"),

        // MARK: 轨迹描点（5）
        StepPerformance(id: "locus-ellipse", title: "椭圆：两钉一线", subtitle: "到两焦点距离之和为常数",
            kind: .locus, variant: "ellipse", beats: [
                beat("两钉固定", "两枚图钉是焦点 F₁、F₂，距离 2c 固定。"),
                beat("细线绷紧", "细线长 2a，笔尖拉紧细线移动。", "PF₁ + PF₂ = 2a"),
                beat("描点成迹", "笔尖轨迹就是椭圆，每点都满足距离和不变。"),
                beat("临界条件", "必须 2a > 2c，否则轨迹退化为线段或不存在。", "a > c"),
            ], takeaway: "椭圆定义先查 2a > 2c，再写方程。"),
        StepPerformance(id: "locus-hyperbola", title: "双曲线：拉链模型", subtitle: "到两焦点距离之差的绝对值为常数",
            kind: .locus, variant: "hyperbola", beats: [
                beat("拉链两端", "拉链两端固定在两焦点，拉开时差保持不变。"),
                beat("描一支", "笔尖描出靠近一侧焦点的一支。", "|PF₁ − PF₂| = 2a"),
                beat("描另一支", "交换长短，描出另一支，两支关于中心对称。"),
                beat("临界条件", "必须 2a < 2c，否则轨迹是射线或不存在。", "a < c"),
            ], takeaway: "双曲线定义带绝对值，漏了就只剩一支。"),
        StepPerformance(id: "locus-parabola", title: "抛物线：焦点准线等距", subtitle: "到焦点与准线距离相等",
            kind: .locus, variant: "parabola", beats: [
                beat("焦点与准线", "定点 F 是焦点，定直线 l 是准线，F 不在 l 上。"),
                beat("等距移动", "动点 P 到 F 的距离始终等于到 l 的垂线段长。", "PF = d(P, l)"),
                beat("描点成迹", "轨迹是抛物线，顶点在焦点与准线正中间。"),
                beat("开口方向", "开口朝向焦点一侧，准线在开口反侧。", "y² = 2px"),
            ], takeaway: "抛物线每点等距，焦半径 = 横坐标加 \\frac{p}{2}。"),
        StepPerformance(id: "locus-sine", title: "单位圆描正弦曲线", subtitle: "旋转一周 · 纵坐标展开成波",
            kind: .locus, variant: "sine", beats: [
                beat("点在圆上转", "动点在单位圆上匀速旋转，角 α 不断增大。"),
                beat("纵坐标投影", "动点纵坐标就是 sin α，水平引出记录。", "y = sin α"),
                beat("展开成波", "把纵坐标按角展开，描出正弦曲线一周期。"),
                beat("五点定位", "0、\\frac{π}{2}、π、\\frac{3π}{2}、2π 五点定形，作图先标五点。"),
            ], takeaway: "正弦曲线就是单位圆纵坐标的展开图。"),
        StepPerformance(id: "locus-circle", title: "动圆圆心轨迹", subtitle: "相切条件翻译成距离关系",
            kind: .locus, variant: "movingCircle", beats: [
                beat("动圆相切", "动圆与定圆相切、与定直线相切，圆心在动。"),
                beat("翻译条件", "相切翻译成圆心距等于半径和或差。"),
                beat("化为定义", "圆心到定点与到定直线距离差为常数，回到抛物线定义。"),
                beat("描点验证", "圆心轨迹描出，检查定义域有没有多余一段。"),
            ], takeaway: "轨迹题先翻译几何条件，再对照圆锥曲线定义。"),

        // MARK: 切线滑动（4）
        StepPerformance(id: "tan-derivative", title: "导数切线滑动", subtitle: "切点移动 · 斜率变号定极值",
            kind: .tangent, variant: "cubic", beats: [
                beat("切点出发", "切点沿曲线滑动，切线始终贴着曲线方向。"),
                beat("斜率读数", "切线斜率就是该点导数值，上升段为正。", "k = f′(x₀)"),
                beat("斜率归零", "切线变水平处导数为零，是极值候选点。", "f′(x₀) = 0"),
                beat("变号判定", "斜率由正变负是极大值，由负变正是极小值。"),
                beat("单调色带", "斜率为正区间递增，为负递减，色带同步标注。"),
            ], takeaway: "极值看导数变号，不只看导数为零。"),
        StepPerformance(id: "tan-circle", title: "圆的切线", subtitle: "切点半径垂直切线",
            kind: .tangent, variant: "circle", beats: [
                beat("圆外一点", "从圆外一点引切线，切点在圆上滑动寻找。"),
                beat("半径垂直", "切点处半径与切线垂直，这是列方程的依据。"),
                beat("两条切线", "圆外一点恰有两条切线，切线长相等。"),
                beat("距离判据", "圆心到直线距离等于半径时直线与圆相切。", "d = r"),
            ], takeaway: "圆切线两条路：半径垂直、圆心距等于 r。"),
        StepPerformance(id: "tan-parabola", title: "抛物线切线", subtitle: "判别式为零定切点",
            kind: .tangent, variant: "parabola", beats: [
                beat("直线逼近", "直线逐渐逼近抛物线，交点由两个变一个。"),
                beat("相切临界", "两交点重合时直线与抛物线相切。", "Δ = 0"),
                beat("斜率不存在", "竖直直线单独讨论，别漏掉。"),
                beat("切点求解", "联立消元后判别式为零，反解斜率与切点。"),
            ], takeaway: "直线与圆锥曲线相切先查斜率不存在，再用 Δ = 0。"),
        StepPerformance(id: "tan-exp", title: "切线放缩 eˣ ≥ x+1", subtitle: "曲线在切线之上",
            kind: .tangent, variant: "exp", beats: [
                beat("切点在原点", "eˣ 在 x=0 处切线是 y = x+1。"),
                beat("曲线在上方", "滑动切点观察：指数曲线始终在切线上方。", "eˣ ≥ x+1"),
                beat("等号条件", "仅 x=0 时取等号，其余严格大于。"),
                beat("放缩应用", "证明不等式时先切线放缩，再处理剩余部分。"),
            ], takeaway: "切线放缩先找切点，等号条件必须写清。"),

        // MARK: 截平面倾斜（3）
        StepPerformance(id: "tilt-full", title: "双圆锥截平面全程", subtitle: "圆 → 椭圆 → 抛物线 → 双曲线",
            kind: .conicTilt, variant: "full", beats: [
                beat("水平截面", "平面垂直于轴截双圆锥，截线是圆。"),
                beat("微微倾斜", "平面倾斜但只截一叶，截线拉长为椭圆。"),
                beat("平行母线", "平面平行于一条母线时，截线是抛物线（临界）。"),
                beat("截两叶", "平面更陡同时截上下两叶，截线是双曲线两支。"),
                beat("名称对照", "倾角与半顶角大小关系决定截线种类。"),
            ], takeaway: "截线种类由截平面倾角与圆锥半顶角比较决定。"),
        StepPerformance(id: "tilt-critical", title: "椭圆到抛物线临界", subtitle: "离心率逼近 1 的瞬间",
            kind: .conicTilt, variant: "critical", beats: [
                beat("椭圆拉长", "倾角增大，椭圆越来越扁长，离心率逼近 1。", "e → 1⁻"),
                beat("临界一刻", "平面恰平行母线，椭圆远端打开成抛物线。", "e = 1"),
                beat("越过临界", "再倾斜一点，另一叶出现第二支，成为双曲线。", "e > 1"),
                beat("统一定义", "三种曲线统一用离心率 e 分类。", "e < 1 椭圆，e = 1 抛物线，e > 1 双曲线"),
            ], takeaway: "离心率 e 是圆锥曲线分类的统一标尺。"),
        StepPerformance(id: "tilt-eccentric", title: "离心率随倾角变化", subtitle: "e 从 0 到无穷的连续谱",
            kind: .conicTilt, variant: "eccentric", beats: [
                beat("圆 e=0", "水平截面是圆，两焦点重合，离心率为 0。", "e = 0"),
                beat("椭圆段", "倾角增大 e 增大，椭圆变扁但仍闭合。", "0 < e < 1"),
                beat("抛物线点", "e 恰为 1 是分界，曲线不再闭合。", "e = 1"),
                beat("双曲线段", "e 大于 1 后开口张大，渐近线张角随 e 增大。", "e > 1"),
            ], takeaway: "拖倾角就是拖离心率，临界 e=1 单独记。"),
    ]

    static func performances(of kind: StepKind) -> [StepPerformance] {
        all.filter { $0.kind == kind }
    }
}

// MARK: - 进度数学

enum StepMath {
    static func clamp01(_ x: Double) -> Double { min(max(x, 0), 1) }
    static func seg(_ t: Double, _ a: Double, _ b: Double) -> Double {
        let x = clamp01((t - a) / max(b - a, 0.0001))
        return x * x * (3 - 2 * x)
    }
    static func lerp(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
    static func lerp(_ a: CGPoint, _ b: CGPoint, _ k: Double) -> CGPoint {
        CGPoint(x: lerp(Double(a.x), Double(b.x), k),
                y: lerp(Double(a.y), Double(b.y), k))
    }
}

// MARK: - 舞台

struct StepStageView: View {
    var performance: StepPerformance
    var progress: Double

    var body: some View {
        Canvas { ctx, size in
            StepPainter.paint(ctx: &ctx, size: size,
                              performance: performance, t: StepMath.clamp01(progress))
        }
        .background(
            LinearGradient(colors: [Color(red: 0.07, green: 0.10, blue: 0.28),
                                    Color(red: 0.16, green: 0.10, blue: 0.38)],
                           startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .overlay(alignment: .topLeading) {
            Text(readout)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(.black.opacity(0.35), in: Capsule())
                .padding(10)
        }
    }

    /// 舞台读数（文字回读可见，不只画在 Canvas 里）
    var readout: String {
        let t = StepMath.clamp01(progress)
        switch performance.kind {
        case .unfold:
            return "展开程度 \(Int((t * 100).rounded()))%"
        case .complement:
            return t < 0.35 ? "补形中…" : (t < 0.7 ? "球心定位" : "半径已定")
        case .section:
            if performance.variant == "cube" {
                let sides = t < 0.25 ? 3 : (t < 0.5 ? 4 : (t < 0.75 ? 5 : 6))
                return "截面 \(sides) 边形"
            }
            return "切割深度 \(Int((t * 100).rounded()))%"
        case .locus:
            return "描点进度 \(Int((t * 100).rounded()))%"
        case .tangent:
            let slope = StepPainter.tangentSlope(variant: performance.variant, t: t)
            return "切线斜率 k = \(fmt(slope))"
        case .conicTilt:
            let name = t < 0.18 ? "圆" : (t < 0.52 ? "椭圆" : (t < 0.68 ? "抛物线（临界）" : "双曲线"))
            let e = StepPainter.eccentricity(t: t)
            return "截线：\(name) · e = \(fmt(e))"
        }
    }
}

// MARK: - 绘制器

enum StepPainter {
    static let ink = Color.white
    static let accent = Color(red: 0.35, green: 0.85, blue: 1.0)
    static let warm = Color(red: 1.0, green: 0.72, blue: 0.30)
    static let pink = Color(red: 1.0, green: 0.45, blue: 0.65)
    static let mint = Color(red: 0.40, green: 0.95, blue: 0.70)

    static func eccentricity(t: Double) -> Double {
        // 倾角谱：圆 0 → 椭圆 <1 → 抛物线 1（t≈0.6）→ 双曲线 >1
        if t < 0.6 { return t / 0.6 }
        return 1 + (t - 0.6) * 2.5
    }

    static func tangentSlope(variant: String, t: Double) -> Double {
        switch variant {
        case "cubic":
            let x = -1.6 + 3.2 * t
            return 3 * x * x - 3
        case "exp":
            let x = -1.5 + 3 * t
            return exp(x)
        case "parabola":
            let x = -1.8 + 3.6 * t
            return x
        default:
            let a = Double.pi * (0.15 + 0.7 * t)
            return -cos(a) / max(sin(a), 0.2)
        }
    }

    static func paint(ctx: inout GraphicsContext, size: CGSize,
                      performance: StepPerformance, t: Double) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let u = min(size.width, size.height)
        switch performance.kind {
        case .unfold: paintUnfold(&ctx, c: c, u: u, variant: performance.variant, t: t)
        case .complement: paintComplement(&ctx, c: c, u: u, variant: performance.variant, t: t)
        case .section: paintSection(&ctx, c: c, u: u, variant: performance.variant, t: t)
        case .locus: paintLocus(&ctx, c: c, u: u, variant: performance.variant, t: t, size: size)
        case .tangent: paintTangent(&ctx, c: c, u: u, variant: performance.variant, t: t)
        case .conicTilt: paintConicTilt(&ctx, c: c, u: u, t: t)
        }
    }

    // 基础图元
    static func poly(_ ctx: inout GraphicsContext, _ pts: [CGPoint],
                     fill: Color, stroke: Color = ink, width: CGFloat = 1.6,
                     dashed: Bool = false) {
        guard pts.count > 1 else { return }
        var path = Path()
        path.move(to: pts[0])
        for p in pts.dropFirst() { path.addLine(to: p) }
        path.closeSubpath()
        ctx.fill(path, with: .color(fill))
        ctx.stroke(path, with: .color(stroke),
                   style: StrokeStyle(lineWidth: width, dash: dashed ? [5, 4] : []))
    }

    static func line(_ ctx: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint,
                     color: Color = ink, width: CGFloat = 1.6, dashed: Bool = false) {
        var path = Path(); path.move(to: a); path.addLine(to: b)
        ctx.stroke(path, with: .color(color),
                   style: StrokeStyle(lineWidth: width, dash: dashed ? [5, 4] : []))
    }

    static func curve(_ ctx: inout GraphicsContext, _ pts: [CGPoint],
                      color: Color, width: CGFloat = 2.4) {
        guard pts.count > 1 else { return }
        var path = Path(); path.move(to: pts[0])
        for p in pts.dropFirst() { path.addLine(to: p) }
        ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    static func dot(_ ctx: inout GraphicsContext, _ p: CGPoint, r: CGFloat = 4.5,
                    color: Color = warm) {
        ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                 with: .color(color))
        ctx.stroke(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                   with: .color(.white), lineWidth: 1.2)
    }

    static func label(_ ctx: inout GraphicsContext, _ s: String, at p: CGPoint,
                      color: Color = ink, size: CGFloat = 13) {
        ctx.draw(Text(s).font(.system(size: size, weight: .semibold)).foregroundColor(color), // iOS16: Text.foregroundStyle 为 17+
                 at: p)
    }

    static func axes(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat) {
        line(&ctx, CGPoint(x: c.x - u * 0.46, y: c.y), CGPoint(x: c.x + u * 0.46, y: c.y),
             color: ink.opacity(0.45), width: 1.2)
        line(&ctx, CGPoint(x: c.x, y: c.y + u * 0.40), CGPoint(x: c.x, y: c.y - u * 0.40),
             color: ink.opacity(0.45), width: 1.2)
        label(&ctx, "x", at: CGPoint(x: c.x + u * 0.46, y: c.y + 12), color: ink.opacity(0.7))
        label(&ctx, "y", at: CGPoint(x: c.x + 12, y: c.y - u * 0.40), color: ink.opacity(0.7))
    }

    // MARK: 展开
    static func paintUnfold(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                            variant: String, t: Double) {
        let k = StepMath.seg(t, 0.08, 0.9)
        switch variant {
        case "cylinder":
            let w = u * 0.62, h = u * 0.42
            let rectW = StepMath.lerp(Double(u * 0.30), Double(w), k)
            let x0 = c.x - CGFloat(rectW) / 2, y0 = c.y - h / 2
            poly(&ctx, [CGPoint(x: x0, y: y0), CGPoint(x: x0 + CGFloat(rectW), y: y0),
                        CGPoint(x: x0 + CGFloat(rectW), y: y0 + h), CGPoint(x: x0, y: y0 + h)],
                 fill: accent.opacity(0.30))
            let ry = StepMath.lerp(Double(u * 0.055), Double(u * 0.11), k)
            for sgn in [-1.0, 1.0] {
                let cy = c.y + CGFloat(sgn) * (h / 2 + CGFloat(ry) * CGFloat(k))
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - u * 0.15, y: cy - CGFloat(ry),
                                                  width: u * 0.30, height: CGFloat(ry) * 2)),
                           with: .color(mint), lineWidth: 2)
            }
            label(&ctx, "长 = 2πr", at: CGPoint(x: c.x, y: y0 + h + u * 0.16), color: warm)
            label(&ctx, "高 h", at: CGPoint(x: x0 - 26, y: c.y), color: accent)
        case "cone":
            let apex = CGPoint(x: c.x, y: c.y - u * 0.30)
            let spread = StepMath.lerp(0.55, 1.15, k) // 扇形半张角
            let r = u * 0.46
            var pts: [CGPoint] = [apex]
            for i in 0...28 {
                let a = Double.pi / 2 + (-spread + 2 * spread * Double(i) / 28)
                pts.append(CGPoint(x: apex.x + r * CGFloat(cos(a)),
                                   y: apex.y + r * CGFloat(sin(a))))
            }
            poly(&ctx, pts, fill: warm.opacity(0.30), stroke: warm)
            let baseCY = apex.y + r * CGFloat(cos(spread)) + u * 0.10 * CGFloat(k)
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - u * 0.16, y: baseCY - u * 0.045,
                                              width: u * 0.32, height: u * 0.09)),
                       with: .color(mint), lineWidth: 2)
            label(&ctx, "扇形半径 = 母线 l", at: CGPoint(x: c.x, y: apex.y - 16), color: warm)
            label(&ctx, "弧长 = 2πr", at: CGPoint(x: c.x, y: baseCY + u * 0.10), color: mint)
        case "pyramid":
            let s = u * 0.30
            let base = [CGPoint(x: c.x - s / 2, y: c.y - s / 2), CGPoint(x: c.x + s / 2, y: c.y - s / 2),
                        CGPoint(x: c.x + s / 2, y: c.y + s / 2), CGPoint(x: c.x - s / 2, y: c.y + s / 2)]
            poly(&ctx, base, fill: accent.opacity(0.35))
            let apexFolded = c
            let triH = u * 0.26
            let apexes = [CGPoint(x: c.x, y: c.y - s / 2 - triH), CGPoint(x: c.x + s / 2 + triH, y: c.y),
                          CGPoint(x: c.x, y: c.y + s / 2 + triH), CGPoint(x: c.x - s / 2 - triH, y: c.y)]
            let colors = [warm, pink, mint, accent]
            for i in 0..<4 {
                let a = base[i], b = base[(i + 1) % 4]
                let apex = StepMath.lerp(apexFolded, apexes[i], k)
                poly(&ctx, [a, b, apex], fill: colors[i].opacity(0.32), stroke: colors[i])
            }
            label(&ctx, "斜高", at: CGPoint(x: c.x + 30, y: c.y - s / 2 - triH * CGFloat(k) / 2), color: warm)
        case "prism":
            let w = u * 0.24, h = u * 0.44
            for i in 0..<3 {
                let x = c.x + CGFloat(Double(i) - 1) * w * CGFloat(StepMath.lerp(0.45, 1, k))
                poly(&ctx, [CGPoint(x: x - w / 2, y: c.y - h / 2), CGPoint(x: x + w / 2, y: c.y - h / 2),
                            CGPoint(x: x + w / 2, y: c.y + h / 2), CGPoint(x: x - w / 2, y: c.y + h / 2)],
                     fill: [accent, warm, mint][i].opacity(0.30), stroke: [accent, warm, mint][i])
            }
            for sgn in [-1.0, 1.0] {
                let cy = c.y + CGFloat(sgn) * (h / 2 + u * 0.10 * CGFloat(k))
                poly(&ctx, [CGPoint(x: c.x - w / 2, y: cy - CGFloat(sgn) * u * 0.10 * CGFloat(k)),
                            CGPoint(x: c.x + w / 2, y: cy - CGFloat(sgn) * u * 0.10 * CGFloat(k)),
                            CGPoint(x: c.x, y: cy + CGFloat(sgn) * u * 0.10 * CGFloat(k))],
                     fill: pink.opacity(0.35), stroke: pink)
            }
            label(&ctx, "侧面矩形 ×3 + 三角形底 ×2", at: CGPoint(x: c.x, y: c.y + h / 2 + u * 0.24), color: ink.opacity(0.85))
        default: // cube / cuboid 十字展开
            let w = variant == "cuboid" ? u * 0.30 : u * 0.24
            let h = u * 0.24
            let centers: [(CGPoint, CGPoint, Color)] = [
                (c, c, accent),
                (CGPoint(x: c.x - w * 0.35, y: c.y - h * 0.35),
                 CGPoint(x: c.x, y: c.y - h), warm),
                (CGPoint(x: c.x, y: c.y + h * 0.2),
                 CGPoint(x: c.x, y: c.y + h), mint),
                (CGPoint(x: c.x - w * 0.5, y: c.y),
                 CGPoint(x: c.x - w, y: c.y), pink),
                (CGPoint(x: c.x + w * 0.5, y: c.y),
                 CGPoint(x: c.x + w, y: c.y), Color(red: 0.75, green: 0.6, blue: 1)),
                (CGPoint(x: c.x + w * 0.35, y: c.y - h * 0.7),
                 CGPoint(x: c.x, y: c.y - 2 * h), Color(red: 1, green: 0.85, blue: 0.45)),
            ]
            for (folded, flat, color) in centers {
                let ctr = StepMath.lerp(folded, flat, k)
                poly(&ctx, [CGPoint(x: ctr.x - w / 2, y: ctr.y - h / 2),
                            CGPoint(x: ctr.x + w / 2, y: ctr.y - h / 2),
                            CGPoint(x: ctr.x + w / 2, y: ctr.y + h / 2),
                            CGPoint(x: ctr.x - w / 2, y: ctr.y + h / 2)],
                     fill: color.opacity(0.30), stroke: color)
            }
            if t > 0.75 {
                label(&ctx, "隔一面 = 相对面", at: CGPoint(x: c.x, y: c.y + h * 1.9), color: warm)
            }
        }
    }

    // MARK: 补形
    static func paintComplement(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                                variant: String, t: Double) {
        let w = u * 0.52, h = u * 0.40, d = u * 0.20
        let o = CGPoint(x: c.x - w / 2, y: c.y + h / 2)          // 左下前
        let a = CGPoint(x: c.x + w / 2, y: c.y + h / 2)
        let b = CGPoint(x: c.x + w / 2, y: c.y - h / 2)
        let e = CGPoint(x: c.x - w / 2, y: c.y - h / 2)
        let shift = CGPoint(x: d, y: -d * 0.62)
        func sh(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x + shift.x, y: p.y + shift.y) }
        let grow = StepMath.seg(t, 0.1, 0.45)
        // 长方体线框（补形生成：透明度与虚线随进度）
        let boxColor = accent.opacity(0.25 + 0.75 * grow)
        for (p, q) in [(o, a), (a, b), (b, e), (e, o),
                       (sh(o), sh(a)), (sh(a), sh(b)), (sh(b), sh(e)), (sh(e), sh(o)),
                       (o, sh(o)), (a, sh(a)), (b, sh(b)), (e, sh(e))] {
            line(&ctx, p, q, color: boxColor, width: 1.6, dashed: grow < 0.95)
        }
        // 原三棱锥
        let tetra: [CGPoint]
        switch variant {
        case "tetra": tetra = [o, a, sh(b), sh(e)]
        case "prism": tetra = [o, a, CGPoint(x: c.x, y: c.y - h / 2), sh(o)]
        default: tetra = [o, a, e, sh(o)]   // 墙角 / 对棱
        }
        let faces = [(0, 1, 2), (0, 1, 3), (0, 2, 3), (1, 2, 3)]
        let fcolors = [warm, pink, mint, accent]
        for (i, f) in faces.enumerated() {
            poly(&ctx, [tetra[f.0], tetra[f.1], tetra[f.2]],
                 fill: fcolors[i].opacity(0.26), stroke: fcolors[i], width: 2)
        }
        for p in tetra { dot(&ctx, p, r: 4, color: warm) }
        // 外接球：圆心为长方体中心，半径随进度长出
        let center = CGPoint(x: c.x + shift.x / 2, y: c.y + shift.y / 2)
        let R = u * 0.40 * CGFloat(StepMath.seg(t, 0.5, 0.85))
        if R > 2 {
            ctx.stroke(Path(ellipseIn: CGRect(x: center.x - R, y: center.y - R,
                                              width: R * 2, height: R * 2)),
                       with: .color(mint.opacity(0.85)), lineWidth: 2.2)
            line(&ctx, center, tetra[1], color: mint, width: 2)
            dot(&ctx, center, r: 4.5, color: mint)
            label(&ctx, "O 球心", at: CGPoint(x: center.x + 34, y: center.y - 12), color: mint)
            label(&ctx, "R", at: CGPoint(x: (center.x + tetra[1].x) / 2,
                                         y: (center.y + tetra[1].y) / 2 - 12), color: mint)
        }
        if t > 0.85 {
            label(&ctx, variant == "tetra" ? "R 与 a 之比为 √6∶4" : "2R = 体对角线",
                  at: CGPoint(x: c.x, y: c.y + h / 2 + u * 0.13), color: warm)
        }
    }

    // MARK: 截面
    static func paintSection(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                             variant: String, t: Double) {
        switch variant {
        case "sphere":
            let R = u * 0.36
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: R * 2, height: R * 2)),
                       with: .color(accent), lineWidth: 2.2)
            let d = StepMath.lerp(-0.75, 0.75, t) * Double(R)
            let r = sqrt(max(Double(R) * Double(R) - d * d, 1))
            let cy = c.y + CGFloat(d)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - CGFloat(r), y: cy - CGFloat(r) * 0.28,
                                            width: CGFloat(r) * 2, height: CGFloat(r) * 0.56)),
                     with: .color(warm.opacity(0.45)))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - CGFloat(r), y: cy - CGFloat(r) * 0.28,
                                              width: CGFloat(r) * 2, height: CGFloat(r) * 0.56)),
                       with: .color(warm), lineWidth: 2)
            dot(&ctx, c, r: 4.5, color: mint)
            line(&ctx, c, CGPoint(x: c.x, y: cy), color: mint, width: 2, dashed: true)
            line(&ctx, CGPoint(x: c.x, y: cy), CGPoint(x: c.x + CGFloat(r), y: cy), color: warm, width: 2)
            line(&ctx, c, CGPoint(x: c.x + CGFloat(r), y: cy), color: pink, width: 2)
            label(&ctx, "d", at: CGPoint(x: c.x - 14, y: (c.y + cy) / 2), color: mint)
            label(&ctx, "r", at: CGPoint(x: c.x + CGFloat(r) / 2, y: cy - 12), color: warm)
            label(&ctx, "R", at: CGPoint(x: c.x + CGFloat(r) / 2 + 8, y: (c.y + cy) / 2), color: pink)
            label(&ctx, "r² + d² = R²", at: CGPoint(x: c.x, y: c.y + R + 26), color: ink.opacity(0.9))
        case "cylinder":
            let w = u * 0.34, h = u * 0.66
            line(&ctx, CGPoint(x: c.x - w / 2, y: c.y - h / 2), CGPoint(x: c.x - w / 2, y: c.y + h / 2), color: accent, width: 2)
            line(&ctx, CGPoint(x: c.x + w / 2, y: c.y - h / 2), CGPoint(x: c.x + w / 2, y: c.y + h / 2), color: accent, width: 2)
            for sgn in [-1.0, 1.0] {
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - w / 2, y: c.y + CGFloat(sgn) * h / 2 - u * 0.05,
                                                  width: w, height: u * 0.10)),
                           with: .color(accent.opacity(0.8)), lineWidth: 1.8)
            }
            let tilt = StepMath.lerp(0.10, 0.85, t)
            let ry = u * CGFloat(0.05 + tilt * 0.30)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - w / 2, y: c.y - ry, width: w, height: ry * 2)),
                     with: .color(warm.opacity(0.40)))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - w / 2, y: c.y - ry, width: w, height: ry * 2)),
                       with: .color(warm), lineWidth: 2.2)
            label(&ctx, t < 0.2 ? "截面：圆" : "截面：椭圆（短轴 = 2r）",
                  at: CGPoint(x: c.x, y: c.y + h / 2 + u * 0.12), color: warm)
        case "pyramid":
            let apex = CGPoint(x: c.x, y: c.y - u * 0.36)
            let bl = CGPoint(x: c.x - u * 0.34, y: c.y + u * 0.30)
            let br = CGPoint(x: c.x + u * 0.34, y: c.y + u * 0.30)
            let bc = CGPoint(x: c.x + u * 0.12, y: c.y + u * 0.16)
            poly(&ctx, [apex, bl, br], fill: accent.opacity(0.20), stroke: accent, width: 2)
            line(&ctx, apex, bc, color: accent.opacity(0.7), dashed: true)
            line(&ctx, bl, bc, color: accent.opacity(0.7), dashed: true)
            line(&ctx, br, bc, color: accent.opacity(0.7))
            let k = CGFloat(StepMath.lerp(0.25, 0.85, t))
            func mix(_ p: CGPoint) -> CGPoint {
                CGPoint(x: apex.x + (p.x - apex.x) * k, y: apex.y + (p.y - apex.y) * k)
            }
            poly(&ctx, [mix(bl), mix(br), mix(bc)], fill: warm.opacity(0.50), stroke: warm, width: 2.2)
            label(&ctx, "截面 ∥ 底面 · 相似比 k", at: CGPoint(x: c.x, y: c.y + u * 0.42), color: warm)
        default: // cube 截面边数递增
            let s = u * 0.56, d = u * 0.20
            let o = CGPoint(x: c.x - s / 2, y: c.y + s / 2 - d * 0.3)
            let a = CGPoint(x: o.x + s, y: o.y)
            let b = CGPoint(x: o.x + s, y: o.y - s)
            let e = CGPoint(x: o.x, y: o.y - s)
            func sh(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x + d, y: p.y - d * 0.62) }
            for (p, q) in [(o, a), (a, b), (b, e), (e, o),
                           (sh(o), sh(a)), (sh(a), sh(b)), (sh(b), sh(e)), (sh(e), sh(o)),
                           (o, sh(o)), (a, sh(a)), (b, sh(b)), (e, sh(e))] {
                line(&ctx, p, q, color: accent.opacity(0.85), width: 1.8)
            }
            line(&ctx, o, sh(o), color: accent.opacity(0.5), dashed: true)
            // 截面多边形：顶点数随进度 3→6，位置沿棱滑动
            let sides = t < 0.25 ? 3 : (t < 0.5 ? 4 : (t < 0.75 ? 5 : 6))
            let ring: [CGPoint] = [
                CGPoint(x: o.x + s * 0.55, y: o.y), a,
                CGPoint(x: a.x, y: o.y - s * 0.55), b,
                CGPoint(x: o.x + s * 0.45, y: e.y), e,
                CGPoint(x: o.x, y: o.y - s * 0.45), o,
            ]
            let picked = (0..<sides).map { ring[$0 * ring.count / sides] }
            poly(&ctx, picked, fill: warm.opacity(0.50), stroke: warm, width: 2.4)
            for p in picked { dot(&ctx, p, r: 4, color: warm) }
            label(&ctx, "截面 \(sides) 边形", at: CGPoint(x: c.x, y: o.y + u * 0.12), color: warm)
        }
    }

    // MARK: 轨迹
    static func paintLocus(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                           variant: String, t: Double, size: CGSize) {
        axes(&ctx, c: c, u: u)
        let sx = u * 0.16, sy = u * 0.16
        func pt(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: c.x + CGFloat(x) * sx, y: c.y - CGFloat(y) * sy)
        }
        switch variant {
        case "ellipse", "movingCircle":
            let a = 2.3, b = 1.45, cf = sqrt(a * a - b * b)
            var trace: [CGPoint] = []
            let upto = max(Int(t * 90), 1)
            for i in 0...upto {
                let th = 2 * Double.pi * Double(i) / 90
                trace.append(pt(a * cos(th), b * sin(th)))
            }
            curve(&ctx, trace, color: accent, width: 2.6)
            let th = 2 * Double.pi * t
            let p = pt(a * cos(th), b * sin(th))
            for f in [-cf, cf] {
                dot(&ctx, pt(f, 0), r: 4.5, color: pink)
                line(&ctx, pt(f, 0), p, color: warm, width: 1.8)
            }
            label(&ctx, "F₁", at: pt(-cf, -0.45), color: pink)
            label(&ctx, "F₂", at: pt(cf, -0.45), color: pink)
            dot(&ctx, p, r: 5.5, color: warm)
            label(&ctx, "P", at: CGPoint(x: p.x + 14, y: p.y - 12), color: warm)
            label(&ctx, variant == "ellipse" ? "PF₁ + PF₂ = 2a" : "圆心轨迹：距离和为常数",
                  at: CGPoint(x: c.x, y: c.y + u * 0.44), color: ink.opacity(0.9))
        case "hyperbola":
            let a = 1.1, b = 1.35, cf = sqrt(a * a + b * b)
            for branch in [-1.0, 1.0] {
                var trace: [CGPoint] = []
                let upto = max(Int(t * 60), 1)
                for i in 0...upto {
                    let s = -1.35 + 2.7 * Double(i) / 60
                    trace.append(pt(branch * a * cosh(s), b * sinh(s)))
                }
                curve(&ctx, trace, color: accent, width: 2.6)
            }
            let s = -1.35 + 2.7 * t
            let p = pt(a * cosh(s), b * sinh(s))
            for f in [-cf, cf] {
                dot(&ctx, pt(f, 0), r: 4.5, color: pink)
                line(&ctx, pt(f, 0), p, color: warm, width: 1.8)
            }
            dot(&ctx, p, r: 5.5, color: warm)
            label(&ctx, "|PF₁ − PF₂| = 2a", at: CGPoint(x: c.x, y: c.y + u * 0.44),
                  color: ink.opacity(0.9))
        case "parabola":
            let p0 = 1.1
            var trace: [CGPoint] = []
            let upto = max(Int(t * 70), 1)
            for i in 0...upto {
                let y = -2.1 + 4.2 * Double(i) / 70
                trace.append(pt(y * y / (2 * p0) - 0.6, y))
            }
            curve(&ctx, trace, color: accent, width: 2.6)
            let y = -2.1 + 4.2 * t
            let p = pt(y * y / (2 * p0) - 0.6, y)
            let focus = pt(p0 / 2 - 0.6, 0)
            line(&ctx, pt(-p0 / 2 - 0.6, -2.3), pt(-p0 / 2 - 0.6, 2.3), color: mint, width: 2, dashed: true)
            label(&ctx, "准线 l", at: pt(-p0 / 2 - 0.6, 2.5), color: mint)
            dot(&ctx, focus, r: 4.5, color: pink)
            label(&ctx, "F", at: CGPoint(x: focus.x + 12, y: focus.y + 14), color: pink)
            line(&ctx, focus, p, color: warm, width: 1.8)
            line(&ctx, pt(-p0 / 2 - 0.6, y), p, color: mint, width: 1.8)
            dot(&ctx, p, r: 5.5, color: warm)
            label(&ctx, "PF = 到准线距离", at: CGPoint(x: c.x, y: c.y + u * 0.44),
                  color: ink.opacity(0.9))
        default: // sine 单位圆描点
            let r = u * 0.24
            let oc = CGPoint(x: c.x - u * 0.26, y: c.y)
            ctx.stroke(Path(ellipseIn: CGRect(x: oc.x - r, y: oc.y - r, width: r * 2, height: r * 2)),
                       with: .color(accent), lineWidth: 2.2)
            let ang = 2 * Double.pi * t
            let p = CGPoint(x: oc.x + r * CGFloat(cos(ang)), y: oc.y - r * CGFloat(sin(ang)))
            line(&ctx, oc, p, color: warm, width: 2)
            dot(&ctx, p, r: 5, color: warm)
            var trace: [CGPoint] = []
            let upto = max(Int(t * 80), 1)
            for i in 0...upto {
                let a2 = 2 * Double.pi * Double(i) / 80
                trace.append(CGPoint(x: c.x - u * 0.02 + u * 0.44 * CGFloat(Double(i) / 80),
                                     y: c.y - r * CGFloat(sin(a2))))
            }
            curve(&ctx, trace, color: mint, width: 2.6)
            if let last = trace.last {
                line(&ctx, p, last, color: warm.opacity(0.6), width: 1.4, dashed: true)
                dot(&ctx, last, r: 4.5, color: mint)
            }
            label(&ctx, "y = sin x", at: CGPoint(x: c.x + u * 0.22, y: c.y - r - 22), color: mint)
        }
    }

    // MARK: 切线
    static func paintTangent(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                             variant: String, t: Double) {
        axes(&ctx, c: c, u: u)
        let s = u * 0.17
        func pt(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: c.x + CGFloat(x) * s, y: c.y - CGFloat(y) * s)
        }
        func f(_ x: Double) -> Double {
            switch variant {
            case "cubic": return (x * x * x - 3 * x) * 0.55
            case "exp": return exp(x) - 1.6
            case "parabola": return x * x * 0.5 - 1.4
            default: return 0
            }
        }
        if variant == "circle" {
            let r = u * 0.30
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                       with: .color(accent), lineWidth: 2.4)
            let ang = Double.pi * (0.15 + 0.7 * t)
            let p = CGPoint(x: c.x + r * CGFloat(cos(ang)), y: c.y - r * CGFloat(sin(ang)))
            line(&ctx, c, p, color: mint, width: 2)
            let dir = CGPoint(x: CGFloat(sin(ang)), y: CGFloat(cos(ang)))
            line(&ctx, CGPoint(x: p.x - dir.x * u * 0.34, y: p.y - dir.y * u * 0.34),
                 CGPoint(x: p.x + dir.x * u * 0.34, y: p.y + dir.y * u * 0.34),
                 color: warm, width: 2.4)
            dot(&ctx, c, r: 4.5, color: mint)
            dot(&ctx, p, r: 5.5, color: warm)
            label(&ctx, "半径 ⊥ 切线", at: CGPoint(x: c.x, y: c.y + r + 28), color: mint)
            return
        }
        var pts: [CGPoint] = []
        for i in 0...90 {
            let x = -2.5 + 5 * Double(i) / 90
            pts.append(pt(x, f(x)))
        }
        curve(&ctx, pts, color: accent, width: 2.6)
        let x0: Double
        switch variant {
        case "cubic": x0 = -1.6 + 3.2 * t
        case "exp": x0 = -1.5 + 3 * t
        default: x0 = -1.8 + 3.6 * t
        }
        let slope: Double
        switch variant {
        case "cubic": slope = (3 * x0 * x0 - 3) * 0.55
        case "exp": slope = exp(x0)
        default: slope = x0
        }
        let p = pt(x0, f(x0))
        let dx = 1.5
        line(&ctx, pt(x0 - dx, f(x0) - slope * dx), pt(x0 + dx, f(x0) + slope * dx),
             color: slope >= 0 ? mint : pink, width: 2.6)
        dot(&ctx, p, r: 5.5, color: warm)
        label(&ctx, slope > 0.05 ? "k > 0 递增" : (slope < -0.05 ? "k < 0 递减" : "k = 0 极值候选"),
              at: CGPoint(x: c.x, y: c.y + u * 0.44),
              color: slope >= 0 ? mint : pink)
    }

    // MARK: 截平面倾斜
    static func paintConicTilt(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat, t: Double) {
        let apex = CGPoint(x: c.x - u * 0.20, y: c.y)
        let halfH = u * 0.36, halfW = u * 0.20
        // 双圆锥（侧视轮廓）
        poly(&ctx, [apex, CGPoint(x: apex.x - halfW, y: apex.y - halfH),
                    CGPoint(x: apex.x + halfW, y: apex.y - halfH)],
             fill: accent.opacity(0.20), stroke: accent, width: 2)
        poly(&ctx, [apex, CGPoint(x: apex.x - halfW, y: apex.y + halfH),
                    CGPoint(x: apex.x + halfW, y: apex.y + halfH)],
             fill: accent.opacity(0.20), stroke: accent, width: 2)
        line(&ctx, CGPoint(x: apex.x, y: apex.y - halfH - 14),
             CGPoint(x: apex.x, y: apex.y + halfH + 14), color: ink.opacity(0.4), dashed: true)
        // 截平面（侧视一条线，倾角随 t 增大）
        let ang = StepMath.lerp(0.0, 1.15, t) // 与水平夹角
        let dir = CGPoint(x: CGFloat(cos(ang)), y: CGFloat(sin(ang)))
        let pc = CGPoint(x: apex.x, y: apex.y - halfH * 0.45)
        line(&ctx, CGPoint(x: pc.x - dir.x * u * 0.34, y: pc.y - dir.y * u * 0.34),
             CGPoint(x: pc.x + dir.x * u * 0.34, y: pc.y + dir.y * u * 0.34),
             color: warm, width: 3)
        label(&ctx, "截平面", at: CGPoint(x: pc.x + dir.x * u * 0.34, y: pc.y + dir.y * u * 0.34 - 16),
              color: warm)
        // 右侧截线形态
        let cc = CGPoint(x: c.x + u * 0.30, y: c.y)
        let e = eccentricity(t: t)
        if t < 0.52 {
            let a = u * 0.13, b = a * CGFloat(sqrt(max(1 - e * e, 0.04)))
            ctx.stroke(Path(ellipseIn: CGRect(x: cc.x - a, y: cc.y - b, width: a * 2, height: b * 2)),
                       with: .color(mint), lineWidth: 2.6)
        } else if t < 0.68 {
            var pts: [CGPoint] = []
            for i in 0...40 {
                let y = -1.6 + 3.2 * Double(i) / 40
                pts.append(CGPoint(x: cc.x + CGFloat(y * y * 0.55 - 0.7) * u * 0.09,
                                   y: cc.y + CGFloat(y) * u * 0.11))
            }
            curve(&ctx, pts, color: mint, width: 2.6)
        } else {
            for branch in [-1.0, 1.0] {
                var pts: [CGPoint] = []
                for i in 0...40 {
                    let s2 = -1.3 + 2.6 * Double(i) / 40
                    pts.append(CGPoint(x: cc.x + CGFloat(branch * cosh(s2) * 0.55) * u * 0.13,
                                       y: cc.y + CGFloat(sinh(s2)) * u * 0.11))
                }
                curve(&ctx, pts, color: mint, width: 2.6)
            }
        }
        label(&ctx, "截线", at: CGPoint(x: cc.x, y: cc.y + u * 0.30), color: mint)
    }
}

// MARK: - 演出目录页（紧凑入口落地页）

struct StepPerformanceListView: View {
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }
    @State private var kind: StepKind = .unfold

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("图形自演分步生成：可暂停、拖进度、单步、重播。共 \(StepCatalog.all.count) 场，覆盖展开折叠、补形、截面、轨迹、切线、截平面六类。")
                    .font(.subheadline).foregroundStyle(.secondary)
                ChipRow(options: StepKind.allCases.map(\.rawValue),
                        selection: Binding(get: { kind.rawValue },
                                           set: { kind = StepKind(rawValue: $0) ?? .unfold }))
                LazyVGrid(columns: adaptiveColumns(
                              regular: isRegular, minimum: 420),
                          spacing: 12) {
                    ForEach(StepCatalog.performances(of: kind)) { perf in
                        NavigationLink(value: perf) {
                            HStack(spacing: 14) {
                                Image(systemName: perf.kind.icon)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 50, height: 50)
                                    .background(Theme.tileGradient(perf.beats.count),
                                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(perf.title).font(.headline)
                                    Text(perf.subtitle).font(.subheadline)
                                        .foregroundStyle(.secondary).lineLimit(1)
                                    TagChip(text: "\(perf.beats.count) 步")
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title2).foregroundStyle(Theme.violet)
                            }
                            .mathCard(padding: 14)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1240)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("步骤演出")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: StepPerformance.self) { StepPlayerView(performance: $0) }
    }
}

// MARK: - 播放器

struct StepPlayerView: View {
    var performance: StepPerformance
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }
    @State private var progress: Double = 0
    @State private var playing = false
    @State private var speed: Double = 1
    private let timer = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()
    private var duration: Double { Double(performance.beats.count) * 2.6 }

    private var beatIndex: Int {
        min(Int(progress * Double(performance.beats.count)), performance.beats.count - 1)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                StepStageView(performance: performance, progress: progress)
                    .frame(height: isRegular ? 560 : 340)
                controls
                beatCard
                beatList
                DetailSection(title: "带走一句话", icon: "lightbulb.fill",
                              text: performance.takeaway)
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1100)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(performance.title)
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(timer) { _ in
            guard playing else { return }
            progress += speed / (duration * 30)
            if progress >= 1 { progress = 1; playing = false }
        }
        .onDisappear { playing = false }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            ParamValueEditor(
                descriptor: ParamDescriptor(
                    key: "progress", label: "演出进度", range: 0...1,
                    step: 0.01, defaultValue: 0, unit: .plain),
                value: Binding(get: { progress },
                               set: { progress = $0; playing = false }),
                compact: true)
            HStack(spacing: 18) {
                controlButton(icon: "arrow.counterclockwise", label: "重播") {
                    progress = 0; playing = true
                }
                controlButton(icon: "backward.frame.fill", label: "上一步") {
                    jump(toBeat: max(beatIndex - 1, 0))
                }
                Button {
                    if progress >= 1 { progress = 0 }
                    playing.toggle()
                } label: {
                    Image(systemName: playing ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(Theme.violet)
                }
                .accessibilityLabel(playing ? "暂停" : "播放")
                controlButton(icon: "forward.frame.fill", label: "下一步") {
                    jump(toBeat: min(beatIndex + 1, performance.beats.count - 1))
                }
                Menu {
                    ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { s in
                        Button("\(fmt(s)) 倍速") { speed = s }
                    }
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: safeSymbolName("gauge.with.dots.needle.50percent", fallback: "speedometer"))
                            .font(.title3)
                        Text("\(fmt(speed))×").font(.caption2)
                    }
                    .frame(minWidth: 48, minHeight: 48)
                }
                .accessibilityLabel("调速")
            }
            .frame(maxWidth: .infinity)
        }
        .mathCard(padding: 14)
    }

    private func controlButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.title3)
                Text(label).font(.caption2)
            }
            .frame(minWidth: 48, minHeight: 48)
        }
        .accessibilityLabel(label)
    }

    private func jump(toBeat index: Int) {
        playing = false
        progress = Double(index) / Double(performance.beats.count) + 0.001
        if index == performance.beats.count - 1 { progress = 0.999 }
    }

    private var beatCard: some View {
        let beat = performance.beats[beatIndex]
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                TagChip(text: "第 \(beatIndex + 1) / \(performance.beats.count) 步")
                Text(beat.title).font(.headline)
            }
            MathText(text: beat.narration, size: 17)
            if !beat.formula.isEmpty {
                MathText(text: beat.formula, size: 18, weight: .semibold, color: Theme.violet)
            }
        }
        .mathCard()
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: beatIndex)
    }

    private var beatList: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(title: "分步清单", subtitle: "点任意一步跳到该步画面")
            ForEach(Array(performance.beats.enumerated()), id: \.offset) { index, beat in
                Button { jump(toBeat: index) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: index < beatIndex ? "checkmark.circle.fill"
                              : (index == beatIndex ? "play.circle.fill" : "circle"))
                            .foregroundStyle(index <= beatIndex ? Theme.violet : .secondary)
                        Text("\(index + 1). \(beat.title)")
                            .font(.subheadline.weight(index == beatIndex ? .bold : .regular))
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .mathCard()
    }
}
