import Foundation

// MARK: - 考点地图（册 → 章 → 考点）与公式库、精选例题
// 每考点五段式：核心结论 / 推导（带理解技巧）/ 图示模型 / 例题 / 易错提醒。

struct Checkpoint: Identifiable, Hashable {
var id: String
var book: String
var chapter: String
var title: String
var core: String
var derivation: String
var modelID: String?
var example: String
var exampleAnswer: String
var pitfall: String

static func == (lhs: Checkpoint, rhs: Checkpoint) -> Bool { lhs.id == rhs.id}
func hash(into hasher: inout Hasher) { hasher.combine(id)}
}

struct FormulaItem: Identifiable, Hashable {
var id: String
var category: String
var name: String
var formula: String
var note: String
}

struct QuizQuestion: Identifiable, Hashable {
var id: String
var category: String
var stem: String
var options: [String]
var answerIndex: Int
var explanation: String
var moduleTitle: String = ""
var figureSvg: String = ""
var sourceKind: String = ""
/// 来源标注：高考真题/原创/模拟题 + 年份省份
var sourceLabel: String = ""
/// 多选题全部正确下标（单选时只有一个）；旧数据回退 answerIndex
var answerIndices: [Int] = []
/// 搜索文本：题干+全部考点标签+模块名+同义词（导数/隐零点等可搜）
var searchText: String = ""
var isMulti: Bool { answerIndices.count > 1 }
var answerSet: Set<Int> {
    answerIndices.isEmpty ? [answerIndex] : Set(answerIndices)
}
}

enum ContentData {
static let books = ["必修一", "必修二", "选择性必修一", "选择性必修二", "选择性必修三"]

static let checkpoints: [Checkpoint] = [
Checkpoint(id: "cp-set", book: "必修一", chapter: "集合与逻辑",
title: "集合运算与含参讨论",
core: "交并补先画数轴；含参集合先讨论空集，再比较端点。",
derivation: "端点取等号单独验算：把临界值代回原集合看元素是否真的属于。",
modelID: nil,
example: "A = {x | -1 < x < 3}，B = {x | x > a}，A ∩ B = A 时 a 的范围？",
exampleAnswer: "A 是 B 的子集需 a ≤ -1（a = -1 时 B = {x | x > -1} 仍包含 A）。",
pitfall: "子集问题漏空集、端点等号不验，是两大丢分点。"),
Checkpoint(id: "cp-func-prop", book: "必修一", chapter: "函数概念与性质",
title: "奇偶性与单调性综合",
core: "奇函数图像关于原点对称，偶函数关于 y 轴对称；先求定义域再谈奇偶。",
derivation: "定义域关于原点对称是奇偶性的前提，不对称直接判定非奇非偶。",
modelID: "absolute",
example: "f(x) 为奇函数且在 (0, +∞) 递增，比较 f(-2) 与 f(1) 大小。",
exampleAnswer: "f(-2) = -f(2)，且 f(2) > f(1)；若 f(1) > 0 则 f(-2) < f(1)，符号未知时不能直接比较。",
pitfall: "用奇偶性脱绝对值、比大小时，单调区间要对齐到同一侧。"),
Checkpoint(id: "cp-exp-log", book: "必修一", chapter: "指数函数与对数函数",
title: "指对互化与大小比较",
core: "aˣ = N 与 x = logₐN 互化；比较大小化同底或找中间量 0、1。",
derivation: "指数与对数互为反函数，图像关于 y = x 对称，性质一一对应。",
modelID: "logarithm",
example: "比较 log₂3、log₃2、\\frac{1}{2} 的大小。",
exampleAnswer: "log₂3 > 1，log₃2 < \\frac{1}{2}（因 2 < \\sqrt{3}），故 log₂3 > \\frac{1}{2} > log₃2。",
pitfall: "底数在 (0,1) 时单调递减，不等号要反向。"),
Checkpoint(id: "cp-trig-graph", book: "必修一", chapter: "三角函数",
title: "正弦型图像与性质",
core: "y = A sin(ωx + φ)：A 振幅、T = \\frac{2π}{ω} 周期、平移量 -\\frac{φ}{ω}。",
derivation: "把 ωx + φ 看成整体 u，先对 u 用正弦性质再解 x。",
modelID: "sine",
example: "y = 2sin(2x + \\frac{π}{3}) 的单调递增区间？",
exampleAnswer: "令 -\\frac{π}{2} + 2kπ ≤ 2x + \\frac{π}{3} ≤ \\frac{π}{2} + 2kπ，解得 x ∈ [-\\frac{5π}{12} + kπ, \\frac{π}{12} + kπ]。",
pitfall: "平移量是 \\frac{φ}{ω} 不是 φ；先平移后伸缩顺序不同量不同。"),
Checkpoint(id: "cp-vector-plane", book: "必修二", chapter: "平面向量",
title: "平面向量数量积与投影",
core: "a·b = |a||b|cosθ = x₁x₂ + y₁y₂；投影长 = \\frac{a·b}{|b|}。",
derivation: "数量积是「一个向量在另一个方向上的投影长」乘另一个的模。",
modelID: "vector3d",
example: "a = (1, 2)，b = (2, -1)，判断 a 与 b 的位置关系。",
exampleAnswer: "a·b = 2 − 2 = 0，故 a ⊥ b。",
pitfall: "投影是数量可正可负；夹角为锐角还要排除共线同向。"),
Checkpoint(id: "cp-complex", book: "必修二", chapter: "复数",
title: "复数运算与几何意义",
core: "z = a + bi 对应点 (a, b)；|z| 是到原点距离；共轭复数实部同虚部反。",
derivation: "复数除法分子分母同乘分母的共轭，把分母实数化。",
modelID: nil,
example: "计算 \\frac{1+i}{1−i}。",
exampleAnswer: "分子分母同乘 (1+i)：\\frac{(1+i)²}{2} = \\frac{2i}{2} = i。",
pitfall: "纯虚数要求实部为 0 且虚部不为 0，两个条件缺一不可。"),
Checkpoint(id: "cp-solid-basic", book: "必修二", chapter: "立体几何初步",
title: "线面平行与垂直判定",
core: "线面平行：线外一条线平行于面内一条线；线面垂直：线垂直于面内两条相交线。",
derivation: "证明题每一步写清「线在面外、面内、两线相交」这些判定条件。",
modelID: "prism",
example: "正方体中证明一条面对角线平行于一个对角面。",
exampleAnswer: "找面内与之平行的另一条面对角线（平行四边形对边），再用线面平行判定。",
pitfall: "判定定理条件写不全是证明题扣分主因。"),
Checkpoint(id: "cp-sphere", book: "必修二", chapter: "立体几何初步",
title: "外接球与内切球",
core: "外接球找球心（到各顶点等距），内切球用等体积法 r = \\frac{3V}{S_{表}}。",
derivation: "补形法把不规则体补成长方体、直三棱柱，球心就是补形体的中心。",
modelID: "sphere-circum",
example: "长宽高 2、3、\\sqrt{3} 的长方体外接球表面积？",
exampleAnswer: "2R = \\sqrt{4+9+3} = 4，R = 2，表面积 4πR² = 16π。",
pitfall: "墙角型、对棱相等型先认类型；一般长方体没有内切球。"),
Checkpoint(id: "cp-prob", book: "必修二", chapter: "概率",
title: "古典概型与独立事件",
core: "古典概型 P = \\frac{有利结果数}{总结果数}；独立事件 P(AB) = P(A)P(B)。",
derivation: "先判断「有序还是无序、放回还是不放回」，再决定计数方法。",
modelID: nil,
example: "两枚骰子点数和为 7 的概率？",
exampleAnswer: "有利结果 6 种，总结果 36 种，P = \\frac{1}{6}。",
pitfall: "互斥与独立是两个概念，不能混用公式。"),
Checkpoint(id: "cp-line-circle", book: "选择性必修一", chapter: "直线和圆的方程",
title: "直线与圆的位置关系",
core: "圆心到直线距离 d 与半径 r 比较；弦长 = 2\\sqrt{r²−d²}。",
derivation: "半弦长、弦心距、半径构成直角三角形，几何法比代数法快。",
modelID: "circle",
example: "圆 x² + y² = 4 被直线 x + y = 2 截得的弦长？",
exampleAnswer: "d = \\frac{2}{\\sqrt{2}} = \\sqrt{2}，弦长 = 2\\sqrt{4−2} = 2\\sqrt{2}。",
pitfall: "设直线方程时斜率不存在的情形要单独讨论。"),
Checkpoint(id: "cp-conic-def", book: "选择性必修一", chapter: "圆锥曲线的方程",
title: "圆锥曲线定义法",
core: "椭圆距离和 2a、双曲线距离差绝对值 2a、抛物线到焦点与准线等距。",
derivation: "题目出现焦点距离先想定义，往往一步到位不用联立。",
modelID: "ellipse",
example: "椭圆 \\frac{x²}{25} + \\frac{y²}{9} = 1 上点 P 到一焦点距离为 3，到另一焦点距离？",
exampleAnswer: "a = 5，距离和 2a = 10，另一距离为 7。",
pitfall: "双曲线定义漏绝对值只剩一支；2a 与 2c 大小关系决定轨迹是否存在。"),
Checkpoint(id: "cp-conic-line", book: "选择性必修一", chapter: "圆锥曲线的方程",
title: "直线与圆锥曲线综合",
core: "联立消元得二次方程，判别式定交点，韦达定理处理弦长、中点、定点。",
derivation: "设而不求：x₁ + x₂、x₁x₂ 整体代入，弦长用 \\sqrt{1+k²}|x₁−x₂|。",
modelID: "hyperbola",
example: "直线 y = x + 1 与抛物线 y² = 4x 的交点弦长？",
exampleAnswer: "联立得 x² − 2x + 1 = 0，Δ = 0 相切，弦长为 0（切点 (1, 2)）。",
pitfall: "联立后二次项系数为零（直线平行于轴、渐近线）要单独讨论。"),
Checkpoint(id: "cp-space-vector", book: "选择性必修一", chapter: "空间向量与立体几何",
title: "建系求角与距离",
core: "法向量设 n = (x, y, z)，由 n·a = 0、n·b = 0 列方程组；距离用投影法。",
derivation: "二面角余弦符号结合图形判断锐钝；点面距离 d = \\frac{|AP·n|}{|n|}。",
modelID: "dihedral",
example: "正方体棱长 1，求对角线与底面所成角的正弦值。",
exampleAnswer: "对角线方向向量 (1,1,1)，底面法向量 (0,0,1)，sinθ = \\frac{1}{\\sqrt{3}}。",
pitfall: "线面角是线与投影的角，正弦用法向量算、余弦用方向向量算，别混。"),
Checkpoint(id: "cp-sequence", book: "选择性必修二", chapter: "数列",
title: "等差等比数列求和",
core: "等差 Sₙ = \\frac{n(a₁+aₙ)}{2}；等比 Sₙ = \\frac{a₁(1−qⁿ)}{1−q}（q ≠ 1）。",
derivation: "倒序相加求等差和、错位相减求等比与等差乘积型和。",
modelID: nil,
example: "等差数列 a₁ = 1，d = 2，求前 10 项和。",
exampleAnswer: "a₁₀ = 19，S₁₀ = \\frac{10(1+19)}{2} = 100。",
pitfall: "等比求和先讨论 q = 1；由 Sₙ 求 aₙ 时 n = 1 单独验。"),
Checkpoint(id: "cp-derivative", book: "选择性必修二", chapter: "一元函数的导数及其应用",
title: "导数单调极值与隐零点",
core: "f′ > 0 递增、f′ < 0 递减；极值点两侧导数变号；隐零点设而不求整体代入。",
derivation: "导函数零点求不出时设 x₀ 满足 f′(x₀) = 0，用它化简 f(x₀)。",
modelID: "derivative",
example: "f(x) = x³ − 3x 的极大值与极小值？",
exampleAnswer: "f′(x) = 3x² − 3，x = -1 处极大值 2，x = 1 处极小值 -2。",
pitfall: "「在点处切线」与「过点切线」分清；极值与最值分清。"),
Checkpoint(id: "cp-counting", book: "选择性必修三", chapter: "计数原理",
title: "排列组合与二项式定理",
core: "有序排列、无序组合；二项展开通项 T = C(n,k)aⁿ⁻ᵏbᵏ。",
derivation: "先分组后排列；相邻捆绑、不相邻插空、定序除以阶乘。",
modelID: nil,
example: "(x + \\frac{1}{x})⁶ 展开式常数项？",
exampleAnswer: "通项 C(6,k)x⁶⁻²ᵏ，k = 3 时常数项 C(6,3) = 20。",
pitfall: "通项里是第 k+1 项；系数与二项式系数不是一回事。"),
Checkpoint(id: "cp-random", book: "选择性必修三", chapter: "随机变量及其分布",
title: "分布列期望与正态分布",
core: "期望 E(X) = Σxᵢpᵢ；二项分布 E = np、D = np(1−p)；正态曲线关于 μ 对称。",
derivation: "先判断分布类型（超几何、二项、正态），再套期望方差公式。",
modelID: "normal-curve",
example: "X ~ B(10, 0.3)，求 E(X) 与 D(X)。",
exampleAnswer: "E(X) = 3，D(X) = 10×0.3×0.7 = 2.1。",
pitfall: "超几何与二项的区别在放回与否；σ 与 σ² 分清。"),
Checkpoint(id: "cp-regression", book: "选择性必修三", chapter: "成对数据的统计分析",
title: "回归直线与独立性检验",
core: "回归直线过样本中心 (x̄, ȳ)；相关系数 |r| 越接近 1 线性相关越强。",
derivation: "求回归方程先算样本中心，代入一点即可求截距。",
modelID: nil,
example: "回归直线 ŷ = 2x + 1，x̄ = 3，求 ȳ。",
exampleAnswer: "直线过 (3, ȳ)，ȳ = 2×3 + 1 = 7。",
pitfall: "回归直线只能预测不能外推太远；相关不等于因果。"),
]

static func checkpoints(book: String) -> [Checkpoint] {
checkpoints.filter { $0.book == book}
}

static func searchCheckpoints(_ query: String) -> [Checkpoint] {
let q = query.trimmingCharacters(in:.whitespaces)
if q.isEmpty { return checkpoints}
return checkpoints.filter {
$0.title.contains(q) || $0.chapter.contains(q) || $0.core.contains(q)
}
}

static let formulas: [FormulaItem] = [
FormulaItem(id: "f1", category: "三角", name: "两角和差（正弦）",
formula: "sin(α ± β) = sinαcosβ ± cosαsinβ", note: "余弦：cos(α ± β) = cosαcosβ ∓ sinαsinβ"),
FormulaItem(id: "f2", category: "三角", name: "辅助角公式",
formula: "a sinx + b cosx = \\sqrt{a²+b²} sin(x + φ)", note: "tanφ = \\frac{b}{a}，φ 所在象限由 a、b 符号定"),
FormulaItem(id: "f3", category: "三角", name: "正弦定理",
formula: "\\frac{a}{sinA} = \\frac{b}{sinB} = \\frac{c}{sinC} = 2R", note: "边角互化、求外接圆半径"),
FormulaItem(id: "f4", category: "三角", name: "余弦定理",
formula: "c² = a² + b² − 2ab cosC", note: "已知两边夹角或三边求角"),
FormulaItem(id: "f5", category: "数列", name: "等差数列求和",
formula: "Sₙ = \\frac{n(a₁ + aₙ)}{2}", note: "倒序相加推导"),
FormulaItem(id: "f6", category: "数列", name: "等比数列求和",
formula: "Sₙ = \\frac{a₁(1 − qⁿ)}{1 − q}（q ≠ 1）", note: "q = 1 时 Sₙ = na₁"),
FormulaItem(id: "f7", category: "解析几何", name: "点到直线距离",
formula: "d = \\frac{|Ax₀ + By₀ + C|}{\\sqrt{A² + B²}}", note: "直线先化成一般式"),
FormulaItem(id: "f8", category: "解析几何", name: "弦长公式",
formula: "|AB| = \\sqrt{1 + k²} · |x₁ − x₂|", note: "|x₁ − x₂| = \\sqrt{(x₁+x₂)² − 4x₁x₂}"),
FormulaItem(id: "f9", category: "立体几何", name: "球表面积与体积",
formula: "S = 4πR²，V = \\frac{4}{3}πR³", note: "截面圆 r² + d² = R²"),
FormulaItem(id: "f10", category: "立体几何", name: "锥体体积",
formula: "V = \\frac{1}{3}S_{底} · h", note: "棱锥圆锥通用，h 是高不是斜高、母线"),
FormulaItem(id: "f11", category: "向量", name: "数量积坐标式",
formula: "a·b = x₁x₂ + y₁y₂ + z₁z₂", note: "垂直判定 a·b = 0"),
FormulaItem(id: "f12", category: "导数", name: "常见导数",
formula: "(xⁿ)′ = nxⁿ⁻¹，(eˣ)′ = eˣ，(lnx)′ = \\frac{1}{x}", note: "(sinx)′ = cosx，(cosx)′ = -sinx"),
FormulaItem(id: "f13", category: "概率", name: "二项分布期望方差",
formula: "E(X) = np，D(X) = np(1 − p)", note: "X ~ B(n, p)"),
FormulaItem(id: "f14", category: "函数", name: "对数换底",
formula: "logₐb = \\frac{ln b}{ln a}", note: "logₐb · log_ba = 1"),
]

static let questions: [QuizQuestion] = [
QuizQuestion(id: "q1", category: "函数",
stem: "函数 f(x) = log₂(x − 1) 的定义域是（　）",
options: ["x > 0", "x > 1", "x ≥ 1", "x ≠ 1"],
answerIndex: 1,
explanation: "真数大于零：x − 1 > 0，解得 x > 1。"),
QuizQuestion(id: "q2", category: "函数",
stem: "y = 3sin(2x + \\frac{π}{3}) 的最小正周期是（　）",
options: ["2π", "π", "\\frac{π}{2}", "4π"],
answerIndex: 1,
explanation: "T = \\frac{2π}{ω} = \\frac{2π}{2} = π。"),
QuizQuestion(id: "q3", category: "圆锥曲线",
stem: "椭圆 \\frac{x²}{16} + \\frac{y²}{7} = 1 的离心率是（　）",
options: ["\\frac{3}{4}", "\\frac{\\sqrt{7}}{4}", "\\frac{9}{16}", "\\frac{4}{3}"],
answerIndex: 0,
explanation: "a = 4，c² = 16 − 7 = 9，c = 3，e = \\frac{c}{a} = \\frac{3}{4}。"),
QuizQuestion(id: "q4", category: "圆锥曲线",
stem: "抛物线 y² = 8x 的焦点坐标是（　）",
options: ["(4, 0)", "(2, 0)", "(0, 2)", "(-2, 0)"],
answerIndex: 1,
explanation: "2p = 8，p = 4，焦点 (\\frac{p}{2}, 0) = (2, 0)。"),
QuizQuestion(id: "q5", category: "立体几何",
stem: "棱长为 2 的正方体外接球半径是（　）",
options: ["1", "\\sqrt{2}", "\\sqrt{3}", "2\\sqrt{3}"],
answerIndex: 2,
explanation: "体对角线 2\\sqrt{3} 即直径，半径 \\sqrt{3}。"),
QuizQuestion(id: "q6", category: "立体几何",
stem: "底面半径 3、高 4 的圆锥母线长是（　）",
options: ["5", "7", "\\sqrt{7}", "12"],
answerIndex: 0,
explanation: "母线 l = \\sqrt{r² + h²} = \\sqrt{9 + 16} = 5。"),
QuizQuestion(id: "q7", category: "导数",
stem: "f(x) = x³ − 3x 在 x = 1 处取得（　）",
options: ["极大值 2", "极小值 -2", "极大值 -2", "极小值 2"],
answerIndex: 1,
explanation: "f′(x) = 3x² − 3，x > 1 时 f′ > 0、0 < x < 1 时 f′ < 0，x = 1 为极小值点，f(1) = -2。"),
QuizQuestion(id: "q8", category: "数列",
stem: "等比数列首项 1、公比 2，前 5 项和是（　）",
options: ["15", "31", "32", "63"],
answerIndex: 1,
explanation: "S₅ = \\frac{1 − 2⁵}{1 − 2} = 31。"),
QuizQuestion(id: "q9", category: "向量",
stem: "a = (1, 2)，b = (m, -1)，a ⊥ b 时 m =（　）",
options: ["-2", "2", "\\frac{1}{2}", "-\\frac{1}{2}"],
answerIndex: 1,
explanation: "a·b = m − 2 = 0，m = 2。"),
QuizQuestion(id: "q10", category: "概率",
stem: "X ~ B(20, 0.5)，E(X) =（　）",
options: ["5", "10", "15", "20"],
answerIndex: 1,
explanation: "E(X) = np = 20×0.5 = 10。"),
QuizQuestion(id: "q11", category: "三角",
stem: "sinα = \\frac{3}{5}，α 为锐角，cos2α =（　）",
options: ["\\frac{7}{25}", "-\\frac{7}{25}", "\\frac{24}{25}", "\\frac{1}{5}"],
answerIndex: 0,
explanation: "cos2α = 1 − 2sin²α = 1 - \\frac{18}{25} = \\frac{7}{25}。"),
QuizQuestion(id: "q12", category: "立体几何",
stem: "正四面体棱长为 a，其高是（　）",
options: ["\\frac{\\sqrt{3}}{2}a", "\\frac{\\sqrt{6}}{3}a", "\\frac{\\sqrt{6}}{4}a", "\\frac{\\sqrt{2}}{2}a"],
answerIndex: 1,
explanation: "顶点投影在底面中心，到顶点距离 \\frac{\\sqrt{3}}{3}a，高 = \\sqrt{a² - \\frac{a²}{3}} = \\frac{\\sqrt{6}}{3}a。"),
]
}
