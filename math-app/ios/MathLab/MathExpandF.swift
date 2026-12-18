import SceneKit
import SwiftUI
import UIKit

// MARK: - 高频考点专属模型（48 个，逐个专属实体 + 参数动态层）
// 每个模型有自己的逐件建模实体（MathXAssets/Models/fx_*.obj，经
// MathHD.modelNode 真加载）与自己的参数、读数公式和分步讲解步骤；
// 拖动参数时动态层（动点/弦/切线/标记）实时重建，实体底座不重载。
// 分步讲解接口：steps 为有序步骤，详情页可逐步点亮（讲解层在此基础上扩充）。
// 降档明说：均衡档 60fps 封顶、MSAA 2x、阴影 1024；高清档 MSAA 4x、
// 阴影 2048，仍封顶 60fps 防发热；只加载当前模型，离屏释放缓存，
// 贴图运行时解码封顶 1024（资产文件本身为 4096，不缩水）。

struct ExpandModel: Identifiable {
    var id: String
    var category: String
    var title: String
    var subtitle: String
    var asset: String
    var formula: String
    var keywords: String
    var paramSpecs: [ParamSpec]
    var defaults: ModelParams
    var steps: [String]
}

private func espec(_ key: String, _ label: String,
                   _ lo: Double, _ hi: Double,
                   _ step: Double = 0.1) -> ParamSpec {
    ParamSpec(key: key, label: label, range: lo...hi, step: step)
}

private func emodel(_ id: String, _ category: String, _ title: String,
                    _ subtitle: String, _ asset: String, _ formula: String,
                    _ keywords: String, _ specs: [ParamSpec],
                    _ a: Double, _ b: Double, _ steps: [String]) -> ExpandModel {
    ExpandModel(id: id, category: category, title: title, subtitle: subtitle,
                asset: asset, formula: formula, keywords: keywords,
                paramSpecs: specs, defaults: ModelParams(a: a, b: b),
                steps: steps)
}

enum ExpandCatalog {
    static let categories = ["圆锥曲线", "导数", "函数", "立体几何", "三角·数列·向量·概率"]

    static let models: [ExpandModel] = [
        // MARK: 圆锥曲线 14
        emodel("fx-ellipse-moving", "圆锥曲线", "椭圆动点定义",
               "动点绕行 · 两焦半径之和恒为 2a", "fx_ellipse_moving_rig",
               "\\frac{x²}{a²} + \\frac{y²}{b²} = 1，|PF₁| + |PF₂| = 2a",
               "椭圆 动点 定义 焦点 焦半径",
               [espec("a", "a（半长轴）", 1.8, 3.6), espec("b", "动点角（度）", 0, 360, 1)],
               3, 50,
               ["拖动动点角，看 P 沿椭圆绕行，两条焦半径此消彼长。",
                "无论 P 在何处，|PF₁| + |PF₂| 恒等于 2a，这就是椭圆的定义。",
                "焦半径公式 |PF₁| = a + ex₀、|PF₂| = a − ex₀ 可由定义加坐标推出。"]),
        emodel("fx-hyperbola-moving", "圆锥曲线", "双曲线动点定义",
               "动点沿一支滑动 · 两焦半径之差恒为 2a", "fx_hyperbola_moving_rig",
               "\\frac{x²}{a²} − \\frac{y²}{b²} = 1，||PF₁| − |PF₂|| = 2a",
               "双曲线 动点 定义 焦点 渐近线",
               [espec("a", "a（半实轴）", 0.8, 2.2), espec("b", "动点参数 t", -1.1, 1.1, 0.05)],
               1.4, 0.5,
               ["拖动参数 t，P 沿右支滑动，逐渐贴近渐近线但永不相交。",
                "||PF₁| − |PF₂|| 恒等于 2a，绝对值决定左右两支。",
                "c 最大：c² = a² + b²，与椭圆 a 最大正好相反。"]),
        emodel("fx-parabola-moving", "圆锥曲线", "抛物线动点定义",
               "动点滑动 · 到焦点与到准线等距", "fx_parabola_moving_rig",
               "y² = 2px，|PF| = x₀ + \\frac{p}{2}",
               "抛物线 动点 焦点 准线 焦半径",
               [espec("a", "p（焦准距）", 0.6, 3), espec("b", "动点纵坐标 y₀", -3, 3)],
               2, 1.4,
               ["拖动 y₀，P 沿抛物线滑动，水平虚线是到准线的距离。",
                "|PF| 恒等于 P 到准线的距离，这就是抛物线的定义。",
                "焦半径 |PF| = x₀ + \\frac{p}{2}，过焦点弦长由此相加。"]),
        emodel("fx-chord-length", "圆锥曲线", "弦长公式",
               "直线截椭圆 · 联立消元求弦长", "fx_chord_length_rig",
               "|AB| = \\sqrt{1 + k²} · \\sqrt{(x₁ + x₂)² − 4x₁x₂}",
               "弦长 直线 椭圆 韦达定理 联立",
               [espec("a", "直线斜率 k", -2, 2), espec("b", "直线截距 m", -2.4, 2.4)],
               0.8, 0.4,
               ["设直线 y = kx + m 与椭圆联立，消 y 得关于 x 的二次方程。",
                "用韦达定理读出 x₁ + x₂ 与 x₁x₂，不必解出交点。",
                "弦长 |AB| = \\sqrt{1 + k²} · |x₁ − x₂|，斜率不存在时单独讨论。"]),
        emodel("fx-half-chord", "圆锥曲线", "半弦长与弦心距",
               "半径 · 半弦 · 弦心距构成直角三角形", "fx_half_chord_rig",
               "半弦长 = \\sqrt{r² − d²}，弦长 = 2\\sqrt{r² − d²}",
               "圆 半弦长 弦心距 弦长 切线",
               [espec("a", "半径 r", 1.2, 3.2), espec("b", "弦心距 d", 0, 3)],
               2.6, 1.2,
               ["圆心向弦作垂线，垂足是弦的中点（垂径定理）。",
                "半径、半弦、弦心距构成直角三角形，勾股求半弦。",
                "d < r 相交、d = r 相切、d > r 相离，先比 d 与 r 再算弦长。"]),
        emodel("fx-midchord", "圆锥曲线", "中点弦与点差法",
               "弦中点滑动 · 斜率由中点坐标决定", "fx_midchord_pointdiff_rig",
               "k = −\\frac{b²x₀}{a²y₀}（椭圆中点弦）",
               "中点弦 点差法 弦中点 斜率",
               [espec("a", "中点横坐标 x₀", -2.4, 2.4), espec("b", "中点纵坐标 y₀", -1.5, 1.5)],
               1.2, 0.8,
               ["设弦两端点 A、B 都在椭圆上，两式相减（点差法）。",
                "整理得弦斜率与中点坐标的关系 k = −\\frac{b²x₀}{a²y₀}。",
                "拖动中点看弦的方向随之转动；中点必须在椭圆内部才有弦。"]),
        emodel("fx-focal-chord", "圆锥曲线", "焦点弦",
               "过焦点的弦转动 · 通径最短", "fx_focal_chord_rig",
               "y² = 4x 焦点弦 |AB| = 4 + \\frac{4}{k²}，通径长 4",
               "焦点弦 通径 抛物线 焦半径",
               [espec("a", "弦斜率 k", 0.3, 3), espec("b", "p 的一半（焦距）", 0.6, 1.6)],
               1, 1,
               ["焦点弦两端焦半径相加：|AB| = x₁ + x₂ + p。",
                "联立用韦达定理求 x₁ + x₂，得到只含 k 的弦长。",
                "k 趋于无穷（弦垂直于轴）时弦最短，就是通径 2p。"]),
        emodel("fx-eccentricity", "圆锥曲线", "离心率变化",
               "e 从 0 到 1 · 椭圆由圆变扁", "fx_eccentricity_rig",
               "e = \\frac{c}{a}，b = a\\sqrt{1 − e²}",
               "离心率 椭圆 扁圆 焦点",
               [espec("a", "离心率 e", 0, 0.95, 0.01), espec("b", "动点角（度）", 0, 360, 1)],
               0.6, 50,
               ["拖动 e：e = 0 是圆，e 越接近 1 椭圆越扁，两焦点越靠向顶点。",
                "b 由 a 与 e 决定：b = a\\sqrt{1 − e²}，长轴不变时短轴缩短。",
                "求 e 的范围常转化为 a、b、c 的不等式，注意 0 < e < 1。"]),
        emodel("fx-line-conic", "圆锥曲线", "直线与圆锥曲线位置关系",
               "判别式定交点个数", "fx_line_conic_rig",
               "Δ > 0 相交两点，Δ = 0 相切，Δ < 0 相离",
               "直线 圆锥曲线 判别式 相切 相交",
               [espec("a", "直线斜率 k", -2, 2), espec("b", "直线截距 m", -3, 3)],
               0.6, 0.8,
               ["直线与椭圆联立消元，得到一元二次方程。",
                "判别式 Δ 的符号决定交点个数，Δ = 0 是相切的临界状态。",
                "拖动截距 m，看直线从相离到相切再到相交的临界位置。"]),
        emodel("fx-fixed-point", "圆锥曲线", "定点问题",
               "动直线转动 · 恒过同一定点", "fx_fixed_point_rig",
               "直线系 y = k(x − 1) + 2 恒过定点 (1, 2)",
               "定点 动直线 直线系 恒过",
               [espec("a", "动直线斜率 k", -2.5, 2.5), espec("b", "抛物线 p", 0.8, 3)],
               0.8, 2,
               ["拖动 k，动直线绕定点转动，定点始终不动。",
                "把方程整理成 k 的一次式，令 k 的系数与常数项同时为零求定点。",
                "定点常在曲线上或轴上，先猜后证：取两个特殊 k 求交点再验证。"]),
        emodel("fx-fixed-value", "圆锥曲线", "定值问题",
               "动点滑动 · 两斜率之积恒为定值", "fx_fixed_value_rig",
               "kPA · kPB = −\\frac{b²}{a²}（A、B 为长轴端点）",
               "定值 斜率积 动点 椭圆",
               [espec("a", "动点角（度）", 10, 350, 1), espec("b", "a（半长轴）", 2, 3.6)],
               60, 3,
               ["P 在椭圆上滑动，A、B 是长轴两端点，读数看两斜率之积。",
                "由 P 坐标满足椭圆方程，化简得积恒为 −\\frac{b²}{a²}。",
                "定值题套路：设而不求，韦达定理代入后参数恰好消去。"]),
        emodel("fx-conic-tangent", "圆锥曲线", "圆锥曲线切线",
               "切点滑动 · 切线方程随之转动", "fx_conic_tangent_rig",
               "切点 (x₀, y₀) 处切线 \\frac{x₀x}{a²} + \\frac{y₀y}{b²} = 1",
               "切线 切点 椭圆 判别式",
               [espec("a", "切点角（度）", 0, 360, 1), espec("b", "a（半长轴）", 2, 3.6)],
               55, 3,
               ["拖动切点角，切线贴着椭圆转动，始终只交于一点。",
                "切线方程把椭圆方程中的 x² 换成 x₀x、y² 换成 y₀y。",
                "过曲线外一点作切线：设切线方程，联立令 Δ = 0 求斜率。"]),
        emodel("fx-locus", "圆锥曲线", "轨迹动点",
               "动点满足距离条件 · 轨迹是椭圆", "fx_locus_moving_rig",
               "|PA| + |PB| = 6（|AB| = 4）时轨迹为椭圆",
               "轨迹 动点 定义法 直接法",
               [espec("a", "动点角（度）", 0, 360, 1), espec("b", "距离和的一半", 2.2, 3.6)],
               50, 3,
               ["动点 P 到两定点 A、B 的距离和为定值，轨迹是椭圆。",
                "拖动距离和：和越大椭圆越饱满，和等于 |AB| 时退化为线段。",
                "求轨迹先看定义法（椭圆/双曲线/抛物线），不行再用直接法设点列式。"]),
        emodel("fx-conic-area", "圆锥曲线", "面积最值",
               "弦与原点围成三角形 · 面积随斜率变化", "fx_conic_area_rig",
               "S = \\frac{1}{2} · |AB| · d（d 为原点到弦的距离）",
               "面积 最值 弦长 三角形 均值不等式",
               [espec("a", "弦斜率 k", 0.2, 2.5), espec("b", "弦截距 m", -2.2, 2.2)],
               0.9, 0.6,
               ["三角形面积拆成弦长乘以原点到弦的距离的一半。",
                "弦长与距离都用 k、m 表示，化成单变量函数求最值。",
                "常用换元加均值不等式，注意等号成立时 k 的取值范围。"]),

        // MARK: 导数 8
        emodel("fx-hidden-zero", "导数", "隐零点",
               "导函数零点求不出 · 设而不求整体代换", "fx_hidden_zero_rig",
               "f(x) = eˣ − x² + a，f′(x) = eˣ − 2x，零点 x₀ 满足 e^{x₀} = 2x₀",
               "隐零点 导数 设而不求 代换",
               [espec("a", "常数项 a", -2, 2), espec("b", "标记点横坐标", -1, 3)],
               0, 0.4,
               ["f′(x) = eˣ − 2x 的零点解不出具体值，先判断零点存在且唯一一段。",
                "设零点为 x₀，由 f′(x₀) = 0 得 e^{x₀} = 2x₀，整体代换回 f(x₀)。",
                "再用 x₀ 的范围（如 0 < x₀ < 1）放缩，得到最值的范围。"]),
        emodel("fx-tangent-scale", "导数", "切线放缩",
               "eˣ 在切线上方 · ln x 在切线下方", "fx_tangent_scale_rig",
               "eˣ ≥ x + 1，ln x ≤ x − 1（切点处取等）",
               "切线放缩 指数 对数 不等式",
               [espec("a", "切点横坐标 x₀", -1.5, 2), espec("b", "标记点横坐标", -1.5, 2.5)],
               0, 1.2,
               ["指数曲线是凸的，整条曲线在任一切线的上方。",
                "在 x = 0 处切线给出 eˣ ≥ x + 1，在 x = 1 处给出 ln x ≤ x − 1。",
                "放缩时先选切点让等号在题目需要的点成立，再逐项放缩。"]),
        emodel("fx-construct", "导数", "构造新函数",
               "把不等式移项 · 构造成一个函数求导", "fx_construct_function_rig",
               "证 eˣ > ax 时构造 g(x) = eˣ − ax 求导看最小值",
               "构造新函数 导数 不等式 移项",
               [espec("a", "系数 a", 0.2, 3), espec("b", "标记点横坐标", -1, 3)],
               1.2, 0.8,
               ["要证的不等式全部移到一边，构造成新函数 g(x)。",
                "求导找 g 的最小值点，最小值大于零则不等式成立。",
                "拖动 a 看曲线整体抬升或下压，临界是与 x 轴相切。"]),
        emodel("fx-extremum-shift", "导数", "极值点偏移",
               "两点函数值相等 · 中点偏离极值点", "fx_extremum_shift_rig",
               "f(x) = x·e^{−x}，x₁ ≠ x₂ 且 f(x₁) = f(x₂) 时 x₁ + x₂ > 2",
               "极值点偏移 双变量 对称构造",
               [espec("a", "左点横坐标 x₁", 0.15, 0.95, 0.01), espec("b", "标记点横坐标", 0, 3)],
               0.5, 1,
               ["水平线与曲线交于两点，极值点在 x = 1，两交点中点偏右。",
                "构造对称函数比较 f(2 − x₁) 与 f(x₁)，判断偏移方向。",
                "再用单调性把 f(x₂) 与 f(2 − x₁) 的大小翻译成 x₂ 与 2 − x₁ 的大小。"]),
        emodel("fx-deriv-zero-count", "导数", "导数与零点个数",
               "水平线上下移动 · 交点个数分段讨论", "fx_deriv_zero_count_rig",
               "f(x) = x³ − 3x + a，极大值与极小值定零点个数",
               "零点个数 导数 极值 水平线",
               [espec("a", "常数项 a", -3, 3), espec("b", "标记点横坐标", -2.5, 2.5)],
               0.6, 1,
               ["先求导找极大值点与极小值点，画出函数的大致图像。",
                "水平线 y = −a 与图像的交点个数就是零点个数。",
                "临界是水平线过极值点，此时出现重根，单独讨论。"]),
        emodel("fx-common-tangent", "导数", "公切线与切线条数",
               "切点滑动 · 过定点切线条数", "fx_common_tangent_rig",
               "曲线 y = ln x 在切点 (x₀, ln x₀) 处切线斜率 \\frac{1}{x₀}",
               "公切线 切线条数 切点",
               [espec("a", "切点横坐标 x₀", 0.3, 3), espec("b", "定点纵坐标", -2, 2)],
               1, 0,
               ["设切点 (x₀, ln x₀)，写出切线方程，再代入定点坐标。",
                "得到关于 x₀ 的方程，方程解的个数就是切线条数。",
                "拖动定点纵坐标，看切线从一条变两条的临界位置。"]),
        emodel("fx-param-monotone", "导数", "含参单调讨论",
               "参数变化 · 单调区间随之分裂合并", "fx_param_monotone_rig",
               "f(x) = x³ − ax，f′(x) = 3x² − a",
               "含参 单调 分类讨论 导数",
               [espec("a", "参数 a", -1, 4), espec("b", "标记点横坐标", -2.5, 2.5)],
               1.5, 0.7,
               ["f′(x) = 3x² − a：a ≤ 0 时恒正，函数在全体实数上递增。",
                "a > 0 时导数有两根，函数先增后减再增，减区间在两根之间。",
                "含参讨论先找临界值（导数根是否存在、在不在定义域内）。"]),
        emodel("fx-prove-ineq", "导数", "导数证不等式",
               "构造差函数 · 最小值大于零", "fx_prove_ineq_rig",
               "证 eˣ ≥ ax + b：构造 g(x) = eˣ − ax − b 看最小值",
               "导数 证明 不等式 构造",
               [espec("a", "系数 a", 0.2, 3), espec("b", "常数 b", -1, 2)],
               1, 0.5,
               ["把要证的不等式移项构造成差函数 g(x)。",
                "求导得最小值点 x = ln a，代回算 g 的最小值。",
                "最小值不小于零则不等式成立，等号条件单独说明。"]),

        // MARK: 函数 6
        emodel("fx-transform", "函数", "图像变换",
               "振幅与相位 · 平移伸缩实时联动", "fx_transform_rig",
               "y = A sin(x + φ)，平移量是 φ（先伸缩时要除以 ω）",
               "图像变换 平移 伸缩 相位 振幅",
               [espec("a", "振幅 A", 0.3, 2.4), espec("b", "相位 φ（弧度）", -3.14, 3.14, 0.01)],
               1.4, 0.6,
               ["A 决定振幅，图像上下拉伸；φ 决定左右平移。",
                "y = sin(x + φ) 是向左平移 φ（φ 为正时），符号别记反。",
                "先平移后伸缩与先伸缩后平移，平移量相差 ω 倍。"]),
        emodel("fx-zero-count", "函数", "零点个数",
               "图像与 x 轴交点 · 随参数增减", "fx_zero_count_rig",
               "f(x) = x³ − 3x + a，零点个数由极值符号决定",
               "零点 个数 图像 交点",
               [espec("a", "常数项 a", -3, 3), espec("b", "标记点横坐标", -2.5, 2.5)],
               0.8, 1,
               ["零点就是图像与 x 轴交点的横坐标，先画图像再数交点。",
                "拖动 a 让图像整体上下移动，交点个数在极值过轴时改变。",
                "含参零点题把参数分离，转化为水平线与图像交点问题。"]),
        emodel("fx-always-exists", "函数", "恒成立与能成立",
               "最值转化 · 恒成立看最小值，能成立看最大值", "fx_always_exists_rig",
               "f(x) = x² − 2x + a 在区间上恒正看最小值",
               "恒成立 能成立 存在性 最值",
               [espec("a", "常数项 a", -1, 3), espec("b", "区间右端点", 0.5, 4)],
               1.2, 3,
               ["恒成立：不等式对所有 x 成立，等价于最小值满足条件。",
                "能成立（存在性）：只要最大值满足条件即可。",
                "先分离参数，再把问题翻译成函数的最值问题。"]),
        emodel("fx-parity-symmetry", "函数", "奇偶性与对称性",
               "偶函数部分与奇函数部分叠加", "fx_parity_symmetry_rig",
               "f(x) = x² + ax，a = 0 时为偶函数",
               "奇偶性 对称性 偶函数 奇函数",
               [espec("a", "一次项系数 a", -2, 2), espec("b", "标记点横坐标", -3, 3)],
               0.6, 1.5,
               ["偶函数图像关于 y 轴对称，奇函数关于原点对称。",
                "拖动 a：a = 0 时图像左右对称，a 不为零时对称性被破坏。",
                "判断奇偶先看定义域是否关于原点对称，再比较 f(−x) 与 f(x)。"]),
        emodel("fx-piecewise-zero", "函数", "分段函数零点",
               "绝对值翻折 · 零点分段求解", "fx_piecewise_zero_rig",
               "f(x) = |x − a| − 1，零点为 x = a ± 1",
               "分段 绝对值 零点 翻折",
               [espec("a", "顶点横坐标 a", -2.5, 2.5), espec("b", "标记点横坐标", -3.5, 3.5)],
               0.5, 1.5,
               ["绝对值函数图像是 V 形，顶点在 (a, −1)。",
                "零点在顶点两侧各一个：x = a − 1 与 x = a + 1。",
                "分段函数零点要逐段求解，并检验解是否落在该段范围内。"]),
        emodel("fx-hook-extremum", "函数", "对勾函数极值",
               "x + a/x 型 · 均值不等式取等点", "fx_hook_extremum_rig",
               "f(x) = x + \\frac{a}{x}（x > 0），最小值 2\\sqrt{a}",
               "对勾函数 均值不等式 极值",
               [espec("a", "系数 a", 0.3, 4), espec("b", "标记点横坐标", 0.3, 3.5)],
               1.5, 1.2,
               ["x 与 a/x 一增一减，图像在 x = √a 处取得最小值。",
                "均值不等式 x + a/x ≥ 2√a，等号在 x = √a 时成立。",
                "用均值不等式前先查一正、二定、三相等，缺一不可。"]),

        // MARK: 立体几何 12
        emodel("fx-circ-corner", "立体几何", "墙角型外接球",
               "三侧棱两两垂直 · 补成长方体", "fx_circ_corner_rig",
               "2R = \\sqrt{a² + b² + c²}（长方体体对角线）",
               "外接球 墙角 补形 长方体 三棱锥",
               [espec("a", "棱长 a", 1.2, 3.6), espec("b", "棱长 b", 1.2, 3.6)],
               2.6, 2.2,
               ["三条侧棱两两垂直的三棱锥，补成长方体后顶点都在球面上。",
                "外接球直径就是长方体的体对角线，勾股两次求出。",
                "认类型先看垂直关系：墙角型、对棱相等型都可补形。"]),
        emodel("fx-circ-prism", "立体几何", "直三棱柱外接球",
               "球心在上下底面外心连线中点", "fx_circ_prism_rig",
               "R² = r底² + (\\frac{h}{2})²",
               "外接球 直三棱柱 球心 外心",
               [espec("a", "底面外接圆半径", 0.8, 2.6), espec("b", "柱高 h", 1, 4)],
               1.6, 2.4,
               ["球心到上下底面各顶点等距，必在两底面外心连线的中点。",
                "球半径、底面外接圆半径、半柱高构成直角三角形。",
                "底面外接圆半径用正弦定理：边长除以对角正弦的一半。"]),
        emodel("fx-circ-pyramid", "立体几何", "正棱锥外接球",
               "球心在高线上 · 列方程求半径", "fx_circ_pyramid_rig",
               "R² = r底² + (h − R)²，解出 R",
               "外接球 正棱锥 球心 高线",
               [espec("a", "底面外接圆半径", 0.8, 2.8), espec("b", "锥高 h", 1.2, 4)],
               1.8, 2.6,
               ["正棱锥外接球球心在高线上，设球心到顶点距离为 R。",
                "球心到底面顶点距离也是 R，勾股列方程 R² = r² + (h − R)²。",
                "拖动高 h 看球心位置移动，h 较小时球心可能在锥外。"]),
        emodel("fx-circ-cone", "立体几何", "圆锥外接球",
               "轴截面化成三角形外接圆", "fx_circ_cone_rig",
               "轴截面等腰三角形的外接圆半径即球半径",
               "外接球 圆锥 轴截面",
               [espec("a", "底面半径 r", 0.8, 2.6), espec("b", "锥高 h", 1.2, 4.2)],
               1.7, 2.8,
               ["圆锥外接球球心在轴线上，问题化到轴截面里。",
                "轴截面是等腰三角形，它的外接圆半径就是球半径。",
                "用正弦定理或勾股方程求半径，注意球心可能在底面下方。"]),
        emodel("fx-insc-cone", "立体几何", "圆锥内切球",
               "轴截面内切圆 · 切点在母线上", "fx_insc_cone_rig",
               "内切球半径由轴截面三角形内切圆半径给出",
               "内切球 圆锥 轴截面 切点",
               [espec("a", "底面半径 r", 0.8, 2.6), espec("b", "锥高 h", 1.2, 4.2)],
               1.7, 2.8,
               ["内切球与底面和侧面都相切，球心在轴线上。",
                "轴截面里内切圆与两腰和底边相切，半径用面积法求。",
                "等体积法同样适用：体积等于内切球半径乘表面积的三分之一。"]),
        emodel("fx-insc-pyramid", "立体几何", "正棱锥内切球",
               "等体积法求半径", "fx_insc_pyramid_rig",
               "r = \\frac{3V}{S表}（等体积法）",
               "内切球 正棱锥 等体积",
               [espec("a", "底边长", 1.6, 4), espec("b", "锥高 h", 1.2, 4)],
               3, 2.6,
               ["连球心与各顶点，把棱锥分割成若干小棱锥。",
                "总体积等于各小棱锥体积之和，提出 r 得 r = 3V/S表。",
                "等体积法适用于一切有内切球的多面体，先算体积与表面积。"]),
        emodel("fx-tet-corner", "立体几何", "墙角三棱锥",
               "三侧棱两两垂直 · 体积与外接球", "fx_tet_corner_rig",
               "V = \\frac{1}{6}abc（a、b、c 为三条互相垂直的棱）",
               "三棱锥 墙角 体积 垂直",
               [espec("a", "棱长 a", 1.2, 3.8), espec("b", "棱长 b", 1.2, 3.8)],
               2.8, 2.4,
               ["以互相垂直的两棱所在面为底面，第三棱就是高。",
                "体积是长方体体积的六分之一：V = abc/6。",
                "隐藏棱画虚线，顶点字母齐全，先认清哪三条棱互相垂直。"]),
        emodel("fx-tet-opposite", "立体几何", "对棱相等三棱锥",
               "补成长方体 · 对棱是面对角线", "fx_tet_opposite_rig",
               "三组对棱分别相等时可补成长方体求外接球",
               "三棱锥 对棱相等 补形 外接球",
               [espec("a", "长方体长", 1.6, 4), espec("b", "长方体宽", 1.4, 3.6)],
               3, 2.4,
               ["对棱相等的三棱锥，六条棱是长方体六个面的对角线。",
                "补成长方体后，外接球就是长方体的外接球。",
                "由三组对棱长反解长方体三边，再用体对角线求球半径。"]),
        emodel("fx-line-plane-angle", "立体几何", "线面角",
               "斜线与射影的夹角 · 投影法", "fx_line_plane_angle_rig",
               "sinθ = \\frac{|AP·n|}{|AP|·|n|}（n 为平面法向量）",
               "线面角 投影 法向量 数量积",
               [espec("a", "柱高 h", 1, 4), espec("b", "底边长", 1.6, 4)],
               2.4, 3,
               ["线面角是斜线与它在平面内射影所成的锐角。",
                "建系后用法向量：线面角的正弦等于方向向量与法向量夹角余弦的绝对值。",
                "法向量设 n = (x, y, z)，由 n·a = 0、n·b = 0 列方程组解出。"]),
        emodel("fx-dihedral", "立体几何", "二面角",
               "法向量夹角与二面角互补或相等", "fx_dihedral_rig",
               "cosθ = ±\\frac{n₁·n₂}{|n₁||n₂|}，符号结合图形判断",
               "二面角 法向量 平面角",
               [espec("a", "柱高 h", 1, 4), espec("b", "底边长", 1.6, 4)],
               2.4, 3,
               ["二面角的平面角：在棱上取点，向两面作棱的垂线。",
                "建系用法向量求夹角余弦，再结合图形判断锐钝定符号。",
                "几何法与建系法对照：先找棱的垂线，再算平面角。"]),
        emodel("fx-point-plane-dist", "立体几何", "点到平面距离",
               "投影法 · 向量在法向上的投影长", "fx_point_plane_dist_rig",
               "d = \\frac{|AP·n|}{|n|}（A 为平面内一点）",
               "点面距离 投影 法向量",
               [espec("a", "柱高 h", 1, 4), espec("b", "底边长", 1.6, 4)],
               2.4, 3,
               ["点到平面的距离是垂线段长，等于向量 AP 在法向上的投影长。",
                "先求平面法向量 n，再算 |AP·n| 除以 |n|。",
                "等体积法也可求距离：体积除以底面积的三分之一。"]),
        emodel("fx-skew-dist", "立体几何", "异面直线距离",
               "转化成点到平面距离", "fx_skew_dist_rig",
               "异面直线距离 = 一条直线上点到过另一条直线且与之平行的平面距离",
               "异面直线 距离 转化 公垂线",
               [espec("a", "柱高 h", 1, 4), espec("b", "底边长", 1.6, 4)],
               2.4, 3,
               ["异面直线距离是公垂线段长，直接找公垂线较难。",
                "过一条直线作平面平行于另一条，转化成点到平面距离。",
                "异面直线夹角：平移一条使之相交，取锐角或直角。"]),

        // MARK: 三角·数列·向量·概率 8
        emodel("fx-sine-five", "三角·数列·向量·概率", "正弦型五点法",
               "单位圆旋转生成正弦曲线", "fx_sine_five_points_rig",
               "y = A sin(ωx + φ)，周期 T = \\frac{2π}{ω}",
               "五点法 正弦型 单位圆 周期",
               [espec("a", "振幅 A", 0.4, 2.4), espec("b", "角 α（度）", 0, 360, 1)],
               1.5, 60,
               ["单位圆上点逆时针旋转，纵坐标描出正弦曲线。",
                "五点法取最高、最低与三个零点，快速画出一个周期。",
                "弧度用 π 的倍数表示特殊角，如 60° 即 \\frac{π}{3}。"]),
        emodel("fx-triangle-solve", "三角·数列·向量·概率", "解三角形",
               "边角互化 · 余弦定理与面积", "fx_triangle_solve_rig",
               "c² = a² + b² − 2ab cos C，S = \\frac{1}{2}ab sin C",
               "解三角形 余弦定理 正弦定理 面积",
               [espec("a", "边 a", 1.5, 4.5), espec("b", "夹角 C（度）", 15, 150, 1)],
               3.2, 60,
               ["已知两边与夹角，用余弦定理求第三边。",
                "面积用两边乘夹角正弦的一半，边角互化统一成边或角。",
                "解的个数讨论：已知两边一对角时可能两解、一解或无解。"]),
        emodel("fx-seq-arith", "三角·数列·向量·概率", "等差数列求和",
               "柱状条配对 · 梯形面积即求和公式", "fx_seq_arith_rig",
               "Sₙ = \\frac{n(a₁ + aₙ)}{2}",
               "等差数列 求和 通项",
               [espec("a", "首项 a₁", 0.2, 2), espec("b", "公差 d", -0.3, 0.8, 0.05)],
               0.8, 0.35,
               ["柱状条高度是各项，首尾配对每对和相等。",
                "求和公式就是梯形面积：项数乘首末平均。",
                "通项 aₙ = a₁ + (n − 1)d，注意下标从 1 开始。"]),
        emodel("fx-seq-geo", "三角·数列·向量·概率", "等比数列求和",
               "柱状条指数增长 · 错位相减", "fx_seq_geo_rig",
               "Sₙ = \\frac{a₁(1 − qⁿ)}{1 − q}（q ≠ 1）",
               "等比数列 求和 公比 错位相减",
               [espec("a", "首项 a₁", 0.2, 1.5), espec("b", "公比 q", 0.6, 1.8, 0.05)],
               0.5, 1.35,
               ["公比大于 1 时各项指数增长，柱状条迅速变高。",
                "求和用错位相减：Sₙ 减 qSₙ，中间项全部消去。",
                "公比等于 1 时单独讨论，此时 Sₙ = na₁。"]),
        emodel("fx-vec-projection", "三角·数列·向量·概率", "向量投影与数量积",
               "投影长带符号 · 夹角决定正负", "fx_vec_projection_rig",
               "a·b = |a||b|cosθ，投影长 = \\frac{a·b}{|b|}",
               "向量 投影 数量积 夹角",
               [espec("a", "|a| 模长", 1, 3.6), espec("b", "夹角 θ（度）", 0, 180, 1)],
               2.6, 50,
               ["a 在 b 方向上的投影长等于 |a|cosθ，钝角时为负。",
                "数量积坐标式：a·b = x₁x₂ + y₁y₂（空间再加 z₁z₂）。",
                "垂直判定 a·b = 0；投影是数量，投影向量还要乘单位向量。"]),
        emodel("fx-vec-equal-sum", "三角·数列·向量·概率", "等和线",
               "系数和为定值 · 点在平行直线上", "fx_vec_equal_sum_rig",
               "OP = x·OA + y·OB，x + y = k 时 P 在等和线上",
               "等和线 向量 系数和 共线",
               [espec("a", "系数和 k", 0.4, 2), espec("b", "系数 x", -0.5, 1.5, 0.05)],
               1.2, 0.6,
               ["x + y = 1 时 P 在直线 AB 上，这是三点共线的系数条件。",
                "x + y = k 时 P 在与 AB 平行的等和线上，k 越大线越远。",
                "求系数和范围：画等和线，看它与区域相切或过顶点的位置。"]),
        emodel("fx-prob-binomial", "三角·数列·向量·概率", "二项分布",
               "成功概率变化 · 分布柱状图移动", "fx_prob_binomial_rig",
               "X ~ B(10, p)，E(X) = 10p，D(X) = 10p(1 − p)",
               "二项分布 期望 方差 独立重复",
               [espec("a", "成功概率 p", 0.1, 0.9, 0.01), espec("b", "试验次数 n", 4, 16, 1)],
               0.5, 10,
               ["独立重复试验每次成功概率 p，成功次数服从二项分布。",
                "拖动 p，分布柱状图的峰随期望 np 左右移动。",
                "期望 E(X) = np，方差 D(X) = np(1 − p)，别与超几何混淆。"]),
        emodel("fx-prob-normal", "三角·数列·向量·概率", "正态分布面积",
               "μ 定位置 · σ 定胖瘦 · 面积即概率", "fx_prob_normal_rig",
               "X ~ N(μ, σ²)，P(μ − σ < X < μ + σ) ≈ 0.6827",
               "正态分布 标准差 面积 概率",
               [espec("a", "μ（均值）", -1.5, 1.5), espec("b", "σ（标准差）", 0.4, 2)],
               0, 1,
               ["曲线关于 x = μ 对称，μ 决定位置，σ 决定胖瘦。",
                "概率是曲线下方面积，总面积为 1，对称性是计算捷径。",
                "一倍、两倍、三倍 σ 的概率约 0.6827、0.9545、0.9973。"]),
    ]

    static func search(_ query: String) -> [ExpandModel] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty { return models }
        return models.filter {
            $0.title.lowercased().contains(q) || $0.subtitle.contains(q)
                || $0.keywords.contains(q) || $0.category.contains(q)
        }
    }
}

// MARK: - 动态层搭建（动点/弦/切线随参数实时重建）

enum ExpandScene {
    private static func lab(_ text: String, _ p: Vec3,
                            _ hex: UInt32 = Math3D.whiteHex) -> SCNNode {
        LabelKit.label(text, at: p, hex: hex)
    }

    private static func curvePts(_ n: Int = 140,
                                 _ f: (Double) -> Vec3?) -> [Vec3] {
        (0...n).compactMap { f(Double($0) / Double(n)) }
    }

    private static func ellipsePts(a: Double, b: Double) -> [Vec3] {
        curvePts(160) { t in
            let ang = t * 2 * Double.pi
            return Vec3(a * cos(ang), b * sin(ang), 0)
        }
    }

    private static func funcPts(_ f: (Double) -> Double,
                                from: Double = -3.4, to: Double = 3.4,
                                cap: Double = 3.4) -> [Vec3] {
        curvePts(160) { t in
            let x = from + (to - from) * t
            let y = f(x)
            return (y.isFinite && abs(y) <= cap) ? Vec3(x, y, 0) : nil
        }
    }

    /// 椭圆与直线 y=kx+m 的交点（无交点返回 nil）
    private static func ellipseLine(a: Double, b: Double, k: Double,
                                    m: Double) -> (Vec3, Vec3, Double)? {
        let coef = b * b + a * a * k * k
        let lin = 2 * a * a * k * m
        let con = a * a * (m * m - b * b)
        let disc = lin * lin - 4 * coef * con
        guard disc > 0 else { return nil }
        let sq = sqrt(disc)
        let x1 = (-lin - sq) / (2 * coef)
        let x2 = (-lin + sq) / (2 * coef)
        return (Vec3(x1, k * x1 + m, 0), Vec3(x2, k * x2 + m, 0), disc)
    }

    static func build(model: ExpandModel, params p: ModelParams) -> SCNNode {
        let root = SCNNode()
        root.addChildNode(NodeKit.axes(extent: 4.0, grid: false))
        let a = p.a
        let b = p.b
        switch model.id {
        case "fx-ellipse-moving", "fx-eccentricity", "fx-locus":
            let semiA = model.id == "fx-locus" ? max(b, 2.2) : (model.id == "fx-eccentricity" ? 3.0 : a)
            let e = model.id == "fx-eccentricity" ? min(max(a, 0), 0.95) : 0.6
            let semiB = semiA * sqrt(max(1 - e * e, 0.02))
            let c = semiA * e
            let ang = (model.id == "fx-ellipse-moving" ? b : (model.id == "fx-eccentricity" ? b : a)) * Double.pi / 180
            let pt = Vec3(semiA * cos(ang), semiB * sin(ang), 0)
            root.addChildNode(NodeKit.polyline(ellipsePts(a: semiA, b: semiB),
                                               radius: 0.05, hex: Math3D.cyanHex))
            for (f, name) in [(Vec3(-c, 0, 0), "F₁"), (Vec3(c, 0, 0), "F₂")] {
                root.addChildNode(NodeKit.sphere(at: f, radius: 0.13, hex: Math3D.amberHex))
                root.addChildNode(lab(name, f + Vec3(0, -0.45, 0), Math3D.amberHex))
                root.addChildNode(NodeKit.tube(from: f, to: pt, radius: 0.035,
                                                hex: Math3D.amberHex))
            }
            root.addChildNode(NodeKit.sphere(at: pt, radius: 0.17, hex: Math3D.roseHex))
            root.addChildNode(lab("P", pt + Vec3(0.35, 0.35, 0), Math3D.roseHex))
        case "fx-hyperbola-moving", "fx-line-conic":
            let semiA = model.id == "fx-line-conic" ? 1.6 : a
            let semiB = 1.5
            for sign in [1.0, -1.0] {
                let pts = curvePts(100) { t in
                    let u = -1.05 + 2.1 * t
                    return Vec3(sign * semiA * cosh(u), semiB * sinh(u), 0)
                }
                root.addChildNode(NodeKit.polyline(pts, radius: 0.05, hex: Math3D.cyanHex))
            }
            for s in [1.0, -1.0] {
                root.addChildNode(NodeKit.tube(
                    from: Vec3(-3.6, s * semiB / semiA * -3.6, 0),
                    to: Vec3(3.6, s * semiB / semiA * 3.6, 0),
                    radius: 0.02, hex: Math3D.slateHex, dashed: true))
            }
            let c = sqrt(semiA * semiA + semiB * semiB)
            if model.id == "fx-hyperbola-moving" {
                let pt = Vec3(semiA * cosh(b), semiB * sinh(b), 0)
                for (f, name) in [(Vec3(-c, 0, 0), "F₁"), (Vec3(c, 0, 0), "F₂")] {
                    root.addChildNode(NodeKit.sphere(at: f, radius: 0.13, hex: Math3D.amberHex))
                    root.addChildNode(lab(name, f + Vec3(0, -0.45, 0), Math3D.amberHex))
                    root.addChildNode(NodeKit.tube(from: f, to: pt, radius: 0.035,
                                                    hex: Math3D.amberHex))
                }
                root.addChildNode(NodeKit.sphere(at: pt, radius: 0.17, hex: Math3D.roseHex))
                root.addChildNode(lab("P", pt + Vec3(0.35, 0.35, 0), Math3D.roseHex))
            } else {
                // 直线与椭圆位置关系：椭圆 + 动直线
                root.addChildNode(NodeKit.polyline(ellipsePts(a: 3, b: 1.8),
                                                   radius: 0.05, hex: Math3D.violetHex))
                root.addChildNode(NodeKit.tube(from: Vec3(-3.8, a * -3.8 + b, 0),
                                                to: Vec3(3.8, a * 3.8 + b, 0),
                                                radius: 0.045, hex: Math3D.amberHex))
                if let (p1, p2, _) = ellipseLine(a: 3, b: 1.8, k: a, m: b) {
                    for (pt, name) in [(p1, "A"), (p2, "B")] {
                        root.addChildNode(NodeKit.sphere(at: pt, radius: 0.14, hex: Math3D.roseHex))
                        root.addChildNode(lab(name, pt + Vec3(0.3, 0.35, 0), Math3D.roseHex))
                    }
                }
            }
        case "fx-parabola-moving", "fx-focal-chord", "fx-fixed-point":
            let pv = model.id == "fx-parabola-moving" ? a : (model.id == "fx-fixed-point" ? b : 2 * b)
            let pts = curvePts(140) { t in
                let y = -3.2 + 6.4 * t
                return Vec3(y * y / (2 * pv) - 1.4, y, 0)
            }
            root.addChildNode(NodeKit.polyline(pts, radius: 0.05, hex: Math3D.cyanHex))
            let focus = Vec3(-1.4 + pv / 2, 0, 0)
            root.addChildNode(NodeKit.sphere(at: focus, radius: 0.13, hex: Math3D.amberHex))
            root.addChildNode(lab("F", focus + Vec3(0.1, -0.45, 0), Math3D.amberHex))
            root.addChildNode(NodeKit.tube(from: Vec3(-1.4 - pv / 2, -3.2, 0),
                                            to: Vec3(-1.4 - pv / 2, 3.2, 0),
                                            radius: 0.025, hex: Math3D.slateHex, dashed: true))
            root.addChildNode(lab("准线", Vec3(-1.4 - pv / 2, 3.45, 0), Math3D.slateHex))
            if model.id == "fx-parabola-moving" {
                let pt = Vec3(b * b / (2 * pv) - 1.4, b, 0)
                root.addChildNode(NodeKit.tube(from: focus, to: pt, radius: 0.04,
                                                hex: Math3D.amberHex))
                root.addChildNode(NodeKit.tube(from: pt, to: Vec3(-1.4 - pv / 2, b, 0),
                                                radius: 0.04, hex: Math3D.mintHex, dashed: true))
                root.addChildNode(NodeKit.sphere(at: pt, radius: 0.17, hex: Math3D.roseHex))
                root.addChildNode(lab("P", pt + Vec3(0.35, 0.3, 0), Math3D.roseHex))
            } else if model.id == "fx-focal-chord" {
                let k = max(a, 0.3)
                // 直线过焦点，方向向量 (1, k)，与抛物线交点数值求解
                var hits: [Vec3] = []
                var prevT = -6.0
                func gap(_ t: Double) -> Double {
                    let x = focus.x + t
                    let y = k * t
                    return y * y - 2 * pv * (x + 1.4)
                }
                var prevG = gap(prevT)
                for i in 1...240 {
                    let t = -6 + 12 * Double(i) / 240
                    let g = gap(t)
                    if prevG * g < 0 {
                        let tt = prevT + (t - prevT) * prevG / (prevG - g)
                        hits.append(Vec3(focus.x + tt, k * tt, 0))
                    }
                    prevT = t
                    prevG = g
                }
                if hits.count >= 2 {
                    root.addChildNode(NodeKit.tube(from: hits[0], to: hits[1],
                                                    radius: 0.06, hex: Math3D.roseHex))
                    for (pt, name) in [(hits[0], "A"), (hits[1], "B")] {
                        root.addChildNode(NodeKit.sphere(at: pt, radius: 0.14, hex: Math3D.roseHex))
                        root.addChildNode(lab(name, pt + Vec3(0.3, 0.3, 0), Math3D.roseHex))
                    }
                }
            } else {
                let fixed = Vec3(-0.4, 2, 0)
                root.addChildNode(NodeKit.tube(from: Vec3(-3.8, a * (-3.8 - fixed.x) + fixed.y, 0),
                                                to: Vec3(3.8, a * (3.8 - fixed.x) + fixed.y, 0),
                                                radius: 0.045, hex: Math3D.amberHex))
                root.addChildNode(NodeKit.sphere(at: fixed, radius: 0.17, hex: Math3D.roseHex))
                root.addChildNode(lab("定点 (1, 2)", fixed + Vec3(0.9, 0.35, 0), Math3D.roseHex))
            }
        case "fx-chord-length", "fx-conic-area":
            root.addChildNode(NodeKit.polyline(ellipsePts(a: 3, b: 1.8),
                                               radius: 0.05, hex: Math3D.cyanHex))
            root.addChildNode(NodeKit.tube(from: Vec3(-3.8, a * -3.8 + b, 0),
                                            to: Vec3(3.8, a * 3.8 + b, 0),
                                            radius: 0.03, hex: Math3D.slateHex, dashed: true))
            if let (p1, p2, _) = ellipseLine(a: 3, b: 1.8, k: a, m: b) {
                root.addChildNode(NodeKit.tube(from: p1, to: p2, radius: 0.065,
                                                hex: Math3D.roseHex))
                for (pt, name) in [(p1, "A"), (p2, "B")] {
                    root.addChildNode(NodeKit.sphere(at: pt, radius: 0.14, hex: Math3D.roseHex))
                    root.addChildNode(lab(name, pt + Vec3(0.3, 0.35, 0), Math3D.roseHex))
                }
                if model.id == "fx-conic-area" {
                    root.addChildNode(NodeKit.face([Vec3(0, 0, 0), p1, p2],
                                                    hex: Math3D.amberHex, alpha: 0.3))
                    root.addChildNode(NodeKit.sphere(at: Vec3(0, 0, 0), radius: 0.13,
                                                      hex: Math3D.amberHex))
                    root.addChildNode(lab("O", Vec3(-0.35, -0.4, 0), Math3D.amberHex))
                }
            } else {
                root.addChildNode(lab("直线与椭圆无交点", Vec3(0, 2.6, 0), Math3D.roseHex))
            }
        case "fx-half-chord":
            let r = a
            let d = min(b, r * 0.98)
            root.addChildNode(NodeKit.polyline(ellipsePts(a: r, b: r),
                                               radius: 0.05, hex: Math3D.cyanHex))
            let half = sqrt(max(r * r - d * d, 0))
            let p1 = Vec3(-half, d, 0)
            let p2 = Vec3(half, d, 0)
            root.addChildNode(NodeKit.tube(from: p1, to: p2, radius: 0.06, hex: Math3D.roseHex))
            root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0), to: Vec3(0, d, 0),
                                            radius: 0.04, hex: Math3D.amberHex, dashed: true))
            root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0), to: p2,
                                            radius: 0.04, hex: Math3D.mintHex))
            for (pt, name) in [(p1, "A"), (p2, "B"), (Vec3(0, d, 0), "M"), (Vec3(0, 0, 0), "O")] {
                root.addChildNode(NodeKit.sphere(at: pt, radius: 0.13, hex: Math3D.roseHex))
                root.addChildNode(lab(name, pt + Vec3(0.3, 0.3, 0), Math3D.roseHex))
            }
            root.addChildNode(lab("r", Vec3(half / 2, d / 2 - 0.35, 0), Math3D.mintHex))
            root.addChildNode(lab("d", Vec3(0.35, d / 2, 0), Math3D.amberHex))
        case "fx-midchord":
            root.addChildNode(NodeKit.polyline(ellipsePts(a: 3, b: 1.8),
                                               radius: 0.05, hex: Math3D.cyanHex))
            var x0 = a
            var y0 = abs(b) < 0.15 ? (b < 0 ? -0.15 : 0.15) : b
            let norm = (x0 / 3) * (x0 / 3) + (y0 / 1.8) * (y0 / 1.8)
            if norm > 0.85 {
                let s = sqrt(0.85 / norm)
                x0 *= s
                y0 *= s
            }
            let k = -1.8 * 1.8 * x0 / (9 * y0)
            let m = y0 - k * x0
            if let (p1, p2, _) = ellipseLine(a: 3, b: 1.8, k: k, m: m) {
                root.addChildNode(NodeKit.tube(from: p1, to: p2, radius: 0.06,
                                                hex: Math3D.roseHex))
                for (pt, name) in [(p1, "A"), (p2, "B")] {
                    root.addChildNode(NodeKit.sphere(at: pt, radius: 0.14, hex: Math3D.roseHex))
                    root.addChildNode(lab(name, pt + Vec3(0.3, 0.35, 0), Math3D.roseHex))
                }
            }
            let mid = Vec3(x0, y0, 0)
            root.addChildNode(NodeKit.sphere(at: mid, radius: 0.17, hex: Math3D.amberHex))
            root.addChildNode(lab("M 中点", mid + Vec3(0.7, 0.3, 0), Math3D.amberHex))
            root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0), to: mid,
                                            radius: 0.03, hex: Math3D.slateHex, dashed: true))
        case "fx-fixed-value", "fx-conic-tangent":
            let semiA = b
            let semiB = semiA * 0.6
            root.addChildNode(NodeKit.polyline(ellipsePts(a: semiA, b: semiB),
                                               radius: 0.05, hex: Math3D.cyanHex))
            let ang = a * Double.pi / 180
            let pt = Vec3(semiA * cos(ang), semiB * sin(ang), 0)
            root.addChildNode(NodeKit.sphere(at: pt, radius: 0.17, hex: Math3D.roseHex))
            root.addChildNode(lab("P", pt + Vec3(0.35, 0.35, 0), Math3D.roseHex))
            if model.id == "fx-fixed-value" {
                for (v, name) in [(Vec3(-semiA, 0, 0), "A"), (Vec3(semiA, 0, 0), "B")] {
                    root.addChildNode(NodeKit.sphere(at: v, radius: 0.14, hex: Math3D.amberHex))
                    root.addChildNode(lab(name, v + Vec3(0, -0.5, 0), Math3D.amberHex))
                    root.addChildNode(NodeKit.tube(from: v, to: pt, radius: 0.04,
                                                    hex: Math3D.amberHex))
                }
            } else {
                // 切线方向：(-a sinθ, b cosθ)
                let dir = Vec3(-semiA * sin(ang), semiB * cos(ang), 0).normalized
                root.addChildNode(NodeKit.tube(from: pt - dir * 2.4, to: pt + dir * 2.4,
                                                radius: 0.05, hex: Math3D.amberHex))
                root.addChildNode(lab("切线", pt + dir * 2.4 + Vec3(0.3, 0.3, 0),
                                       Math3D.amberHex))
            }
        default:
            buildOther(model: model, a: a, b: b, root: root)
        }
        return root
    }

    private static func buildOther(model: ExpandModel, a: Double, b: Double,
                                   root: SCNNode) {
        func addCurve(_ f: (Double) -> Double, hex: UInt32 = Math3D.cyanHex,
                      from: Double = -3.4, to: Double = 3.4) {
            root.addChildNode(NodeKit.polyline(funcPts(f, from: from, to: to),
                                               radius: 0.05, hex: hex))
        }
        func mark(_ x: Double, _ y: Double, _ name: String,
                  hex: UInt32 = Math3D.roseHex) {
            let pt = Vec3(x, y, 0)
            root.addChildNode(NodeKit.sphere(at: pt, radius: 0.15, hex: hex))
            root.addChildNode(lab(name, pt + Vec3(0.35, 0.35, 0), hex))
        }
        func tangentLine(x0: Double, y0: Double, slope: Double) {
            let dx = 1.7 / sqrt(1 + slope * slope)
            root.addChildNode(NodeKit.tube(
                from: Vec3(x0 - dx, y0 - slope * dx, 0),
                to: Vec3(x0 + dx, y0 + slope * dx, 0),
                radius: 0.045, hex: Math3D.amberHex))
        }
        switch model.id {
        case "fx-hidden-zero":
            addCurve { exp($0) - $0 * $0 + a }
            addCurve({ exp($0) - 2 * $0 }, hex: Math3D.violetHex)
            mark(b, exp(b) - b * b + a, "P")
            root.addChildNode(lab("f(x)", Vec3(2.6, 2.9, 0), Math3D.cyanHex))
            root.addChildNode(lab("f′(x)", Vec3(2.6, 1.9, 0), Math3D.violetHex))
        case "fx-tangent-scale":
            addCurve { exp($0) - 1 }
            addCurve({ $0 }, hex: Math3D.amberHex)
            tangentLine(x0: a, y0: exp(a) - 1, slope: exp(a))
            mark(a, exp(a) - 1, "切点")
            mark(b, exp(b) - 1, "P", hex: Math3D.mintHex)
        case "fx-construct", "fx-prove-ineq":
            let bb = model.id == "fx-prove-ineq" ? b : 0.0
            addCurve { exp($0) - a * $0 - bb }
            root.addChildNode(NodeKit.tube(from: Vec3(-3.6, 0, 0), to: Vec3(3.6, 0, 0),
                                            radius: 0.025, hex: Math3D.slateHex, dashed: true))
            let xMin = log(max(a, 0.05))
            mark(xMin, exp(xMin) - a * xMin - bb, "最小值点")
        case "fx-extremum-shift":
            addCurve({ $0 * exp(-$0) * 3 }, from: -0.4, to: 4.2)
            let target = a * exp(-a)
            var lo = 1.0
            var hi = 6.0
            for _ in 0..<60 {
                let mid = (lo + hi) / 2
                if mid * exp(-mid) > target { lo = mid } else { hi = mid }
            }
            let x2 = (lo + hi) / 2
            root.addChildNode(NodeKit.tube(from: Vec3(a, target * 3, 0),
                                            to: Vec3(x2, target * 3, 0),
                                            radius: 0.03, hex: Math3D.slateHex, dashed: true))
            mark(a, target * 3, "x₁")
            mark(x2, target * 3, "x₂", hex: Math3D.mintHex)
            mark(1, 3 / exp(1), "极值点", hex: Math3D.amberHex)
        case "fx-deriv-zero-count", "fx-zero-count":
            addCurve { 0.42 * ($0 * $0 * $0 - 3 * $0) + a * 0.55 }
            mark(-1, 0.42 * 2 + a * 0.55, "极大", hex: Math3D.amberHex)
            mark(1, -0.42 * 2 + a * 0.55, "极小", hex: Math3D.amberHex)
            mark(b, 0.42 * (b * b * b - 3 * b) + a * 0.55, "P", hex: Math3D.mintHex)
        case "fx-common-tangent":
            addCurve({ log(max($0, 0.05)) }, from: 0.08, to: 3.6)
            tangentLine(x0: a, y0: log(a), slope: 1 / a)
            mark(a, log(a), "切点")
            mark(0, b, "定点", hex: Math3D.mintHex)
        case "fx-param-monotone":
            addCurve { 0.35 * ($0 * $0 * $0 - a * $0) }
            if a > 0 {
                let r = sqrt(a / 3)
                mark(-r, 0.35 * (-r * r * r + a * r), "极大", hex: Math3D.amberHex)
                mark(r, 0.35 * (r * r * r - a * r), "极小", hex: Math3D.amberHex)
            }
            mark(b, 0.35 * (b * b * b - a * b), "P", hex: Math3D.mintHex)
        case "fx-transform":
            addCurve({ sin($0) }, hex: Math3D.slateHex)
            addCurve { a * sin($0 + b) }
            root.addChildNode(lab("y = sin x", Vec3(-3.2, 1.6, 0), Math3D.slateHex))
            root.addChildNode(lab("变换后", Vec3(2.4, 2.2, 0), Math3D.cyanHex))
        case "fx-always-exists":
            addCurve { 0.55 * ($0 * $0 - 2 * $0 + a) }
            root.addChildNode(NodeKit.box(center: Vec3(b / 2, 0, -0.4),
                                           size: Vec3(b, 6.4, 0.06),
                                           hex: Math3D.indigoHex, alpha: 0.16))
            mark(1, 0.55 * (a - 1), "最小值点", hex: Math3D.amberHex)
            root.addChildNode(lab("区间 [0, \(fmt(b))]", Vec3(b / 2, 3.1, 0),
                                   Math3D.indigoHex))
        case "fx-parity-symmetry":
            addCurve { 0.4 * $0 * $0 + a * $0 - 1.2 }
            addCurve({ 0.4 * $0 * $0 - 1.2 }, hex: Math3D.slateHex)
            mark(b, 0.4 * b * b + a * b - 1.2, "P")
            mark(-b, 0.4 * b * b - a * b - 1.2, "P′", hex: Math3D.mintHex)
        case "fx-piecewise-zero":
            addCurve { abs($0 - a) - 1 }
            mark(a, -1, "顶点", hex: Math3D.amberHex)
            mark(a - 1, 0, "零点", hex: Math3D.mintHex)
            mark(a + 1, 0, "零点", hex: Math3D.mintHex)
            mark(b, abs(b - a) - 1, "P")
        case "fx-hook-extremum":
            addCurve({ $0 + a / max($0, 0.12) - 2.2 }, from: 0.12, to: 3.6)
            let xm = sqrt(a)
            mark(xm, xm + a / xm - 2.2, "最小值点", hex: Math3D.amberHex)
            mark(b, b + a / max(b, 0.12) - 2.2, "P", hex: Math3D.mintHex)
        case "fx-circ-corner", "fx-tet-corner", "fx-tet-opposite":
            let verts = [Vec3(-1.9, -2.2, -1.4), Vec3(-1.9 + a, -2.2, -1.4),
                         Vec3(-1.9, -2.2, -1.4 + b), Vec3(-1.9, -2.2 + 3.4, -1.4)]
            root.addChildNode(SB.polyhedron(
                vertices: verts,
                faces: [[0, 2, 1], [0, 1, 3], [1, 2, 3], [2, 0, 3]],
                names: ["A", "B", "C", "P"], SceneOptions()))
            if model.id == "fx-circ-corner" {
                let center = Vec3(-1.9 + a / 2, -2.2 + 1.7, -1.4 + b / 2)
                let radius = 0.5 * sqrt(a * a + b * b + 3.4 * 3.4)
                root.addChildNode(SB.glassSphere(center: center, radius: radius,
                                                  hex: Math3D.cyanHex, alpha: 0.13))
                root.addChildNode(NodeKit.sphere(at: center, radius: 0.14,
                                                  hex: Math3D.amberHex))
                root.addChildNode(lab("球心 O", center + Vec3(0.8, 0.3, 0),
                                       Math3D.amberHex))
            }
        case "fx-circ-prism", "fx-line-plane-angle", "fx-dihedral",
             "fx-point-plane-dist", "fx-skew-dist":
            let h = model.id == "fx-circ-prism" ? b : a
            let w = model.id == "fx-circ-prism" ? a * 1.6 : b
            let verts = [Vec3(-w / 2, -2.2, -1.3), Vec3(w / 2, -2.2, -1.3),
                         Vec3(0, -2.2, 1.9), Vec3(-w / 2, -2.2 + h, -1.3),
                         Vec3(w / 2, -2.2 + h, -1.3), Vec3(0, -2.2 + h, 1.9)]
            root.addChildNode(SB.polyhedron(
                vertices: verts,
                faces: [[0, 2, 1], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]],
                names: ["A", "B", "C", "A₁", "B₁", "C₁"], SceneOptions()))
            if model.id == "fx-circ-prism" {
                let center = Vec3(0, -2.2 + h / 2, 0.05)
                let radius = sqrt(a * a + (h / 2) * (h / 2))
                root.addChildNode(SB.glassSphere(center: center, radius: radius,
                                                  hex: Math3D.cyanHex, alpha: 0.13))
                root.addChildNode(NodeKit.sphere(at: center, radius: 0.14,
                                                  hex: Math3D.amberHex))
                root.addChildNode(lab("球心 O", center + Vec3(0.8, 0.3, 0),
                                       Math3D.amberHex))
            } else {
                root.addChildNode(NodeKit.tube(from: verts[0], to: verts[5],
                                                radius: 0.055, hex: Math3D.roseHex))
                root.addChildNode(NodeKit.tube(from: verts[0], to: Vec3(0, -2.2, 0.3),
                                                radius: 0.04, hex: Math3D.amberHex,
                                                dashed: true))
                root.addChildNode(lab("斜线", verts[5] + Vec3(0.5, 0.4, 0),
                                       Math3D.roseHex))
            }
        case "fx-circ-pyramid", "fx-insc-pyramid":
            let side = model.id == "fx-insc-pyramid" ? a : a * 1.7
            let h = b
            let s = side / 2
            let verts = [Vec3(-s, -2.2, -s * 0.8), Vec3(s, -2.2, -s * 0.8),
                         Vec3(s, -2.2, s * 0.8), Vec3(-s, -2.2, s * 0.8),
                         Vec3(0, -2.2 + h, 0)]
            root.addChildNode(SB.polyhedron(
                vertices: verts,
                faces: [[0, 3, 2, 1], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]],
                names: ["A", "B", "C", "D", "P"], SceneOptions()))
            let rBase = sqrt(s * s + (s * 0.8) * (s * 0.8))
            let radius = model.id == "fx-insc-pyramid"
                ? inscPyramidRadius(side: side, h: h)
                : (rBase * rBase + h * h) / (2 * h)
            let centerY = model.id == "fx-insc-pyramid"
                ? -2.2 + radius : -2.2 + h - radius
            root.addChildNode(SB.glassSphere(center: Vec3(0, centerY, 0),
                                              radius: radius,
                                              hex: Math3D.cyanHex, alpha: 0.13))
            root.addChildNode(NodeKit.sphere(at: Vec3(0, centerY, 0), radius: 0.14,
                                              hex: Math3D.amberHex))
            root.addChildNode(lab("球心 O", Vec3(0.8, centerY + 0.3, 0),
                                   Math3D.amberHex))
            root.addChildNode(NodeKit.tube(from: Vec3(0, -2.2, 0),
                                            to: Vec3(0, -2.2 + h, 0),
                                            radius: 0.03, hex: Math3D.slateHex,
                                            dashed: true))
        case "fx-circ-cone", "fx-insc-cone":
            let cone = SCNNode(geometry: SCNCone(topRadius: 0,
                                                 bottomRadius: CGFloat(a),
                                                 height: CGFloat(b)))
            cone.geometry?.materials = [Math3D.glassMaterial(Math3D.indigoHex,
                                                              alpha: 0.3)]
            cone.position = Vec3(0, -2.2 + b / 2, 0).scn
            root.addChildNode(cone)
            let slant = sqrt(a * a + b * b)
            let radius = model.id == "fx-insc-cone"
                ? a * b / (a + slant)
                : (a * a + b * b) / (2 * b)
            let centerY = model.id == "fx-insc-cone"
                ? -2.2 + radius : -2.2 + b - radius
            root.addChildNode(SB.glassSphere(center: Vec3(0, centerY, 0),
                                              radius: radius,
                                              hex: Math3D.cyanHex, alpha: 0.15))
            root.addChildNode(NodeKit.sphere(at: Vec3(0, centerY, 0), radius: 0.14,
                                              hex: Math3D.amberHex))
            root.addChildNode(lab("球心 O", Vec3(0.8, centerY + 0.3, 0),
                                   Math3D.amberHex))
            root.addChildNode(lab("P", Vec3(0.35, -2.2 + b + 0.3, 0)))
            root.addChildNode(lab("r = \(fmt(a))", Vec3(a / 2, -2.55, 0),
                                   Math3D.amberHex))
        case "fx-sine-five":
            root.addChildNode(NodeKit.polyline(ellipsePts(a: 2.1, b: 2.1),
                                               radius: 0.05, hex: Math3D.cyanHex))
            let ang = b * Double.pi / 180
            let pt = Vec3(2.1 * cos(ang), 2.1 * sin(ang), 0)
            root.addChildNode(NodeKit.tube(from: Vec3(0, 0, 0), to: pt,
                                            radius: 0.05, hex: Math3D.amberHex))
            root.addChildNode(NodeKit.tube(from: pt, to: Vec3(pt.x, 0, 0),
                                            radius: 0.04, hex: Math3D.roseHex,
                                            dashed: true))
            root.addChildNode(NodeKit.sphere(at: pt, radius: 0.16, hex: Math3D.roseHex))
            root.addChildNode(lab("P", pt + Vec3(0.35, 0.3, 0), Math3D.roseHex))
            root.addChildNode(lab("sinα", Vec3(pt.x + 0.55, pt.y / 2, 0),
                                   Math3D.roseHex))
            root.addChildNode(lab("cosα", Vec3(pt.x / 2, -0.45, 0), Math3D.mintHex))
            let sine = curvePts(140) { t in
                let x = -3.4 + 6.8 * t
                return Vec3(x, a * sin(x * 1.4) - 0.2, 1.5)
            }
            root.addChildNode(NodeKit.polyline(sine, radius: 0.045, hex: Math3D.violetHex))
        case "fx-triangle-solve":
            let sideB = 3.4
            let ang = b * Double.pi / 180
            let cPt = Vec3(-2.6, -2.0, 0)
            let bPt = Vec3(-2.6 + sideB, -2.0, 0)
            let aPt = Vec3(-2.6 + a * cos(ang), -2.0 + a * sin(ang), 0)
            root.addChildNode(SB.triangle(cPt, bPt, aPt, SceneOptions(),
                                           names: ["C", "B", "A"]))
            root.addChildNode(lab("a = \(fmt(a))", (cPt + aPt) * 0.5 + Vec3(-0.6, 0.2, 0),
                                   Math3D.amberHex))
            root.addChildNode(lab("C = \(fmt(b))°", cPt + Vec3(0.8, 0.45, 0),
                                   Math3D.roseHex))
        case "fx-seq-arith", "fx-seq-geo", "fx-prob-binomial":
            let heights: [Double]
            if model.id == "fx-seq-arith" {
                heights = (0..<9).map { max(a + b * Double($0), 0.05) }
            } else if model.id == "fx-seq-geo" {
                heights = (0..<8).map { a * pow(b, Double($0)) }
            } else {
                let n = Int(b.rounded())
                heights = (0...n).map { k in
                    binomialPMF(n: n, k: k, p: a) * 9
                }
            }
            let maxH = max(heights.max() ?? 1, 0.01)
            root.addChildNode(SB.bars(heights.map { $0 / maxH * 4.6 }))
            root.addChildNode(lab(model.id == "fx-prob-binomial" ? "P(X = k)" : "aₙ",
                                   Vec3(-3.4, 2.6, 0), Math3D.cyanHex))
        case "fx-vec-projection":
            let theta = b * Double.pi / 180
            let origin = Vec3(-2.6, -1.8, 0)
            let bTip = origin + Vec3(4.6, 0, 0)
            let aTip = origin + Vec3(a * cos(theta) * 1.15, a * sin(theta) * 1.15, 0)
            root.addChildNode(NodeKit.arrow(from: origin, to: bTip, hex: Math3D.cyanHex))
            root.addChildNode(NodeKit.arrow(from: origin, to: aTip, hex: Math3D.roseHex))
            root.addChildNode(NodeKit.tube(from: aTip, to: Vec3(aTip.x, origin.y, 0),
                                            radius: 0.035, hex: Math3D.amberHex,
                                            dashed: true))
            root.addChildNode(lab("a", aTip + Vec3(0.3, 0.35, 0), Math3D.roseHex))
            root.addChildNode(lab("b", bTip + Vec3(0.3, 0.2, 0), Math3D.cyanHex))
            root.addChildNode(lab("θ = \(fmt(b))°", origin + Vec3(1.1, 0.45, 0),
                                   Math3D.amberHex))
            root.addChildNode(lab("投影", Vec3((origin.x + aTip.x) / 2, origin.y - 0.5, 0),
                                   Math3D.amberHex))
        case "fx-vec-equal-sum":
            let origin = Vec3(-2.8, -2.0, 0)
            let aTip = Vec3(1.6, -2.0, 0)
            let bTip = Vec3(-1.4, 2.2, 0)
            root.addChildNode(NodeKit.arrow(from: origin, to: aTip, hex: Math3D.cyanHex))
            root.addChildNode(NodeKit.arrow(from: origin, to: bTip, hex: Math3D.violetHex))
            let va = aTip - origin
            let vb = bTip - origin
            for k in [0.6, 1.0, 1.4] {
                let p1 = origin + vb * k
                let p2 = origin + va * k
                root.addChildNode(NodeKit.tube(from: p1, to: p2, radius: 0.03,
                                                hex: abs(k - a) < 0.21
                                                    ? Math3D.roseHex : Math3D.slateHex,
                                                dashed: abs(k - a) >= 0.21))
            }
            let pt = origin + va * b + vb * (a - b)
            root.addChildNode(NodeKit.sphere(at: pt, radius: 0.16, hex: Math3D.roseHex))
            root.addChildNode(lab("P", pt + Vec3(0.35, 0.3, 0), Math3D.roseHex))
            root.addChildNode(lab("A", aTip + Vec3(0.3, -0.2, 0), Math3D.cyanHex))
            root.addChildNode(lab("B", bTip + Vec3(-0.5, 0.3, 0), Math3D.violetHex))
            root.addChildNode(lab("O", origin + Vec3(-0.45, -0.35, 0)))
        case "fx-prob-normal":
            addCurve { 3.1 * exp(-pow($0 - a, 2) / (2 * b * b)) - 2.0 }
            root.addChildNode(NodeKit.box(center: Vec3(a, -0.55, -0.35),
                                           size: Vec3(2 * b, 3.0, 0.06),
                                           hex: Math3D.amberHex, alpha: 0.22))
            root.addChildNode(lab("μ", Vec3(a, -2.5, 0), Math3D.amberHex))
            root.addChildNode(lab("μ − σ", Vec3(a - b, -2.5, 0), Math3D.slateHex))
            root.addChildNode(lab("μ + σ", Vec3(a + b, -2.5, 0), Math3D.slateHex))
            root.addChildNode(lab("面积 ≈ 0.6827", Vec3(a, 1.9, 0), Math3D.amberHex))
        default:
            root.addChildNode(lab(model.title, Vec3(0, 0, 0)))
        }
    }

    static func inscPyramidRadius(side: Double, h: Double) -> Double {
        let volume = side * side * h / 3
        let slant = sqrt(h * h + (side / 2) * (side / 2))
        let surface = side * side + 2 * side * slant
        return 3 * volume / surface
    }

    static func binomialPMF(n: Int, k: Int, p: Double) -> Double {
        var coef = 1.0
        for i in 0..<k {
            coef *= Double(n - i) / Double(i + 1)
        }
        return coef * pow(p, Double(k)) * pow(1 - p, Double(n - k))
    }

    // MARK: 实时读数（与动态层同一组公式）
    static func readouts(model: ExpandModel, params p: ModelParams) -> [String] {
        let a = p.a
        let b = p.b
        switch model.id {
        case "fx-ellipse-moving":
            let semiB = a * 0.8
            let c = sqrt(max(a * a - semiB * semiB, 0))
            let ang = b * Double.pi / 180
            let x0 = a * cos(ang)
            let e = c / a
            return ["a = \(fmt(a))，b = \(fmt(semiB))，c = \(fmt(c))，e = \(fmt(e))",
                    "|PF₁| = a + ex₀ = \(fmt(a + e * x0))，|PF₂| = a − ex₀ = \(fmt(a - e * x0))",
                    "|PF₁| + |PF₂| = \(fmt(2 * a)) = 2a（恒定）"]
        case "fx-hyperbola-moving":
            let semiB = 1.5
            let c = sqrt(a * a + semiB * semiB)
            let x0 = a * cosh(b)
            let e = c / a
            return ["a = \(fmt(a))，b = \(fmt(semiB))，c = \(fmt(c))，e = \(fmt(e))",
                    "|PF₁| = \(fmt(e * x0 + a))，|PF₂| = \(fmt(e * x0 - a))",
                    "||PF₁| − |PF₂|| = \(fmt(2 * a)) = 2a（恒定），渐近线斜率 ±\(fmt(semiB / a))"]
        case "fx-parabola-moving":
            let x0 = b * b / (2 * a)
            return ["p = \(fmt(a))，焦点 (\\frac{p}{2}, 0)，准线 x = −\\frac{p}{2}",
                    "P 横坐标 x₀ = \(fmt(x0))，|PF| = x₀ + \\frac{p}{2} = \(fmt(x0 + a / 2))",
                    "P 到准线距离 = \(fmt(x0 + a / 2))，与 |PF| 相等"]
        case "fx-chord-length":
            if let (p1, p2, disc) = ellipseLine(a: 3, b: 1.8, k: a, m: b) {
                let len = (p2 - p1).length
                return ["k = \(fmt(a))，m = \(fmt(b))，判别式 Δ = \(fmt(disc)) > 0",
                        "x₁ + x₂ = \(fmt(p1.x + p2.x))，x₁x₂ = \(fmt(p1.x * p2.x))",
                        "弦长 |AB| = \(fmt(len))"]
            }
            return ["k = \(fmt(a))，m = \(fmt(b))", "判别式 Δ ≤ 0，直线与椭圆无两交点",
                    "减小 |m| 或调整 k 使直线穿过椭圆"]
        case "fx-half-chord":
            let d = min(b, a)
            let half = sqrt(max(a * a - d * d, 0))
            return ["r = \(fmt(a))，d = \(fmt(d))，\(d < a ? "d < r 相交" : "d = r 相切")",
                    "半弦长 = \\sqrt{r² − d²} = \(fmt(half))",
                    "弦长 = 2 × 半弦长 = \(fmt(2 * half))"]
        case "fx-midchord":
            var x0 = a
            var y0 = abs(b) < 0.15 ? (b < 0 ? -0.15 : 0.15) : b
            let norm = (x0 / 3) * (x0 / 3) + (y0 / 1.8) * (y0 / 1.8)
            if norm > 0.85 {
                let s = sqrt(0.85 / norm)
                x0 *= s
                y0 *= s
            }
            let k = -1.8 * 1.8 * x0 / (9 * y0)
            return ["中点 M(\(fmt(x0)), \(fmt(y0)))（已约束在椭圆内部）",
                    "点差法斜率 k = −\\frac{b²x₀}{a²y₀} = \(fmt(k))",
                    "弦方程 y − \(fmt(y0)) = \(fmt(k))(x − \(fmt(x0)))"]
        case "fx-focal-chord":
            let k = max(a, 0.3)
            return ["抛物线 y² = \(fmt(4 * b))x，焦点 (\(fmt(b)), 0)",
                    "焦点弦长 |AB| = \(fmt(4 * b + 4 * b / (k * k)))",
                    "通径长 = \(fmt(4 * b))，是过焦点弦中最短的"]
        case "fx-eccentricity":
            let e = min(max(a, 0), 0.95)
            let semiB = 3 * sqrt(max(1 - e * e, 0.02))
            return ["e = \(fmt(e))，a = 3，b = \(fmt(semiB))，c = \(fmt(3 * e))",
                    e < 0.01 ? "e = 0 时是圆" : "e 越大椭圆越扁，e 越小越接近圆",
                    "焦距 2c = \(fmt(6 * e))，长轴 2a = 6"]
        case "fx-line-conic":
            let coef = 1.8 * 1.8 + 9 * a * a
            let lin = 18 * a * b
            let con = 9 * (b * b - 1.8 * 1.8)
            let disc = lin * lin - 4 * coef * con
            let state = disc > 0.01 ? "Δ > 0，相交于两点"
                : (disc < -0.01 ? "Δ < 0，相离" : "Δ = 0，相切")
            return ["直线 y = \(fmt(a))x + \(fmt(b))，椭圆半轴 3 与 1.8",
                    "判别式 Δ = \(fmt(disc))", state]
        case "fx-fixed-point":
            return ["动直线斜率 k = \(fmt(a))，抛物线 p = \(fmt(b))",
                    "直线系恒过定点 (1, 2)，与 k 无关",
                    "求法：整理成 k 的一次式，系数与常数项同时为零"]
        case "fx-fixed-value":
            let semiB = b * 0.6
            let ang = a * Double.pi / 180
            let x0 = b * cos(ang)
            let y0 = semiB * sin(ang)
            let k1 = abs(x0 + b) < 0.01 ? 0 : y0 / (x0 + b)
            let k2 = abs(x0 - b) < 0.01 ? 0 : y0 / (x0 - b)
            return ["P(\(fmt(x0)), \(fmt(y0)))，a = \(fmt(b))，b = \(fmt(semiB))",
                    "kPA = \(fmt(k1))，kPB = \(fmt(k2))",
                    "kPA · kPB = \(fmt(k1 * k2)) = −\\frac{b²}{a²}（定值）"]
        case "fx-conic-tangent":
            let semiB = b * 0.6
            let ang = a * Double.pi / 180
            let x0 = b * cos(ang)
            let y0 = semiB * sin(ang)
            return ["切点 P(\(fmt(x0)), \(fmt(y0)))",
                    "切线方程 \\frac{\(fmt(x0))x}{\(fmt(b * b))} + \\frac{\(fmt(y0))y}{\(fmt(semiB * semiB))} = 1",
                    "切线与椭圆只有一个公共点"]
        case "fx-locus":
            let semiB = sqrt(max(b * b - 4, 0.01))
            return ["两定点距离 |AB| = 4，距离和 = \(fmt(2 * b))",
                    "轨迹椭圆 a = \(fmt(b))，c = 2，b = \(fmt(semiB))",
                    "距离和必须大于 |AB|，否则轨迹退化或不存在"]
        case "fx-conic-area":
            if let (p1, p2, _) = ellipseLine(a: 3, b: 1.8, k: a, m: b) {
                let len = (p2 - p1).length
                let dist = abs(b) / sqrt(a * a + 1)
                return ["弦长 |AB| = \(fmt(len))，原点到弦距离 d = \(fmt(dist))",
                        "三角形面积 S = \\frac{1}{2}|AB|·d = \(fmt(0.5 * len * dist))",
                        "固定 k 改变 m，面积在弦过中心附近最大"]
            }
            return ["直线与椭圆无交点", "减小 |m| 使弦存在", "面积公式 S = \\frac{1}{2}|AB|·d"]
        case "fx-hidden-zero":
            return ["f(x) = eˣ − x² + \(fmt(a))，f′(x) = eˣ − 2x",
                    "标记点 x = \(fmt(b)) 处 f(x) = \(fmt(exp(b) - b * b + a))",
                    "隐零点 x₀ 满足 e^{x₀} = 2x₀，代换后 f(x₀) = 2x₀ − x₀² + a"]
        case "fx-tangent-scale":
            return ["切点 x₀ = \(fmt(a))，切线斜率 e^{x₀} = \(fmt(exp(a)))",
                    "标记点 x = \(fmt(b))：eˣ − 1 = \(fmt(exp(b) - 1))，切线值 = \(fmt(exp(a) * (b - a) + exp(a) - 1))",
                    "曲线恒在切线上方，等号只在切点成立"]
        case "fx-construct":
            let xMin = log(max(a, 0.05))
            return ["g(x) = eˣ − \(fmt(a))x，最小值点 x = ln a = \(fmt(xMin))",
                    "最小值 g(x) = \(fmt(exp(xMin) - a * xMin))",
                    exp(xMin) - a * xMin > 0 ? "最小值大于零，不等式 eˣ > ax 恒成立"
                        : "最小值不大于零，不等式不恒成立"]
        case "fx-prove-ineq":
            let xMin = log(max(a, 0.05))
            let gmin = exp(xMin) - a * xMin - b
            return ["g(x) = eˣ − \(fmt(a))x − \(fmt(b))，最小值点 x = \(fmt(xMin))",
                    "最小值 = \(fmt(gmin))",
                    gmin >= 0 ? "最小值不小于零，不等式成立" : "最小值小于零，不等式不成立"]
        case "fx-extremum-shift":
            let target = a * exp(-a)
            var lo = 1.0
            var hi = 6.0
            for _ in 0..<60 {
                let mid = (lo + hi) / 2
                if mid * exp(-mid) > target { lo = mid } else { hi = mid }
            }
            let x2 = (lo + hi) / 2
            return ["x₁ = \(fmt(a))，同值点 x₂ = \(fmt(x2))，极值点 x = 1",
                    "中点 \\frac{x₁ + x₂}{2} = \(fmt((a + x2) / 2)) > 1，向右偏移",
                    "x₁ + x₂ = \(fmt(a + x2)) > 2"]
        case "fx-deriv-zero-count", "fx-zero-count":
            let hi = 2 + a
            let lo = -2 + a
            let count = (hi > 0 && lo < 0) ? 3 : ((abs(hi) < 0.01 || abs(lo) < 0.01) ? 2 : 1)
            return ["极大值 = \(fmt(hi))，极小值 = \(fmt(lo))",
                    "零点个数 = \(count)",
                    "极大值与极小值异号时有三个零点"]
        case "fx-common-tangent":
            return ["切点 (\(fmt(a)), \(fmt(log(a))))，切线斜率 \\frac{1}{x₀} = \(fmt(1 / a))",
                    "切线方程 y − \(fmt(log(a))) = \(fmt(1 / a))(x − \(fmt(a)))",
                    "定点 (0, \(fmt(b)))：代入得关于 x₀ 的方程，解的个数即切线条数"]
        case "fx-param-monotone":
            if a <= 0 {
                return ["a = \(fmt(a)) ≤ 0，f′(x) = 3x² − a 恒正",
                        "函数在全体实数上单调递增", "无极值点"]
            }
            let r = sqrt(a / 3)
            return ["a = \(fmt(a)) > 0，导数零点 x = ±\(fmt(r))",
                    "递增区间 (−∞, −\(fmt(r))) 与 (\(fmt(r)), +∞)",
                    "递减区间 (−\(fmt(r)), \(fmt(r)))"]
        case "fx-transform":
            return ["振幅 A = \(fmt(a))，相位 φ = \(fmt(b)) 弧度",
                    "图像由 y = sin x 纵向拉伸 \(fmt(a)) 倍、平移 \(fmt(abs(b))) 后得到",
                    "值域 [−\(fmt(a)), \(fmt(a))]，周期 2π"]
        case "fx-always-exists":
            let minV = a - 1
            return ["f(x) = x² − 2x + \(fmt(a))，顶点 (1, \(fmt(minV)))",
                    "区间 [0, \(fmt(b))] 上最小值 = \(fmt(minV))",
                    minV > 0 ? "最小值大于零，f(x) > 0 恒成立" : "最小值不大于零，f(x) > 0 不恒成立"]
        case "fx-parity-symmetry":
            return ["f(x) = x² + \(fmt(a))x，f(\(fmt(b))) = \(fmt(b * b + a * b))",
                    "f(−\(fmt(b))) = \(fmt(b * b - a * b))",
                    abs(a) < 0.01 ? "a = 0，偶函数，关于 y 轴对称" : "a 不为零，既不是奇函数也不是偶函数"]
        case "fx-piecewise-zero":
            return ["顶点 (\(fmt(a)), −1)，零点 x = \(fmt(a - 1)) 与 x = \(fmt(a + 1))",
                    "标记点 f(\(fmt(b))) = \(fmt(abs(b - a) - 1))",
                    "V 形图像与 x 轴交于两点"]
        case "fx-hook-extremum":
            let xm = sqrt(a)
            return ["a = \(fmt(a))，最小值点 x = √a = \(fmt(xm))",
                    "最小值 = 2√a = \(fmt(2 * xm))",
                    "标记点 f(\(fmt(b))) = \(fmt(b + a / max(b, 0.12)))"]
        case "fx-circ-corner":
            let r = 0.5 * sqrt(a * a + b * b + 3.4 * 3.4)
            return ["三棱长 \(fmt(a))、\(fmt(b))、3.4，补成长方体",
                    "外接球半径 R = \(fmt(r))", "球表面积 4πR² = \(fmt(4 * Double.pi * r * r))"]
        case "fx-tet-corner":
            return ["三棱长 \(fmt(a))、\(fmt(b))、3.4 两两垂直",
                    "体积 V = \\frac{1}{6}abc = \(fmt(a * b * 3.4 / 6))",
                    "外接球半径 R = \(fmt(0.5 * sqrt(a * a + b * b + 3.4 * 3.4)))"]
        case "fx-tet-opposite":
            return ["长方体长 \(fmt(a))、宽 \(fmt(b))、高 3.4",
                    "三组对棱是长方体面对角线",
                    "外接球半径 R = \(fmt(0.5 * sqrt(a * a + b * b + 3.4 * 3.4)))"]
        case "fx-circ-prism":
            let r = sqrt(a * a + (b / 2) * (b / 2))
            return ["底面外接圆半径 \(fmt(a))，柱高 \(fmt(b))",
                    "R² = r² + (\\frac{h}{2})²，R = \(fmt(r))",
                    "球心在上下底面外心连线中点"]
        case "fx-circ-pyramid":
            let s = a * 0.85
            let rBase = sqrt(s * s + (s * 0.8) * (s * 0.8))
            let r = (rBase * rBase + b * b) / (2 * b)
            return ["底面外接圆半径 \(fmt(rBase))，锥高 \(fmt(b))",
                    "由 R² = r² + (h − R)² 解得 R = \(fmt(r))",
                    "球心在高线上，距顶点 R"]
        case "fx-insc-pyramid":
            let r = inscPyramidRadius(side: a, h: b)
            return ["底边 \(fmt(a))，锥高 \(fmt(b))，体积 V = \(fmt(a * a * b / 3))",
                    "等体积法内切球半径 r = \\frac{3V}{S表} = \(fmt(r))",
                    "球心到各面距离都等于 r"]
        case "fx-circ-cone":
            let r = (a * a + b * b) / (2 * b)
            return ["底面半径 \(fmt(a))，锥高 \(fmt(b))，母线 \(fmt(sqrt(a * a + b * b)))",
                    "外接球半径 R = \(fmt(r))", "轴截面三角形外接圆半径即 R"]
        case "fx-insc-cone":
            let slant = sqrt(a * a + b * b)
            let r = a * b / (a + slant)
            return ["底面半径 \(fmt(a))，锥高 \(fmt(b))，母线 \(fmt(slant))",
                    "内切球半径 r = \(fmt(r))", "球与底面、侧面都相切"]
        case "fx-line-plane-angle", "fx-dihedral", "fx-point-plane-dist",
             "fx-skew-dist":
            let diag = sqrt(a * a + b * b)
            let ang = atan(a / max(diag, 0.01)) * 180 / Double.pi
            return ["柱高 \(fmt(a))，底边 \(fmt(b))，斜线与底面夹角约 \(fmt(ang))°",
                    "法向量设 n = (x, y, z)，由数量积列方程组求解",
                    "距离用投影法 d = \\frac{|AP·n|}{|n|}"]
        case "fx-sine-five":
            let ang = b * Double.pi / 180
            return ["α = \(fmt(b))°，sinα = \(fmt(sin(ang)))，cosα = \(fmt(cos(ang)))",
                    "振幅 A = \(fmt(a))，最大值 \(fmt(a))，最小值 −\(fmt(a))",
                    "特殊角用 π 的倍数表示，如 60° 即 \\frac{π}{3}"]
        case "fx-triangle-solve":
            let sideB = 3.4
            let ang = b * Double.pi / 180
            let cSide = sqrt(a * a + sideB * sideB - 2 * a * sideB * cos(ang))
            return ["a = \(fmt(a))，b = \(fmt(sideB))，C = \(fmt(b))°",
                    "余弦定理 c = \(fmt(cSide))",
                    "面积 S = \\frac{1}{2}ab sin C = \(fmt(0.5 * a * sideB * sin(ang)))"]
        case "fx-seq-arith":
            let last = a + 8 * b
            return ["首项 \(fmt(a))，公差 \(fmt(b))，第 9 项 \(fmt(last))",
                    "前 9 项和 S₉ = \\frac{9(a₁ + a₉)}{2} = \(fmt(9 * (a + last) / 2))",
                    "通项 aₙ = \(fmt(a)) + (n − 1) × \(fmt(b))"]
        case "fx-seq-geo":
            let sum = abs(b - 1) < 0.001 ? a * 8 : a * (1 - pow(b, 8)) / (1 - b)
            return ["首项 \(fmt(a))，公比 \(fmt(b))，第 8 项 \(fmt(a * pow(b, 7)))",
                    "前 8 项和 S₈ = \(fmt(sum))",
                    b > 1 ? "公比大于 1，各项指数增长" : "公比小于 1，各项逐渐减小"]
        case "fx-vec-projection":
            let theta = b * Double.pi / 180
            return ["|a| = \(fmt(a))，夹角 θ = \(fmt(b))°",
                    "投影长 = |a|cosθ = \(fmt(a * cos(theta)))（带符号）",
                    "a·b = |a||b|cosθ，θ 为钝角时数量积为负"]
        case "fx-vec-equal-sum":
            return ["系数和 k = \(fmt(a))，x = \(fmt(b))，y = \(fmt(a - b))",
                    abs(a - 1) < 0.01 ? "k = 1，P 在直线 AB 上" : "P 在与 AB 平行的等和线上",
                    "k 越大，等和线离原点越远"]
        case "fx-prob-binomial":
            let n = Int(b.rounded())
            return ["n = \(n)，p = \(fmt(a))，期望 E(X) = \(fmt(Double(n) * a))",
                    "方差 D(X) = np(1 − p) = \(fmt(Double(n) * a * (1 - a)))",
                    "分布峰在期望附近"]
        case "fx-prob-normal":
            return ["μ = \(fmt(a))，σ = \(fmt(b))，方差 σ² = \(fmt(b * b))",
                    "P(μ − σ < X < μ + σ) ≈ 0.6827",
                    "区间 (\(fmt(a - b)), \(fmt(a + b))) 内概率约 0.6827"]
        default:
            return [model.formula]
        }
    }
}

// MARK: - 舞台（专属实体底座 + 参数动态层，只加载当前模型）

struct ExpandStageView: UIViewRepresentable {
    var model: ExpandModel
    var params: ModelParams
    var highQuality: Bool = false

    final class Coordinator {
        var stage: Math3D.Stage?
        var assetKey: String = ""
        var assetRoot: SCNNode?
        var overlayRoot: SCNNode?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        let stage = Math3D.makeStage(cameraDistance: 11.5)
        context.coordinator.stage = stage
        Math3D.configure(view, stage: stage, interactive: true,
                         fpsCap: 60, highQuality: highQuality)
        MathHD.applyQuality(highQuality ? .high : .balanced, to: view)
        if let camera = stage.cameraNode.camera {
            MathHD.applyExposureGuard(to: camera)
        }
        rebuild(context: context)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.preferredFramesPerSecond = 60
        rebuild(context: context)
    }

    private func rebuild(context: Context) {
        guard let stage = context.coordinator.stage else { return }
        if context.coordinator.assetKey != model.asset {
            context.coordinator.assetKey = model.asset
            context.coordinator.assetRoot?.removeFromParentNode()
            MathHD.applyStage(to: stage.scene, environment: "env_hall_blue")
            if let node = MathHD.modelNode(model.asset) {
                let (minB, maxB) = node.boundingBox
                let size = SCNVector3(maxB.x - minB.x, maxB.y - minB.y,
                                      maxB.z - minB.z)
                let maxDim = max(size.x, max(size.y, size.z), 0.001)
                let fit = Float(6.4) / maxDim
                node.scale = SCNVector3(fit, fit, fit)
                node.position = SCNVector3(
                    -(minB.x + maxB.x) / 2 * fit,
                    -(minB.y + maxB.y) / 2 * fit - 0.4,
                    -(minB.z + maxB.z) / 2 * fit - 2.6)
                let holder = SCNNode()
                holder.addChildNode(node)
                stage.content.addChildNode(holder)
                context.coordinator.assetRoot = holder
            }
        }
        context.coordinator.overlayRoot?.removeFromParentNode()
        let overlay = ExpandScene.build(model: model, params: params)
        overlay.position = SCNVector3(0, 0.15, 0.9)
        stage.content.addChildNode(overlay)
        context.coordinator.overlayRoot = overlay
    }

    static func dismantleUIView(_ view: SCNView, coordinator: Coordinator) {
        view.isPlaying = false
        view.scene = nil
        coordinator.stage = nil
        coordinator.assetRoot = nil
        coordinator.overlayRoot = nil
        MathHD.clearCaches()
    }
}

// MARK: - 列表与详情

struct ExpandEntryCard: View {
    var body: some View {
        NavigationLink {
            ExpandListView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(.white.opacity(0.22),
                                in: RoundedRectangle(cornerRadius: 16,
                                                     style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("高频考点专属模型").font(.headline)
                        .foregroundStyle(.white)
                    Text("\(ExpandCatalog.models.count) 个逐个专属模型 · 动点弦长隐零点 · 参数实时联动")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(16)
            .background(Theme.heroGradient,
                        in: RoundedRectangle(cornerRadius: Theme.corner,
                                             style: .continuous))
        }
        .buttonStyle(PressableStyle())
    }
}

struct ExpandListView: View {
    @State private var query = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CapsuleSearchField(placeholder: "搜高频模型：弦长 / 隐零点 / 外接球",
                                   text: $query)
                Text("共 \(ExpandCatalog.models.count) 个高频考点专属模型，每个有自己的实体模型、参数与读数；拖动参数看动点、弦与切线实时变化。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(ExpandCatalog.categories, id: \.self) { category in
                    let items = ExpandCatalog.search(query)
                        .filter { $0.category == category }
                    if !items.isEmpty {
                        SectionTitle(title: category,
                                     subtitle: "\(items.count) 个专属模型")
                        LazyVStack(spacing: 12) {
                            ForEach(Array(items.enumerated()),
                                    id: \.element.id) { index, model in
                                NavigationLink {
                                    ExpandDetailView(model: model)
                                } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: "cube.transparent.fill")
                                            .font(.title2.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .frame(width: 56, height: 56)
                                            .background(
                                                Theme.tileGradient(index),
                                                in: RoundedRectangle(
                                                    cornerRadius: 16,
                                                    style: .continuous))
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(model.title).font(.headline)
                                                .foregroundStyle(.primary)
                                            Text(model.subtitle)
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                            TagChip(text: category)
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
                }
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle("高频考点专属模型")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ExpandDetailView: View {
    var model: ExpandModel
    @State private var params: ModelParams
    @State private var stepIndex: Int = 0
    @EnvironmentObject private var store: DataStore

    init(model: ExpandModel) {
        self.model = model
        _params = State(initialValue: model.defaults)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(model.title).font(.title2.bold())
                    Text(model.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    MathText(text: model.formula, size: 17,
                             weight: .semibold, color: Theme.violet)
                }
                .mathCard()

                ExpandStageView(model: model, params: params,
                                highQuality: store.highQuality)
                    .frame(height: 400)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.corner,
                                                style: .continuous))

                VStack(alignment: .leading, spacing: 14) {
                    Label("参数调节（拖动或点数值直接输入）",
                          systemImage: "slider.horizontal.3")
                        .font(.headline)
                    ForEach(model.paramSpecs) { spec in
                        ExpandParamRow(spec: spec, params: $params)
                    }
                    Text("均衡档 60fps 封顶、MSAA 2x、阴影 1024；高清档 MSAA 4x、阴影 2048，仍封顶 60fps 防发热。只加载当前模型，离开页面释放缓存。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .mathCard()

                VStack(alignment: .leading, spacing: 10) {
                    Label("实时读数", systemImage: "gauge.with.dots.needle.33percent")
                        .font(.headline)
                        .foregroundStyle(Theme.cyan)
                    ForEach(ExpandScene.readouts(model: model, params: params),
                            id: \.self) { line in
                        MathText(text: line, size: 16)
                    }
                }
                .mathCard()

                VStack(alignment: .leading, spacing: 12) {
                    Label("分步讲解", systemImage: "list.number")
                        .font(.headline)
                        .foregroundStyle(Theme.violet)
                    ForEach(Array(model.steps.enumerated()),
                            id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(
                                    index <= stepIndex
                                        ? AnyShapeStyle(Theme.heroGradient)
                                        : AnyShapeStyle(Color.secondary.opacity(0.35)),
                                    in: Circle())
                            MathText(text: step, size: 16,
                                     color: index <= stepIndex
                                        ? .primary : .secondary)
                        }
                    }
                    HStack(spacing: 12) {
                        Button("上一步") {
                            stepIndex = max(stepIndex - 1, 0)
                        }
                        .disabled(stepIndex == 0)
                        Button(stepIndex >= model.steps.count - 1
                               ? "已到最后一步" : "下一步") {
                            stepIndex = min(stepIndex + 1,
                                            model.steps.count - 1)
                        }
                        .disabled(stepIndex >= model.steps.count - 1)
                        Spacer()
                        Text("第 \(stepIndex + 1) / \(model.steps.count) 步")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline.weight(.semibold))
                }
                .mathCard()
            }
            .padding(16)
        }
        .pageBackground()
        .bottomTabClearance()
        .navigationTitle(model.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ExpandParamRow: View {
    var spec: ParamSpec
    @Binding var params: ModelParams
    @State private var text: String = ""
    @FocusState private var focused: Bool

    private var value: Double { params[spec.key] }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Text(spec.label).font(.subheadline)
                Spacer()
                TextField(fmt(value), text: $text)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 84)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 36)
                    .background(Theme.card,
                                in: RoundedRectangle(cornerRadius: 10,
                                                     style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10,
                                              style: .continuous)
                        .stroke(Theme.cardStroke, lineWidth: 1))
                    .focused($focused)
                    .onSubmit { commit() }
                    .onChange(of: focused) { _, isFocused in
                        if !isFocused { commit() }
                    }
            }
            Slider(value: Binding(
                get: { value },
                set: { var copy = params; copy[spec.key] = $0; params = copy }),
                   in: spec.range, step: spec.step)
                .tint(Theme.violet)
            HStack {
                Text(fmt(spec.range.lowerBound))
                Spacer()
                Text("当前 \(fmt(value))")
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.cyan)
                Spacer()
                Text(fmt(spec.range.upperBound))
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
        }
        .onAppear { text = fmt(value) }
        .onChange(of: value) { _, newValue in
            if !focused { text = fmt(newValue) }
        }
    }

    private func commit() {
        let cleaned = text.trimmingCharacters(in: .whitespaces)
        if let parsed = Double(cleaned) {
            var copy = params
            copy[spec.key] = min(max(parsed, spec.range.lowerBound),
                                 spec.range.upperBound)
            params = copy
        }
        text = fmt(params[spec.key])
    }
}
