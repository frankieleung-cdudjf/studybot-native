import Foundation

// MARK: - 模型目录（函数 / 圆锥曲线 / 立体几何 / 三角向量概率）
// 每个模型由 kind 决定 SceneKit 场景搭建方式，a/b/c/d 四个参数滑杆
// 的含义、范围与默认值由 paramSpecs 给出，拖动实时重建场景并读数。

enum ModelKind: String, CaseIterable {
    case quadratic, sine, exponential, logarithm, power, absolute, derivative
    case conicSection, circle, ellipse, hyperbola, parabola
    case prism, pyramid, tetrahedron, cylinderCone, sphereCircum, sphereIn, dihedral
    case unitCircle, vector3D, normalCurve
    /// 数据驱动专题无专属场景时的通用曲线回退（按 model.id 选曲线）
    case genericCurve
}

struct ParamSpec: Identifiable {
    var key: String          // "a" / "b" / "c" / "d"
    var label: String
    var range: ClosedRange<Double>
    var step: Double
    var id: String { key }
}

/// 参数表（字典驱动）：a/b/c/d 是场景搭建读的四个槽位，
/// 其余任意命名参数（如 JSON model.params 的 k/A/ω/φ）各自独立存储，
/// 超过 4 个参数互不覆盖。缺失槽位回退 a=1、其余 0。
struct ModelParams: Equatable {
    var values: [String: Double] = [:]

    init(a: Double = 1, b: Double = 0, c: Double = 0, d: Double = 0) {
        values = ["a": a, "b": b, "c": c, "d": d]
    }

    init(values: [String: Double]) { self.values = values }

    var a: Double { get { values["a"] ?? 1 } set { values["a"] = newValue } }
    var b: Double { get { values["b"] ?? 0 } set { values["b"] = newValue } }
    var c: Double { get { values["c"] ?? 0 } set { values["c"] = newValue } }
    var d: Double { get { values["d"] ?? 0 } set { values["d"] = newValue } }

    subscript(key: String) -> Double {
        get { values[key] ?? (key == "a" ? 1 : 0) }
        set { values[key] = newValue }
    }
}

struct MathModel: Identifiable, Hashable {
    var id: String
    var title: String
    var subtitle: String
    var category: String
    var kind: ModelKind
    var icon: String
    var gradientIndex: Int
    var formula: String
    var keywords: String
    var points: [String]
    var pitfalls: [String]
    var defaults: ModelParams
    var paramSpecs: [ParamSpec]

    static func == (lhs: MathModel, rhs: MathModel) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

private func spec(_ key: String, _ label: String,
                  _ lo: Double, _ hi: Double, _ step: Double = 0.1) -> ParamSpec {
    ParamSpec(key: key, label: label, range: lo...hi, step: step)
}

enum Catalog {
    static let categories = ["全部", "函数", "圆锥曲线", "立体几何", "三角·向量·概率"]

    static let models: [MathModel] = [
        // MARK: 函数
        MathModel(
            id: "quadratic", title: "二次函数", subtitle: "开口·顶点·对称轴·零点",
            category: "函数", kind: .quadratic, icon: safeSymbolName("chart.line.uptrend.xyaxis", fallback: "chart.xyaxis.line"),
            gradientIndex: 0,
            formula: "y = ax² + bx + c，顶点横坐标 x₀ = -\\frac{b}{2a}",
            keywords: "抛物线 顶点 对称轴 判别式 零点 二次",
            points: ["a 定开口方向与宽窄：|a| 越大开口越窄",
                     "对称轴 x = -\\frac{b}{2a}，顶点纵坐标 \\frac{4ac−b²}{4a}",
                     "与 x 轴交点个数由 Δ = b² − 4ac 的符号决定",
                     "c 是与 y 轴交点的纵坐标"],
            pitfalls: ["求最值先看定义域是否含顶点横坐标，不含时在端点取",
                       "a 的符号没定就讨论单调性是常见丢分点"],
            defaults: ModelParams(a: 0.6, b: -0.8, c: -1.2, d: 0),
            paramSpecs: [spec("a", "a（开口）", -2, 2), spec("b", "b", -3, 3),
                         spec("c", "c（截距）", -3, 3)]),
        MathModel(
            id: "sine", title: "正弦型函数", subtitle: "振幅·周期·相位平移",
            category: "函数", kind: .sine, icon: "waveform.path",
            gradientIndex: 1,
            formula: "y = A sin(ωx + φ)，周期 T = \\frac{2π}{ω}",
            keywords: "正弦 振幅 周期 相位 五点法 三角函数图像",
            points: ["A 定振幅，ω 定周期，φ 定左右平移",
                     "平移量是 -\\frac{φ}{ω}，不是 φ 本身",
                     "先平移后伸缩与先伸缩后平移，平移量不同"],
            pitfalls: ["由图像求 φ 时先写 ω 再代点，别把 φ 当平移量",
                       "单调区间要把 ωx + φ 整体代入正弦单调区间"],
            defaults: ModelParams(a: 1.6, b: 1.2, c: 0.5, d: 0),
            paramSpecs: [spec("a", "A（振幅）", 0.2, 2.6), spec("b", "ω（角频率）", 0.4, 3),
                         spec("c", "φ（初相）", -3.14, 3.14)]),
        MathModel(
            id: "exponential", title: "指数函数", subtitle: "底数·渐近线·恒过定点",
            category: "函数", kind: .exponential, icon: safeSymbolName("chart.line.uptrend.xyaxis", fallback: "chart.xyaxis.line"),
            gradientIndex: 2,
            formula: "y = aˣ（a > 0，a ≠ 1），恒过 (0, 1)",
            keywords: "指数 底数 渐近线 单调 增长",
            points: ["a > 1 递增，0 < a < 1 递减",
                     "值域 (0, +∞)，x 轴是水平渐近线",
                     "y = aˣ 与 y = (\\frac{1}{a})ˣ 图像关于 y 轴对称"],
            pitfalls: ["比较大小先化同底或找中间量 1",
                       "复合函数先看内层值域再套单调性"],
            defaults: ModelParams(a: 1.8, b: 0, c: 0, d: 0),
            paramSpecs: [spec("a", "a（底数）", 0.2, 3)]),
        MathModel(
            id: "logarithm", title: "对数函数", subtitle: "真数大于零·与指数互为反函数",
            category: "函数", kind: .logarithm, icon: "function",
            gradientIndex: 3,
            formula: "y = logₐx（a > 0，a ≠ 1），恒过 (1, 0)",
            keywords: "对数 真数 定义域 反函数 换底",
            points: ["定义域 (0, +∞)，y 轴是竖直渐近线",
                     "与 y = aˣ 关于直线 y = x 对称",
                     "换底：logₐb = \\frac{ln b}{ln a}"],
            pitfalls: ["真数 > 0 永远先行，解对数不等式别漏定义域",
                       "底数含参数时分 a > 1 与 0 < a < 1 讨论"],
            defaults: ModelParams(a: 2.2, b: 0, c: 0, d: 0),
            paramSpecs: [spec("a", "a（底数）", 0.2, 4)]),
        MathModel(
            id: "power", title: "幂函数", subtitle: "指数决定第一象限走势",
            category: "函数", kind: .power, icon: "x.squareroot",
            gradientIndex: 4,
            formula: "y = x^α，恒过 (1, 1)",
            keywords: "幂函数 指数 第一象限 奇偶",
            points: ["α > 0 过原点递增，α < 0 在第一象限递减",
                     "0 < α < 1 图像上凸（增长越来越慢），α > 1 下凸",
                     "奇偶性看 α 写成分数后分子分母的奇偶"],
            pitfalls: ["幂函数系数必须是 1，y = 2x² 不是幂函数"],
            defaults: ModelParams(a: 2, b: 0, c: 0, d: 0),
            paramSpecs: [spec("a", "α（指数）", -2, 3, 0.25)]),
        MathModel(
            id: "absolute", title: "绝对值函数", subtitle: "翻折·分段·零点分段法",
            category: "函数", kind: .absolute, icon: "chart.xyaxis.line",
            gradientIndex: 5,
            formula: "y = |x − h| + k，顶点 (h, k)",
            keywords: "绝对值 翻折 分段 零点 V形",
            points: ["y = |f(x)|：x 轴下方部分翻到上方",
                     "y = f(|x|)：右半图像关于 y 轴对称到左半",
                     "解绝对值不等式用零点分段或几何意义"],
            pitfalls: ["两种翻折别混：一个翻上下，一个翻左右"],
            defaults: ModelParams(a: 1.2, b: 0.8, c: -1, d: 0),
            paramSpecs: [spec("a", "斜率绝对值", 0.3, 2.5), spec("b", "h（顶点横坐标）", -2.5, 2.5),
                         spec("c", "k（顶点纵坐标）", -2.5, 2.5)]),
        MathModel(
            id: "derivative", title: "导数与切线", subtitle: "切点滑动·斜率读数·极值",
            category: "函数", kind: .derivative, icon: safeSymbolName("pencil.and.ruler", fallback: "pencil.and.outline"),
            gradientIndex: 0,
            formula: "f(x) = x³ − 3x，f′(x) = 3x² − 3",
            keywords: "导数 切线 斜率 极值 单调 隐零点",
            points: ["切线斜率 = 切点处导数值 f′(x₀)",
                     "f′ > 0 递增，f′ < 0 递减，极值点两侧导数变号",
                     "过点作切线：设切点 (x₀, f(x₀)) 再列方程，别直接代该点"],
            pitfalls: ["「在点处切线」与「过点切线」是两类题",
                       "极值点导数为零，反过来导数为零不一定是极值点"],
            defaults: ModelParams(a: 1.2, b: 0, c: 0, d: 0),
            paramSpecs: [spec("a", "切点横坐标 x₀", -2.2, 2.2)]),

        // MARK: 圆锥曲线
        MathModel(
            id: "conic-section", title: "双圆锥截平面", subtitle: "圆→椭圆→抛物线→双曲线",
            category: "圆锥曲线", kind: .conicSection, icon: "cone",
            gradientIndex: 1,
            formula: "截面倾角决定曲线类型，离心率 e 随倾角连续变化",
            keywords: "圆锥曲线 双圆锥 截面 离心率 圆 椭圆 抛物线 双曲线",
            points: ["截面垂直于轴：圆（e = 0）",
                     "倾角增大：椭圆（0 < e < 1）→ 与母线平行：抛物线（e = 1）",
                     "再增大截到双锥：双曲线（e > 1）",
                     "这就是「圆锥曲线」名字的来历"],
            pitfalls: ["抛物线是临界状态：截面与一条母线平行"],
            defaults: ModelParams(a: 35, b: 0, c: 0, d: 0),
            paramSpecs: [spec("a", "截面倾角（度）", 0, 80, 1)]),
        MathModel(
            id: "circle", title: "圆", subtitle: "圆心·半径·直线与圆位置关系",
            category: "圆锥曲线", kind: .circle, icon: "circle",
            gradientIndex: 2,
            formula: "(x − h)² + (y − k)² = r²",
            keywords: "圆 圆心 半径 弦长 切线 位置关系",
            points: ["圆心到直线距离 d 与 r 比较定相交、相切、相离",
                     "弦长 = 2\\sqrt{r²−d²}（半弦、半径、弦心距构成直角三角形）",
                     "一般式 x² + y² + Dx + Ey + F = 0 配方读圆心半径"],
            pitfalls: ["一般式要先验证 D² + E² − 4F > 0 才是圆"],
            defaults: ModelParams(a: 0.6, b: 0.4, c: 2.2, d: 0.5),
            paramSpecs: [spec("a", "圆心横坐标 h", -2, 2), spec("b", "圆心纵坐标 k", -2, 2),
                         spec("c", "半径 r", 0.6, 3), spec("d", "直线纵截距", -3, 3)]),
        MathModel(
            id: "ellipse", title: "椭圆", subtitle: "两钉一线·离心率·焦半径",
            category: "圆锥曲线", kind: .ellipse, icon: "oval",
            gradientIndex: 3,
            formula: "\\frac{x²}{a²} + \\frac{y²}{b²} = 1，c² = a² − b²，e = \\frac{c}{a}",
            keywords: "椭圆 焦点 离心率 长轴 短轴 焦半径 定义",
            points: ["定义：到两焦点距离之和为定值 2a（2a > 2c）",
                     "a 最大：a² = b² + c²；e 越接近 1 越扁，越接近 0 越圆",
                     "焦半径 |PF₁| = a + ex₀，|PF₂| = a − ex₀（焦点在 x 轴）"],
            pitfalls: ["先判断焦点在哪个轴，再写 a、b、c 关系",
                       "椭圆里 a 最大，双曲线里 c 最大，别记反"],
            defaults: ModelParams(a: 3, b: 1.8, c: 0, d: 0),
            paramSpecs: [spec("a", "a（半长轴）", 1.2, 3.6), spec("b", "b（半短轴）", 0.6, 3.4)]),
        MathModel(
            id: "hyperbola", title: "双曲线", subtitle: "拉链模型·渐近线·离心率",
            category: "圆锥曲线", kind: .hyperbola, icon: "arrow.left.and.right",
            gradientIndex: 4,
            formula: "\\frac{x²}{a²} - \\frac{y²}{b²} = 1，c² = a² + b²，e = \\frac{c}{a} > 1",
            keywords: "双曲线 焦点 渐近线 离心率 实轴 虚轴",
            points: ["定义：到两焦点距离之差的绝对值为定值 2a（2a < 2c）",
                     "渐近线 y = ±\\frac{b}{a}x，e 越大开口越阔",
                     "共渐近线的双曲线系：\\frac{x²}{a²} - \\frac{y²}{b²} = λ"],
            pitfalls: ["渐近线斜率焦点在 x 轴是 ±\\frac{b}{a}，在 y 轴要互换",
                       "定义里「绝对值」漏掉只剩一支"],
            defaults: ModelParams(a: 1.4, b: 1.6, c: 0, d: 0),
            paramSpecs: [spec("a", "a（半实轴）", 0.6, 2.6), spec("b", "b（半虚轴）", 0.6, 2.8)]),
        MathModel(
            id: "parabola", title: "抛物线", subtitle: "焦点—准线等距·p 的几何意义",
            category: "圆锥曲线", kind: .parabola, icon: "arrow.right",
            gradientIndex: 5,
            formula: "y² = 2px，焦点 (\\frac{p}{2}, 0)，准线 x = -\\frac{p}{2}",
            keywords: "抛物线 焦点 准线 焦半径 通径 p",
            points: ["定义：到焦点与到准线距离相等（e = 1）",
                     "焦半径 |PF| = x₀ + \\frac{p}{2}（开口向右）",
                     "通径长 2p，过焦点的弦最短是通径"],
            pitfalls: ["p 是焦点到准线的距离，焦点坐标是 \\frac{p}{2} 不是 p",
                       "开口方向先看一次项变量与符号"],
            defaults: ModelParams(a: 1.6, b: 0, c: 0, d: 0),
            paramSpecs: [spec("a", "p（焦准距）", 0.4, 3.2)]),

        // MARK: 立体几何
        MathModel(
            id: "prism", title: "棱柱", subtitle: "直三棱柱·侧棱垂直底面",
            category: "立体几何", kind: .prism, icon: "cube",
            gradientIndex: 0,
            formula: "体积 V = S_{底} · h，侧面积 = 底面周长 · h（直棱柱）",
            keywords: "棱柱 三棱柱 直棱柱 体积 表面积 展开图",
            points: ["直棱柱侧棱垂直底面，侧面都是矩形",
                     "隐藏棱画虚线：被面挡住的棱在图中用虚线表示",
                     "直三棱柱外接球：球心在上下底面外心连线的中点"],
            pitfalls: ["斜棱柱体积仍是底面积乘高（高是两底面距离，不是侧棱长）"],
            defaults: ModelParams(a: 2.6, b: 2.2, c: 2.4, d: 0),
            paramSpecs: [spec("a", "底边长", 1.4, 3.6), spec("b", "底面高", 1.2, 3.2),
                         spec("c", "柱高 h", 1, 3.6)]),
        MathModel(
            id: "pyramid", title: "棱锥", subtitle: "正四棱锥·斜高与高",
            category: "立体几何", kind: .pyramid, icon: "pyramid",
            gradientIndex: 1,
            formula: "体积 V = \\frac{1}{3}S_{底} · h",
            keywords: "棱锥 四棱锥 正棱锥 斜高 体积 侧面积",
            points: ["正棱锥顶点投影在底面中心，侧面是全等等腰三角形",
                     "斜高、底面边心距、高构成直角三角形",
                     "侧棱、底面外接圆半径、高也构成直角三角形"],
            pitfalls: ["斜高不是侧棱长，算侧面积用斜高"],
            defaults: ModelParams(a: 3, b: 2.6, c: 0, d: 0),
            paramSpecs: [spec("a", "底边长", 1.6, 4), spec("b", "高 h", 1, 3.8)]),
        MathModel(
            id: "tetrahedron", title: "三棱锥全类型", subtitle: "墙角模型·对棱垂直·正四面体",
            category: "立体几何", kind: .tetrahedron, icon: "triangle",
            gradientIndex: 2,
            formula: "墙角模型：三条侧棱两两垂直，可补成长方体求外接球",
            keywords: "三棱锥 四面体 墙角 对棱垂直 正四面体 鳄鱼",
            points: ["墙角型（三侧棱两两垂直）：补长方体，体对角线即外接球直径",
                     "对棱相等型：补长方体，三组对棱是长方体面对角线",
                     "正四面体棱长 a：高 \\frac{\\sqrt{6}}{3}a，外接球半径 \\frac{\\sqrt{6}}{4}a"],
            pitfalls: ["先认类型再套公式，类型认错全盘皆错"],
            defaults: ModelParams(a: 2.6, b: 2.2, c: 2.4, d: 0),
            paramSpecs: [spec("a", "棱 PA 长", 1.2, 3.6), spec("b", "棱 PB 长", 1.2, 3.6),
                         spec("c", "棱 PC 长", 1.2, 3.6)]),
        MathModel(
            id: "cylinder-cone", title: "圆柱·圆锥·球", subtitle: "旋转体·母线·轴截面",
            category: "立体几何", kind: .cylinderCone, icon: "cylinder",
            gradientIndex: 3,
            formula: "圆柱 V = πr²h；圆锥 V = \\frac{1}{3}πr²h；球 V = \\frac{4}{3}πR³",
            keywords: "圆柱 圆锥 圆台 球 旋转体 母线 轴截面 表面积",
            points: ["圆锥母线 l² = r² + h²，侧面展开是扇形",
                     "轴截面把旋转体问题化成平面三角形、矩形",
                     "球的截面圆：r截² + d² = R²"],
            pitfalls: ["圆锥侧面积 πrl 用母线 l，不是高 h"],
            defaults: ModelParams(a: 1.5, b: 2.6, c: 0, d: 0),
            paramSpecs: [spec("a", "底面半径 r", 0.8, 2.2), spec("b", "高 h", 1.2, 3.8)]),
        MathModel(
            id: "sphere-circum", title: "外接球专题", subtitle: "补形法·球心定位·截面圆",
            category: "立体几何", kind: .sphereCircum, icon: "globe",
            gradientIndex: 4,
            formula: "长方体外接球：2R = \\sqrt{a²+b²+c²}（体对角线）",
            keywords: "外接球 补形 球心 半径 长方体 直三棱柱 墙角",
            points: ["补形法：三棱锥、棱柱补成长方体或直三棱柱，球心即中心",
                     "球心定位法：球心在底面外心的垂线上，到各顶点等距",
                     "截面圆半径、球心到截面距离、球半径满足勾股关系"],
            pitfalls: ["先找「球心到各顶点等距」这条主线，再选补形还是定位"],
            defaults: ModelParams(a: 2.8, b: 2.2, c: 2.4, d: 0),
            paramSpecs: [spec("a", "长 a", 1.6, 3.8), spec("b", "宽 b", 1.4, 3.4),
                         spec("c", "高 c", 1.4, 3.6)]),
        MathModel(
            id: "sphere-in", title: "内切球专题", subtitle: "等体积法·切点·球心到各面等距",
            category: "立体几何", kind: .sphereIn, icon: "circle.circle",
            gradientIndex: 5,
            formula: "等体积法：V = \\frac{1}{3}r · S_{表}，r = \\frac{3V}{S_{表}}",
            keywords: "内切球 等体积 切点 正四面体 正棱锥",
            points: ["内切球球心到各个面的距离都等于半径 r",
                     "连球心与各顶点把几何体分割，体积之和列方程求 r",
                     "正四面体棱长 a：内切球半径 \\frac{\\sqrt{6}}{12}a"],
            pitfalls: ["不是所有几何体都有内切球（如一般长方体没有）"],
            defaults: ModelParams(a: 3.2, b: 2.8, c: 0, d: 0),
            paramSpecs: [spec("a", "底边长", 2, 4.2), spec("b", "高 h", 1.6, 4)]),
        MathModel(
            id: "dihedral", title: "建系与二面角", subtitle: "法向量·投影法·几何法对照",
            category: "立体几何", kind: .dihedral, icon: "ruler",
            gradientIndex: 0,
            formula: "设 n = (x, y, z)，由 n·a = 0、n·b = 0 列方程组求法向量",
            keywords: "建系 法向量 二面角 线面角 点面距离 投影 坐标系",
            points: ["建系三原则：原点选垂足、轴沿棱、坐标好写",
                     "法向量只用数量积列方程组，课本工具足够",
                     "点到平面距离 d = \\frac{|AP·n|}{|n|}（投影法）",
                     "异面直线距离：转化成点到平面距离"],
            pitfalls: ["二面角余弦符号要结合图形判断锐钝，不能只看法向量夹角"],
            defaults: ModelParams(a: 2.8, b: 2.2, c: 2.4, d: 0),
            paramSpecs: [spec("a", "长", 1.8, 3.8), spec("b", "宽", 1.4, 3.4),
                         spec("c", "高", 1.4, 3.6)]),

        // MARK: 三角·向量·概率
        MathModel(
            id: "unit-circle", title: "单位圆与三角函数线", subtitle: "旋转生成正弦曲线",
            category: "三角·向量·概率", kind: .unitCircle, icon: "circle.dashed",
            gradientIndex: 1,
            formula: "sin²α + cos²α = 1，tanα = \\frac{sinα}{cosα}",
            keywords: "单位圆 三角函数线 正弦 余弦 象限符号",
            points: ["圆上点 P(cosα, sinα)，纵坐标即 sinα",
                     "符号：一全正、二正弦、三正切、四余弦",
                     "α 增大时 P 逆时针旋转，正弦曲线同步描点生成"],
            pitfalls: ["角度与弧度混用是三角题第一大坑"],
            defaults: ModelParams(a: 50, b: 0, c: 0, d: 0),
            paramSpecs: [spec("a", "角 α（度）", 0, 360, 1)]),
        MathModel(
            id: "vector3d", title: "空间向量", subtitle: "数量积·投影·夹角",
            category: "三角·向量·概率", kind: .vector3D, icon: "arrow.up.right",
            gradientIndex: 2,
            formula: "a·b = |a||b|cosθ，投影长 = \\frac{a·b}{|b|}",
            keywords: "向量 数量积 点积 投影 夹角 模 共线 共面",
            points: ["数量积坐标式：a·b = x₁x₂ + y₁y₂ + z₁z₂",
                     "a 在 b 方向上的投影长 = \\frac{a·b}{|b|}（带符号）",
                     "垂直判定 a·b = 0；平行判定坐标成比例"],
            pitfalls: ["投影是数量可正可负，投影向量还要乘单位向量"],
            defaults: ModelParams(a: 2.4, b: 1.6, c: 55, d: 0),
            paramSpecs: [spec("a", "|a| 模长", 1, 3.4), spec("b", "|b| 模长", 1, 3.4),
                         spec("c", "夹角 θ（度）", 5, 175, 1)]),
        MathModel(
            id: "normal-curve", title: "正态分布曲线", subtitle: "μ 定位置·σ 定胖瘦",
            category: "三角·向量·概率", kind: .normalCurve, icon: "bell",
            gradientIndex: 3,
            formula: "X ~ N(μ, σ²)，曲线关于 x = μ 对称，面积总和为 1",
            keywords: "正态分布 均值 标准差 三西格玛 概率 统计",
            points: ["μ 决定对称轴位置，σ 决定曲线胖瘦（σ 越小越瘦高）",
                     "P(μ-σ < X < μ+σ) ≈ 0.6827，2σ 约 0.9545，3σ 约 0.9973",
                     "概率即曲线下方面积，对称性是计算捷径"],
            pitfalls: ["σ 是标准差，方差是 σ²，读题先分清"],
            defaults: ModelParams(a: 0, b: 1, c: 0, d: 0),
            paramSpecs: [spec("a", "μ（均值）", -2, 2), spec("b", "σ（标准差）", 0.4, 2.2)]),
    ]

    static func model(id: String) -> MathModel? { models.first { $0.id == id } }

    static func search(_ query: String) -> [MathModel] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty { return models }
        return models.filter {
            MathSearch.matches($0.title + " " + $0.subtitle + " "
                               + $0.keywords + " " + $0.category, query: q)
        }
    }

    /// 高频弱项（立体几何优先，针对学生弱项）
    static let weakSpotIDs = ["sphere-circum", "sphere-in", "tetrahedron", "dihedral",
                              "ellipse", "derivative", "conic-section", "sine"]
}
