import SwiftUI

// MARK: - DIY 搭建台（线C）
// 44 个搭建任务：选器材/条件/参数拼出目标，选错立刻在舞台上看到
// 真实后果（截面形状错、曲线种类错、临界漏判、定义域漏、分布错），
// 并给出纠错路径；可重试，选对记完成。紧凑入口在模型页，不占首页。

struct DIYOption: Identifiable {
    var label: String
    var isCorrect: Bool
    var consequence: String   // 选了之后舞台上发生什么
    var correction: String    // 错时如何纠（对时为空）
    var shape: String         // 舞台形态标记
    var id: String { label }
}

struct DIYTask: Identifiable, Hashable {
    var id: String
    var title: String
    var category: String
    var goal: String
    var viz: String
    var options: [DIYOption]
    var takeaway: String
    static func == (lhs: DIYTask, rhs: DIYTask) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

private func opt(_ label: String, _ correct: Bool, _ consequence: String,
                 _ correction: String = "", shape: String = "") -> DIYOption {
    DIYOption(label: label, isCorrect: correct, consequence: consequence,
              correction: correction, shape: shape)
}

private func task(_ id: String, _ title: String, _ category: String, _ goal: String,
                  viz: String, options: [DIYOption], takeaway: String) -> DIYTask {
    DIYTask(id: id, title: title, category: category, goal: goal, viz: viz,
            options: options, takeaway: takeaway)
}

enum DIYCatalog {
    static let categories = ["立体几何拼搭", "函数参数拼搭", "圆锥截面拼搭", "概率模型拼搭", "三角数列向量"]

    static let all: [DIYTask] = [
        // MARK: 立体几何拼搭（10）
        task("diy-solid-1", "正方体截出六边形", "立体几何拼搭",
             "用一个平面截正方体，截面要恰好是六边形，平面应怎样放？", viz: "section",
             options: [
                opt("平面与六个面都相交", true, "截面六条边齐全，相对边互相平行。", shape: "hexagon"),
                opt("平面切掉一个角", false, "只交到三个面，截面只是三角形。", "让平面更深入、更平缓，交到全部六个面。", shape: "triangle"),
                opt("平面平行于一个面切入", false, "截面与该面全等，是正方形。", "倾斜平面，使它与每个面都相交。", shape: "quad"),
                opt("平面过一条棱斜切", false, "截面是矩形，只有四条边。", "避开棱，平面要穿过六个面。", shape: "quad"),
             ], takeaway: "截面边数 = 平面交到的面数。"),
        task("diy-solid-2", "墙角三棱锥的外接球", "立体几何拼搭",
             "三条侧棱两两垂直、长 3、4、5 的三棱锥，拼外接球半径。", viz: "sphere",
             options: [
                opt("补成长方体，2R = \\sqrt{3²+4²+5²}", true, "球心落在长方体中心，球面过四个顶点。", shape: "sphere-ok"),
                opt("以最长棱 5 为直径", false, "球面只过两个顶点，另外两点跑到球外。", "墙角型先补长方体，体对角线才是直径。", shape: "sphere-small"),
                opt("以底面外接圆半径为 R", false, "球太小，顶点在球外，球心位置也不对。", "球心是长方体中心，不在底面内。", shape: "sphere-small"),
                opt("R = 3+4+5 再除以 2", false, "球大得过分，顶点都在球内不沾球面。", "直径是体对角线 \\sqrt{a²+b²+c²}，不是棱长和。", shape: "sphere-big"),
             ], takeaway: "墙角型：补形，体对角线即直径。"),
        task("diy-solid-3", "正四面体的内切球", "立体几何拼搭",
             "棱长 a 的正四面体，内切球半径怎样拼？", viz: "sphere",
             options: [
                opt("等体积法：V = \\frac{1}{3}r·S_{表}", true, "球心到四个面等距，四个小棱锥体积拼回原体积。", shape: "sphere-ok"),
                opt("内切球半径等于外接球半径一半再多一点，随便估", false, "球面与面不相切，要么穿出要么留缝。", "用等体积法精确求：r = \\frac{√6}{12}a。", shape: "sphere-big"),
                opt("以高为直径", false, "球穿出三个侧面，根本放不进去。", "球心在高线上距底面 r 处，先等体积求 r。", shape: "sphere-big"),
                opt("长方体也有内切球，照搬", false, "长宽高不等时球无法同时切六个面。", "只有正方体这类等距几何体才有内切球。", shape: "sphere-small"),
             ], takeaway: "内切球优先等体积法。"),
        task("diy-solid-4", "二面角的平面角", "立体几何拼搭",
             "在二面角的棱上取点作平面角，两条射线应怎样作？", viz: "dihedral",
             options: [
                opt("两射线分别在两半平面内且都垂直于棱", true, "两射线夹角就是二面角的平面角。", shape: "angle-ok"),
                opt("两射线都垂直于棱但在同一半平面", false, "夹角为零，量不出二面角。", "两条射线必须分居两个半平面。", shape: "angle-zero"),
                opt("任取两条与棱相交的射线", false, "夹角随取法变化，不是二面角的度量。", "必须都垂直于棱，夹角才唯一。", shape: "angle-random"),
                opt("两射线平行于棱", false, "射线与棱不交，构不成平面角。", "射线要从棱上同一点出发且垂直于棱。", shape: "angle-random"),
             ], takeaway: "平面角三要素：棱上同点、两半平面、都垂直棱。"),
        task("diy-solid-5", "线面平行的判定", "立体几何拼搭",
             "要证明直线 l 平行于平面 α，拼哪组条件？", viz: "solid",
             options: [
                opt("l 不在 α 内，且 l 平行于 α 内一条直线", true, "线线平行推出线面平行，判定成立。", shape: "parallel-ok"),
                opt("l 平行于 α 内一条直线（不查 l 是否在 α 内）", false, "若 l 本就在 α 内，那是线在面内，不是平行。", "判定定理先查线在面外。", shape: "in-plane"),
                opt("l 与 α 没有公共点口头断言", false, "没有判定依据，证明链断裂。", "用判定定理：面外线平行面内线。", shape: "unknown"),
                opt("l 垂直于 α 的一条垂线", false, "条件太弱，l 可能与 α 相交。", "平行判定只认线线平行这一条路。", shape: "cross"),
             ], takeaway: "线面平行判定：面外 + 平行面内线，缺一不可。"),
        task("diy-solid-6", "建系还是几何法", "立体几何拼搭",
             "底面是直角梯形、侧棱垂直底面的四棱锥，求二面角选哪条路？", viz: "dihedral",
             options: [
                opt("以垂足为原点建系，法向量列方程组", true, "三轴两两垂直现成，点坐标好写，法向量由数量积方程解出。", shape: "angle-ok"),
                opt("硬找平面角作图", false, "垂线难找，图越作越乱，容易作错。", "有现成三垂直就建系，别硬作图。", shape: "angle-random"),
                opt("建系但原点随便取", false, "坐标全带根号，计算量爆炸。", "原点选垂足，轴沿垂直方向。", shape: "angle-random"),
                opt("用课本外公式求法向量", false, "课本没有这个工具，高考不认可。", "设 n=(x,y,z)，由 n·a=0、n·b=0 列方程组解。", shape: "unknown"),
             ], takeaway: "有三垂直建系；法向量只用数量积列方程。"),
        task("diy-solid-7", "球截面圆半径", "立体几何拼搭",
             "球半径 5，截面距球心 3，拼截面圆半径。", viz: "sphere",
             options: [
                opt("r = \\sqrt{5²−3²} = 4", true, "勾股关系成立，截面圆恰好贴合。", shape: "sphere-ok"),
                opt("r = 5−3 = 2", false, "截面圆太小，与球面之间留一圈空隙。", "三量是勾股关系 r²+d²=R²，不是相减。", shape: "sphere-small"),
                opt("r = 5+3 = 8", false, "截面圆比球还大，穿出球外。", "截面半径不可能超过球半径。", shape: "sphere-big"),
                opt("r = 5（截面圆都一样大）", false, "只有过球心时才等于 5，现在偏了 3。", "d 越大 r 越小，用勾股算。", shape: "sphere-big"),
             ], takeaway: "球截面：r² + d² = R²。"),
        task("diy-solid-8", "圆锥展开扇形", "立体几何拼搭",
             "底面半径 3、母线 5 的圆锥侧面展开，扇形怎样拼？", viz: "unfold",
             options: [
                opt("扇形半径 5，弧长 6π", true, "扇形卷回严丝合缝，侧面积 15π。", shape: "sector-ok"),
                opt("扇形半径 3，弧长 6π", false, "扇形太小，卷不回母线长 5 的圆锥。", "扇形半径是母线 l，不是底面半径。", shape: "sector-small"),
                opt("扇形半径 5，弧长 5π", false, "弧长不够围底面圆一圈，留缺口。", "弧长必须等于底面周长 2πr=6π。", shape: "sector-gap"),
                opt("展开成矩形长 6π 宽 5", false, "矩形卷出的是圆柱，不是圆锥。", "圆锥侧面展开是扇形。", shape: "rect"),
             ], takeaway: "圆锥展开：半径 l、弧长 2πr。"),
        task("diy-solid-9", "异面直线所成角", "立体几何拼搭",
             "求两条异面直线所成角，怎样拼？", viz: "solid",
             options: [
                opt("平移一条与另一条相交，取锐角或直角", true, "平移后相交，夹角范围 (0, \\frac{π}{2}]。", shape: "parallel-ok"),
                opt("直接量空间中两直线的夹角", false, "异面不相交，没有现成夹角可量。", "先平移转化成相交直线。", shape: "cross"),
                opt("取钝角作为答案", false, "异面直线所成角规定取锐角或直角。", "算出钝角要取补角。", shape: "angle-random"),
                opt("两直线都投影到同一平面量角", false, "投影角不等于异面角。", "平移法或向量数量积求夹角余弦再取锐角。", shape: "unknown"),
             ], takeaway: "异面角先平移，结果取锐角或直角。"),
        task("diy-solid-10", "棱台体积拼法", "立体几何拼搭",
             "棱台体积怎样拼最稳？", viz: "solid",
             options: [
                opt("大棱锥体积减去截去的小棱锥", true, "相似比算小棱锥，相减得棱台。", shape: "parallel-ok"),
                opt("上下底面积平均乘高", false, "那是近似，棱台侧面倾斜时误差明显。", "用割补：大减小，或台体公式。", shape: "unknown"),
                opt("只用下底面积乘高", false, "算成棱柱，体积偏大。", "上底比下底小，必须扣掉截去部分。", shape: "sphere-big"),
                opt("只用上底面积乘高", false, "体积偏小，下半部分被漏掉。", "大棱锥减小棱锥才是完整拼法。", shape: "sphere-small"),
             ], takeaway: "台体体积：补成锥，大减小。"),

        // MARK: 函数参数拼搭（9）
        task("diy-func-1", "正弦型平移量", "函数参数拼搭",
             "y = sin(2x + \\frac{π}{3}) 由 y = sin 2x 怎样平移得到？", viz: "curve",
             options: [
                opt("向左平移 \\frac{π}{6}", true, "提出系数 2：sin 2(x + \\frac{π}{6})，平移量 \\frac{π}{6}。", shape: "shift-ok"),
                opt("向左平移 \\frac{π}{3}", false, "平移过头，图像与目标错开半个相位。", "平移量是 \\frac{φ}{ω}，先把 ω 提出来。", shape: "shift-over"),
                opt("向右平移 \\frac{π}{6}", false, "方向反了，图像跑到另一边。", "括号内加正数是左移。", shape: "shift-back"),
                opt("向左平移 \\frac{2π}{3}", false, "错得更远，峰值位置全不对。", "平移量 = \\frac{π}{6}。", shape: "shift-over"),
             ], takeaway: "平移量看 \\frac{φ}{ω}，不看 φ。"),
        task("diy-func-2", "二次函数最值与定义域", "函数参数拼搭",
             "f(x) = x² − 2x 在 [2, 4] 上拼最小值。", viz: "curve",
             options: [
                opt("对称轴 x=1 不在区间，最小值 f(2)=0", true, "区间在对称轴右侧递增，左端点最小。", shape: "vertex-out"),
                opt("顶点处最小值 -1", false, "顶点 x=1 不在定义域内，取不到。", "先查顶点横坐标是否在区间内。", shape: "vertex-in"),
                opt("最大值处取最小 f(4)=8", false, "那是最大值，单调方向判反。", "区间递增，左端最小右端最大。", shape: "vertex-out"),
                opt("最小值 0 在 x=0 或 2 都行", false, "x=0 不在区间内，写上就扣分。", "只保留区间内的点。", shape: "vertex-in"),
             ], takeaway: "求最值先看定义域含不含顶点。"),
        task("diy-func-3", "对数函数定义域", "函数参数拼搭",
             "f(x) = ln(x−1) + \\sqrt{3−x} 拼定义域。", viz: "curve",
             options: [
                opt("1 < x ≤ 3", true, "真数大于 0 且被开方非负，交集正确。", shape: "domain-ok"),
                opt("1 ≤ x ≤ 3", false, "x=1 时真数为 0，对数无意义。", "对数真数严格大于 0。", shape: "domain-edge"),
                opt("x > 1", false, "漏了根号条件，x=5 时根号下为负。", "每个部分的条件取交集。", shape: "domain-wide"),
                opt("x ≤ 3", false, "漏了对数条件，x=0 时无意义。", "真数与被开方数条件都要。", shape: "domain-wide"),
             ], takeaway: "定义域：真数 >0、被开方 ≥0，取交集。"),
        task("diy-func-4", "指数底数与单调", "函数参数拼搭",
             "要拼一个递减的指数函数，底数怎样选？", viz: "curve",
             options: [
                opt("底数取 0 与 1 之间，如 \\frac{1}{2}", true, "图像递减，恒过 (0,1)，渐近线为 x 轴。", shape: "decay"),
                opt("底数取 2", false, "图像递增，与目标相反。", "递减要 0<a<1。", shape: "growth"),
                opt("底数取 -2", false, "负底数指数函数无定义，图像断裂。", "底数必须 a>0 且 a≠1。", shape: "broken"),
                opt("底数取 1", false, "退化为常数 1，不增不减。", "a=1 不是指数函数。", shape: "flat"),
             ], takeaway: "指数底数：a>1 增，0<a<1 减。"),
        task("diy-func-5", "奇偶性拼装", "函数参数拼搭",
             "判断 f(x) = x³ + x 的奇偶性，拼哪条依据？", viz: "curve",
             options: [
                opt("定义域关于原点对称且 f(-x) = -f(x)，奇函数", true, "图像关于原点对称，判定完整。", shape: "odd"),
                opt("只看 f(-x) = -f(x) 不查定义域", false, "定义域不对称时结论不成立，判定缺步。", "奇偶性先查定义域对称。", shape: "odd"),
                opt("图像过原点所以是奇函数", false, "过原点不等于奇函数，如 y=x²+x 也过原点。", "用定义 f(-x) 与 f(x) 关系判定。", shape: "neither"),
                opt("是偶函数，因为有 x² 项", false, "式中没有 x²，图像也不关于 y 轴对称。", "逐项看：奇次幂和是奇函数。", shape: "even"),
             ], takeaway: "奇偶判定：先定义域对称，再看 f(-x)。"),
        task("diy-func-6", "导数极值判定", "函数参数拼搭",
             "f′(x₀)=0 后怎样拼极值结论？", viz: "curve",
             options: [
                opt("看 f′ 在 x₀ 两侧是否变号", true, "左正右负极大，左负右正极小，不变号不是极值。", shape: "extremum"),
                opt("导数为零就是极值", false, "y=x³ 在 0 处导数为零却不是极值。", "必须验变号。", shape: "inflection"),
                opt("看 f(x₀) 是否为零", false, "函数值与极值判定无关。", "极值看导数符号变化。", shape: "unknown"),
                opt("看二阶导数课本外方法", false, "超出课本工具，高考解答不认可。", "用单调区间与变号判定。", shape: "unknown"),
             ], takeaway: "极值 = 导数为零 + 两侧变号。"),
        task("diy-func-7", "恒成立分离参数", "函数参数拼搭",
             "a ≥ g(x) 对一切 x 恒成立，拼 a 的范围。", viz: "curve",
             options: [
                opt("a ≥ g(x) 的最大值", true, "a 压过最高点，处处成立。", shape: "above-max"),
                opt("a ≥ g(x) 的最小值", false, "在 g 峰值处 a 被压下去，不等式破裂。", "恒成立看最值方向：a 大于等于最大值。", shape: "below-max"),
                opt("a ≤ g(x) 的最大值", false, "方向反了，低处就破裂。", "先把参数单独分离再看方向。", shape: "below-max"),
                opt("任取一个 x 代入定 a", false, "只满足一点，其余点未必成立。", "恒成立必须对最不利的 x 也成立。", shape: "unknown"),
             ], takeaway: "a ≥ g(x) 恒成立 ⟺ a ≥ g 最大值。"),
        task("diy-func-8", "零点存在判定", "函数参数拼搭",
             "证明 f(x) 在 (1, 2) 内有零点，拼哪组条件？", viz: "curve",
             options: [
                opt("f 连续且 f(1)·f(2) < 0", true, "图像穿过 x 轴，零点存在。", shape: "cross-zero"),
                opt("f(1)·f(2) > 0", false, "两端同号，可能没有零点或有两个。", "异号才保证至少一个零点。", shape: "no-cross"),
                opt("f(1) = f(2)", false, "端点相等说明不了穿轴。", "用零点存在定理：连续 + 异号。", shape: "no-cross"),
                opt("f′ 在区间内为正", false, "单调递增也可能全在轴上方。", "还要端点异号。", shape: "no-cross"),
             ], takeaway: "零点存在：连续 + 端点异号。"),
        task("diy-func-9", "复合函数单调", "函数参数拼搭",
             "y = ln(x² − 2x) 的递增区间怎样拼？", viz: "curve",
             options: [
                opt("先定义域 x<0 或 x>2，再内层递增段 x>2", true, "同增异减且不超定义域，递增区间 (2, +∞)。", shape: "domain-ok"),
                opt("直接内层递增 x>1", false, "x=1.5 时真数为负，函数无定义。", "复合函数先定义域，后单调。", shape: "domain-wide"),
                opt("外层递增所以整体递增", false, "内层在 x<0 段递减，整体随之递减。", "同增异减，内外一起看。", shape: "growth"),
                opt("递增区间 (1, +∞)", false, "(1,2] 段真数非正，整段无效。", "定义域先行：x<0 或 x>2。", shape: "domain-edge"),
             ], takeaway: "复合函数：定义域先行，同增异减。"),

        // MARK: 圆锥截面拼搭（9）
        task("diy-conic-1", "截平面拼抛物线", "圆锥截面拼搭",
             "双圆锥截平面怎样放，截线恰好是抛物线？", viz: "conic",
             options: [
                opt("截平面平行于一条母线", true, "截线打开成抛物线，离心率恰为 1。", shape: "parabola"),
                opt("截平面垂直于轴", false, "截线是圆，离心率 0。", "倾斜到与母线平行才是临界。", shape: "circle"),
                opt("截平面微微倾斜只截一叶", false, "截线是椭圆，还闭合着。", "再倾斜到平行母线。", shape: "ellipse"),
                opt("截平面陡到截两叶", false, "截线成双曲线两支。", "退回临界倾角：平行母线。", shape: "hyperbola"),
             ], takeaway: "平行母线 = 抛物线临界。"),
        task("diy-conic-2", "椭圆定义临界", "圆锥截面拼搭",
             "动点到 F₁(-2,0)、F₂(2,0) 距离和为 4，轨迹拼什么？", viz: "conic",
             options: [
                opt("线段 F₁F₂", true, "2a = 2c = 4，轨迹退化为线段。", shape: "segment"),
                opt("椭圆", false, "细线恰好绷直，围不出椭圆。", "椭圆必须 2a > 2c。", shape: "ellipse"),
                opt("不存在", false, "线段上的点都满足，轨迹存在。", "2a=2c 时是线段，不是空集。", shape: "none"),
                opt("双曲线", false, "距离和定义不会给出双曲线。", "和是椭圆系，差是双曲线系。", shape: "hyperbola"),
             ], takeaway: "椭圆定义先比较 2a 与 2c。"),
        task("diy-conic-3", "双曲线渐近线", "圆锥截面拼搭",
             "双曲线 \\frac{x²}{9} - \\frac{y²}{16} = 1 拼渐近线。", viz: "conic",
             options: [
                opt("y = ±\\frac{4}{3}x", true, "渐近线贴合两支走向，\\frac{b}{a} = \\frac{4}{3}。", shape: "hyperbola"),
                opt("y = ±\\frac{3}{4}x", false, "斜率倒置，渐近线与曲线走向对不上。", "焦点在 x 轴时斜率是 \\frac{b}{a}。", shape: "hyperbola-flat"),
                opt("y = ±\\frac{5}{3}x", false, "把 c 当 b 用，渐近线太陡。", "渐近线用 a、b，不用 c。", shape: "hyperbola-steep"),
                opt("x = ±3", false, "那是顶点竖线，不是渐近线。", "渐近线过原点斜着走。", shape: "segment"),
             ], takeaway: "渐近线斜率 \\frac{b}{a}（焦点在 x 轴）。"),
        task("diy-conic-4", "抛物线焦点准线", "圆锥截面拼搭",
             "抛物线 y² = 8x 拼焦点与准线。", viz: "conic",
             options: [
                opt("焦点 (2, 0)，准线 x = -2", true, "2p=8，p=4，焦点在 \\frac{p}{2} 处。", shape: "parabola"),
                opt("焦点 (4, 0)，准线 x = -4", false, "把 2p 当 p，焦点跑远一倍。", "先由 2p=8 得 p=4，再取一半。", shape: "parabola-far"),
                opt("焦点 (0, 2)，准线 y = -2", false, "开口方向看错，y² 型开口朝 x 轴。", "平方项是 y，开口沿 x 轴。", shape: "parabola-up"),
                opt("焦点 (-2, 0)，准线 x = 2", false, "焦点跑到开口反侧。", "焦点在开口一侧。", shape: "parabola-back"),
             ], takeaway: "y²=2px：焦点 (\\frac{p}{2}, 0)，准线 x=-\\frac{p}{2}。"),
        task("diy-conic-5", "直线与椭圆位置", "圆锥截面拼搭",
             "判断直线与椭圆交点个数，拼哪条路？", viz: "conic",
             options: [
                opt("联立消元看判别式 Δ 符号", true, "Δ>0 两交点，Δ=0 相切，Δ<0 相离。", shape: "ellipse"),
                opt("比较直线斜率与椭圆离心率", false, "两者无关，判不出交点。", "位置关系走联立与判别式。", shape: "unknown"),
                opt("看直线是否过焦点", false, "过焦点必相交，但不过也可能相交。", "一般情形用判别式。", shape: "ellipse"),
                opt("量圆心距与长半轴", false, "椭圆不是圆，圆心距判据不适用。", "圆才用距离判据，椭圆用 Δ。", shape: "circle"),
             ], takeaway: "直线与圆锥曲线：联立 + 判别式。"),
        task("diy-conic-6", "离心率拼扁圆", "圆锥截面拼搭",
             "要拼一个很扁的椭圆，离心率怎样选？", viz: "conic",
             options: [
                opt("e 接近 1，如 0.9", true, "椭圆扁长，焦点靠近顶点。", shape: "ellipse-flat"),
                opt("e 接近 0，如 0.1", false, "椭圆接近圆，一点不扁。", "e 越大越扁，e 越小越圆。", shape: "circle"),
                opt("e = 1", false, "那是抛物线，不是椭圆。", "椭圆 e 必须小于 1。", shape: "parabola"),
                opt("e = 1.5", false, "那是双曲线。", "椭圆 0<e<1。", shape: "hyperbola"),
             ], takeaway: "椭圆 e 越大越扁，临界 1 变抛物线。"),
        task("diy-conic-7", "弦长公式拼装", "圆锥截面拼搭",
             "直线 y = kx + m 与圆锥曲线交于两点，弦长怎样拼？", viz: "conic",
             options: [
                opt("|AB| = \\sqrt{1+k²}·|x₁−x₂|，|x₁−x₂| 用韦达定理", true, "弦长算出，根与系数关系齐全。", shape: "chord"),
                opt("|AB| = |x₁−x₂|", false, "漏了斜率因子，弦长偏短。", "斜线弦长要乘 \\sqrt{1+k²}。", shape: "chord-short"),
                opt("|AB| = \\sqrt{1−k²}·|x₁−x₂|", false, "根号内符号错，k 大时无意义。", "是 1+k² 不是 1−k²。", shape: "broken"),
                opt("直接量两交点坐标硬算", false, "交点坐标带根号，算到崩溃。", "设而不求，用韦达定理。", shape: "unknown"),
             ], takeaway: "弦长：\\sqrt{1+k²}|x₁−x₂| + 韦达定理。"),
        task("diy-conic-8", "中点弦点差法", "圆锥截面拼搭",
             "椭圆弦中点已知，求弦所在直线斜率拼哪法？", viz: "conic",
             options: [
                opt("点差法：两式相减得斜率与中点关系", true, "斜率一步得出，不用联立求交点。", shape: "chord"),
                opt("联立方程硬解两交点", false, "计算量巨大且中点条件用不上。", "中点弦首选点差法。", shape: "unknown"),
                opt("斜率等于中点纵横坐标之比", false, "关系式缺 a²、b² 系数，结果错。", "点差法：k = -\\frac{b²x₀}{a²y₀}。", shape: "chord-short"),
                opt("用判别式为零", false, "那是相切条件，弦不是切线。", "弦中点问题用点差法。", shape: "ellipse"),
             ], takeaway: "中点弦：点差法，k 与中点坐标成反比关系。"),
        task("diy-conic-9", "轨迹方程查漏", "圆锥截面拼搭",
             "求出轨迹方程后还要拼哪一步？", viz: "conic",
             options: [
                opt("检查轨迹的范围，剔除多余部分", true, "轨迹与方程一一对应，不多不少。", shape: "ellipse"),
                opt("直接交卷", false, "方程可能包含不合题意的点，扣分。", "轨迹题最后查范围。", shape: "ellipse-extra"),
                opt("把方程化成最简就行", false, "化简不查范围，多余弧段还在。", "范围检查独立一步。", shape: "ellipse-extra"),
                opt("只写方程不写轨迹名称", false, "题目问轨迹，名称与范围都要交代。", "方程 + 轨迹形状 + 范围。", shape: "unknown"),
             ], takeaway: "轨迹题收尾：查范围、说形状。"),

        // MARK: 概率模型拼搭（8）
        task("diy-prob-1", "二项分布拼装", "概率模型拼搭",
             "抛硬币 10 次数正面次数，拼分布模型。", viz: "probability",
             options: [
                opt("二项分布 B(10, \\frac{1}{2})：独立重复、每次两结果", true, "分布列柱形对称，期望 5。", shape: "binomial"),
                opt("超几何分布", false, "抛硬币是有放回的独立试验，不是抽取不放回。", "不放回抽取才是超几何。", shape: "hypergeo"),
                opt("正态分布直接套", false, "次数是离散量，正态只是近似。", "先认二项分布，近似另说。", shape: "normal"),
                opt("几何分布", false, "几何分布数的是首次成功等待次数。", "固定次数数成功数是二项。", shape: "geometric"),
             ], takeaway: "独立重复两结果 → 二项分布。"),
        task("diy-prob-2", "超几何拼装", "概率模型拼搭",
             "袋中 5 红 3 白，不放回抽 2 个数红球个数。", viz: "probability",
             options: [
                opt("超几何分布：不放回、有限总体", true, "每次抽取概率在变，分布列正确。", shape: "hypergeo"),
                opt("二项分布 B(2, \\frac{5}{8})", false, "不放回时两次不独立，概率算错。", "不放回用超几何。", shape: "binomial"),
                opt("古典概型只算一个概率交差", false, "题目要分布列，只算一个不够。", "逐个取值算概率列分布列。", shape: "unknown"),
                opt("正态分布", false, "样本太小离散量，不能套正态。", "认清抽样方式选分布。", shape: "normal"),
             ], takeaway: "不放回抽取 → 超几何分布。"),
        task("diy-prob-3", "条件概率拼装", "概率模型拼搭",
             "已知抽到红球，求它是次品的概率，拼公式。", viz: "probability",
             options: [
                opt("P(次品|红球) = \\frac{P(红球且次品)}{P(红球)}", true, "样本空间缩小到红球，条件概率正确。", shape: "conditional"),
                opt("直接用 P(次品)", false, "没用上已知条件，概率偏低。", "条件概率分母换成条件事件概率。", shape: "unconditional"),
                opt("\\frac{P(红球)}{P(次品)}", false, "分子分母全错位。", "P(B|A) = \\frac{P(AB)}{P(A)}。", shape: "broken"),
                opt("两概率相加", false, "相加可能超过 1，明显错误。", "条件概率是比值不是和。", shape: "broken"),
             ], takeaway: "条件概率：缩小样本空间再算。"),
        task("diy-prob-4", "正态分布参数", "概率模型拼搭",
             "要拼一条又高又瘦的正态曲线，参数怎样调？", viz: "probability",
             options: [
                opt("σ 变小，μ 定中心", true, "曲线变高变瘦，集中在 μ 附近。", shape: "normal-thin"),
                opt("σ 变大", false, "曲线变矮变胖，与目标相反。", "σ 定胖瘦：小瘦大胖。", shape: "normal-fat"),
                opt("μ 变大", false, "曲线只是右移，胖瘦不变。", "μ 只定位置。", shape: "normal-shift"),
                opt("μ 变小 σ 变大", false, "又左移又变胖，双错。", "瘦高只调小 σ。", shape: "normal-fat"),
             ], takeaway: "正态：μ 定中心，σ 定胖瘦。"),
        task("diy-prob-5", "捆绑法拼装", "概率模型拼搭",
             "5 人排队，甲乙必须相邻，拼计数方法。", viz: "probability",
             options: [
                opt("甲乙捆成一元，4 元全排再乘甲乙内部 2!", true, "相邻保证，计数 48。", shape: "bundle"),
                opt("5! 直接排", false, "包含甲乙不相邻的排法，多算。", "相邻问题先捆绑。", shape: "unknown"),
                opt("捆成一元 4! 不乘内部", false, "漏了甲乙互换，少算一半。", "捆绑后内部还要排列。", shape: "bundle-half"),
                opt("插空法", false, "插空解决不相邻，用反了。", "相邻捆绑，不相邻插空。", shape: "insert"),
             ], takeaway: "相邻捆绑（别忘内部排列），不相邻插空。"),
        task("diy-prob-6", "插空法拼装", "概率模型拼搭",
             "3 名男生 2 名女生排队，女生不相邻，拼方法。", viz: "probability",
             options: [
                opt("男生先排，女生插进 4 个空选 2 个排", true, "女生被男生隔开，不相邻保证。", shape: "insert"),
                opt("女生捆绑再排", false, "那是保证相邻，与题意相反。", "不相邻用插空。", shape: "bundle"),
                opt("5! 减去女生相邻数硬算易错", false, "能算但易漏内部排列，风险大。", "插空法一步到位。", shape: "unknown"),
                opt("女生先排男生插空", false, "男生多，插空后女生仍可能相邻。", "先排数量多的一方再插空。", shape: "insert-wrong"),
             ], takeaway: "不相邻：先排多的一方，另一方插空。"),
        task("diy-prob-7", "独立性检验拼装", "概率模型拼搭",
             "判断吸烟与患病是否有关，拼检验流程。", viz: "probability",
             options: [
                opt("列 2×2 列联表，算 χ² 与临界值比较", true, "χ² 超临界值则有关，结论有据。", shape: "chi"),
                opt("看百分比差多少凭感觉", false, "没有统计依据，结论不可靠。", "独立性检验走 χ²。", shape: "unknown"),
                opt("算相关系数 r", false, "分类变量不用相关系数。", "分类数据用列联表与 χ²。", shape: "broken"),
                opt("样本越大越有关直接断言", false, "有关无关看 χ² 与临界值，不是样本量。", "按检验流程算。", shape: "unknown"),
             ], takeaway: "分类变量相关性：列联表 + χ² 检验。"),
        task("diy-prob-8", "期望拼装检查", "概率模型拼搭",
             "算随机变量期望前先拼哪一步检查？", viz: "probability",
             options: [
                opt("先验分布列概率之和是否为 1", true, "概率和为 1，期望计算地基稳。", shape: "binomial"),
                opt("直接乘加交卷", false, "概率列错了期望全错，还查不出来。", "分布列先验和为 1。", shape: "broken"),
                opt("期望就是最可能取值", false, "期望是加权平均，不一定取得到。", "期望 = Σ x·p。", shape: "unknown"),
                opt("方差算完再补期望", false, "方差要用期望，顺序反了。", "先期望后方差。", shape: "unknown"),
             ], takeaway: "分布列先验概率和为 1，再算期望方差。"),

        // MARK: 三角数列向量（8）
        task("diy-tri-1", "解三角形多解判定", "三角数列向量",
             "已知 a、b 与 A（SSA 型），拼多解检查。", viz: "triangle",
             options: [
                opt("比较 a 与 b·sinA 和 b 的大小判解个数", true, "一解两解无解分清，不漏解。", shape: "two-solutions"),
                opt("正弦定理算出 sinB 直接取锐角", false, "可能漏掉钝角那一解。", "SSA 型先判多解。", shape: "one-solution"),
                opt("默认只有一解", false, "两解情形直接丢一半分。", "a 在 b·sinA 与 b 之间时两解。", shape: "one-solution"),
                opt("用余弦定理回避讨论", false, "二次方程仍可能两根，讨论躲不掉。", "判解个数是 SSA 型必做步。", shape: "unknown"),
             ], takeaway: "SSA 型先判解个数，再求解。"),
        task("diy-tri-2", "辅助角拼装", "三角数列向量",
             "y = sin x + √3 cos x 拼成正弦型。", viz: "curve",
             options: [
                opt("2 sin(x + \\frac{π}{3})", true, "振幅 2，相位 \\frac{π}{3}，图像吻合。", shape: "sine-ok"),
                opt("2 sin(x + \\frac{π}{6})", false, "相位错，峰值位置偏移。", "tan φ = √3，φ=\\frac{π}{3}。", shape: "shift-over"),
                opt("√2 sin(x + \\frac{π}{4})", false, "振幅算错，峰值高度不够。", "振幅 = \\sqrt{1+3} = 2。", shape: "sine-low"),
                opt("2 cos(x + \\frac{π}{3})", false, "函数名换错，图像对不上。", "辅助角保持 sin 型拼。", shape: "shift-back"),
             ], takeaway: "辅助角：振幅 \\sqrt{a²+b²}，相位看 tan φ。"),
        task("diy-seq-1", "裂项相消拼装", "三角数列向量",
             "求 Σ \\frac{1}{n(n+1)} 拼裂项。", viz: "sequence",
             options: [
                opt("\\frac{1}{n(n+1)} = \\frac{1}{n} - \\frac{1}{n+1}，中间全消", true, "只剩首尾两项，和为 \\frac{n}{n+1}。", shape: "telescope"),
                opt("直接通分硬加", false, "项数一多算到崩溃。", "裂项相消是标准拼法。", shape: "unknown"),
                opt("裂成 \\frac{1}{n} + \\frac{1}{n+1}", false, "符号错，越加越大消不掉。", "裂项是相减不是相加。", shape: "broken"),
                opt("用等比求和公式", false, "这不是等比数列。", "先认通项结构再选方法。", shape: "unknown"),
             ], takeaway: "裂项：拆成两项之差，中间相消。"),
        task("diy-seq-2", "错位相减拼装", "三角数列向量",
             "求 Σ n·2ⁿ 拼求和方法。", viz: "sequence",
             options: [
                opt("错位相减：S − 2S 化为等比求和", true, "等差乘等比标准解法，结果正确。", shape: "telescope"),
                opt("裂项相消", false, "通项不是分式差，裂不开。", "等差×等比用错位相减。", shape: "broken"),
                opt("倒序相加", false, "那是等差数列求和法。", "认清结构：n 是等差，2ⁿ 是等比。", shape: "unknown"),
                opt("分组求和", false, "分不开组，结构不对。", "错位相减专治等差乘等比。", shape: "unknown"),
             ], takeaway: "等差×等比 → 错位相减。"),
        task("diy-vec-1", "向量夹角拼装", "三角数列向量",
             "求两向量夹角，拼哪组工具？", viz: "vector",
             options: [
                opt("数量积：cosθ = \\frac{a·b}{|a||b|}", true, "夹角算出，范围 [0, π]。", shape: "angle-ok"),
                opt("用课本外公式求夹角", false, "课本没有这个工具，高考不认可。", "夹角只用数量积。", shape: "unknown"),
                opt("只看坐标符号猜锐钝", false, "猜不出具体角度。", "数量积公式一步到位。", shape: "angle-random"),
                opt("a·b 为正就是 45°", false, "正只说明锐角，不是固定角度。", "还要除以模长乘积。", shape: "angle-random"),
             ], takeaway: "向量夹角只用数量积与模长。"),
        task("diy-vec-2", "投影拼装", "三角数列向量",
             "求 a 在 b 方向上的投影数量。", viz: "vector",
             options: [
                opt("\\frac{a·b}{|b|}，带符号", true, "投影落点与符号都对。", shape: "projection"),
                opt("|a|·cosθ 永远取正", false, "夹角钝时投影为负，符号丢了。", "投影数量带符号。", shape: "projection-pos"),
                opt("直接把 a·b 当投影", false, "少除 |b|，数值差一个因子。", "投影 = 数量积除以 b 的模。", shape: "unknown"),
                opt("|a| - |b|", false, "与投影毫无关系。", "投影看数量积与方向。", shape: "broken"),
             ], takeaway: "投影数量 = \\frac{a·b}{|b|}，带符号。"),
        task("diy-ineq-1", "基本不等式拼装", "三角数列向量",
             "x > 0 时求 x + \\frac{4}{x} 最小值，拼条件检查。", viz: "curve",
             options: [
                opt("一正二定三相等：x=2 时最小值 4", true, "三条件齐全，等号取得到。", shape: "extremum"),
                opt("直接套公式不查等号", false, "等号取不到时最小值是假的。", "基本不等式三查：正、定、等。", shape: "inflection"),
                opt("x 可为负也套", false, "负数时不等式方向出问题。", "先确认各项为正。", shape: "broken"),
                opt("最小值 2\\sqrt{x·\\frac{4}{x}} 写完不求 x", false, "没验等号成立条件，扣分。", "写出 x=2 取等。", shape: "unknown"),
             ], takeaway: "基本不等式：一正二定三相等。"),
        task("diy-complex-1", "复数模拼装", "三角数列向量",
             "z = 3 + 4i 拼模与共轭。", viz: "vector",
             options: [
                opt("|z| = 5，共轭 3 − 4i", true, "模是到原点距离，共轭虚部变号。", shape: "projection"),
                opt("|z| = 7", false, "模不是实虚部相加。", "模 = \\sqrt{a²+b²}。", shape: "unknown"),
                opt("共轭 -3 + 4i", false, "共轭只变虚部符号。", "实部不变，虚部变号。", shape: "angle-random"),
                opt("|z| = 25", false, "忘了开方，那是模的平方。", "模要开平方。", shape: "sphere-big"),
             ], takeaway: "复数模 \\sqrt{a²+b²}，共轭虚部变号。"),
    ]

    static func tasks(of category: String) -> [DIYTask] {
        all.filter { $0.category == category }
    }
}

// MARK: - DIY 目录页

struct DIYBenchListView: View {
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }
    @AppStorage("diyCompleted") private var completedRaw: String = ""
    @State private var category: String = DIYCatalog.categories[0]

    var completed: Set<String> {
        Set(completedRaw.split(separator: ",").map(String.init))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .foregroundStyle(Theme.violet)
                    Text("已完成 \(completed.count) / \(DIYCatalog.all.count) 个搭建任务")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    ProgressView(value: Double(completed.count),
                                 total: Double(max(DIYCatalog.all.count, 1)))
                        .frame(width: 90).tint(Theme.violet)
                }
                .mathCard(padding: 14)
                Text("选条件拼目标：选错立刻在舞台上看到真实后果并给出纠错，可反复重试。")
                    .font(.subheadline).foregroundStyle(.secondary)
                ChipRow(options: DIYCatalog.categories, selection: $category)
                LazyVGrid(columns: adaptiveColumns(
                              regular: isRegular, minimum: 420),
                          spacing: 12) {
                    ForEach(DIYCatalog.tasks(of: category)) { task in
                        NavigationLink(value: task) {
                            HStack(spacing: 14) {
                                Image(systemName: completed.contains(task.id)
                                      ? "checkmark.circle.fill" : "hammer.fill")
                                    .font(.title3)
                                    .foregroundStyle(completed.contains(task.id)
                                                     ? Theme.mint : Theme.violet)
                                    .frame(width: 44, height: 44)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(task.title).font(.headline)
                                    MathText(text: task.goal, size: 15,
                                             color: .secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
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
        .navigationTitle("DIY 搭建台")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: DIYTask.self) { DIYTaskView(task: $0) }
    }
}

// MARK: - 单任务页

struct DIYTaskView: View {
    var task: DIYTask
    @Environment(\.horizontalSizeClass) private var hSizeClass
    private var isRegular: Bool { hSizeClass == .regular }
    @AppStorage("diyCompleted") private var completedRaw: String = ""
    @State private var selected: DIYOption?
    @State private var attempts = 0
    @State private var stageScale: Double = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                TagChip(text: task.category)
                MathText(text: task.goal, size: 18, weight: .semibold)
                DIYStageView(task: task, selected: selected,
                             scale: stageScale)
                    .frame(height: isRegular ? 480 : 280)
                // 数值实验台紧贴舞台：滑杆/键盘输入/快捷键，
                // 改数值舞台实时缩放、读数同步（不影响选项判定）
                DIYNumericBench(task: task, stageScale: $stageScale)
                if let selected {
                    consequenceCard(selected)
                }
                VStack(spacing: 10) {
                    ForEach(task.options) { option in
                        optionButton(option)
                    }
                }
                if selected?.isCorrect == true {
                    DetailSection(title: "带走一句话", icon: "lightbulb.fill",
                                  text: task.takeaway)
                    Button {
                        selected = nil
                    } label: {
                        Label("再练一次", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(isRegular ? 24 : 16)
            .readableWidth(1100)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(task.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func optionButton(_ option: DIYOption) -> some View {
        let isSelected = selected?.id == option.id
        return Button {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                selected = option
                attempts += 1
                if option.isCorrect { markCompleted() }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: isSelected
                      ? (option.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                      : "circle")
                    .foregroundStyle(isSelected
                                     ? (option.isCorrect ? Theme.mint : Color.red)
                                     : .secondary)
                MathText(text: option.label, size: 16)
                Spacer()
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isSelected
                        ? (option.isCorrect ? Theme.mint : Color.red)
                        : Theme.cardStroke, lineWidth: isSelected ? 2 : 1))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(option.label)
    }

    private func consequenceCard(_ option: DIYOption) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(option.isCorrect ? "拼对了" : "舞台上出问题了",
                  systemImage: option.isCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(option.isCorrect ? Theme.mint : Color.orange)
            MathText(text: option.consequence, size: 16)
            if !option.isCorrect && !option.correction.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "wrench.fill").foregroundStyle(Theme.violet)
                    MathText(text: "纠错：" + option.correction, size: 16)
                }
                Text("改选其他方案再试（已尝试 \(attempts) 次）")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .mathCard()
    }

    private func markCompleted() {
        var set = Set(completedRaw.split(separator: ",").map(String.init))
        set.insert(task.id)
        completedRaw = set.sorted().joined(separator: ",")
    }
}


// MARK: - DIY 数值实验台（整改线D：DIY 同样支持数值输入）

struct DIYNumericBench: View {
    var task: DIYTask
    @Binding var stageScale: Double
    @State private var values: [String: Double] = [:]

    private func desc(_ key: String, _ label: String,
                      _ lo: Double, _ hi: Double, _ step: Double,
                      _ def: Double,
                      _ unit: ParamUnit = .plain) -> ParamDescriptor {
        ParamDescriptor(key: key, label: label, range: lo...hi,
                        step: step, defaultValue: def, unit: unit)
    }

    private var descriptors: [ParamDescriptor] {
        switch task.viz {
        case "conic":
            return [desc("a", "a（半轴）", 0.5, 5, 0.1, 3),
                    desc("b", "b（半轴）", 0.5, 5, 0.1, 2),
                    desc("e", "e（离心率试探）", 0, 2, 0.05, 0.6)]
        case "probability":
            return [desc("n", "n（试验次数）", 1, 30, 1, 10),
                    desc("p", "p（成功概率）", 0.05, 0.95, 0.05, 0.5)]
        case "triangle":
            return [desc("A", "A（角·度）", 10, 150, 1, 60, .degree),
                    desc("b", "b（边）", 1, 8, 0.1, 4),
                    desc("c", "c（边）", 1, 8, 0.1, 5)]
        case "sequence":
            return [desc("a1", "a₁（首项）", -5, 5, 0.1, 1),
                    desc("d", "d（公差）", -3, 3, 0.1, 2),
                    desc("n", "n（项数）", 1, 20, 1, 10)]
        case "vector":
            return [desc("a", "|a|（模长）", 1, 6, 0.1, 3),
                    desc("b", "|b|（模长）", 1, 6, 0.1, 4),
                    desc("theta", "θ（夹角·度）", 0, 180, 1, 60,
                         .degree)]
        case "section", "solid", "dihedral", "sphere", "unfold":
            return [desc("a", "a（特征边长）", 0.5, 5, 0.1, 2),
                    desc("h", "h（高）", 0.5, 5, 0.1, 3),
                    desc("theta", "θ（夹角·度）", 0, 180, 1, 60,
                         .degree)]
        default: // curve 等函数类
            return [desc("A", "A（振幅）", 0.2, 3, 0.1, 1),
                    desc("omega", "ω（角频率）", 0.2, 4, 0.1, 1),
                    desc("phi", "φ（初相）", -3.14, 3.14, 0.01,
                         Double.pi / 6, .radian)]
        }
    }

    private func value(_ descriptor: ParamDescriptor) -> Double {
        values[descriptor.key] ?? descriptor.defaultValue
    }

    private var readoutLines: [String] {
        let v = Dictionary(uniqueKeysWithValues:
            descriptors.map { ($0.key, value($0)) })
        switch task.viz {
        case "conic":
            let a = v["a"] ?? 3, b = v["b"] ?? 2
            let c = sqrt(abs(a * a - b * b))
            return ["c = √|a²-b²| ≈ \(fmt(c))，\\frac{c}{a} ≈ \(fmt(c / max(a, 0.01)))",
                    "e<1 椭圆 · e=1 抛物线 · e>1 双曲线（当前试探 e=\(fmt(v["e"] ?? 0.6)))"]
        case "probability":
            let n = v["n"] ?? 10, p = v["p"] ?? 0.5
            return ["期望 E = np = \(fmt(n * p))",
                    "方差 D = np(1-p) ≈ \(fmt(n * p * (1 - p)))"]
        case "triangle":
            let angle = (v["A"] ?? 60) * Double.pi / 180
            let b = v["b"] ?? 4, c = v["c"] ?? 5
            let a = sqrt(b * b + c * c - 2 * b * c * cos(angle))
            return [AngleFormat.degreeReadout(name: "A",
                                              degrees: v["A"] ?? 60)
                        + "，余弦定理 a ≈ \(fmt(a))",
                    "面积 S = \\frac{1}{2}bc·sinA ≈ \(fmt(0.5 * b * c * sin(angle)))"]
        case "sequence":
            let a1 = v["a1"] ?? 1, d = v["d"] ?? 2, n = v["n"] ?? 10
            let an = a1 + (n - 1) * d
            return ["a\(Int(n)) = \(fmt(an))",
                    "S\(Int(n)) = \\frac{n(a₁+aₙ)}{2} = \(fmt(n * (a1 + an) / 2))"]
        case "vector":
            let a = v["a"] ?? 3, b = v["b"] ?? 4
            let theta = (v["theta"] ?? 60) * Double.pi / 180
            return [AngleFormat.degreeReadout(name: "θ",
                                              degrees: v["theta"] ?? 60)
                        + "，a·b ≈ \(fmt(a * b * cos(theta)))",
                    "投影长 \\frac{a·b}{|b|} ≈ \(fmt(a * cos(theta)))"]
        case "section", "solid", "dihedral", "sphere", "unfold":
            let a = v["a"] ?? 2, h = v["h"] ?? 3
            return [AngleFormat.degreeReadout(name: "θ",
                                              degrees: v["theta"] ?? 60)
                        + "，特征对角线 \\sqrt{a²+h²} ≈ \(fmt(sqrt(a * a + h * h)))",
                    "a²h ≈ \(fmt(a * a * h))（体积量级随 a、h 同步变化）"]
        default:
            let omega = max(v["omega"] ?? 1, 0.01)
            return ["振幅 A = \(fmt(v["A"] ?? 1))，周期 T = \\frac{2π}{ω} ≈ \(fmt(2 * Double.pi / omega))",
                    AngleFormat.readout(name: "φ",
                                        radians: v["phi"] ?? 0)
                        + "，平移量 -\\frac{φ}{ω} ≈ \(fmt(-(v["phi"] ?? 0) / omega))"]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("数值实验（自由搭建）：点数值可输 2⁄3、4.5，角度默认特殊角；改数值舞台实时缩放。")
                .font(.caption)
                .foregroundStyle(.secondary)
            ParamDock(
                descriptors: descriptors,
                bindingFor: { descriptor in
                    Binding(
                        get: { value(descriptor) },
                        set: { newValue in
                            values[descriptor.key] = newValue
                            updateScale()
                        })
                },
                onReset: {
                    values = [:]
                    stageScale = 1
                },
                readoutLines: readoutLines)
        }
    }

    private func updateScale() {
        guard let first = descriptors.first else { return }
        let ratio = value(first) / max(first.defaultValue, 0.01)
        stageScale = min(max(0.75 + 0.25 * ratio, 0.7), 1.3)
    }
}

// MARK: - DIY 舞台（选错后果可视化）

struct DIYStageView: View {
    var task: DIYTask
    var selected: DIYOption?
    var scale: Double = 1

    var body: some View {
        Canvas { ctx, size in
            DIYPainter.paint(ctx: &ctx, size: size, task: task, selected: selected)
        }
        .scaleEffect(scale)
        .animation(.spring(response: 0.4, dampingFraction: 0.8),
                   value: scale)
        .background(
            LinearGradient(colors: [Color(red: 0.08, green: 0.12, blue: 0.30),
                                    Color(red: 0.20, green: 0.10, blue: 0.40)],
                           startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .overlay(alignment: .topLeading) {
            Text(stageCaption)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(.black.opacity(0.35), in: Capsule())
                .padding(10)
        }
    }

    var stageCaption: String {
        guard let selected else { return "搭建台：选一个方案试试" }
        return selected.isCorrect ? "✓ 搭建成功" : "✗ 后果如图所示，改方案重试"
    }
}

enum DIYPainter {
    static func paint(ctx: inout GraphicsContext, size: CGSize,
                      task: DIYTask, selected: DIYOption?) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2 + 8)
        let u = min(size.width, size.height)
        let shape = selected?.shape ?? ""
        let ok = selected?.isCorrect ?? false
        let main = selected == nil ? StepPainter.accent
            : (ok ? StepPainter.mint : Color(red: 1, green: 0.45, blue: 0.45))
        switch task.viz {
        case "section":
            paintSection(&ctx, c: c, u: u, shape: shape, color: main)
        case "sphere":
            paintSphere(&ctx, c: c, u: u, shape: shape, color: main)
        case "dihedral", "solid":
            paintSolid(&ctx, c: c, u: u, shape: shape, color: main)
        case "unfold":
            paintUnfold(&ctx, c: c, u: u, shape: shape, color: main)
        case "conic":
            paintConic(&ctx, c: c, u: u, shape: shape, color: main)
        case "probability":
            paintProbability(&ctx, c: c, u: u, shape: shape, color: main, size: size)
        case "triangle":
            paintTriangle(&ctx, c: c, u: u, shape: shape, color: main)
        case "sequence":
            paintSequence(&ctx, c: c, u: u, shape: shape, color: main)
        case "vector":
            paintVector(&ctx, c: c, u: u, shape: shape, color: main)
        default:
            paintCurve(&ctx, c: c, u: u, shape: shape, color: main)
        }
        if let selected {
            let mark = selected.isCorrect ? "✓" : "✗"
            StepPainter.label(&ctx, mark,
                              at: CGPoint(x: size.width - 30, y: 34),
                              color: main, size: 26)
        }
    }

    static func paintSection(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                             shape: String, color: Color) {
        let s = u * 0.58, d = u * 0.20
        let o = CGPoint(x: c.x - s / 2, y: c.y + s / 2 - d * 0.3)
        let a = CGPoint(x: o.x + s, y: o.y)
        let b = CGPoint(x: o.x + s, y: o.y - s)
        let e = CGPoint(x: o.x, y: o.y - s)
        func sh(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x + d, y: p.y - d * 0.62) }
        for (p, q) in [(o, a), (a, b), (b, e), (e, o),
                       (sh(o), sh(a)), (sh(a), sh(b)), (sh(b), sh(e)), (sh(e), sh(o)),
                       (o, sh(o)), (a, sh(a)), (b, sh(b)), (e, sh(e))] {
            StepPainter.line(&ctx, p, q, color: StepPainter.accent.opacity(0.85), width: 1.8)
        }
        let sides = shape == "hexagon" ? 6 : (shape == "triangle" ? 3 : 4)
        let ring: [CGPoint] = [
            CGPoint(x: o.x + s * 0.55, y: o.y), a,
            CGPoint(x: a.x, y: o.y - s * 0.55), b,
            CGPoint(x: o.x + s * 0.45, y: e.y), e,
            CGPoint(x: o.x, y: o.y - s * 0.45), o,
        ]
        let picked = (0..<sides).map { ring[$0 * ring.count / sides] }
        StepPainter.poly(&ctx, picked, fill: color.opacity(0.50), stroke: color, width: 2.4)
        StepPainter.label(&ctx, "截面 \(sides) 边形", at: CGPoint(x: c.x, y: o.y + u * 0.13), color: color)
    }

    static func paintSphere(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                            shape: String, color: Color) {
        let targetR = u * 0.34
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - targetR, y: c.y - targetR,
                                          width: targetR * 2, height: targetR * 2)),
                   with: .color(StepPainter.ink.opacity(0.35)),
                   style: StrokeStyle(lineWidth: 1.6, dash: [6, 5]))
        let r: CGFloat = shape == "sphere-small" ? targetR * 0.55
            : (shape == "sphere-big" ? targetR * 1.35 : targetR)
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                   with: .color(color), lineWidth: 2.6)
        // 顶点标记落在目标球面上
        for i in 0..<4 {
            let ang = Double(i) * Double.pi / 2 + 0.6
            StepPainter.dot(&ctx, CGPoint(x: c.x + targetR * CGFloat(cos(ang)),
                                          y: c.y + targetR * CGFloat(sin(ang))),
                            r: 4.5, color: StepPainter.warm)
        }
        StepPainter.dot(&ctx, c, r: 4.5, color: color)
        let note = shape == "sphere-small" ? "球太小：顶点在球外"
            : (shape == "sphere-big" ? "球太大：顶点不沾球面" : "球面恰过各顶点")
        StepPainter.label(&ctx, note, at: CGPoint(x: c.x, y: c.y + targetR + u * 0.14), color: color)
    }

    static func paintSolid(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                           shape: String, color: Color) {
        // 两半平面 + 棱
        let edgeTop = CGPoint(x: c.x, y: c.y - u * 0.34)
        let edgeBot = CGPoint(x: c.x, y: c.y + u * 0.34)
        StepPainter.poly(&ctx, [edgeTop, CGPoint(x: c.x - u * 0.40, y: c.y - u * 0.18),
                                CGPoint(x: c.x - u * 0.40, y: c.y + u * 0.30), edgeBot],
                         fill: StepPainter.accent.opacity(0.22), stroke: StepPainter.accent)
        StepPainter.poly(&ctx, [edgeTop, CGPoint(x: c.x + u * 0.40, y: c.y - u * 0.10),
                                CGPoint(x: c.x + u * 0.40, y: c.y + u * 0.38), edgeBot],
                         fill: StepPainter.warm.opacity(0.22), stroke: StepPainter.warm)
        StepPainter.line(&ctx, edgeTop, edgeBot, color: .white, width: 2.4)
        let mid = c
        if shape == "angle-ok" || shape == "parallel-ok" {
            StepPainter.line(&ctx, mid, CGPoint(x: c.x - u * 0.30, y: c.y + u * 0.06), color: color, width: 2.6)
            StepPainter.line(&ctx, mid, CGPoint(x: c.x + u * 0.30, y: c.y + u * 0.14), color: color, width: 2.6)
            StepPainter.label(&ctx, "平面角 ✓", at: CGPoint(x: c.x, y: c.y + u * 0.46), color: color)
        } else if shape == "angle-zero" || shape == "in-plane" {
            StepPainter.line(&ctx, mid, CGPoint(x: c.x - u * 0.30, y: c.y + u * 0.06), color: color, width: 2.6)
            StepPainter.line(&ctx, mid, CGPoint(x: c.x - u * 0.30, y: c.y + u * 0.10), color: color, width: 2.6)
            StepPainter.label(&ctx, "两射线同侧：量不出角", at: CGPoint(x: c.x, y: c.y + u * 0.46), color: color)
        } else {
            StepPainter.line(&ctx, mid, CGPoint(x: c.x - u * 0.26, y: c.y - u * 0.20), color: color, width: 2.6)
            StepPainter.line(&ctx, mid, CGPoint(x: c.x + u * 0.30, y: c.y + u * 0.26), color: color, width: 2.6)
            StepPainter.label(&ctx, "作法不满足判定条件", at: CGPoint(x: c.x, y: c.y + u * 0.46), color: color)
        }
    }

    static func paintUnfold(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                            shape: String, color: Color) {
        if shape == "rect" {
            StepPainter.poly(&ctx, [CGPoint(x: c.x - u * 0.34, y: c.y - u * 0.20),
                                    CGPoint(x: c.x + u * 0.34, y: c.y - u * 0.20),
                                    CGPoint(x: c.x + u * 0.34, y: c.y + u * 0.20),
                                    CGPoint(x: c.x - u * 0.34, y: c.y + u * 0.20)],
                             fill: color.opacity(0.30), stroke: color, width: 2.2)
            StepPainter.label(&ctx, "矩形卷出圆柱，不是圆锥", at: CGPoint(x: c.x, y: c.y + u * 0.34), color: color)
            return
        }
        let apex = CGPoint(x: c.x, y: c.y - u * 0.30)
        let r = shape == "sector-small" ? u * 0.28 : u * 0.46
        let spread = shape == "sector-gap" ? 0.75 : 1.05
        var pts: [CGPoint] = [apex]
        for i in 0...28 {
            let a = Double.pi / 2 + (-spread + 2 * spread * Double(i) / 28)
            pts.append(CGPoint(x: apex.x + r * CGFloat(cos(a)), y: apex.y + r * CGFloat(sin(a))))
        }
        StepPainter.poly(&ctx, pts, fill: color.opacity(0.30), stroke: color, width: 2.2)
        let note = shape == "sector-ok" ? "扇形半径 5 · 弧长 6π ✓"
            : (shape == "sector-small" ? "扇形太小：半径应为母线 5" : "弧长不够围底面一圈")
        StepPainter.label(&ctx, note, at: CGPoint(x: c.x, y: c.y + u * 0.42), color: color)
    }

    static func paintConic(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                           shape: String, color: Color) {
        StepPainter.axes(&ctx, c: c, u: u)
        switch shape {
        case "circle":
            let r = u * 0.30
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                       with: .color(color), lineWidth: 2.6)
        case "parabola", "parabola-far", "parabola-back", "parabola-up":
            var pts: [CGPoint] = []
            for i in 0...40 {
                let y = -1.7 + 3.4 * Double(i) / 40
                let x = y * y * 0.42 - 0.8
                if shape == "parabola-up" {
                    pts.append(CGPoint(x: c.x + CGFloat(y) * u * 0.16,
                                       y: c.y - CGFloat(x) * u * 0.16))
                } else if shape == "parabola-back" {
                    pts.append(CGPoint(x: c.x - CGFloat(x) * u * 0.16,
                                       y: c.y + CGFloat(y) * u * 0.16))
                } else {
                    pts.append(CGPoint(x: c.x + CGFloat(x) * u * 0.16,
                                       y: c.y + CGFloat(y) * u * 0.16))
                }
            }
            StepPainter.curve(&ctx, pts, color: color, width: 2.6)
            let fx = shape == "parabola-far" ? u * 0.30 : u * 0.05
            StepPainter.dot(&ctx, CGPoint(x: c.x + fx, y: c.y), r: 4.5, color: StepPainter.pink)
            StepPainter.label(&ctx, "F", at: CGPoint(x: c.x + fx + 14, y: c.y + 14), color: StepPainter.pink)
        case "hyperbola", "hyperbola-flat", "hyperbola-steep":
            for branch in [-1.0, 1.0] {
                var pts: [CGPoint] = []
                for i in 0...40 {
                    let s = -1.3 + 2.6 * Double(i) / 40
                    pts.append(CGPoint(x: c.x + CGFloat(branch * cosh(s) * 0.62) * u * 0.20,
                                       y: c.y + CGFloat(sinh(s)) * u * 0.20))
                }
                StepPainter.curve(&ctx, pts, color: color, width: 2.6)
            }
            let slope: CGFloat = shape == "hyperbola-flat" ? 0.45
                : (shape == "hyperbola-steep" ? 1.15 : 0.75)
            StepPainter.line(&ctx, CGPoint(x: c.x - u * 0.38, y: c.y + u * 0.38 * slope),
                             CGPoint(x: c.x + u * 0.38, y: c.y - u * 0.38 * slope),
                             color: StepPainter.warm, width: 1.8, dashed: true)
            StepPainter.line(&ctx, CGPoint(x: c.x - u * 0.38, y: c.y - u * 0.38 * slope),
                             CGPoint(x: c.x + u * 0.38, y: c.y + u * 0.38 * slope),
                             color: StepPainter.warm, width: 1.8, dashed: true)
        case "segment":
            StepPainter.line(&ctx, CGPoint(x: c.x - u * 0.30, y: c.y),
                             CGPoint(x: c.x + u * 0.30, y: c.y), color: color, width: 4)
            StepPainter.dot(&ctx, CGPoint(x: c.x - u * 0.30, y: c.y), color: StepPainter.pink)
            StepPainter.dot(&ctx, CGPoint(x: c.x + u * 0.30, y: c.y), color: StepPainter.pink)
            StepPainter.label(&ctx, "轨迹退化为线段", at: CGPoint(x: c.x, y: c.y + u * 0.30), color: color)
        case "chord", "chord-short":
            let a = u * 0.36, b = u * 0.24
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - a, y: c.y - b, width: a * 2, height: b * 2)),
                       with: .color(StepPainter.accent), lineWidth: 2.2)
            let p1 = CGPoint(x: c.x - a * 0.7, y: c.y + b * 0.7)
            let p2 = CGPoint(x: c.x + a * 0.75, y: c.y - b * 0.66)
            StepPainter.line(&ctx, p1, p2, color: color, width: 3)
            StepPainter.dot(&ctx, p1, color: color)
            StepPainter.dot(&ctx, p2, color: color)
            if shape == "chord-short" {
                StepPainter.label(&ctx, "漏乘 \\sqrt{1+k²}：弦长偏短",
                                  at: CGPoint(x: c.x, y: c.y + u * 0.40), color: color)
            }
        default: // ellipse 系
            let a = u * 0.38
            let b = shape == "ellipse-flat" ? u * 0.11 : u * 0.24
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - a, y: c.y - b, width: a * 2, height: b * 2)),
                       with: .color(color), lineWidth: 2.6)
            if shape == "ellipse-extra" {
                var pts: [CGPoint] = []
                for i in 0...16 {
                    let th = Double(i) / 16 * 1.2 - 0.6
                    pts.append(CGPoint(x: c.x + a * CGFloat(cos(th)) * 1.06,
                                       y: c.y + b * CGFloat(sin(th)) * 1.35))
                }
                StepPainter.curve(&ctx, pts, color: Color(red: 1, green: 0.45, blue: 0.45), width: 3)
                StepPainter.label(&ctx, "红色多余弧段未剔除",
                                  at: CGPoint(x: c.x, y: c.y + u * 0.40),
                                  color: Color(red: 1, green: 0.55, blue: 0.55))
            }
        }
    }

    static func paintProbability(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                                 shape: String, color: Color, size: CGSize) {
        if shape.hasPrefix("normal") {
            let sigma: Double = shape == "normal-thin" ? 0.55
                : (shape == "normal-fat" ? 1.7 : 1.0)
            let mu: Double = shape == "normal-shift" ? 0.9 : 0
            var pts: [CGPoint] = []
            for i in 0...80 {
                let x = -3.0 + 6.0 * Double(i) / 80
                let y = exp(-(x - mu) * (x - mu) / (2 * sigma * sigma)) / sigma
                pts.append(CGPoint(x: c.x + CGFloat(x) * u * 0.14,
                                   y: c.y + u * 0.30 - CGFloat(y) * u * 0.30))
            }
            StepPainter.curve(&ctx, pts, color: color, width: 2.8)
            StepPainter.line(&ctx, CGPoint(x: c.x - u * 0.44, y: c.y + u * 0.30),
                             CGPoint(x: c.x + u * 0.44, y: c.y + u * 0.30),
                             color: StepPainter.ink.opacity(0.5), width: 1.4)
            return
        }
        if shape == "bundle" || shape == "bundle-half" || shape == "insert" || shape == "insert-wrong" {
            let labels = shape.hasPrefix("bundle") ? ["甲乙", "丙", "丁", "戊"]
                : ["男", "女", "男", "女", "男"]
            let n = labels.count
            for (i, s) in labels.enumerated() {
                let x = c.x + (CGFloat(i) - CGFloat(n - 1) / 2) * u * 0.17
                let rect = CGRect(x: x - u * 0.075, y: c.y - u * 0.11,
                                  width: u * 0.15, height: u * 0.22)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 10),
                         with: .color(color.opacity(0.35)))
                ctx.stroke(Path(roundedRect: rect, cornerRadius: 10),
                           with: .color(color), lineWidth: 2)
                StepPainter.label(&ctx, s, at: CGPoint(x: x, y: c.y), color: .white, size: 15)
            }
            return
        }
        // 分布列柱形
        let heights: [Double]
        switch shape {
        case "binomial": heights = [0.25, 0.55, 0.85, 1, 0.85, 0.55, 0.25]
        case "hypergeo": heights = [0.15, 0.75, 0.45]
        case "geometric": heights = [1, 0.6, 0.36, 0.22, 0.13]
        case "conditional": heights = [0.35, 0.9]
        case "chi": heights = [0.8, 0.3, 0.35, 0.75]
        default: heights = [0.4, 0.7, 0.5]
        }
        let baseY = c.y + u * 0.32
        let bw = u * 0.80 / CGFloat(heights.count)
        for (i, h) in heights.enumerated() {
            let x = c.x - u * 0.40 + CGFloat(i) * bw + bw * 0.15
            let rect = CGRect(x: x, y: baseY - CGFloat(h) * u * 0.58,
                              width: bw * 0.7, height: CGFloat(h) * u * 0.58)
            ctx.fill(Path(roundedRect: rect, cornerRadius: 5),
                     with: .color(color.opacity(0.55)))
            ctx.stroke(Path(roundedRect: rect, cornerRadius: 5),
                       with: .color(color), lineWidth: 1.6)
        }
        StepPainter.line(&ctx, CGPoint(x: c.x - u * 0.44, y: baseY),
                         CGPoint(x: c.x + u * 0.44, y: baseY),
                         color: StepPainter.ink.opacity(0.5), width: 1.4)
    }

    static func paintTriangle(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                              shape: String, color: Color) {
        let aPt = CGPoint(x: c.x - u * 0.34, y: c.y + u * 0.28)
        let cPt = CGPoint(x: c.x + u * 0.10, y: c.y - u * 0.30)
        let b1 = CGPoint(x: c.x + u * 0.36, y: c.y + u * 0.28)
        StepPainter.poly(&ctx, [aPt, cPt, b1], fill: color.opacity(0.25), stroke: color, width: 2.2)
        if shape == "two-solutions" {
            let b2 = CGPoint(x: c.x - u * 0.02, y: c.y + u * 0.28)
            StepPainter.poly(&ctx, [aPt, cPt, b2],
                             fill: StepPainter.warm.opacity(0.30), stroke: StepPainter.warm, width: 2.2)
            StepPainter.label(&ctx, "两解：两个三角形都成立",
                              at: CGPoint(x: c.x, y: c.y + u * 0.44), color: color)
        } else {
            StepPainter.label(&ctx, "只取一解：漏掉另一个",
                              at: CGPoint(x: c.x, y: c.y + u * 0.44), color: color)
        }
        StepPainter.label(&ctx, "A", at: CGPoint(x: aPt.x - 14, y: aPt.y), color: .white)
        StepPainter.label(&ctx, "C", at: CGPoint(x: cPt.x, y: cPt.y - 16), color: .white)
        StepPainter.label(&ctx, "B", at: CGPoint(x: b1.x + 14, y: b1.y), color: .white)
    }

    static func paintSequence(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                              shape: String, color: Color) {
        // 项条：相消时中间项变灰
        let n = 6
        for i in 0..<n {
            let x = c.x + (CGFloat(i) - CGFloat(n - 1) / 2) * u * 0.15
            let h = u * (0.14 + 0.05 * CGFloat(n - i))
            let cancelled = shape == "telescope" && i > 0 && i < n - 1
            let col = cancelled ? StepPainter.ink.opacity(0.25) : color
            let rect = CGRect(x: x - u * 0.055, y: c.y + u * 0.30 - h,
                              width: u * 0.11, height: h)
            ctx.fill(Path(roundedRect: rect, cornerRadius: 5), with: .color(col.opacity(0.55)))
            ctx.stroke(Path(roundedRect: rect, cornerRadius: 5), with: .color(col), lineWidth: 1.6)
            if cancelled {
                StepPainter.line(&ctx, CGPoint(x: rect.minX, y: rect.minY),
                                 CGPoint(x: rect.maxX, y: rect.maxY),
                                 color: StepPainter.ink.opacity(0.6), width: 1.6)
            }
        }
        StepPainter.label(&ctx, shape == "telescope" ? "中间项相消，只剩首尾" : "方法与通项结构不匹配",
                          at: CGPoint(x: c.x, y: c.y + u * 0.44), color: color)
    }

    static func paintVector(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                            shape: String, color: Color) {
        StepPainter.axes(&ctx, c: c, u: u)
        let o = CGPoint(x: c.x - u * 0.28, y: c.y + u * 0.24)
        let bEnd = CGPoint(x: c.x + u * 0.34, y: c.y + u * 0.24)
        let aEnd = CGPoint(x: c.x + u * 0.10, y: c.y - u * 0.30)
        StepPainter.line(&ctx, o, bEnd, color: StepPainter.accent, width: 3)
        StepPainter.line(&ctx, o, aEnd, color: color, width: 3)
        StepPainter.dot(&ctx, bEnd, r: 4, color: StepPainter.accent)
        StepPainter.dot(&ctx, aEnd, r: 4, color: color)
        StepPainter.label(&ctx, "b", at: CGPoint(x: bEnd.x + 14, y: bEnd.y), color: StepPainter.accent)
        StepPainter.label(&ctx, "a", at: CGPoint(x: aEnd.x + 14, y: aEnd.y), color: color)
        if shape == "projection" || shape == "projection-pos" {
            let foot = CGPoint(x: aEnd.x, y: o.y)
            StepPainter.line(&ctx, aEnd, foot, color: StepPainter.warm, width: 1.8, dashed: true)
            StepPainter.line(&ctx, o, foot, color: StepPainter.warm, width: 5)
            StepPainter.label(&ctx, "投影", at: CGPoint(x: (o.x + foot.x) / 2, y: o.y + 22),
                              color: StepPainter.warm)
        }
    }

    static func paintCurve(_ ctx: inout GraphicsContext, c: CGPoint, u: CGFloat,
                           shape: String, color: Color) {
        StepPainter.axes(&ctx, c: c, u: u)
        let s = u * 0.16
        func pt(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: c.x + CGFloat(x) * s, y: c.y - CGFloat(y) * s)
        }
        var pts: [CGPoint] = []
        switch shape {
        case "decay":
            for i in 0...60 { let x = -2.2 + 4.4 * Double(i) / 60; pts.append(pt(x, pow(0.5, x) - 1)) }
        case "growth":
            for i in 0...60 { let x = -2.2 + 4.4 * Double(i) / 60; pts.append(pt(x, pow(1.7, x) - 1.4)) }
        case "flat":
            pts = [pt(-2.4, 0.6), pt(2.4, 0.6)]
        case "broken":
            for i in 0...30 { let x = -2.2 + 2.0 * Double(i) / 30; pts.append(pt(x, sin(x * 4))) }
            StepPainter.curve(&ctx, pts, color: color, width: 2.6)
            pts = []
            for i in 0...30 { let x = 0.2 + 2.0 * Double(i) / 30; pts.append(pt(x, -sin(x * 4))) }
        case "vertex-in", "vertex-out":
            for i in 0...60 { let x = 0.2 + 3.8 * Double(i) / 60; pts.append(pt(x - 1.6, (x - 1) * (x - 1) - 1)) }
            StepPainter.curve(&ctx, pts, color: color, width: 2.6)
            // 定义域 [2,4] 高亮段
            var seg: [CGPoint] = []
            for i in 0...30 { let x = 2.0 + 2.0 * Double(i) / 30; seg.append(pt(x - 1.6, (x - 1) * (x - 1) - 1)) }
            StepPainter.curve(&ctx, seg, color: StepPainter.mint, width: 4)
            StepPainter.dot(&ctx, pt(-0.6, -1), r: 5,
                            color: shape == "vertex-in" ? Color(red: 1, green: 0.45, blue: 0.45)
                                : StepPainter.ink.opacity(0.5))
            StepPainter.label(&ctx, shape == "vertex-in" ? "顶点不在定义域内！" : "最小值在左端点",
                              at: CGPoint(x: c.x, y: c.y + u * 0.44), color: color)
            return
        case "domain-ok", "domain-edge", "domain-wide":
            for i in 0...60 {
                let x = 1.05 + 2.6 * Double(i) / 60
                pts.append(pt(x - 2, log(x - 1) * 0.8))
            }
            StepPainter.curve(&ctx, pts, color: color, width: 2.6)
            let lo = shape == "domain-wide" ? -2.2 : -1.0
            let hi = shape == "domain-wide" ? 2.4 : 1.0
            StepPainter.line(&ctx, pt(lo, -2.1), pt(hi, -2.1), color: color, width: 5)
            StepPainter.label(&ctx, shape == "domain-ok" ? "定义域 1 < x ≤ 3 ✓" : "定义域范围不对",
                              at: CGPoint(x: c.x, y: c.y + u * 0.44), color: color)
            return
        case "odd":
            for i in 0...60 { let x = -1.7 + 3.4 * Double(i) / 60; pts.append(pt(x, (x * x * x + x) * 0.32)) }
        case "even":
            for i in 0...60 { let x = -2.2 + 4.4 * Double(i) / 60; pts.append(pt(x, x * x * 0.45 - 1.2)) }
        case "extremum", "inflection":
            for i in 0...60 {
                let x = -2.0 + 4.0 * Double(i) / 60
                let y = shape == "extremum" ? (x * x * x - 3 * x) * 0.4 : x * x * x * 0.28
                pts.append(pt(x, y))
            }
            StepPainter.curve(&ctx, pts, color: color, width: 2.6)
            StepPainter.label(&ctx, shape == "extremum" ? "导数变号：有极值" : "导数为零但不变号：无极值",
                              at: CGPoint(x: c.x, y: c.y + u * 0.44), color: color)
            return
        case "above-max", "below-max":
            for i in 0...60 { let x = -2.4 + 4.8 * Double(i) / 60; pts.append(pt(x, 1.3 - x * x * 0.32)) }
            StepPainter.curve(&ctx, pts, color: StepPainter.accent, width: 2.6)
            let ay = shape == "above-max" ? 1.55 : 0.55
            StepPainter.line(&ctx, pt(-2.4, ay), pt(2.4, ay), color: color, width: 3, dashed: true)
            StepPainter.label(&ctx, shape == "above-max" ? "a 压过最大值：恒成立" : "a 被峰值压破：不恒成立",
                              at: CGPoint(x: c.x, y: c.y + u * 0.44), color: color)
            return
        case "cross-zero", "no-cross":
            for i in 0...60 {
                let x = -2.2 + 4.4 * Double(i) / 60
                let y = shape == "cross-zero" ? x * 0.8 : x * x * 0.4 + 0.5
                pts.append(pt(x, y))
            }
        case "sine-ok", "sine-low", "shift-over", "shift-back":
            let amp = shape == "sine-low" ? 1.0 : 1.5
            let phase = shape == "shift-over" ? 1.4 : (shape == "shift-back" ? -0.8 : 0.8)
            for i in 0...80 {
                let x = -3.2 + 6.4 * Double(i) / 80
                pts.append(pt(x, amp * sin(x + phase)))
            }
            StepPainter.curve(&ctx, pts, color: color, width: 2.6)
            var target: [CGPoint] = []
            for i in 0...80 {
                let x = -3.2 + 6.4 * Double(i) / 80
                target.append(pt(x, 1.5 * sin(x + 0.8)))
            }
            StepPainter.curve(&ctx, target, color: StepPainter.ink.opacity(0.35), width: 1.8)
            StepPainter.label(&ctx, shape == "sine-ok" ? "与目标曲线重合 ✓" : "与目标曲线（灰）错开",
                              at: CGPoint(x: c.x, y: c.y + u * 0.44), color: color)
            return
        default:
            for i in 0...60 { let x = -2.4 + 4.8 * Double(i) / 60; pts.append(pt(x, sin(x) * 1.2)) }
        }
        StepPainter.curve(&ctx, pts, color: color, width: 2.6)
    }
}
