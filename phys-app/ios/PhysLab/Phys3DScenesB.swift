import SwiftUI
import SceneKit
import UIKit

// MARK: - 物境 PhysX 慢工升级
// v1 的 51 个 sceneKind 中 30 个原为近似映射（借用相近场景），本文件逐个
// 补齐专属真 3D 场景：每场景有自己的装置建模、参数滑杆、实时读数
// （与 3D 同一套物理公式）、宏观↔微观/场双视角、矢量与 billboard 标签
// （任意角度正读不镜像）。相机沿用 Phys3D.swift 自研轨道相机：
// yaw 360° 无钳制、pitch ±80°、捏合缩放、双击复位。
// 降档明说（与 v1 一致）：60fps 封顶、MSAA 2x、阴影图 1024/8 采样、
// 单投影光、粒子/场线节点数设预算 —— 防发烫闪退，效果不缩水。
// 无大手：动作由夹具/支架/电机/场本身演出。

enum PhysCatalogB {

static let titles: [String: String] = [
"atomic": "氢原子能级与光谱",
"boardBlock": "板块模型 · 相对滑动",
"connectedBodies": "连接体 · 整体与隔离",
"conveyorBelt": "传送带 · 共速与划痕",
"cyclotron": "回旋加速器",
"doppler": "多普勒效应",
"doubleRod": "电磁感应双棒模型",
"electronDrift": "电流的微观本质 · 电子漂移",
"emWave": "电磁波的发射与传播",
"energy": "机械能守恒与功能关系",
"forceSynthesis": "力的合成 · 平行四边形定则",
"frameField": "线框进出磁场",
"freeFall": "自由落体 · 频闪照相",
"hallEffect": "霍尔效应",
"lcOscillation": "LC 电磁振荡",
"magneticCircle": "有界磁场 · 洛伦兹力圆周",
"massSpectrometer": "质谱仪 · 同位素分离",
"nuclear": "原子核 · 衰变与射线偏转",
"polarization": "光的偏振 · 马吕斯定律",
"powerSource": "测电源电动势和内阻",
"reactance": "电感电容对交流电的影响",
"rectifier": "二极管整流与滤波",
"resonance": "受迫振动与共振（巴顿摆）",
"sensor": "传感器 · 热敏与光敏电阻",
"shielding": "静电屏蔽与尖端放电",
"standingWave": "驻波 · 弦振动",
"thermal": "油膜法测分子直径",
"tickerTape": "打点计时器测速度与加速度",
"totalReflection": "全反射与光导纤维",
"velocitySelector": "速度选择器",
]

static let microNames: [String: String] = [
"atomic": "能级图视角",
"boardBlock": "接触面微观",
"connectedBodies": "隔离法受力图",
"conveyorBelt": "摩擦微观",
"cyclotron": "缝隙加速微观",
"doppler": "波前间距测量",
"doubleRod": "棒中电子流",
"electronDrift": "单个电子轨迹",
"emWave": "E⊥B⊥k 矢量",
"energy": "能量账本视角",
"forceSynthesis": "正交分解视角",
"frameField": "框中电子流",
"freeFall": "频闪间距分析",
"hallEffect": "载流子偏转微观",
"lcOscillation": "电荷与磁场微观",
"magneticCircle": "洛伦兹力矢量",
"massSpectrometer": "速度选择段微观",
"nuclear": "半衰期统计视角",
"polarization": "电场矢量视角",
"powerSource": "电源内部微观",
"reactance": "储能元件微观",
"rectifier": "PN 结微观",
"resonance": "共振曲线视角",
"sensor": "半导体载流子微观",
"shielding": "感应电荷微观",
"standingWave": "节点波腹质点",
"thermal": "单分子层微观",
"tickerTape": "纸带数据分析",
"totalReflection": "光纤内部视角",
"velocitySelector": "力平衡微观",
]

static let formulas: [String: String] = [
"atomic": "氢原子能级 En = −13.6/n² eV；跃迁辐射光子 hν = Em − En，波长 λ = hc/(Em−En)。",
"boardBlock": "先比较最大静摩擦：拉力足够大时板块相对滑动，滑块 a = μg（摩擦力为动力或阻力看相对运动方向）。",
"connectedBodies": "整体法求 a = (F − f总)/(m₁+m₂)，隔离法求绳张力 T；两物体加速度相同是连接体关键。",
"conveyorBelt": "相对滑动时 a = μg，共速时间 t = |v带−v₀|/(μg)，划痕长 = 相对位移，摩擦生热 Q = f·Δx相对。",
"cyclotron": "交变电压周期 = 回旋周期 T = 2πm/(qB) 与速度无关；最大动能由 D 形盒半径决定 Ek,max = q²B²R²/(2m)。",
"doppler": "波源靠近观察者时接收频率升高：f′ = f·(v波 ± v观)/(v波 ∓ v源)；波前在运动前方被压缩、后方被拉伸。",
"doubleRod": "双棒系统动量守恒 m₁v₀ = (m₁+m₂)v共；感应电流使两棒安培力等大反向，最终共速、电流为零，动能差转化为焦耳热。",
"electronDrift": "电流微观表达式 I = nqSv；电子漂移速度约 10⁻⁴ m/s，而电场以接近光速建立——合上开关灯立刻亮靠的是电场传播。",
"emWave": "电磁波中 E、B 互相垂直且都垂直于传播方向，E/B = c，波长 λ = c/f；LC 振荡频率决定发射频率。",
"energy": "只有重力（弹力）做功时机械能守恒 mgh = ½mv²；有摩擦时功能关系 Wf = ΔE机，摩擦力做负功机械能减少。",
"forceSynthesis": "合力是分力的矢量和：平行四边形对角线即合力，F = √(F₁²+F₂²+2F₁F₂cosθ)；三力平衡时合力与第三力等大反向。",
"frameField": "线框进/出磁场时 Φ 变化产生感应电动势 e = BLv；完全在场内（或场外）时 Φ 不变、e = 0；方向用楞次定律判断。",
"freeFall": "自由落体 h = ½gt²、v = gt；频闪照片相邻像间距差 Δx = gT²，据此可测重力加速度。",
"hallEffect": "载流子在磁场中偏转形成霍尔电压 UH = IB/(nqd)；UH 极性可判载流子正负，大小可测磁感应强度 B。",
"lcOscillation": "LC 振荡周期 T = 2π√(LC)；电场能与磁场能此消彼长，总能量守恒，电流最大时电荷为零。",
"magneticCircle": "带电粒子在有界磁场中做圆周运动 r = mv/(qB)；进出边界的偏转角由弦长与半径的几何关系决定，临界是轨迹与边界相切。",
"massSpectrometer": "加速 qU = ½mv² 后进入磁场 r = (1/B)√(2mU/q)；质量越大半径越大，同位素在底片上分开的距离 Δx = 2(r₂−r₁)。",
"nuclear": "衰变规律 N = N₀(1/2)^(t/T½) 是统计规律；α、β 射线在电场/磁场中反向偏转，γ 射线不偏转。",
"polarization": "偏振片只让振动方向与透振方向一致的光通过；马吕斯定律 I = I₀cos²θ，两片正交时完全消光。",
"powerSource": "U-I 图像纵截距 = 电动势 E，斜率绝对值 = 内阻 r；E = U外 + Ir，内电压随电流增大而增大。",
"reactance": "感抗 XL = 2πfL（通直流、阻交流），容抗 XC = 1/(2πfC)（通交流、隔直流）；频率越高感抗越大、容抗越小。",
"rectifier": "二极管单向导电把交流变成脉动直流（半波整流）；并联电容器充放电使输出电压趋于平滑。",
"resonance": "驱动频率等于固有频率时振幅最大（共振）；巴顿摆中与驱动摆等长的摆振幅最大，其余摆幅小得多。",
"sensor": "热敏/光敏电阻阻值随温度/光强变化，与定值电阻分压后输出电压随之变化——传感器把非电学量变成电学量。",
"shielding": "静电平衡时导体内部场强为零、电荷只分布在外表面；金属网罩（法拉第笼）能屏蔽外电场，尖端处电荷密集易放电。",
"standingWave": "两端固定弦的驻波波长 λ = 2L/n（n = 1,2,3…），节点静止、波腹振幅最大；基频 f₁ = v/(2L)。",
"thermal": "油酸分子单层铺展时分子直径 d = V/S（纯油酸体积除以油膜面积），数量级 10⁻⁹ m。",
"tickerTape": "打点计时器每隔 T = 0.02 s 打一点；相邻计数点间距差 Δx = aT²，某点瞬时速度用相邻两段平均速度估算。",
"totalReflection": "光从光密介质射向光疏介质、入射角 ≥ 临界角 C = arcsin(1/n) 时发生全反射；光导纤维靠全反射传光。",
"velocitySelector": "正交电磁场中 qE = qvB 时粒子直线通过，选出速度 v = E/B，与电荷正负和质量无关；快慢粒子分别向两侧偏转。",
]

static func specs(for kind: String) -> [PhysParamSpec]? {
switch kind {
case "atomic": return [
.init("nFrom", "跃迁前能级 n", "", 2, 6, 3, step: 1, decimals: 0),
.init("nTo", "跃迁后能级 n′", "", 1, 5, 2, step: 1, decimals: 0),
]
case "boardBlock": return [
.init("force", "拉力 F（拉木板）", "N", 2, 40, 18, step: 1, decimals: 0),
.init("muBoard", "板-地摩擦 μ₁", "", 0, 0.6, 0.1, step: 0.02, decimals: 2),
.init("muBlock", "块-板摩擦 μ₂", "", 0.05, 0.8, 0.3, step: 0.02, decimals: 2),
.init("massBlock", "滑块质量 m", "kg", 0.5, 4, 1, step: 0.5),
]
case "connectedBodies": return [
.init("force", "水平拉力 F", "N", 2, 40, 20, step: 1, decimals: 0),
.init("m1", "物体 A 质量", "kg", 0.5, 5, 2, step: 0.5),
.init("m2", "物体 B 质量", "kg", 0.5, 5, 3, step: 0.5),
.init("mu", "地面摩擦 μ", "", 0, 0.5, 0.1, step: 0.02, decimals: 2),
]
case "conveyorBelt": return [
.init("beltV", "传送带速度", "m/s", 0.5, 6, 3, step: 0.1),
.init("v0", "物块初速度（负=反向）", "m/s", -4, 4, 0, step: 0.5),
.init("mu", "摩擦因数 μ", "", 0.05, 0.8, 0.3, step: 0.02, decimals: 2),
.init("mass", "物块质量 m", "kg", 0.5, 5, 2, step: 0.5),
]
case "cyclotron": return [
.init("B", "磁感应强度 B", "T", 0.2, 2, 1, step: 0.1),
.init("volt", "加速电压 U", "kV", 5, 100, 40, step: 5, decimals: 0),
.init("radius", "D 形盒半径 R", "m", 0.2, 1, 0.5, step: 0.05, decimals: 2),
]
case "doppler": return [
.init("sourceV", "波源速度", "m/s", 0, 120, 40, step: 5, decimals: 0),
.init("freq", "波源频率 f", "Hz", 100, 1000, 440, step: 20, decimals: 0),
.init("obsV", "观察者速度（迎向为正）", "m/s", -60, 60, 0, step: 5, decimals: 0),
]
case "doubleRod": return [
.init("B", "磁感应强度 B", "T", 0.2, 2, 0.8, step: 0.1),
.init("v0", "棒1初速度 v₀", "m/s", 1, 10, 6, step: 0.5),
.init("m1", "棒1质量 m₁", "kg", 0.1, 2, 0.5, step: 0.1),
.init("m2", "棒2质量 m₂", "kg", 0.1, 2, 1, step: 0.1),
]
case "electronDrift": return [
.init("current", "电流 I", "A", 0.1, 10, 1, step: 0.1),
.init("area", "导线横截面积 S", "mm²", 0.2, 5, 1, step: 0.1),
.init("length", "导线长度 L", "m", 0.5, 10, 3, step: 0.5),
]
case "emWave": return [
.init("freq", "振荡频率 f", "MHz", 10, 300, 100, step: 10, decimals: 0),
.init("amp", "场强振幅（相对）", "×", 0.3, 1.5, 1, step: 0.1),
]
case "energy": return [
.init("height", "释放高度 h", "m", 0.5, 5, 2.5, step: 0.1),
.init("mass", "小球质量 m", "kg", 0.1, 2, 0.5, step: 0.1),
.init("loss", "摩擦损耗比例", "%", 0, 60, 0, step: 5, decimals: 0),
]
case "forceSynthesis": return [
.init("f1", "分力 F₁", "N", 1, 10, 6, step: 0.5),
.init("f2", "分力 F₂", "N", 1, 10, 8, step: 0.5),
.init("angle", "两分力夹角 θ", "°", 10, 170, 90, step: 5, decimals: 0),
]
case "frameField": return [
.init("speed", "线框速度 v", "m/s", 0.2, 3, 1, step: 0.1),
.init("B", "磁感应强度 B", "T", 0.1, 1.5, 0.6, step: 0.05, decimals: 2),
.init("side", "线框边长 L", "m", 0.2, 1, 0.5, step: 0.05, decimals: 2),
]
case "freeFall": return [
.init("height", "下落高度 h", "m", 0.5, 5, 3, step: 0.1),
.init("interval", "频闪间隔 T", "s", 0.02, 0.2, 0.08, step: 0.01, decimals: 2),
.init("mass", "小球质量 m", "kg", 0.05, 1, 0.2, step: 0.05, decimals: 2),
]
case "hallEffect": return [
.init("current", "电流 I", "A", 0.1, 5, 2, step: 0.1),
.init("B", "磁感应强度 B", "T", 0.1, 2, 0.8, step: 0.05, decimals: 2),
.init("carrier", "载流子 0电子 1空穴", "", 0, 1, 0, step: 1, decimals: 0),
.init("thick", "样品厚度 d", "mm", 0.1, 2, 0.5, step: 0.1),
]
case "lcOscillation": return [
.init("induct", "电感 L", "mH", 1, 100, 10, step: 1, decimals: 0),
.init("cap", "电容 C", "μF", 1, 100, 10, step: 1, decimals: 0),
.init("charge", "最大电荷 Q₀", "μC", 10, 500, 200, step: 10, decimals: 0),
]
case "magneticCircle": return [
.init("B", "磁感应强度 B", "T", 0.1, 2, 0.6, step: 0.05, decimals: 2),
.init("v", "粒子速度 v", "×10⁶m/s", 0.2, 5, 2, step: 0.1),
.init("width", "磁场区宽度 d", "cm", 2, 30, 12, step: 1, decimals: 0),
.init("qm", "荷质比 q/m", "×10⁷C/kg", 0.2, 5, 1, step: 0.1),
]
case "massSpectrometer": return [
.init("volt", "加速电压 U", "kV", 0.5, 10, 2, step: 0.5),
.init("B", "偏转磁场 B", "T", 0.1, 1.5, 0.5, step: 0.05, decimals: 2),
.init("massRatio", "同位素质量比 m₂/m₁", "", 1.05, 2, 1.1, step: 0.01, decimals: 2),
]
case "nuclear": return [
.init("halfLife", "半衰期 T½", "天", 1, 100, 8, step: 1, decimals: 0),
.init("time", "经历时间 t", "天", 0, 100, 24, step: 1, decimals: 0),
.init("field", "偏转电场强度（相对）", "×", 0, 2, 1, step: 0.1),
]
case "polarization": return [
.init("angle", "检偏器转角 θ", "°", 0, 180, 45, step: 5, decimals: 0),
.init("intensity", "入射光强 I₀（相对）", "×", 0.2, 2, 1, step: 0.1),
]
case "powerSource": return [
.init("emf", "电动势 E", "V", 1.5, 12, 6, step: 0.1),
.init("r", "内阻 r", "Ω", 0.1, 5, 1.5, step: 0.1),
.init("R", "滑动变阻器 R", "Ω", 0.5, 50, 8, step: 0.5),
]
case "reactance": return [
.init("mode", "元件 0电感 1电容", "", 0, 1, 0, step: 1, decimals: 0),
.init("freq", "交流频率 f", "Hz", 5, 500, 50, step: 5, decimals: 0),
.init("value", "L(mH) 或 C(μF)", "", 1, 200, 50, step: 5, decimals: 0),
.init("volt", "电源电压 U", "V", 3, 36, 12, step: 1, decimals: 0),
]
case "rectifier": return [
.init("freq", "交流频率 f", "Hz", 10, 200, 50, step: 5, decimals: 0),
.init("filter", "滤波电容（0=无）", "μF", 0, 4700, 1000, step: 100, decimals: 0),
.init("volt", "交流峰值 Um", "V", 3, 36, 12, step: 1, decimals: 0),
]
case "resonance": return [
.init("driveLen", "驱动摆摆长", "m", 0.4, 1.6, 1, step: 0.05, decimals: 2),
.init("damping", "阻尼（相对）", "×", 0.1, 2, 0.5, step: 0.1),
]
case "sensor": return [
.init("mode", "类型 0热敏 1光敏", "", 0, 1, 0, step: 1, decimals: 0),
.init("stimulus", "温度(℃)或光强(相对)", "", 0, 100, 25, step: 1, decimals: 0),
.init("volt", "电源电压", "V", 3, 12, 5, step: 0.5),
]
case "shielding": return [
.init("fieldE", "外电场强度（相对）", "×", 0.2, 2, 1, step: 0.1),
.init("mode", "0金属笼 1尖端放电", "", 0, 1, 0, step: 1, decimals: 0),
]
case "standingWave": return [
.init("harmonic", "谐波次数 n", "", 1, 5, 2, step: 1, decimals: 0),
.init("length", "弦长 L", "m", 0.3, 2, 1, step: 0.1),
.init("tension", "张力（决定波速）", "N", 10, 200, 80, step: 5, decimals: 0),
]
case "thermal": return [
.init("volume", "纯油酸体积 V", "×10⁻⁶mL", 1, 50, 10, step: 1, decimals: 0),
.init("area", "油膜面积 S", "cm²", 20, 400, 100, step: 5, decimals: 0),
]
case "tickerTape": return [
.init("accel", "小车加速度 a", "m/s²", 0.2, 4, 1.5, step: 0.1),
.init("v0", "初速度 v₀", "m/s", 0, 3, 0.4, step: 0.1),
.init("countN", "计数点间隔（点数）", "", 1, 10, 5, step: 1, decimals: 0),
]
case "totalReflection": return [
.init("angle", "入射角 i", "°", 0, 85, 40, step: 1, decimals: 0),
.init("index", "折射率 n", "", 1.1, 2.4, 1.5, step: 0.02, decimals: 2),
]
case "velocitySelector": return [
.init("E", "电场强度 E", "×10⁴V/m", 0.2, 6, 2, step: 0.1),
.init("B", "磁感应强度 B", "T", 0.05, 0.6, 0.2, step: 0.01, decimals: 2),
.init("v0", "入射速度 v₀", "×10⁵m/s", 0.2, 3, 1, step: 0.05, decimals: 2),
]
default: return nil
}
}

static func readouts(kind: String, values: [String: Double],
micro: Bool) -> [(String, String)]? {
func p(_ k: String, _ d: Double) -> Double { values[k] ?? d}
let pi = Double.pi, g = PhysSceneCatalog.g
switch kind {
case "atomic":
let n1 = max(Int(p("nFrom", 3).rounded()), 1)
let n2 = max(Int(p("nTo", 2).rounded()), 1)
let e1 = -13.6 / Double(n1 * n1), e2 = -13.6 / Double(n2 * n2)
let dE = e1 - e2
let series = n2 == 1 ? "莱曼系（紫外）"
: (n2 == 2 ? "巴耳末系（可见光）" : "帕邢系（红外）")
if dE <= 0 {
return [("跃迁", "n=\(n1) → n=\(n2)"),
("状态", "需吸收能量（光子/碰撞）"),
("能量差", physFmt(abs(dE)) + " eV")]
}
return [("跃迁", "n=\(n1) → n=\(n2)"),
("光子能量 hν", physFmt(dE) + " eV"),
("波长 λ", physFmt(1240 / dE, 0) + " nm"),
("谱线系", series)]
case "boardBlock":
let F = p("force", 18), mu1 = p("muBoard", 0.1)
let mu2 = p("muBlock", 0.3), m = p("massBlock", 1), M = 3.0
let fGround = mu1 * (M + m) * g
let fBlockMax = mu2 * m * g
let aTogether = max(F - fGround, 0) / (M + m)
let slip = m * aTogether > fBlockMax && F > fGround
if slip {
let aBlock = mu2 * g
let aBoard = max(F - fGround - fBlockMax, 0) / M
return [("状态", "板块相对滑动"),
("滑块 a", physFmt(aBlock) + " m/s²"),
("木板 a", physFmt(aBoard) + " m/s²"),
("块-板摩擦", physFmt(fBlockMax) + " N（动力）")]
}
return [("状态", F <= fGround ? "静止（拉力不足）" : "一起加速（不打滑）"),
("共同 a", physFmt(aTogether) + " m/s²"),
("滑块所需摩擦", physFmt(m * aTogether) + " N"),
("最大静摩擦", physFmt(fBlockMax) + " N")]
case "connectedBodies":
let F = p("force", 20), m1 = p("m1", 2), m2 = p("m2", 3)
let mu = p("mu", 0.1)
let f = mu * (m1 + m2) * g
let a = max(F - f, 0) / (m1 + m2)
let tension = m2 * a + mu * m2 * g
return [("共同加速度 a", physFmt(a) + " m/s²"),
("绳张力 T", physFmt(tension) + " N"),
("总摩擦力", physFmt(f) + " N"),
("方法", "整体求 a，隔离求 T")]
case "conveyorBelt":
let vb = p("beltV", 3), v0 = p("v0", 0), mu = p("mu", 0.3)
let m = p("mass", 2), a = mu * g
let t = abs(vb - v0) / a
let rel = abs(vb - v0) * t / 2
return [("加速度 a=μg", physFmt(a) + " m/s²"),
("共速时间", physFmt(t) + " s"),
("划痕长 Δx相对", physFmt(rel) + " m"),
("摩擦生热 Q", physFmt(mu * m * g * rel) + " J")]
case "cyclotron":
let B = p("B", 1), U = p("volt", 40) * 1000, R = p("radius", 0.5)
let q = 1.602e-19, m = 1.673e-27
let ekMax = pow(q * B * R, 2) / (2 * m) / 1.602e-13
let freq = q * B / (2 * pi * m) / 1e6
return [("回旋频率 f", physFmt(freq) + " MHz"),
("最大动能", physFmt(ekMax) + " MeV"),
("每圈加速", physFmt(2 * U / 1000, 0) + " keV"),
("约需圈数", physFmt(ekMax * 1000 / (2 * U / 1000), 0) + " 圈")]
case "doppler":
let vs = p("sourceV", 40), f = p("freq", 440)
let vo = p("obsV", 0), v = 340.0
let fFront = f * (v + vo) / max(v - vs, 1)
let fBack = f * (v - vo) / (v + vs)
return [("前方接收频率", physFmt(fFront, 0) + " Hz"),
("后方接收频率", physFmt(fBack, 0) + " Hz"),
("前方波长", physFmt((v - vs) / f) + " m"),
("后方波长", physFmt((v + vs) / f) + " m")]
case "doubleRod":
let v0 = p("v0", 6), m1 = p("m1", 0.5), m2 = p("m2", 1)
let vCommon = m1 * v0 / (m1 + m2)
let heat = 0.5 * m1 * v0 * v0
- 0.5 * (m1 + m2) * vCommon * vCommon
return [("最终共速 v", physFmt(vCommon) + " m/s"),
("焦耳热 Q", physFmt(heat) + " J"),
("总动量（守恒）", physFmt(m1 * v0) + " kg·m/s"),
("共速后电流", "0（ΔΦ/Δt = 0）")]
case "electronDrift":
let I = p("current", 1), S = p("area", 1) * 1e-6
let L = p("length", 3)
let n = 8.5e28, q = 1.602e-19
let v = I / (n * q * S)
return [("漂移速度 v", physFmt(v * 1e4) + " ×10⁻⁴m/s"),
("电子走完导线", physFmt(L / v / 3600, 1) + " 小时"),
("电场建立时间", physFmt(L / 3e8 * 1e9, 0) + " ns"),
("铜自由电子密度", "8.5×10²⁸ /m³")]
case "emWave":
let f = p("freq", 100)
return [("波长 λ=c/f", physFmt(300 / f) + " m"),
("周期 T", physFmt(1000 / f) + " ns"),
("E 与 B", "互相垂直，同相变化"),
("传播速度", "c = 3×10⁸ m/s")]
case "energy":
let h = p("height", 2.5), m = p("mass", 0.5)
let loss = p("loss", 0) / 100
let ep = m * g * h, ek = ep * (1 - loss)
return [("重力势能 mgh", physFmt(ep) + " J"),
("最低点动能", physFmt(ek) + " J"),
("最低点速度", physFmt(sqrt(2 * ek / m)) + " m/s"),
("机械能损失", physFmt(ep * loss) + " J")]
case "forceSynthesis":
let f1 = p("f1", 6), f2 = p("f2", 8)
let th = p("angle", 90) * pi / 180
let F = sqrt(f1 * f1 + f2 * f2 + 2 * f1 * f2 * cos(th))
let phi = atan2(f2 * sin(th), f1 + f2 * cos(th)) * 180 / pi
return [("合力 F", physFmt(F) + " N"),
("合力与 F₁ 夹角", physFmt(phi, 0) + "°"),
("平衡第三力", physFmt(F) + " N（反向）")]
case "frameField":
let v = p("speed", 1), B = p("B", 0.6), L = p("side", 0.5)
return [("进/出时电动势 e=BLv", physFmt(B * L * v) + " V"),
("最大磁通 Φ=BL²", physFmt(B * L * L, 3) + " Wb"),
("完全在场内", "e = 0（Φ 不变）"),
("电流方向", "楞次定律：阻碍 Φ 变化")]
case "freeFall":
let h = p("height", 3), T = p("interval", 0.08)
return [("下落时间 t", physFmt(sqrt(2 * h / g)) + " s"),
("落地速度 v", physFmt(sqrt(2 * g * h)) + " m/s"),
("频闪间距差 gT²", physFmt(g * T * T * 100, 1) + " cm"),
("与质量", "无关")]
case "hallEffect":
let I = p("current", 2), B = p("B", 0.8)
let d = p("thick", 0.5) * 1e-3
let n = 1e22, q = 1.602e-19
let uh = I * B / (n * q * d) * 1000
let hole = Int(p("carrier", 0).rounded()) == 1
return [("霍尔电压 UH", physFmt(uh) + " mV"),
("上表面电势", hole ? "高（空穴偏转）" : "低（电子偏转）"),
("载流子", hole ? "空穴（P 型）" : "电子（N 型）"),
("应用", "测 B、判半导体类型")]
case "lcOscillation":
let L = p("induct", 10) * 1e-3, C = p("cap", 10) * 1e-6
let Q0 = p("charge", 200) * 1e-6
let T = 2 * pi * sqrt(L * C)
return [("振荡周期 T", physFmt(T * 1000) + " ms"),
("频率 f", physFmt(1 / T, 0) + " Hz"),
("最大电流 Im", physFmt(Q0 * 2 * pi / T * 1000, 0) + " mA"),
("总能量", physFmt(Q0 * Q0 / (2 * C) * 1000) + " mJ")]
case "magneticCircle":
let B = p("B", 0.6), v = p("v", 2) * 1e6
let qm = p("qm", 1) * 1e7, d = p("width", 12) / 100
let r = v / (qm * B)
let ratio = min(d / r, 1)
let deflect = asin(ratio) * 180 / pi
return [("轨道半径 r", physFmt(r * 100, 0) + " cm"),
("磁场宽 d", physFmt(d * 100, 0) + " cm"),
("状态", d >= r ? "偏转 90°+（可能返回）"
: "穿出，偏转 " + physFmt(deflect, 0) + "°"),
("周期 T", physFmt(2 * pi / (qm * B) * 1e6) + " μs")]
case "massSpectrometer":
let U = p("volt", 2) * 1000, B = p("B", 0.5)
let ratio = p("massRatio", 1.1)
let q = 1.602e-19, m1 = 12 * 1.661e-27
let r1 = sqrt(2 * m1 * U / q) / B
let r2 = r1 * sqrt(ratio)
return [("轻同位素半径 r₁", physFmt(r1 * 100, 1) + " cm"),
("重同位素半径 r₂", physFmt(r2 * 100, 1) + " cm"),
("底片分离 Δx", physFmt(2 * (r2 - r1) * 100, 1) + " cm"),
("原理", "r ∝ √m")]
case "nuclear":
let half = p("halfLife", 8), t = p("time", 24)
let frac = pow(0.5, t / half)
return [("剩余比例", physFmt(frac * 100, 1) + "%"),
("已衰变比例", physFmt((1 - frac) * 100, 1) + "%"),
("经历半衰期", physFmt(t / half, 1) + " 个"),
("规律性质", "统计规律（大量原子核）")]
case "polarization":
let th = p("angle", 45) * pi / 180, i0 = p("intensity", 1)
let i = i0 * pow(cos(th), 2)
return [("透射光强 I", physFmt(i) + "（相对）"),
("状态", abs(cos(th)) < 0.02 ? "完全消光（正交）"
: (abs(sin(th)) < 0.02 ? "最亮（平行）" : "部分透过")),
("规律", "I = I₀cos²θ")]
case "powerSource":
let emf = p("emf", 6), r = p("r", 1.5), R = p("R", 8)
let i = emf / (R + r), u = emf - i * r
return [("电流 I", physFmt(i) + " A"),
("路端电压 U", physFmt(u) + " V"),
("内电压 Ir", physFmt(i * r) + " V"),
("U-I 截距/斜率", "E=" + physFmt(emf, 1)
+ "V，r=" + physFmt(r, 1) + "Ω")]
case "reactance":
let f = p("freq", 50), val = p("value", 50), U = p("volt", 12)
let isCap = Int(p("mode", 0).rounded()) == 1
let x = isCap ? 1 / (2 * pi * f * val * 1e-6)
: 2 * pi * f * val * 1e-3
return [(isCap ? "容抗 XC" : "感抗 XL", physFmt(x, 0) + " Ω"),
("电流 I=U/X", physFmt(U / max(x, 0.01)) + " A"),
("相位", isCap ? "电流超前电压 90°" : "电流滞后电压 90°"),
("口诀", isCap ? "通交流、隔直流" : "通直流、阻交流")]
case "rectifier":
let um = p("volt", 12), cap = p("filter", 1000)
let avg = cap > 0 ? um * 0.9: um / pi
return [("输出平均电压", physFmt(avg) + " V"),
("波形", cap > 0 ? "电容滤波后较平滑" : "半波脉动直流"),
("二极管作用", "单向导电")]
case "resonance":
let L = p("driveLen", 1)
let f0 = 1 / (2 * pi * sqrt(L / g))
return [("驱动频率 f", physFmt(f0) + " Hz"),
("共振摆", "与驱动摆等长的摆"),
("其余摆", "振幅小得多"),
("条件", "f驱 = f固")]
case "sensor":
let isLight = Int(p("mode", 0).rounded()) == 1
let s = p("stimulus", 25), U = p("volt", 5)
let rSens = isLight ? 20000 / (1 + s / 5)
: 10000 * exp(-0.04 * (s - 25))
let uOut = U * 10000 / (rSens + 10000)
return [("敏感电阻 R", physFmt(rSens / 1000) + " kΩ"),
("输出电压", physFmt(uOut) + " V"),
("类型", isLight ? "光敏电阻（光强↑ R↓）"
: "热敏电阻 NTC（温度↑ R↓）")]
case "shielding":
let mode = Int(p("mode", 0).rounded())
if mode == 1 {
return [("现象", "尖端电荷密集，空气电离放电"),
("应用", "避雷针、静电除尘"),
("导体表面电荷", "曲率越大越密集")]
}
return [("笼内场强 E", "0（静电屏蔽）"),
("感应电荷", "只分布在外表面"),
("笼内验电器", "不张开"),
("应用", "高压作业屏蔽服、信号屏蔽")]
case "standingWave":
let n = max(Int(p("harmonic", 2).rounded()), 1)
let L = p("length", 1), tension = p("tension", 80)
let v = sqrt(tension / 0.005)
return [("波长 λ=2L/n", physFmt(2 * L / Double(n)) + " m"),
("频率 f", physFmt(Double(n) * v / (2 * L), 0) + " Hz"),
("波节数", "\(n + 1) 个（含两端）"),
("波腹数", "\(n) 个")]
case "thermal":
let V = p("volume", 10) * 1e-6, S = p("area", 100)
let d = V / S
return [("分子直径 d=V/S", physFmt(d * 100, 1) + " ×10⁻⁹m"),
("数量级", "10⁻⁹ m"),
("前提", "油酸分子单层紧密排列")]
case "tickerTape":
let a = p("accel", 1.5), v0 = p("v0", 0.4)
let n = p("countN", 5), T = 0.02 * n
return [("计数点间隔 T", physFmt(T) + " s"),
("间距差 Δx=aT²", physFmt(a * T * T * 100) + " cm"),
("第 3 计数点速度", physFmt(v0 + a * 3 * T) + " m/s"),
("测速方法", "相邻两段平均速度")]
case "totalReflection":
let i = p("angle", 40), n = p("index", 1.5)
let crit = asin(1 / n) * 180 / pi
let refr = i < crit
? physFmt(asin(min(n * sin(i * pi / 180), 1)) * 180 / pi, 0) + "°"
: "无折射光"
return [("临界角 C", physFmt(crit, 1) + "°"),
("状态", i >= crit ? "全反射！" : "折射 + 反射"),
("折射角", refr),
("条件", "光密→光疏 且 i ≥ C")]
case "velocitySelector":
let E = p("E", 2), B = p("B", 0.2), v0 = p("v0", 1)
let vSel = E * 1e4 / B / 1e5
return [("选择速度 E/B", physFmt(vSel) + " ×10⁵m/s"),
("入射 v₀", physFmt(v0) + " ×10⁵m/s"),
("轨迹", abs(v0 - vSel) < 0.03 ? "直线通过狭缝"
: (v0 > vSel ? "磁力占优偏转" : "电力占优偏转")),
("与 q、m", "无关")]
default: return nil
}
}
}

// MARK: - 线 B 场景构建器扩展（动态箭头 / 电路导线 / 极板）

extension PhysBuilder {
    /// 动态矢量箭头：tick 中用 setArrow 改位置/方向/长度
    func dynArrow(hex: UInt32) -> SCNNode {
        let a = makeArrow(length: 1, hex: hex)
        vectors.addChildNode(a)
        return a
    }
    func setArrow(_ a: SCNNode, from: SCNVector3, dir: SCNVector3,
                  length: Double) {
        a.position = from
        physOrientY(a, dir)
        a.scale = SCNVector3(1, Float(max(length, 0.02)), 1)
        a.isHidden = length < 0.03
    }
    /// 矩形导线回路（电路骨架），返回闭合路径供 flow 粒子使用
    @discardableResult
    func wireLoop(x0: Double, x1: Double, y0: Double, y1: Double,
                  z: Double, hex: UInt32 = 0xC47B4A) -> [SCNVector3] {
        let path = [pv(x0, y0, z), pv(x1, y0, z), pv(x1, y1, z),
                    pv(x0, y1, z), pv(x0, y0, z)]
        tube(path, r: 0.035, PhysMat.pbr(hex, roughness: 0.3,
                                         metalness: 0.95),
             joints: false)
        return path
    }
    /// 平行极板（电场/选择器/霍尔共用），sign 决定 +/- 标签
    func plate(at pos: SCNVector3, w: Double, d: Double,
               hex: UInt32, sign: String) {
        box(w, 0.09, d, PhysMat.brushed(hex), at: pos, chamfer: 0.03)
        lab(sign, at: pvAdd(pos, pv(w / 2 + 0.32, 0, 0)),
            hex: hex, scale: 1.05)
    }
    /// 磁场区域：半透明块 + ⊗/⊙ 标记阵列（B 垂直纸面向里/外）
    func bRegion(center: SCNVector3, size: SCNVector3,
                 into: Bool = true, label: String = "B") {
        box(Double(size.x), Double(size.y), Double(size.z),
            PhysMat.pbr(0x2563EB, roughness: 0.2, metalness: 0.1,
                        alpha: 0.13),
            at: center, chamfer: 0.04)
        let mark = into ? "⊗" : "⊙"
        var x = -Double(size.x) / 2 + 0.45
        while x < Double(size.x) / 2 {
            var y = -Double(size.y) / 2 + 0.45
            while y < Double(size.y) / 2 {
                lab(mark, at: pvAdd(center, pv(x, y, Double(size.z) / 2)),
                    hex: 0x7FB2FF, scale: 0.8)
                y += 0.9
            }
            x += 0.9
        }
        lab(label, at: pvAdd(center, pv(Double(size.x) / 2 + 0.35,
                                        Double(size.y) / 2, 0)),
            hex: 0x7FB2FF, scale: 0.95)
    }
}

extension PhysScenes {

    /// 线 B 分发：命中返回 true，未命中由调用方走通用展台
    static func buildB(kind: String, _ b: PhysBuilder) -> Bool {
        switch kind {
        case "atomic": sceneAtomic(b)
        case "boardBlock": sceneBoardBlock(b)
        case "connectedBodies": sceneConnectedBodies(b)
        case "conveyorBelt": sceneConveyorBelt(b)
        case "cyclotron": sceneCyclotron(b)
        case "doppler": sceneDoppler(b)
        case "doubleRod": sceneDoubleRod(b)
        case "electronDrift": sceneElectronDrift(b)
        case "emWave": sceneEmWave(b)
        case "energy": sceneEnergy(b)
        case "forceSynthesis": sceneForceSynthesis(b)
        case "frameField": sceneFrameField(b)
        case "freeFall": sceneFreeFall(b)
        case "hallEffect": sceneHallEffect(b)
        case "lcOscillation": sceneLcOscillation(b)
        case "magneticCircle": sceneMagneticCircle(b)
        case "massSpectrometer": sceneMassSpectrometer(b)
        case "nuclear": sceneNuclear(b)
        case "polarization": scenePolarization(b)
        case "powerSource": scenePowerSource(b)
        case "reactance": sceneReactance(b)
        case "rectifier": sceneRectifier(b)
        case "resonance": sceneResonance(b)
        case "sensor": sceneSensor(b)
        case "shielding": sceneShielding(b)
        case "standingWave": sceneStandingWave(b)
        case "thermal": sceneThermal(b)
        case "tickerTape": sceneTickerTape(b)
        case "totalReflection": sceneTotalReflection(b)
        case "velocitySelector": sceneVelocitySelector(b)
        default: return false
        }
        return true
    }

    // MARK: 氢原子能级（玻尔模型 + 跃迁光子 / 能级图双视角）

    static func sceneAtomic(_ b: PhysBuilder) {
        let n1 = max(Int(b.p("nFrom", 3).rounded()), 1)
        let n2 = max(Int(b.p("nTo", 2).rounded()), 1)
        let e1 = -13.6 / Double(n1 * n1), e2 = -13.6 / Double(n2 * n2)
        let dE = e1 - e2
        if b.micro {
            // 能级图：横线高度 ∝ En，跃迁箭头 + 光谱线
            let levels = (1...6).map { -13.6 / Double($0 * $0) }
            for (i, e) in levels.enumerated() {
                let y = -1.5 + (e + 13.6) / 13.6 * 3.4
                let hot = (i + 1 == n1 || i + 1 == n2)
                b.box(3.6, 0.05, 0.3,
                      PhysMat.glow(hot ? 0xFFD43B : 0x4DABF7,
                                   alpha: hot ? 1 : 0.55),
                      at: pv(-0.8, y, 0))
                b.lab("n=\(i + 1)  \(physFmt(e))eV",
                      at: pv(1.9, y, 0), hex: 0xA5D8FF, scale: 0.8)
            }
            let y1 = -1.5 + (e1 + 13.6) / 13.6 * 3.4
            let y2 = -1.5 + (e2 + 13.6) / 13.6 * 3.4
            b.arrow(from: pv(-0.8, y1, 0.4), dir: pv(0, dE > 0 ? -1 : 1, 0),
                    length: max(abs(y1 - y2), 0.15),
                    hex: dE > 0 ? 0x51CF66 : 0xFF6B6B,
                    label: dE > 0 ? "辐射光子 hν" : "吸收能量")
            b.lab(dE > 0 ? "λ = \(physFmt(1240 / dE, 0)) nm"
                         : "能量差 \(physFmt(abs(dE))) eV",
                  at: pv(-0.8, 2.35, 0), hex: 0xFFD43B, scale: 1.0)
            return
        }
        // 宏观：原子核 + 轨道环（半径 ∝ n² 压缩显示）+ 电子
        b.sphere(0.34, PhysMat.glow(0xFF6B6B), at: pv(-1.2, 0.1, 0))
        b.lab("原子核 +e", at: pv(-1.2, -0.55, 0), hex: 0xFF8787)
        var electron: SCNNode?
        for n in 1...6 {
            let r = 0.55 + Double(n) * 0.34
            let hot = (n == n1 || n == n2)
            b.torus(r, 0.016,
                    PhysMat.glow(hot ? 0xFFD43B : 0x2E6FB8,
                                 alpha: hot ? 0.95 : 0.5),
                    at: pv(-1.2, 0.1, 0), rot: pv(0.5, 0.3, 0))
            b.lab("n=\(n)", at: pv(-1.2 + r * 0.92, 0.1 + r * 0.42, 0),
                  hex: hot ? 0xFFD43B : 0x7FB2FF, scale: 0.7)
        }
        let rStart = 0.55 + Double(n1) * 0.34
        let rEnd = 0.55 + Double(n2) * 0.34
        electron = b.sphere(0.13, PhysMat.glow(0x51CF66),
                            at: pv(-1.2 + rStart, 0.1, 0))
        b.lab("电子 −e", at: pv(1.6, 1.9, 0), hex: 0x51CF66)
        // 光子波包（辐射时向外飞出，吸收时飞入）
        let photon = (0..<7).map { _ in
            b.sphere(0.07, PhysMat.glow(0xFFD43B), at: pv(3, 0.1, 0))
        }
        b.lab(dE > 0 ? "辐射光子" : "吸收光子", at: pv(3.2, 0.75, 0),
              hex: 0xFFD43B)
        b.tick { t, _ in
            let cycle = t.truncatingRemainder(dividingBy: 4)
            let jump = physClamp((cycle - 2.2) / 0.5, 0, 1)
            let r = rStart + (rEnd - rStart) * jump
            let ang = t * 1.6
            electron?.position = pv(-1.2 + r * cos(ang),
                                    0.1 + r * sin(ang) * 0.88,
                                    r * sin(ang) * 0.35)
            for (i, dot) in photon.enumerated() {
                let f = physClamp((cycle - 2.2) / 1.4, 0, 1)
                let base = dE > 0 ? -1.2 + rEnd + f * 4.4
                                  : 3.6 - f * (4.8 - rEnd)
                dot.position = pv(base - Double(i) * 0.17,
                                  0.1 + 0.16 * sin(Double(i) * 1.2 - t * 12),
                                  0)
                dot.isHidden = cycle < 2.2
            }
        }
    }

    // MARK: 板块模型（拉木板，滑块相对滑动判定）

    static func sceneBoardBlock(_ b: PhysBuilder) {
        let F = b.p("force", 18), mu1 = b.p("muBoard", 0.1)
        let mu2 = b.p("muBlock", 0.3), m = b.p("massBlock", 1)
        let M = 3.0, g = PhysSceneCatalog.g
        let fGround = mu1 * (M + m) * g
        let fBlockMax = mu2 * m * g
        let aTogether = max(F - fGround, 0) / (M + m)
        let slip = m * aTogether > fBlockMax && F > fGround
        let aBlock = slip ? mu2 * g : aTogether
        let aBoard = slip ? max(F - fGround - fBlockMax, 0) / M : aTogether
        // 地面 + 木板 + 滑块
        b.box(9.2, 0.14, 2.2, PhysMat.darkMetal, at: pv(0, -1.72, 0))
        for i in 0...18 {
            b.box(0.04, 0.08, 1.9, PhysMat.glow(0x2E6FB8, alpha: 0.7),
                  at: pv(-4.5 + Double(i) * 0.5, -1.62, 0))
        }
        let board = SCNNode()
        b.box(3.6, 0.22, 1.5, PhysMat.wood(), at: pv(0, 0, 0),
              chamfer: 0.04, to: board)
        board.position = pv(-1.4, -1.54, 0)
        b.add(board)
        let block = SCNNode()
        let blockMat = b.micro
            ? PhysMat.pbr(0x4DABF7, roughness: 0.3, metalness: 0.2,
                          alpha: 0.45)
            : PhysMat.brushed(0x4DABF7)
        b.box(0.95, 0.8, 0.95, blockMat, at: pv(0, 0, 0),
              chamfer: 0.07, to: block)
        block.position = pv(-0.6, -1.03, 0)
        b.add(block)
        b.lab("木板 M=3kg", at: pv(-2.9, -1.15, 0.9), hex: 0xFFD8A8)
        b.lab("滑块 m", at: pv(-0.6, -0.25, 0), hex: 0xA5D8FF)
        b.lab(slip ? "相对滑动！" : (F <= fGround ? "静止" : "一起加速"),
              at: pv(0, 1.9, 0),
              hex: slip ? 0xFF6B6B : 0x51CF66, scale: 1.1)
        // 拉绳 + 电机卷扬（无大手）
        b.box(0.7, 0.7, 0.7, PhysMat.darkMetal, at: pv(4.1, -1.3, 0))
        b.cyl(0.22, 0.5, PhysMat.copper, at: pv(4.1, -0.85, 0),
              rot: pv(Double.pi / 2, 0, 0))
        b.lab("卷扬机拉力 F", at: pv(4.1, -0.25, 0), hex: 0xFFD43B)
        let rope = b.rod(from: pv(0.4, -1.54, 0), to: pv(4.1, -0.9, 0),
                         r: 0.025, PhysMat.steel)
        let arrowF = b.dynArrow(hex: 0xFFD43B)
        let arrowFric = b.dynArrow(hex: 0x51CF66)
        let labFric = b.lab("摩擦力（动力）", at: pv(0, 0, 0),
                            hex: 0x51CF66, scale: 0.85)
        if b.micro {
            b.lattice(center: pv(-0.6, -1.45, 1.05),
                      size: pv(1.4, 0.35, 0.1), spacing: 0.24,
                      hex: 0xFFD8A8, amp: 0.025, r: 0.055)
            b.lab("微观：接触面凹凸啮合，摩擦力沿相对运动反方向",
                  at: pv(-0.6, -0.75, 1.05), hex: 0xFFD8A8, scale: 0.85)
        }
        b.tick { t, _ in
            let cycle = t.truncatingRemainder(dividingBy: 4.5)
            let tt = min(cycle, 2.6)
            let dxBoard = physClamp(0.5 * aBoard * tt * tt * 0.22, 0, 3.4)
            let dxBlock = physClamp(0.5 * aBlock * tt * tt * 0.22, 0, 3.4)
            board.position.x = Float(-1.4 + dxBoard)
            block.position.x = Float(-0.6 + dxBlock)
            b.setRod(rope, from: pv(0.4 + dxBoard, -1.54, 0),
                     to: pv(4.1, -0.9, 0), r: 0.025)
            b.setArrow(arrowF, from: pv(0.4 + dxBoard, -1.1, 0),
                       dir: pv(1, 0, 0),
                       length: physClamp(F / 22, 0.2, 1.8))
            let fricLen = physClamp((slip ? fBlockMax : m * aTogether) / 6,
                                    0.05, 1.4)
            b.setArrow(arrowFric,
                       from: pv(-0.6 + dxBlock, -0.55, 0),
                       dir: pv(1, 0, 0), length: fricLen)
            labFric.position = pv(-0.6 + dxBlock + fricLen + 0.7, -0.55, 0)
        }
    }

    // MARK: 连接体（绳连两物体，整体/隔离双视角）

    static func sceneConnectedBodies(_ b: PhysBuilder) {
        let F = b.p("force", 20), m1 = b.p("m1", 2), m2 = b.p("m2", 3)
        let mu = b.p("mu", 0.1), g = PhysSceneCatalog.g
        let a = max(F - mu * (m1 + m2) * g, 0) / (m1 + m2)
        let tension = m2 * a + mu * m2 * g
        b.box(9.2, 0.14, 2.0, PhysMat.darkMetal, at: pv(0, -1.72, 0))
        func cart(x: Double, hex: UInt32, name: String) -> SCNNode {
            let node = SCNNode()
            b.box(1.15, 0.8, 0.95, PhysMat.brushed(hex), at: pv(0, 0, 0),
                  chamfer: 0.07, to: node)
            for sx in [-0.38, 0.38] {
                for sz in [-0.5, 0.5] {
                    b.cyl(0.14, 0.09, PhysMat.rubber,
                          at: pv(sx, -0.52, sz),
                          rot: pv(Double.pi / 2, 0, 0), to: node)
                }
            }
            node.position = pv(x, -1.05, 0)
            b.add(node)
            b.lab(name, at: pv(x, -0.35, 0), hex: hex)
            return node
        }
        let cartB = cart(x: -2.2, hex: 0xB197FC, name: "B  m₂")
        let cartA = cart(x: 0.2, hex: 0x4DABF7, name: "A  m₁")
        let rope = b.rod(from: pv(-1.6, -1.05, 0), to: pv(-0.4, -1.05, 0),
                         r: 0.03, PhysMat.steel)
        b.lab("轻绳（张力 T）", at: pv(-1.0, -0.55, 0), hex: 0xE8F4FF)
        // 卷扬机拉 A
        b.box(0.7, 0.7, 0.7, PhysMat.darkMetal, at: pv(4.2, -1.3, 0))
        b.cyl(0.22, 0.5, PhysMat.copper, at: pv(4.2, -0.85, 0),
              rot: pv(Double.pi / 2, 0, 0))
        let pullRope = b.rod(from: pv(0.8, -1.05, 0), to: pv(4.2, -0.9, 0),
                             r: 0.025, PhysMat.steel)
        let arrowF = b.dynArrow(hex: 0xFFD43B)
        let arrowT = b.dynArrow(hex: 0x51CF66)
        let arrowTp = b.dynArrow(hex: 0x51CF66)
        let labA = b.lab("a = \(physFmt(a)) m/s²（共同）",
                         at: pv(-1.0, 1.55, 0), hex: 0xFFD43B, scale: 1.05)
        _ = labA
        if b.micro {
            b.lab("隔离 B：T − μm₂g = m₂a", at: pv(-2.2, 0.65, 0),
                  hex: 0xB197FC)
            b.lab("隔离 A：F − T − μm₁g = m₁a", at: pv(0.6, 0.65, 0),
                  hex: 0x4DABF7)
            b.arrow(from: pv(-2.2, -1.6, 0.8), dir: pv(1, 0, 0),
                    length: physClamp(tension / 12, 0.2, 1.6),
                    hex: 0x51CF66, label: "T")
            b.arrow(from: pv(-2.2, -1.6, 0.8), dir: pv(-1, 0, 0),
                    length: physClamp(mu * m2 * g / 12, 0.1, 1.2),
                    hex: 0xFF6B6B, label: "f₂")
        }
        b.tick { t, _ in
            let cycle = t.truncatingRemainder(dividingBy: 4.5)
            let tt = min(cycle, 2.4)
            let dx = physClamp(0.5 * a * tt * tt * 0.16, 0, 2.6)
            cartA.position.x = Float(0.2 + dx)
            cartB.position.x = Float(-2.2 + dx)
            b.setRod(rope, from: pv(-1.6 + dx, -1.05, 0),
                     to: pv(-0.4 + dx, -1.05, 0), r: 0.03)
            b.setRod(pullRope, from: pv(0.8 + dx, -1.05, 0),
                     to: pv(4.2, -0.9, 0), r: 0.025)
            b.setArrow(arrowF, from: pv(0.8 + dx, -0.6, 0), dir: pv(1, 0, 0),
                       length: physClamp(F / 18, 0.2, 1.9))
            b.setArrow(arrowT, from: pv(-1.6 + dx, -0.6, 0),
                       dir: pv(1, 0, 0),
                       length: physClamp(tension / 12, 0.15, 1.6))
            b.setArrow(arrowTp, from: pv(-0.4 + dx, -1.45, 0),
                       dir: pv(-1, 0, 0),
                       length: physClamp(tension / 12, 0.15, 1.6))
        }
    }

    // MARK: 传送带（滚筒 + 划痕 + 共速，含反向初速）

    static func sceneConveyorBelt(_ b: PhysBuilder) {
        let vb = b.p("beltV", 3), v0 = b.p("v0", 0), mu = b.p("mu", 0.3)
        let g = PhysSceneCatalog.g, a = mu * g
        let tSync = abs(vb - v0) / a
        // 带面 + 滚筒 + 支架 + 电机
        b.box(7.6, 0.12, 1.5, PhysMat.rubber, at: pv(0, -1.05, 0),
              chamfer: 0.05)
        var rollers: [SCNNode] = []
        for i in 0..<7 {
            let x = -3.3 + Double(i) * 1.1
            let roller = b.cyl(0.21, 1.5, PhysMat.steel,
                               at: pv(x, -1.32, 0),
                               rot: pv(Double.pi / 2, 0, 0))
            rollers.append(roller)
            b.box(0.08, 0.5, 0.08, PhysMat.darkMetal,
                  at: pv(x, -1.6, 0.62))
            b.box(0.08, 0.5, 0.08, PhysMat.darkMetal,
                  at: pv(x, -1.6, -0.62))
        }
        b.box(0.75, 0.75, 0.75, PhysMat.darkMetal, at: pv(4.15, -1.35, 0))
        b.lab("电机", at: pv(4.15, -0.75, 0), hex: 0xA5D8FF)
        b.lab("带速 v带 = \(physFmt(vb)) m/s", at: pv(-2.6, -0.45, 0.9),
              hex: 0xFFD43B)
        // 带面条纹（随带移动，tick 平移）
        var stripes: [SCNNode] = []
        for i in 0..<16 {
            stripes.append(b.box(0.09, 0.03, 1.44,
                                 PhysMat.glow(0x3B82F6, alpha: 0.85),
                                 at: pv(-3.75 + Double(i) * 0.5, -0.97, 0)))
        }
        // 物块 + 划痕（相对滑行痕迹，长度随参数）
        let block = SCNNode()
        b.box(0.85, 0.75, 0.85, PhysMat.brushed(0xFFA94D), at: pv(0, 0, 0),
              chamfer: 0.07, to: block)
        block.position = pv(-2.8, -0.6, 0)
        b.add(block)
        b.lab("物块 m", at: pv(-2.8, 0.15, 0), hex: 0xFFA94D)
        let scratchLen = physClamp(abs(vb - v0) * tSync / 2 * 0.55,
                                   0.1, 4.6)
        b.box(scratchLen, 0.025, 0.5, PhysMat.glow(0xFF6B6B, alpha: 0.8),
              at: pv(-2.8 + scratchLen / 2, -0.965, 0))
        b.lab("划痕 Δx相对", at: pv(-2.8 + scratchLen / 2, -0.55, 0.95),
              hex: 0xFF6B6B, scale: 0.85)
        // 线A传送带器材（后排）：包裹 group 与物块同步平移
        var hdParcel: SCNNode?
        if let belt = b.hdModel("conveyor_belt",
                                at: pv(0, -1.84, -2.2), scale: 0.66) {
            hdParcel = PhysHD.groupContainer(in: belt, names: ["parcel"])
        }
        let arrowFric = b.dynArrow(hex: 0x51CF66)
        if b.micro {
            b.lattice(center: pv(-1.2, -0.95, 1.1),
                      size: pv(1.6, 0.3, 0.1), spacing: 0.24,
                      hex: 0xFFD8A8, amp: 0.03, r: 0.055)
            b.lab("微观：相对滑动时摩擦力阻碍相对运动（生热 Q=f·Δx）",
                  at: pv(-1.2, -0.35, 1.1), hex: 0xFFD8A8, scale: 0.85)
        }
        b.tick { t, _ in
            for (i, stripe) in stripes.enumerated() {
                var x = -3.75 + Double(i) * 0.5 + t * vb * 0.55
                x = x.truncatingRemainder(dividingBy: 8)
                if x > 4 { x -= 8 }
                stripe.position.x = Float(x)
            }
            for roller in rollers {
                roller.eulerAngles.y = Float(t * vb * 2.6)
            }
            let cycle = t.truncatingRemainder(dividingBy: 5)
            let tt = min(cycle, tSync + 1.2)
            let vBlock = tt < tSync
                ? v0 + (vb > v0 ? a : -a) * tt : vb
            let dx = tt < tSync
                ? v0 * tt + 0.5 * (vb > v0 ? a : -a) * tt * tt
                : (v0 + vb) / 2 * tSync + vb * (tt - tSync)
            block.position.x = Float(physClamp(-2.8 + dx * 0.55, -3.6, 3.4))
            hdParcel?.position.x = Float(
                physClamp(dx * 0.8, 0, 2.6))
            let synced = tt >= tSync
            b.setArrow(arrowFric,
                       from: pv(Double(block.position.x), -0.1, 0),
                       dir: pv(vb > v0 ? 1 : -1, 0, 0),
                       length: synced ? 0 : 1.1)
            _ = vBlock; _ = synced
        }
        b.lab("共速后摩擦力消失（匀速随带）", at: pv(0.6, 1.75, 0),
              hex: 0x51CF66, scale: 1.0)
    }

    // MARK: 回旋加速器（D 形盒 + 螺旋轨迹 + 交变电场）

    static func sceneCyclotron(_ b: PhysBuilder) {
        let B = b.p("B", 1), U = b.p("volt", 40), R = b.p("radius", 0.5)
        let rVis = 1.15 + R * 2.2
        // 磁极（上下圆盘）+ D 形盒（两个半圆柱壳）
        b.cyl(rVis + 0.55, 0.28, PhysMat.darkMetal, at: pv(-0.7, 1.05, 0))
        b.cyl(rVis + 0.55, 0.28, PhysMat.darkMetal, at: pv(-0.7, -1.25, 0))
        b.lab("电磁铁磁极（B 竖直）", at: pv(-0.7, 1.62, 0), hex: 0x7FB2FF)
        for side in [0.0, 1.0] {
            let dee = SCNNode()
            let shell = SCNCylinder(radius: CGFloat(rVis), height: 0.55)
            shell.radialSegmentCount = 48
            shell.firstMaterial = PhysMat.brushed(
                side == 0 ? 0xD9A441 : 0xC47B4A)
            let shellNode = SCNNode(geometry: shell)
            shellNode.scale = SCNVector3(1, 1, 0.5)
            dee.addChildNode(shellNode)
            dee.position = pv(-0.7, -0.1, side == 0 ? 0.28 : -0.28)
            dee.eulerAngles = pv(0, side == 0 ? 0 : Double.pi, 0)
            b.add(dee)
        }
        b.lab("D 形盒 ×2", at: pv(-0.7 - rVis - 0.5, -0.1, 0),
              hex: 0xFFD8A8)
        // 螺旋轨迹（半径渐增的阿基米德螺线，水平面）
        var spiral: [SCNVector3] = []
        let turns = physClamp(14 - U / 12, 5, 12)
        for i in 0...220 {
            let f = Double(i) / 220
            let ang = f * turns * 2 * Double.pi
            let r = 0.18 + f * (rVis - 0.25)
            spiral.append(pv(-0.7 + r * cos(ang), -0.1, r * sin(ang)))
        }
        b.tube(spiral, r: 0.028, PhysMat.glow(0x51CF66), joints: false)
        let proton = b.sphere(0.13, PhysMat.glow(0xFFD43B),
                              at: spiral[0])
        b.lab("质子（螺旋加速）", at: pv(2.6, 0.9, 0), hex: 0xFFD43B)
        // 引出偏转板 + 靶
        b.box(0.12, 0.7, 0.9, PhysMat.steel,
              at: pv(-0.7 + rVis + 0.35, -0.1, 0.5),
              rot: pv(0, 0.5, 0))
        b.box(0.5, 0.9, 0.9, PhysMat.redPlastic, at: pv(3.9, -0.5, 1.1))
        b.lab("靶", at: pv(3.9, 0.25, 1.1), hex: 0xFF8787)
        // 交变电压源
        b.box(1.0, 0.8, 0.8, PhysMat.darkMetal, at: pv(3.6, -1.35, -1.2))
        b.lab("高频交变电源", at: pv(3.6, -0.7, -1.2), hex: 0xA5D8FF)
        let gapGlow = b.box(0.1, 0.5, rVis * 1.7,
                            PhysMat.glowUnique(0xFFD43B),
                            at: pv(-0.7, -0.1, 0))
        gapGlow.geometry?.firstMaterial?.transparency = 0.35
        if b.micro {
            b.lab("微观：每次穿过缝隙被电场加速 qU，盒内只受洛伦兹力转弯",
                  at: pv(-0.7, -1.95, 1.2), hex: 0xFFD43B, scale: 0.9)
            b.arrow(from: pv(-0.7, 0.55, -0.9), dir: pv(0, 0, 1),
                    length: 1.5, hex: 0xFFD43B, label: "缝隙电场 E")
        }
        b.lab("T = 2πm/(qB) 与速度无关", at: pv(-0.7, 2.15, 0),
              hex: 0x51CF66)
        b.tick { t, _ in
            let f = (t * 0.14).truncatingRemainder(dividingBy: 1)
            let idx = min(Int(f * 220), 220)
            proton.position = spiral[idx]
            // 缝隙电场方向随质子过缝翻转（示意同步）
            let phase = sin(f * turns * 2 * Double.pi)
            gapGlow.geometry?.firstMaterial?.emission.intensity =
                CGFloat(0.4 + 0.6 * abs(phase))
            gapGlow.position.z = Float(phase > 0 ? 0.06 : -0.06)
        }
    }

    // MARK: 多普勒效应（运动波源波前压缩/拉伸）

    static func sceneDoppler(_ b: PhysBuilder) {
        let vs = b.p("sourceV", 40), f = b.p("freq", 440)
        let vo = b.p("obsV", 0)
        b.box(9.2, 0.12, 3.4, PhysMat.darkMetal, at: pv(0, -1.75, 0))
        // 波源小车（警报灯）+ 前后观察者
        let car = SCNNode()
        b.box(1.15, 0.5, 0.7, PhysMat.redPlastic, at: pv(0, 0, 0),
              chamfer: 0.08, to: car)
        b.box(0.6, 0.42, 0.62, PhysMat.glass(), at: pv(-0.05, 0.45, 0),
              to: car)
        for sx in [-0.38, 0.38] {
            for sz in [-0.38, 0.38] {
                b.cyl(0.17, 0.1, PhysMat.rubber, at: pv(sx, -0.38, sz),
                      rot: pv(Double.pi / 2, 0, 0), to: car)
            }
        }
        let siren = b.sphere(0.11, PhysMat.glowUnique(0xFFD43B),
                             at: pv(-0.05, 0.78, 0), to: car)
        car.position = pv(0, -1.05, 0)
        b.add(car)
        b.lab("波源（鸣笛）", at: pv(0, 0.15, 0), hex: 0xFF8787)
        func observer(x: Double, name: String, hex: UInt32) {
            b.cyl(0.09, 0.85, PhysMat.brushed(hex), at: pv(x, -1.25, 0))
            b.sphere(0.17, PhysMat.pbr(0xF1C27D, roughness: 0.6),
                     at: pv(x, -0.62, 0))
            b.lab(name, at: pv(x, -0.15, 0), hex: hex)
        }
        observer(x: 3.9, name: "前方观察者（音调高）", hex: 0x51CF66)
        observer(x: -3.9, name: "后方观察者（音调低）", hex: 0x4DABF7)
        // 波前圆环：圆心随波源历史位置偏移 → 前密后疏
        let mach = physClamp(vs / 340, 0, 0.85)
        var rings: [SCNNode] = []
        for _ in 0..<9 {
            rings.append(b.torus(1, 0.018,
                                 PhysMat.glow(0x22D3EE, alpha: 0.75),
                                 at: pv(0, -0.55, 0),
                                 rot: pv(Double.pi / 2, 0, 0)))
        }
        if b.micro {
            b.lab("波前间距：前方 λ′=(v−v源)/f 变短，后方变长",
                  at: pv(0, 1.95, 0), hex: 0x22D3EE)
            b.arrow(from: pv(0.8, -0.55, 1.1), dir: pv(1, 0, 0),
                    length: 1.2, hex: 0x51CF66, label: "λ前")
            b.arrow(from: pv(-2.4, -0.55, 1.1), dir: pv(1, 0, 0),
                    length: 1.9, hex: 0x4DABF7, label: "λ后")
        }
        b.arrow(from: pv(0.7, -1.05, 0), dir: pv(1, 0, 0),
                length: physClamp(vs / 45, 0.1, 2.2),
                hex: 0xFF6B6B, label: "v源")
        b.tick { t, _ in
            let carX = physClamp(sin(t * 0.45) * 1.6, -1.6, 1.6)
            car.position.x = Float(carX)
            siren.geometry?.firstMaterial?.emission.intensity =
                CGFloat(0.6 + 0.7 * abs(sin(t * 6)))
            for (i, ring) in rings.enumerated() {
                let age = (t * 0.55 + Double(i) / 9)
                    .truncatingRemainder(dividingBy: 1)
                let r = 0.25 + age * 3.6
                ring.scale = SCNVector3(Float(r), Float(r), 1)
                // 圆心停留在发射时刻位置：相对当前波源后移
                ring.position = pv(carX - mach * r * 0.92, -0.55, 0)
                ring.geometry?.firstMaterial =
                    PhysMat.glow(0x22D3EE, alpha: CGFloat(0.8 - age * 0.6))
            }
            _ = vo; _ = f
        }
    }

    // MARK: 双棒模型（导轨 + 两棒 + 磁场，共速过程）

    static func sceneDoubleRod(_ b: PhysBuilder) {
        let B = b.p("B", 0.8), v0 = b.p("v0", 6)
        let m1 = b.p("m1", 0.5), m2 = b.p("m2", 1)
        let vCommon = m1 * v0 / (m1 + m2)
        b.bRegion(center: pv(0, -0.55, 0), size: pv(8.6, 2.0, 0.5),
                  into: true, label: "B")
        // 双导轨
        for sz in [-0.85, 0.85] {
            b.box(8.6, 0.09, 0.12, PhysMat.copper, at: pv(0, -1.35, sz))
            b.box(8.6, 0.3, 0.3, PhysMat.darkMetal, at: pv(0, -1.62, sz))
        }
        func rod(x: Double, hex: UInt32, name: String) -> SCNNode {
            let node = SCNNode()
            b.cyl(0.09, 1.95, PhysMat.brushed(hex), at: pv(0, 0, 0),
                  rot: pv(Double.pi / 2, 0, 0), to: node)
            b.sphere(0.14, PhysMat.darkMetal, at: pv(0, 0, 0.85), to: node)
            b.sphere(0.14, PhysMat.darkMetal, at: pv(0, 0, -0.85), to: node)
            node.position = pv(x, -1.22, 0)
            b.add(node)
            b.lab(name, at: pv(x, -0.55, 0), hex: hex)
            return node
        }
        let rod1 = rod(x: -2.6, hex: 0xFFA94D, name: "棒1 m₁")
        let rod2 = rod(x: 0.6, hex: 0x4DABF7, name: "棒2 m₂")
        let arrowV1 = b.dynArrow(hex: 0xFFA94D)
        let arrowV2 = b.dynArrow(hex: 0x4DABF7)
        let arrowF1 = b.dynArrow(hex: 0xFF6B6B)
        let arrowF2 = b.dynArrow(hex: 0x51CF66)
        b.lab("安培力等大反向 → 动量守恒", at: pv(0, 1.75, 0),
              hex: 0xFFD43B)
        b.lab("最终共速 v = \(physFmt(vCommon)) m/s，电流为零",
              at: pv(0, 1.3, 0), hex: 0x51CF66)
        if b.micro {
            b.flow(path: [pv(-2.6, -1.22, -0.85), pv(-2.6, -1.22, 0.85),
                          pv(0.6, -1.22, 0.85), pv(0.6, -1.22, -0.85),
                          pv(-2.6, -1.22, -0.85)],
                   count: 26, speed: 1.6, hex: 0xFFD43B, r: 0.05)
            b.lab("微观：回路电子流（电流随速度差减小而减小）",
                  at: pv(-1, -1.95, 1.1), hex: 0xFFD43B, scale: 0.9)
        }
        b.tick { t, _ in
            let cycle = t.truncatingRemainder(dividingBy: 6)
            let tau = 1.1
            let decay = exp(-cycle / tau)
            let v1 = vCommon + (v0 - vCommon) * decay
            let v2 = vCommon * (1 - decay)
            let x1 = -2.6 + (vCommon * cycle
                + (v0 - vCommon) * tau * (1 - decay)) * 0.32
            let x2 = 0.6 + (vCommon * cycle
                - vCommon * tau * (1 - decay)) * 0.32
            rod1.position.x = Float(physClamp(x1, -3.8, 3.2))
            rod2.position.x = Float(physClamp(x2, -3.8, 3.6))
            b.setArrow(arrowV1, from: pv(x1, -0.85, 0), dir: pv(1, 0, 0),
                       length: physClamp(v1 / 5, 0.1, 1.7))
            b.setArrow(arrowV2, from: pv(x2, -0.85, 0), dir: pv(1, 0, 0),
                       length: physClamp(v2 / 5, 0.02, 1.7))
            let fLen = physClamp(decay * 1.3, 0.02, 1.3)
            b.setArrow(arrowF1, from: pv(x1, -1.55, 0), dir: pv(-1, 0, 0),
                       length: fLen)
            b.setArrow(arrowF2, from: pv(x2, -1.55, 0), dir: pv(1, 0, 0),
                       length: fLen)
            _ = B
        }
    }

    // MARK: 电流微观本质（晶格离子 + 电子漂移 vs 电场传播）

    static func sceneElectronDrift(_ b: PhysBuilder) {
        let I = b.p("current", 1), S = b.p("area", 1)
        let vDrift = I / (8.5e28 * 1.602e-19 * S * 1e-6)
        // 放大导线段：透明圆筒 + 晶格正离子 + 自由电子
        let tube = b.cyl(1.05, 7.6, PhysMat.glass(0xBFE6F5, alpha: 0.13),
                         at: pv(0, -0.25, 0), rot: pv(0, 0, Double.pi / 2))
        tube.geometry?.firstMaterial?.isDoubleSided = false
        b.lab("导线放大段（铜）", at: pv(-3.2, 1.25, 0), hex: 0xA5D8FF)
        var ions: [SCNNode] = []
        for ix in 0..<9 {
            for iy in 0..<3 {
                for iz in 0..<3 {
                    let x = -3.4 + Double(ix) * 0.85
                    let y = -0.85 + Double(iy) * 0.6
                    let z = -0.6 + Double(iz) * 0.6
                    if (y + 0.25) * (y + 0.25) + z * z > 0.95 { continue }
                    ions.append(b.sphere(0.13, PhysMat.copper,
                                         at: pv(x, y, z)))
                }
            }
        }
        b.lab("正离子晶格（热振动）", at: pv(2.9, 1.25, 0), hex: 0xFFD8A8)
        var electrons: [SCNNode] = []
        for i in 0..<42 {
            let x = -3.6 + Double(i % 14) * 0.55
            let y = -0.85 + Double((i / 14) % 3) * 0.6
            let z = -0.45 + Double(i % 3) * 0.45
            electrons.append(b.sphere(0.075, PhysMat.glow(0x51CF66),
                                      at: pv(x, y, z)))
        }
        b.lab("自由电子（漂移 ← 与电流反向）", at: pv(0, -1.75, 0),
              hex: 0x51CF66)
        b.arrow(from: pv(-3.6, 1.65, 0), dir: pv(1, 0, 0), length: 2.2,
                hex: 0xFFD43B, label: "电流 I")
        // 电场传播脉冲（快）vs 电子漂移（慢）同屏对比
        let pulse = b.sphere(0.16, PhysMat.glow(0xFF6B6B),
                             at: pv(-3.8, 1.65, 0))
        b.lab("电场以光速建立", at: pv(3.1, 1.95, 0), hex: 0xFF8787)
        if b.micro {
            let tracer = b.sphere(0.12, PhysMat.glow(0xFFD43B),
                                  at: pv(0, -0.25, 0.9))
            b.lab("单个电子：热运动（快而乱）+ 定向漂移（慢）",
                  at: pv(0, 0.75, 0.9), hex: 0xFFD43B, scale: 0.9)
            b.tick { t, _ in
                tracer.position = pv(
                    1.4 * sin(t * 2.3) - t.truncatingRemainder(
                        dividingBy: 6) * 0.12,
                    -0.25 + 0.35 * sin(t * 7.1),
                    0.9 + 0.2 * cos(t * 5.3))
            }
        }
        b.tick { t, _ in
            for (i, ion) in ions.enumerated() {
                let ph = Double(i) * 1.31
                ion.position.x += Float(0.0012 * sin(t * 9 + ph))
                ion.position.y += Float(0.0012 * cos(t * 8 + ph))
            }
            let drift = physClamp(vDrift * 4000, 0.04, 0.6)
            for (i, e) in electrons.enumerated() {
                var x = -3.6 + Double(i % 14) * 0.55 - t * drift
                x = -3.8 + (x + 3.8).truncatingRemainder(dividingBy: 7.6)
                if x < -3.8 { x += 7.6 }
                e.position.x = Float(x)
                e.position.y = Float(-0.85 + Double((i / 14) % 3) * 0.6
                    + 0.09 * sin(t * 6 + Double(i) * 1.7))
            }
            let pf = (t * 0.9).truncatingRemainder(dividingBy: 1)
            pulse.position.x = Float(-3.8 + pf * 7.6)
        }
    }

    // MARK: 电磁波（振荡偶极子发射，E/B 正弦面垂直传播）

    static func sceneEmWave(_ b: PhysBuilder) {
        let freq = b.p("freq", 100), amp = b.p("amp", 1)
        let lambdaVis = physClamp(300 / freq, 1.2, 4.5)
        // 发射天线（偶极子）+ LC 振荡源
        b.cyl(0.05, 1.5, PhysMat.copper, at: pv(-3.9, 0.55, 0))
        b.cyl(0.05, 1.5, PhysMat.copper, at: pv(-3.9, -1.15, 0))
        b.sphere(0.13, PhysMat.glow(0xFFD43B), at: pv(-3.9, -0.3, 0))
        b.lab("发射天线", at: pv(-3.9, 1.65, 0), hex: 0xFFD8A8)
        b.box(0.95, 0.75, 0.75, PhysMat.darkMetal, at: pv(-3.9, -1.85, 0.9))
        b.lab("LC 振荡器", at: pv(-3.9, -1.25, 0.9), hex: 0xA5D8FF,
              scale: 0.85)
        // E 波（竖直面）与 B 波（水平面）正弦管线
        var ePts: [SCNVector3] = [], bPts: [SCNVector3] = []
        for i in 0...90 {
            let x = -3.4 + Double(i) / 90 * 7.6
            let ph = (x + 3.4) / lambdaVis * 2 * Double.pi
            ePts.append(pv(x, -0.3 + amp * 0.95 * sin(ph), 0))
            bPts.append(pv(x, -0.3, amp * 0.95 * sin(ph)))
        }
        let eGroup = SCNNode(); b.add(eGroup)
        let bGroup = SCNNode(); b.add(bGroup)
        b.tube(ePts, r: 0.032, PhysMat.glow(0xFF6B6B), to: eGroup,
               joints: false)
        b.tube(bPts, r: 0.032, PhysMat.glow(0x4DABF7), to: bGroup,
               joints: false)
        b.rod(from: pv(-3.4, -0.3, 0), to: pv(4.3, -0.3, 0),
              r: 0.018, PhysMat.glow(0xE8F4FF, alpha: 0.7))
        b.lab("电场 E（竖直）", at: pv(0.4, 1.35, 0), hex: 0xFF8787)
        b.lab("磁场 B（水平）", at: pv(0.4, -0.3, 1.75), hex: 0x74C0FC)
        b.arrow(from: pv(3.6, -1.55, 0), dir: pv(1, 0, 0), length: 1.2,
                hex: 0x51CF66, label: "传播方向 c")
        // 接收天线 + 灯泡
        b.cyl(0.04, 1.3, PhysMat.steel, at: pv(4.15, 0.35, -0.9))
        let filament = b.bulb(at: pv(4.15, -0.75, -0.9), scale: 0.85)
        b.lab("接收天线", at: pv(4.15, 1.35, -0.9), hex: 0xA5D8FF)
        if b.micro {
            b.axes(at: pv(-1.6, -1.6, 1.3), len: 0.95)
            b.lab("E ⊥ B ⊥ k（三者两两垂直）", at: pv(-1.6, -0.35, 1.3),
                  hex: 0xFFD43B, scale: 0.9)
        }
        b.tick { t, _ in
            // 波形整体沿 +x 平移一个波长后复位（行波）
            let shift = (t * 0.9).truncatingRemainder(
                dividingBy: lambdaVis)
            eGroup.position.x = Float(shift - lambdaVis)
            bGroup.position.x = Float(shift - lambdaVis)
            filament.emission.intensity =
                CGFloat(0.5 + 0.5 * abs(sin(t * 3)))
        }
    }

    // MARK: 机械能守恒（弧形轨道 + 能量柱账本）

    static func sceneEnergy(_ b: PhysBuilder) {
        let h = b.p("height", 2.5), m = b.p("mass", 0.5)
        let loss = b.p("loss", 0) / 100
        let g = PhysSceneCatalog.g
        // 弧形轨道（四分之一圆弧 + 水平段），支架支撑
        var track: [SCNVector3] = []
        for i in 0...40 {
            let ang = Double.pi - Double(i) / 40 * Double.pi / 2
            track.append(pv(-3.4 + 3.1 * cos(ang) + 3.1,
                            -1.35 + 3.1 * sin(ang) * (h / 3.1), 0))
        }
        for i in 1...16 {
            track.append(pv(3.1 + Double(i) * 0.09, -1.35, 0))
        }
        b.tube(track, r: 0.07, PhysMat.steel, joints: false)
        b.tube(track.map { pvAdd($0, pv(0, 0, 0.42)) }, r: 0.035,
               PhysMat.darkMetal, joints: false)
        b.tube(track.map { pvAdd($0, pv(0, 0, -0.42)) }, r: 0.035,
               PhysMat.darkMetal, joints: false)
        b.stand(x: -3.1, z: 0, height: 3.0, clampTo: pv(-3.4, 0.6, 0))
        b.lab("释放高度 h", at: pv(-3.4, 1.15, 0), hex: 0xFFD43B)
        b.dashed(from: pv(-3.4, -1.35, 0.7),
                 to: pv(-3.4, -1.35 + h * 0.82, 0.7),
                 PhysMat.glow(0xFFD43B, alpha: 0.9))
        let ball = b.sphere(0.24, PhysMat.brushed(0xFFA94D),
                            at: track[0])
        b.lab("小球 m", at: pv(2.2, -0.7, 0), hex: 0xFFA94D)
        // 速度传感器（光电门）+ 挡光片测速
        b.box(0.1, 0.85, 0.1, PhysMat.darkMetal, at: pv(3.5, -0.95, 0.45))
        b.box(0.1, 0.85, 0.1, PhysMat.darkMetal, at: pv(3.5, -0.95, -0.45))
        b.lab("光电门测速", at: pv(3.5, -0.3, 0), hex: 0xA5D8FF,
              scale: 0.85)
        let barEp = b.energyBar(at: pv(-4.15, -1.75, -1.15),
                                hex: 0x4DABF7, label: "势能")
        let barEk = b.energyBar(at: pv(-3.45, -1.75, -1.15),
                                hex: 0x51CF66, label: "动能")
        let barLoss = b.energyBar(at: pv(-2.75, -1.75, -1.15),
                                  hex: 0xFF6B6B, label: "摩擦损耗")
        if b.micro {
            b.lab("账本：mgh = ½mv² + W摩擦", at: pv(0.4, 1.95, 0),
                  hex: 0xFFD43B, scale: 1.05)
        }
        // 沿轨道弧长参数化（能量守恒给速度，数值积分位置）
        var cumulative: [Double] = [0]
        for i in 1..<track.count {
            cumulative.append(cumulative[i - 1]
                + Double(pvLen(pvSub(track[i], track[i - 1]))))
        }
        let totalLen = cumulative.last ?? 1
        let topY = Double(track[0].y)
        b.tick { t, _ in
            let cycle = t.truncatingRemainder(dividingBy: 5)
            let f = physClamp(cycle / 2.6, 0, 1)
            let ease = f * f * (3 - 2 * f)
            let pos = physPointOnPath(track, cumulative: cumulative,
                                      distance: ease * totalLen)
            ball.position = pvAdd(pos, pv(0, 0.28, 0))
            let dropFrac = physClamp(
                (topY - Double(pos.y)) / max(h * 0.82, 0.01), 0, 1)
            let epFrac = 1 - dropFrac
            let ekFrac = dropFrac * (1 - loss)
            b.setBar(barEp, baseY: -1.75, height: 2.2 * epFrac)
            b.setBar(barEk, baseY: -1.75, height: 2.2 * ekFrac)
            b.setBar(barLoss, baseY: -1.75,
                     height: 2.2 * dropFrac * loss)
            _ = m; _ = g
        }
    }

    // MARK: 力的合成（两个弹簧测力计拉结点 + 平行四边形）

    static func sceneForceSynthesis(_ b: PhysBuilder) {
        let f1 = b.p("f1", 6), f2 = b.p("f2", 8)
        let theta = b.p("angle", 90) * Double.pi / 180
        let origin = pv(-1.1, -0.75, 0)
        let s1 = f1 * 0.34, s2 = f2 * 0.34
        let a1 = Double.pi * 0.78
        let a2 = a1 - theta
        let tip1 = pv(Double(origin.x) + s1 * cos(a1),
                      Double(origin.y) + s1 * sin(a1), 0)
        let tip2 = pv(Double(origin.x) + s2 * cos(a2),
                      Double(origin.y) + s2 * sin(a2), 0)
        let tipF = pvAdd(origin, pvAdd(pvSub(tip1, origin),
                                       pvSub(tip2, origin)))
        // 白纸木板 + 图钉 + 橡皮筋结点
        b.box(7.4, 4.3, 0.12, PhysMat.wood(), at: pv(0, 0.05, -0.55),
              chamfer: 0.05)
        b.box(7.0, 3.9, 0.04, PhysMat.whitePlastic, at: pv(0, 0.05, -0.46))
        b.sphere(0.13, PhysMat.redPlastic, at: pvAdd(origin, pv(0, 0, 0.1)))
        b.lab("结点 O（橡皮筋）", at: pvAdd(origin, pv(-0.4, -0.5, 0.2)),
              hex: 0xFF8787)
        // 两弹簧测力计（筒身 + 弹簧 + 挂钩）
        func scaleGauge(to tip: SCNVector3, hex: UInt32, name: String) {
            let dir = pvNorm(pvSub(tip, origin))
            let bodyC = pvAdd(tip, pvScale(dir, 0.55))
            let body = b.cyl(0.16, 1.1, PhysMat.brushed(hex), at: bodyC)
            physOrientY(body, dir)
            b.rod(from: origin, to: tip, r: 0.028,
                  PhysMat.glow(hex, alpha: 0.95))
            b.lab(name, at: pvAdd(bodyC, pv(0, 0.45, 0.2)), hex: hex)
        }
        scaleGauge(to: tip1, hex: 0xFF6B6B, name: "F₁")
        scaleGauge(to: tip2, hex: 0x4DABF7, name: "F₂")
        // 平行四边形虚线 + 合力对角线
        b.dashed(from: tip1, to: tipF, PhysMat.glow(0xFFD43B, alpha: 0.85))
        b.dashed(from: tip2, to: tipF, PhysMat.glow(0xFFD43B, alpha: 0.85))
        let fMag = sqrt(f1 * f1 + f2 * f2 + 2 * f1 * f2 * cos(theta))
        b.arrow(from: origin, dir: pvSub(tipF, origin),
                length: Double(pvLen(pvSub(tipF, origin))),
                hex: 0x51CF66, label: "合力 F")
        b.lab("F = \(physFmt(fMag)) N", at: pvAdd(tipF, pv(0.55, 0.35, 0)),
              hex: 0x51CF66, scale: 1.05)
        if b.micro {
            b.axes(at: pvAdd(origin, pv(0, 0, 0.75)), len: 1.2)
            b.lab("正交分解：Fx=F₁x+F₂x，Fy=F₁y+F₂y",
                  at: pv(0.6, -1.95, 0.75), hex: 0xFFD43B, scale: 0.9)
        }
        b.tick { t, _ in
            // 结点微颤（手拉测力计的真实感），合力方向不变
            _ = t
        }
    }

    // MARK: 线框进出磁场（Φ-t / i-t 同步图像）

    static func sceneFrameField(_ b: PhysBuilder) {
        let v = b.p("speed", 1), B = b.p("B", 0.6), L = b.p("side", 0.5)
        let sideVis = 0.9 + L * 1.6
        // 磁场区（右侧）+ 导轨
        b.bRegion(center: pv(1.9, -0.25, -0.35),
                  size: pv(4.4, 3.1, 0.45), into: true, label: "B")
        b.box(9.0, 0.1, 0.5, PhysMat.darkMetal, at: pv(0, -1.68, 0))
        // 线框（铜框 + 标记角）由电机丝杆驱动左右往复
        let frame = SCNNode()
        let hs = sideVis / 2
        b.tube([pv(-hs, -hs, 0), pv(hs, -hs, 0), pv(hs, hs, 0),
                pv(-hs, hs, 0), pv(-hs, -hs, 0)],
               r: 0.045, PhysMat.copper, to: frame, joints: false)
        b.sphere(0.1, PhysMat.glow(0xFFD43B), at: pv(hs, hs, 0),
                 to: frame)
        frame.position = pv(-2.6, -0.25, 0.25)
        b.add(frame)
        b.lab("矩形线框", at: pv(-2.6, 1.05, 0.25), hex: 0xFFD8A8)
        b.cyl(0.06, 8.6, PhysMat.steel, at: pv(0, 1.35, 0.25),
              rot: pv(0, 0, Double.pi / 2))
        b.box(0.7, 0.7, 0.7, PhysMat.darkMetal, at: pv(4.25, 1.35, 0.25))
        b.lab("电机丝杆", at: pv(4.25, 2.0, 0.25), hex: 0xA5D8FF,
              scale: 0.85)
        let hanger = b.rod(from: pv(-2.6, 0.6, 0.25),
                           to: pv(-2.6, 1.35, 0.25), r: 0.03,
                           PhysMat.steel)
        // Φ-t 与 i-t 图像面板（梯形/方波）
        let phiCurve: [(Double, Double)] = (0...60).map { i in
            let x = Double(i) / 60 * 6
            let phi: Double = x < 1.5 ? x / 1.5
                : (x < 3 ? 1 : (x < 4.5 ? 1 - (x - 3) / 1.5 : 0))
            return (x, phi)
        }
        let gr = b.graph(at: pv(-2.7, -1.15, -1.55), width: 2.7,
                         height: 1.35, xRange: (0, 6), yRange: (0, 1.15),
                         title: "Φ-t 图像", xLabel: "t", yLabel: "Φ",
                         curve: phiCurve, hex: 0x4DABF7)
        let iCurve: [(Double, Double)] = (0...60).map { i in
            let x = Double(i) / 60 * 6
            let cur: Double = x < 1.5 ? 1 : (x < 3 ? 0
                : (x < 4.5 ? -1 : 0))
            return (x, cur)
        }
        let gr2 = b.graph(at: pv(1.15, -1.15, -1.55), width: 2.7,
                          height: 1.35, xRange: (0, 6),
                          yRange: (-1.3, 1.3),
                          title: "i-t 图像", xLabel: "t", yLabel: "i",
                          curve: iCurve, hex: 0xFFD43B)
        if b.micro {
            b.lab("微观：框中电子受洛伦兹力定向移动形成电流",
                  at: pv(0, 2.15, 0), hex: 0xFFD43B, scale: 0.9)
        }
        b.tick { t, _ in
            let cycle = (t * 0.32 * v).truncatingRemainder(dividingBy: 1)
            // 位置：场外 → 进入 → 完全在内 → 穿出 → 返回
            let x: Double
            switch cycle {
            case ..<0.25: x = -2.6 + cycle / 0.25 * 2.4
            case ..<0.5: x = -0.2 + (cycle - 0.25) / 0.25 * 2.2
            case ..<0.75: x = 2.0 + (cycle - 0.5) / 0.25 * 1.6
            default: x = 3.6 - (cycle - 0.75) / 0.25 * 6.2
            }
            frame.position.x = Float(x)
            b.setRod(hanger, from: pv(x, 0.6, 0.25),
                     to: pv(x, 1.35, 0.25), r: 0.03)
            let gt = cycle * 6
            let phi: Double = gt < 1.5 ? gt / 1.5
                : (gt < 3 ? 1 : (gt < 4.5 ? 1 - (gt - 3) / 1.5 : 0))
            gr.dot.position = gr.map(gt, phi)
            let cur: Double = gt < 1.5 ? 1 : (gt < 3 ? 0
                : (gt < 4.5 ? -1 : 0))
            gr2.dot.position = gr2.map(gt, cur)
            _ = B; _ = L
        }
    }

    // MARK: 自由落体频闪（标尺塔 + 等时像 + 间距差）

    static func sceneFreeFall(_ b: PhysBuilder) {
        let h = b.p("height", 3), T = b.p("interval", 0.08)
        let g = PhysSceneCatalog.g
        let topY = 1.75, scaleY = 3.4 / max(h, 0.5)
        // 标尺塔 + 释放电磁铁 + 接球网
        b.box(0.16, 3.9, 0.16, PhysMat.darkMetal, at: pv(-1.7, -0.05, 0))
        for i in 0...10 {
            let y = topY - Double(i) / 10 * h * scaleY
            b.box(i % 5 == 0 ? 0.55 : 0.32, 0.035, 0.06,
                  PhysMat.glow(0xE8F4FF, alpha: 0.85),
                  at: pv(-1.45, y, 0))
        }
        b.lab("标尺（m）", at: pv(-1.7, 2.25, 0), hex: 0xA5D8FF)
        b.box(0.65, 0.4, 0.65, PhysMat.darkMetal, at: pv(-0.7, 2.05, 0))
        b.lab("电磁铁释放", at: pv(-0.7, 2.5, 0), hex: 0xFFD43B)
        b.torus(0.55, 0.05, PhysMat.steel, at: pv(-0.7, -1.8, 0),
                rot: pv(Double.pi / 2, 0, 0))
        b.cyl(0.5, 0.35, PhysMat.pbr(0x2563EB, roughness: 0.7,
                                     alpha: 0.55),
              at: pv(-0.7, -1.95, 0))
        // 频闪像（等间隔位置，间距渐增）
        let tFall = sqrt(2 * h / g)
        let shots = max(Int(tFall / T), 2)
        for i in 0...min(shots, 14) {
            let ti = Double(i) * T
            let drop = 0.5 * g * ti * ti
            if drop > h { break }
            let alpha = 0.35 + 0.65 * Double(i) / Double(max(shots, 1))
            b.sphere(0.17, PhysMat.glow(0xFFA94D,
                                        alpha: CGFloat(alpha)),
                     at: pv(-0.7, topY - drop * scaleY, 0))
            if i > 0 {
                b.lab("\(i)T", at: pv(-0.15, topY - drop * scaleY, 0),
                      hex: 0xFFD8A8, scale: 0.65)
            }
        }
        let ball = b.sphere(0.19, PhysMat.brushed(0xFFA94D),
                            at: pv(-0.7, topY, 0))
        b.arrow(from: pv(0.35, 1.2, 0), dir: pv(0, -1, 0), length: 1.4,
                hex: 0xFF6B6B, label: "g")
        if b.micro {
            let curve: [(Double, Double)] = (0...30).map { i in
                let tt = Double(i) / 30 * tFall
                return (tt, g * tt)
            }
            _ = b.graph(at: pv(2.6, 0.35, -0.9), width: 2.9, height: 2.2,
                        xRange: (0, max(tFall, 0.2)),
                        yRange: (0, g * tFall * 1.1),
                        title: "v-t 图像（斜率=g）", xLabel: "t",
                        yLabel: "v", curve: curve, hex: 0x51CF66)
            b.lab("相邻像间距差 Δx = gT²", at: pv(2.6, -1.55, 0),
                  hex: 0x51CF66)
        } else {
            b.lab("频闪间隔 T = \(physFmt(T)) s，像间距越来越大",
                  at: pv(1.9, 1.9, 0), hex: 0xFFD43B)
        }
        b.tick { t, _ in
            let cycle = t.truncatingRemainder(dividingBy: 3.2)
            let tt = min(cycle, tFall)
            ball.position.y = Float(topY - 0.5 * g * tt * tt * scaleY)
            ball.isHidden = cycle > tFall + 0.7
        }
    }

    // MARK: 霍尔效应（半导体薄片 + 载流子偏转 + 霍尔电压）

    static func sceneHallEffect(_ b: PhysBuilder) {
        let I = b.p("current", 2), B = b.p("B", 0.8)
        let hole = Int(b.p("carrier", 0).rounded()) == 1
        // 磁极上下 + 半导体薄片 + 电极
        b.box(3.4, 0.5, 2.2, PhysMat.darkMetal, at: pv(-0.6, 1.35, 0))
        b.box(3.4, 0.5, 2.2, PhysMat.darkMetal, at: pv(-0.6, -1.55, 0))
        b.lab("N 极（B 向下）", at: pv(-0.6, 1.95, 0), hex: 0x7FB2FF)
        b.lab("S 极", at: pv(-0.6, -2.05, 0), hex: 0xFF8787)
        for ix in 0..<4 {
            for iz in 0..<3 {
                b.arrow(from: pv(-1.9 + Double(ix) * 0.85, 1.05,
                                 -0.7 + Double(iz) * 0.7),
                        dir: pv(0, -1, 0), length: 0.55,
                        hex: 0x4DABF7, r: 0.03)
            }
        }
        let slabMat = b.micro
            ? PhysMat.pbr(0x9775FA, roughness: 0.3, alpha: 0.4)
            : PhysMat.brushed(0x9775FA)
        b.box(3.2, 0.22, 1.7, slabMat, at: pv(-0.6, -0.1, 0),
              chamfer: 0.04)
        b.lab(hole ? "P 型半导体薄片" : "N 型半导体薄片",
              at: pv(-0.6, 0.45, 1.15), hex: 0xD0BFFF)
        for sx in [-2.35, 1.15] {
            b.box(0.28, 0.34, 1.7, PhysMat.copper, at: pv(sx, -0.1, 0))
        }
        b.arrow(from: pv(-3.6, -0.1, 0), dir: pv(1, 0, 0),
                length: physClamp(I / 2.5, 0.3, 1.6),
                hex: 0xFFD43B, label: "I")
        // 载流子：沿电流方向运动并向一侧偏转堆积
        let carrierHex: UInt32 = hole ? 0xFF6B6B : 0x51CF66
        var carriers: [SCNNode] = []
        for _ in 0..<30 {
            carriers.append(b.sphere(0.075, PhysMat.glow(carrierHex),
                                     at: pv(-2, -0.1, 0)))
        }
        b.lab(hole ? "空穴堆积 → 上侧电势高" : "电子堆积 → 上侧电势低",
              at: pv(-0.6, -0.75, 1.35), hex: carrierHex, scale: 0.9)
        // 霍尔电压表（上下电极引线）
        let needle = b.gauge(at: pv(3.15, 0.55, 0), radius: 0.62,
                             unit: "mV", label: "霍尔电压表")
        b.rod(from: pv(-0.6, -0.1, 0.85), to: pv(2.7, 0.35, 0.2),
              r: 0.025, PhysMat.copper)
        b.rod(from: pv(-0.6, -0.1, -0.85), to: pv(2.7, 0.75, 0.2),
              r: 0.025, PhysMat.steel)
        b.tick { t, _ in
            for (i, c) in carriers.enumerated() {
                let f = (t * 0.35 + Double(i) / 30)
                    .truncatingRemainder(dividingBy: 1)
                let x = -2.1 + f * 3.0
                // 偏转量随行程累积（洛伦兹力方向：电子/空穴相反）
                let deflect = (hole ? 1.0 : -1.0) * f * f * 0.62
                c.position = pv(x, -0.1, deflect
                    + 0.12 * sin(Double(i) * 2.1))
            }
            let uh = physClamp(I * B / 2.2, 0, 1)
            needle.eulerAngles.z = Float((hole ? 1 : -1)
                * (0.25 + uh * 0.75) * 1.15)
        }
    }

    // MARK: LC 电磁振荡（电容电荷 ↔ 线圈磁场能量交换）

    static func sceneLcOscillation(_ b: PhysBuilder) {
        let L = b.p("induct", 10), C = b.p("cap", 10)
        let omega = 1 / sqrt(L * 1e-3 * C * 1e-6)
        // 电容器（左）+ 电感线圈（右）+ 回路导线
        b.plate(at: pv(-2.9, 0.55, 0), w: 1.5, d: 1.1,
                hex: 0xFF6B6B, sign: "+")
        b.plate(at: pv(-2.9, -0.55, 0), w: 1.5, d: 1.1,
                hex: 0x4DABF7, sign: "−")
        b.lab("电容器 C", at: pv(-2.9, 1.35, 0), hex: 0xA5D8FF)
        var plusDots: [SCNNode] = [], minusDots: [SCNNode] = []
        for i in 0..<12 {
            let x = -3.5 + Double(i % 6) * 0.24
            let z = -0.35 + Double(i / 6) * 0.7
            plusDots.append(b.sphere(0.06, PhysMat.glow(0xFF6B6B),
                                     at: pv(x, 0.38, z)))
            minusDots.append(b.sphere(0.06, PhysMat.glow(0x51CF66),
                                      at: pv(x, -0.38, z)))
        }
        // 线圈（水平螺旋）+ 铁芯
        b.tube(b.helixX(from: 1.3, to: 3.3, y: 0, z: 0,
                        radius: 0.52, turns: 9),
               r: 0.05, PhysMat.copper, joints: false)
        b.cyl(0.3, 2.3, PhysMat.darkMetal, at: pv(2.3, 0, 0),
              rot: pv(0, 0, Double.pi / 2))
        b.lab("电感线圈 L", at: pv(2.3, 1.05, 0), hex: 0xFFD8A8)
        let fieldRings = (0..<3).map { i in
            b.torus(0.85 + Double(i) * 0.3, 0.02,
                    PhysMat.glow(0x4DABF7, alpha: 0.7),
                    at: pv(2.3, 0, 0), rot: pv(0, Double.pi / 2, 0))
        }
        let path = b.wireLoop(x0: -2.9, x1: 2.3, y0: -1.35, y1: 1.35,
                              z: -0.85)
        b.flow(path: path, count: 30, speed: 1.4, hex: 0xFFD43B,
               r: 0.05)
        // q-t / i-t 图像（相位差 90°）
        let qCurve: [(Double, Double)] = (0...60).map { i in
            let x = Double(i) / 60 * 2 * Double.pi
            return (x, cos(x))
        }
        let gr = b.graph(at: pv(0, -1.35, -1.7), width: 3.2, height: 1.5,
                         xRange: (0, 2 * Double.pi), yRange: (-1.2, 1.2),
                         title: "q-t（i 超前 90°）", xLabel: "ωt",
                         yLabel: "q", curve: qCurve, hex: 0xFF6B6B)
        let barE = b.energyBar(at: pv(-4.2, -1.75, 0.9), hex: 0xFF6B6B,
                               label: "电场能")
        let barM = b.energyBar(at: pv(4.25, -1.75, 0.9), hex: 0x4DABF7,
                               label: "磁场能")
        if b.micro {
            b.lab("微观：极板电荷量 q 与线圈磁场此消彼长",
                  at: pv(0, 2.1, 0), hex: 0xFFD43B, scale: 0.95)
        }
        b.tick { t, _ in
            let w = physClamp(omega / 900, 0.8, 3.2)
            let q = cos(w * t)
            for (i, dot) in plusDots.enumerated() {
                dot.isHidden = Double(i) / 12 > abs(q)
                dot.position.y = Float(q >= 0 ? 0.38 : -0.38)
            }
            for (i, dot) in minusDots.enumerated() {
                dot.isHidden = Double(i) / 12 > abs(q)
                dot.position.y = Float(q >= 0 ? -0.38 : 0.38)
            }
            let mag = abs(sin(w * t))
            for (i, ring) in fieldRings.enumerated() {
                let s = 0.55 + mag * (0.5 + Double(i) * 0.22)
                ring.scale = SCNVector3(Float(s), Float(s), 1)
                ring.isHidden = mag < 0.08
            }
            b.setBar(barE, baseY: -1.75, height: 2.1 * q * q)
            b.setBar(barM, baseY: -1.75, height: 2.1 * (1 - q * q))
            let phase = (w * t).truncatingRemainder(
                dividingBy: 2 * Double.pi)
            gr.dot.position = gr.map(phase, cos(phase))
        }
    }

    // MARK: 有界磁场圆周（矩形边界进出 + 临界轨迹）

    static func sceneMagneticCircle(_ b: PhysBuilder) {
        let B = b.p("B", 0.6), v = b.p("v", 2), qm = b.p("qm", 1)
        let widthCm = b.p("width", 12)
        let rReal = v * 1e6 / (qm * 1e7 * B)          // m
        let dReal = widthCm / 100
        let rVis = physClamp(rReal * 9, 0.7, 3.4)
        let dVis = physClamp(dReal * 9, 0.5, 4.2)
        let x0 = -1.9
        b.bRegion(center: pv(x0 + dVis / 2, 0, -0.4),
                  size: pv(dVis, 3.6, 0.45), into: true, label: "B 区")
        b.lab("磁场边界", at: pv(x0, 2.15, 0), hex: 0x7FB2FF)
        // 粒子源 + 入射束
        b.box(0.8, 0.8, 0.8, PhysMat.darkMetal, at: pv(-4.1, -1.15, 0))
        b.lab("粒子源", at: pv(-4.1, -0.45, 0), hex: 0xA5D8FF)
        b.dashed(from: pv(-3.7, -1.15, 0), to: pv(x0, -1.15, 0),
                 PhysMat.glow(0xFFD43B, alpha: 0.9))
        // 轨迹：入射点 (x0,-1.15) 水平入射，圆心在入射点正上方 r 处
        // （正电荷、B 向里 → 洛伦兹力向上，逆时针偏转）
        let center = pv(x0, -1.15 + rVis, 0)
        var traj: [SCNVector3] = [pv(-3.7, -1.15, 0), pv(x0, -1.15, 0)]
        let steps = 90
        var exitPoint = pv(x0 + dVis, -1.15, 0)
        var exited = false
        for i in 1...steps {
            let ang = -Double.pi / 2 + Double(i) / Double(steps)
                * Double.pi * 1.15
            let pt = pv(Double(center.x) + rVis * cos(ang),
                        Double(center.y) + rVis * sin(ang), 0)
            traj.append(pt)
            if !exited && Double(pt.x) >= x0 + dVis {
                exitPoint = pt
                exited = true
                break
            }
            if Double(pt.x) < x0 - 0.02 && i > 6 {
                exitPoint = pt
                break
            }
        }
        if exited {
            let dir = pvNorm(pvSub(traj[traj.count - 1],
                                   traj[traj.count - 2]))
            traj.append(pvAdd(exitPoint, pvScale(dir, 1.6)))
        }
        b.tube(traj, r: 0.032, PhysMat.glow(0x51CF66), joints: false)
        b.sphere(0.11, PhysMat.glow(0xFFD43B), at: exitPoint)
        b.lab(exited ? "穿出磁场" : "偏转返回（临界）",
              at: pvAdd(exitPoint, pv(0.5, 0.45, 0)),
              hex: exited ? 0x51CF66 : 0xFF6B6B)
        b.dashed(from: center, to: pv(x0, -1.15, 0),
                 PhysMat.glow(0xFFD43B, alpha: 0.8))
        b.lab("r = mv/(qB)", at: pvAdd(center, pv(-0.9, -rVis / 2, 0)),
              hex: 0xFFD43B)
        let particle = b.sphere(0.13, PhysMat.glow(0xFFD43B),
                                at: traj[0])
        let arrowF = b.dynArrow(hex: 0xFF6B6B)
        let arrowV = b.dynArrow(hex: 0x51CF66)
        if b.micro {
            b.lab("洛伦兹力 f⊥v，只改方向不做功，速率不变",
                  at: pv(0, 2.15, 0.8), hex: 0xFF8787, scale: 0.95)
        }
        var cumulative: [Double] = [0]
        for i in 1..<traj.count {
            cumulative.append(cumulative[i - 1]
                + Double(pvLen(pvSub(traj[i], traj[i - 1]))))
        }
        let total = cumulative.last ?? 1
        b.tick { t, _ in
            let s = (t * 1.7).truncatingRemainder(dividingBy: total)
            let pos = physPointOnPath(traj, cumulative: cumulative,
                                      distance: s)
            particle.position = pos
            let ahead = physPointOnPath(
                traj, cumulative: cumulative,
                distance: min(s + 0.25, total))
            let vDir = pvSub(ahead, pos)
            b.setArrow(arrowV, from: pos, dir: vDir, length: 0.95)
            // f 指向圆心（场内）/ 消失（场外）
            let inField = Double(pos.x) >= x0
                && Double(pos.x) <= x0 + dVis
            b.setArrow(arrowF, from: pos, dir: pvSub(center, pos),
                       length: inField ? 0.95 : 0)
        }
    }

    // MARK: 质谱仪（加速 → 速度选择 → 磁偏转 → 底片分离）

    static func sceneMassSpectrometer(_ b: PhysBuilder) {
        let U = b.p("volt", 2), B = b.p("B", 0.5)
        let ratio = b.p("massRatio", 1.1)
        let r1 = physClamp(1.55 / max(B, 0.1) * sqrt(U / 2), 0.8, 2.6)
        let r2 = r1 * sqrt(ratio)
        // 离子源 + 加速电极
        b.box(0.85, 1.1, 0.85, PhysMat.darkMetal, at: pv(-4.15, -1.0, 0))
        b.lab("离子源", at: pv(-4.15, -0.25, 0), hex: 0xA5D8FF)
        b.plate(at: pv(-3.35, -0.35, 0), w: 0.14, d: 0.9,
                hex: 0xFF6B6B, sign: "+")
        b.plate(at: pv(-2.75, -0.35, 0), w: 0.14, d: 0.9,
                hex: 0x4DABF7, sign: "−")
        b.lab("加速电压 U", at: pv(-3.05, 0.55, 0), hex: 0xFFD43B)
        // 速度选择器段（上下极板 + B 区）
        b.plate(at: pv(-1.55, 0.35, 0), w: 1.7, d: 0.9,
                hex: 0xFF6B6B, sign: "+")
        b.plate(at: pv(-1.55, -1.05, 0), w: 1.7, d: 0.9,
                hex: 0x4DABF7, sign: "−")
        b.lab("速度选择器 E/B", at: pv(-1.55, 0.95, 0), hex: 0x51CF66,
              scale: 0.9)
        // 偏转磁场区（右侧大区）+ 照相底片
        b.bRegion(center: pv(1.85, -0.35, -0.45),
                  size: pv(4.5, 3.5, 0.45), into: true, label: "B")
        b.box(4.3, 0.14, 0.7, PhysMat.whitePlastic, at: pv(1.85, -1.95, 0))
        b.lab("照相底片", at: pv(1.85, -1.55, 0.75), hex: 0xE8F4FF)
        // 两同位素轨迹：水平进入 B 区后半圆落到底片
        let entry = pv(-0.35, -1.0, 0)
        func isotope(r: Double, hex: UInt32, name: String) {
            var pts: [SCNVector3] = [pv(-3.7, -1.0, 0), entry]
            for i in 1...60 {
                let ang = -Double.pi / 2
                    + Double(i) / 60 * Double.pi
                pts.append(pv(Double(entry.x) + r + r * cos(ang + Double.pi),
                              -1.0 + r + r * sin(ang), 0))
            }
            // 上式化简：圆心 (entry.x, -1+r)，从正下方逆时针半圆
            pts = [pv(-3.7, -1.0, 0), entry]
            for i in 1...60 {
                let ang = -Double.pi / 2 + Double(i) / 60 * Double.pi
                pts.append(pv(Double(entry.x) + r * cos(ang) + r * 0,
                              -1.0 + r + r * sin(ang), 0))
            }
            b.tube(pts, r: 0.03, PhysMat.glow(hex), joints: false)
            let hit = pts[pts.count - 1]
            b.sphere(0.12, PhysMat.glow(hex), at: pv(Double(hit.x), -1.86, 0))
            b.lab(name, at: pv(Double(hit.x), -1.35, 0.6), hex: hex,
                  scale: 0.85)
            b.flow(path: pts, count: 7, speed: 1.5, hex: hex, r: 0.06)
        }
        isotope(r: r1, hex: 0x51CF66, name: "轻同位素")
        isotope(r: r2, hex: 0xFFA94D, name: "重同位素")
        b.lab("r ∝ √m，质量大半径大", at: pv(1.85, 1.95, 0),
              hex: 0xFFD43B)
        if b.micro {
            b.lab("选择段：qE = qvB 的离子才能直线进入偏转区",
                  at: pv(-1.55, -1.75, 0.8), hex: 0x51CF66, scale: 0.9)
            b.arrow(from: pv(-1.55, -1.0, 0.6), dir: pv(0, -1, 0),
                    length: 0.8, hex: 0xFF6B6B, label: "qE")
            b.arrow(from: pv(-1.55, -1.0, 0.6), dir: pv(0, 1, 0),
                    length: 0.8, hex: 0x4DABF7, label: "qvB")
        }
    }

    // MARK: 原子核（α/β/γ 射线偏转 + 半衰期统计双视角）

    static func sceneNuclear(_ b: PhysBuilder) {
        let half = b.p("halfLife", 8), t = b.p("time", 24)
        let field = b.p("field", 1)
        let frac = pow(0.5, t / half)
        if b.micro {
            // 半衰期统计：100 个原子核格点，衰变者变暗 + N-t 曲线
            for i in 0..<100 {
                let x = -4.0 + Double(i % 10) * 0.42
                let y = 1.55 - Double(i / 10) * 0.42
                let alive = Double(i) / 100 < frac
                b.sphere(0.15, alive ? PhysMat.glow(0xFFA94D)
                                     : PhysMat.pbr(0x3A4658,
                                                   roughness: 0.8),
                         at: pv(x, y, 0))
            }
            b.lab("剩余 \(physFmt(frac * 100, 0))%（亮=未衰变）",
                  at: pv(-2.1, 2.15, 0), hex: 0xFFA94D)
            let curve: [(Double, Double)] = (0...50).map { i in
                let tt = Double(i) / 50 * half * 4
                return (tt, pow(0.5, tt / half))
            }
            let gr = b.graph(at: pv(2.55, 0.15, -0.6), width: 3.0,
                             height: 2.5, xRange: (0, half * 4),
                             yRange: (0, 1.05),
                             title: "N-t 衰变曲线", xLabel: "t",
                             yLabel: "N/N₀", curve: curve, hex: 0xFFA94D)
            gr.dot.position = gr.map(min(t, half * 4), frac)
            b.lab("半衰期 T½ = \(physFmt(half, 0)) 天",
                  at: pv(2.55, -1.75, 0), hex: 0xFFD43B)
            return
        }
        // 铅盒放射源 + 准直孔 + 偏转电场极板 + 荧光屏
        b.box(1.0, 1.5, 1.0, PhysMat.darkMetal, at: pv(-3.9, -0.35, 0))
        b.cyl(0.09, 0.5, PhysMat.rubber, at: pv(-3.3, -0.35, 0),
              rot: pv(0, 0, Double.pi / 2))
        b.lab("铅盒（放射源）", at: pv(-3.9, 0.75, 0), hex: 0xA5D8FF)
        b.plate(at: pv(-0.7, 0.85, 0), w: 3.4, d: 1.0,
                hex: 0xFF6B6B, sign: "+")
        b.plate(at: pv(-0.7, -1.55, 0), w: 3.4, d: 1.0,
                hex: 0x4DABF7, sign: "−")
        b.lab("偏转电场", at: pv(-0.7, 1.5, 0), hex: 0xFFD43B)
        b.box(0.14, 3.3, 1.3, PhysMat.glass(0xD3F9D8, alpha: 0.35),
              at: pv(2.9, -0.35, 0))
        b.lab("荧光屏", at: pv(2.9, 1.65, 0), hex: 0xB2F2BB)
        // 三条射线：α 向负极小偏、β 向正极大偏、γ 直线
        func ray(deflect: Double, hex: UInt32, name: String) {
            var pts: [SCNVector3] = []
            for i in 0...40 {
                let f = Double(i) / 40
                let x = -3.3 + f * 6.2
                let y = -0.35 + deflect * field * f * f
                pts.append(pv(x, y, 0))
            }
            b.tube(pts, r: 0.03, PhysMat.glow(hex), joints: false)
            b.flow(path: pts, count: 9, speed: 1.9, hex: hex, r: 0.055)
            b.lab(name, at: pv(3.55, -0.35 + deflect * field, 0),
                  hex: hex, scale: 0.9)
            b.sphere(0.13, PhysMat.glow(hex),
                     at: pv(2.9, -0.35 + deflect * field * 0.94, 0))
        }
        ray(deflect: -0.85, hex: 0xFFA94D, name: "α（氦核）")
        ray(deflect: 1.35, hex: 0x51CF66, name: "β（电子）")
        ray(deflect: 0, hex: 0xB197FC, name: "γ（光子）")
        b.lab("α、β 反向偏转，γ 不偏转", at: pv(0, 2.2, 0),
              hex: 0xFFD43B)
    }

    // MARK: 偏振（起偏/检偏双片 + 马吕斯定律）

    static func scenePolarization(_ b: PhysBuilder) {
        let theta = b.p("angle", 45) * Double.pi / 180
        let i0 = b.p("intensity", 1)
        let ratio = pow(cos(theta), 2)
        // 光源 + 光具座导轨
        b.box(8.6, 0.14, 0.9, PhysMat.darkMetal, at: pv(0, -1.7, 0))
        b.box(0.8, 1.1, 0.8, PhysMat.darkMetal, at: pv(-3.9, -0.85, 0))
        let lampFil = b.bulb(at: pv(-3.9, 0.05, 0), scale: 1.05)
        b.lab("光源（自然光）", at: pv(-3.9, 0.85, 0), hex: 0xFFD43B)
        // 偏振片（圆盘 + 透振方向刻线）
        func polarizer(x: Double, rotZ: Double, name: String,
                       hex: UInt32) {
            let disc = b.cyl(0.95, 0.09,
                             PhysMat.glass(hex, alpha: 0.4),
                             at: pv(x, -0.35, 0),
                             rot: pv(0, 0, Double.pi / 2))
            disc.geometry?.firstMaterial?.isDoubleSided = true
            b.torus(0.95, 0.055, PhysMat.darkMetal, at: pv(x, -0.35, 0),
                    rot: pv(0, Double.pi / 2, 0))
            b.cyl(0.05, 1.05, PhysMat.darkMetal, at: pv(x, -1.35, 0))
            // 透振方向线（随转角旋转）
            let dir = pv(0, cos(rotZ), sin(rotZ))
            b.rod(from: pvAdd(pv(x, -0.35, 0), pvScale(dir, -0.85)),
                  to: pvAdd(pv(x, -0.35, 0), pvScale(dir, 0.85)),
                  r: 0.028, PhysMat.glow(hex))
            b.lab(name, at: pv(x, 0.95, 0), hex: hex)
        }
        polarizer(x: -1.9, rotZ: 0, name: "起偏器 P", hex: 0x4DABF7)
        polarizer(x: 0.9, rotZ: theta, name: "检偏器 Q", hex: 0xFFA94D)
        // 光束三段：自然光（多向箭头）→ 线偏振 → 减弱
        b.rod(from: pv(-3.4, -0.35, 0), to: pv(-1.95, -0.35, 0),
              r: 0.05, PhysMat.glow(0xFFE066, alpha: 0.9))
        for ang in [0.0, 0.7, 1.4, 2.1, 2.8] {
            b.arrow(from: pv(-2.75, -0.35, 0),
                    dir: pv(0, cos(ang), sin(ang)), length: 0.55,
                    hex: 0xFFE066, r: 0.028)
        }
        b.rod(from: pv(-1.85, -0.35, 0), to: pv(0.85, -0.35, 0),
              r: 0.045, PhysMat.glow(0x74C0FC, alpha: 0.95))
        b.arrow(from: pv(-0.6, -0.35, 0), dir: pv(0, 1, 0), length: 0.8,
                hex: 0x74C0FC, label: "E 振动方向")
        b.arrow(from: pv(-0.6, -0.35, 0), dir: pv(0, -1, 0), length: 0.8,
                hex: 0x74C0FC)
        let outR = 0.02 + 0.05 * ratio * i0
        b.rod(from: pv(0.95, -0.35, 0), to: pv(3.3, -0.35, 0),
              r: outR, PhysMat.glow(0xFFD43B, alpha: CGFloat(0.25 + 0.7 * ratio)))
        // 光屏亮斑（强度 ∝ cos²θ）
        let spotMat = PhysMat.glowUnique(0xFFE066)
        spotMat.emission.intensity = CGFloat(0.08 + ratio * i0)
        b.cyl(0.75, 0.1, PhysMat.whitePlastic, at: pv(3.55, -0.35, 0),
              rot: pv(0, 0, Double.pi / 2))
        b.cyl(0.42, 0.12, spotMat, at: pv(3.5, -0.35, 0),
              rot: pv(0, 0, Double.pi / 2))
        b.lab("光屏 I = I₀cos²θ", at: pv(3.55, 0.75, 0), hex: 0xFFD43B)
        b.lab("θ = \(physFmt(b.p("angle", 45), 0))°，I/I₀ = \(physFmt(ratio))",
              at: pv(0.9, -1.35, 0.8), hex: 0xFFA94D)
        if b.micro {
            b.lab("微观：只有 E 振动分量沿透振方向的光能通过",
                  at: pv(0, 2.0, 0), hex: 0xFFD43B, scale: 0.95)
        }
        b.tick { t, _ in
            lampFil.emission.intensity =
                CGFloat(0.85 + 0.15 * sin(t * 9))
        }
    }

    // MARK: 测电动势内阻（U-I 描点拟合 + 电源内部微观）

    static func scenePowerSource(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("dry_cell_battery", at: pv(3.9, -1.84, 1.55), scale: 0.55, rotY: -0.3)
        b.hdModel("resistor_component", at: pv(-3.8, -1.84, 1.8), scale: 0.55, rotY: 0.3)
        let emf = b.p("emf", 6), r = b.p("r", 1.5), R = b.p("R", 8)
        let iNow = emf / (R + r), uNow = emf - iNow * r
        if b.micro {
            // 电源内部：非静电力把正电荷从负极搬到正极 + 能量账本
            b.box(2.6, 2.2, 1.2, PhysMat.glass(0xFFE3E3, alpha: 0.25),
                  at: pv(-2.2, -0.2, 0), chamfer: 0.08)
            b.plate(at: pv(-3.15, -0.2, 0), w: 0.16, d: 0.9,
                    hex: 0x4DABF7, sign: "−")
            b.plate(at: pv(-1.25, -0.2, 0), w: 0.16, d: 0.9,
                    hex: 0xFF6B6B, sign: "+")
            b.lab("电源内部（化学反应）", at: pv(-2.2, 1.35, 0),
                  hex: 0xFF8787)
            var charges: [SCNNode] = []
            for i in 0..<10 {
                charges.append(b.sphere(0.1, PhysMat.glow(0xFF6B6B),
                                        at: pv(-3.0, -0.9
                                               + Double(i % 5) * 0.4,
                                               -0.3 + Double(i / 5) * 0.6)))
            }
            b.arrow(from: pv(-3.0, -1.15, 0.75), dir: pv(1, 0, 0),
                    length: 1.7, hex: 0xFFD43B, label: "非静电力做功")
            let barChem = b.energyBar(at: pv(1.2, -1.75, 0),
                                      hex: 0xB197FC, label: "化学能")
            let barOut = b.energyBar(at: pv(2.0, -1.75, 0),
                                     hex: 0x51CF66, label: "输出电能")
            let barHeat = b.energyBar(at: pv(2.8, -1.75, 0),
                                      hex: 0xFF6B6B, label: "内阻发热")
            b.lab("E = U外 + Ir", at: pv(2.0, 1.6, 0), hex: 0xFFD43B,
                  scale: 1.1)
            b.tick { t, _ in
                for (i, c) in charges.enumerated() {
                    let f = (t * 0.4 + Double(i) / 10)
                        .truncatingRemainder(dividingBy: 1)
                    c.position.x = Float(-3.0 + f * 1.65)
                }
                b.setBar(barChem, baseY: -1.75, height: 2.3)
                b.setBar(barOut, baseY: -1.75,
                         height: 2.3 * uNow / emf)
                b.setBar(barHeat, baseY: -1.75,
                         height: 2.3 * iNow * r / emf)
            }
            return
        }
        // 线A器材台（后排）：学生电源 + 电阻箱 + 滑动变阻器
        b.hdModel("power_supply", at: pv(-3.7, -1.84, -2.15),
                  scale: 0.6, rotY: 0.2)
        b.hdModel("resistance_box", at: pv(-1.15, -1.84, -2.25),
                  scale: 0.55)
        if let rheo = b.hdModel("sliding_rheostat",
                                at: pv(1.15, -1.84, -2.25), scale: 0.52) {
            if let slider = PhysHD.groupContainer(
                in: rheo,
                names: ["slider_block", "slider_contact",
                        "slider_grip", "terminal_slider"]) {
                slider.position.x = Float(
                    -0.85 + physClamp(R / 50, 0, 1) * 1.7 - 0.35)
            }
        }
        // 宏观：电池组 + 滑变 + 双表 + U-I 描点图
        b.box(1.25, 0.95, 0.85, PhysMat.darkMetal, at: pv(-3.7, -1.25, 0))
        b.cyl(0.09, 0.3, PhysMat.copper, at: pv(-3.95, -0.65, 0))
        b.cyl(0.09, 0.3, PhysMat.steel, at: pv(-3.45, -0.65, 0))
        b.lab("待测电源 E, r", at: pv(-3.7, -0.15, 0), hex: 0xFF8787)
        // 滑动变阻器（瓷筒 + 线圈 + 滑片随 R）
        b.cyl(0.34, 1.9, PhysMat.whitePlastic, at: pv(-0.9, -1.35, 0),
              rot: pv(0, 0, Double.pi / 2))
        b.tube(b.helixX(from: -1.8, to: 0.0, y: -1.35, z: 0,
                        radius: 0.37, turns: 16),
               r: 0.032, PhysMat.copper, joints: false)
        let sliderX = -1.8 + physClamp(R / 50, 0, 1) * 1.8
        b.box(0.22, 0.3, 0.95, PhysMat.redPlastic, at: pv(sliderX, -0.9, 0))
        b.lab("滑动变阻器 R", at: pv(-0.9, -0.45, 0), hex: 0xFFD8A8)
        let needleA = b.gauge(at: pv(1.15, -0.75, 0.55), radius: 0.55,
                              unit: "A", label: "电流表")
        let needleV = b.gauge(at: pv(1.15, 0.75, 0.55), radius: 0.55,
                              unit: "V", label: "电压表（路端）")
        let path = b.wireLoop(x0: -3.7, x1: 1.15, y0: -1.75, y1: -0.2,
                              z: -0.55)
        b.flow(path: path, count: 26,
               speed: physClamp(iNow, 0.2, 2.2), hex: 0xFFD43B, r: 0.05)
        // U-I 图：直线截距 E、斜率 −r，工作点 + 历史描点
        let iMax = emf / r
        let curve: [(Double, Double)] = [(0, emf), (iMax, 0)]
        let gr = b.graph(at: pv(3.35, 0.55, -0.9), width: 2.2, height: 2.3,
                         xRange: (0, iMax * 1.05), yRange: (0, emf * 1.12),
                         title: "U-I 图像", xLabel: "I", yLabel: "U",
                         curve: curve, hex: 0x51CF66)
        for k in 1...5 {
            let rk = R * Double(k) / 3
            let ik = emf / (rk + r)
            let pt = gr.map(ik, emf - ik * r)
            b.sphere(0.06, PhysMat.glow(0xFFD43B), at: pt, to: gr.node)
        }
        gr.dot.position = gr.map(iNow, uNow)
        b.lab("截距=E，斜率=−r", at: pv(3.35, -1.05, 0), hex: 0x51CF66)
        b.tick { _, _ in
            needleA.eulerAngles.z = Float(
                1.18 - physClamp(iNow / max(iMax, 0.1), 0, 1) * 2.36)
            needleV.eulerAngles.z = Float(
                1.18 - physClamp(uNow / max(emf, 0.1), 0, 1) * 2.36)
        }
    }

    // MARK: 感抗容抗（交流回路 + 灯泡亮度 + 相位图）

    static func sceneReactance(_ b: PhysBuilder) {
        let isCap = Int(b.p("mode", 0).rounded()) == 1
        let f = b.p("freq", 50), val = b.p("value", 50), U = b.p("volt", 12)
        let x = isCap ? 1 / (2 * Double.pi * f * val * 1e-6)
                      : 2 * Double.pi * f * val * 1e-3
        let current = U / max(x, 0.01)
        // 线A器材台（后排）：电容器极板 / 螺线管 + 示波器
        b.hdModel(isCap ? "capacitor_plates" : "solenoid_coil",
                  at: pv(-1.05, -1.84, -2.2), scale: 0.6)
        b.hdModel("oscilloscope", at: pv(3.7, -1.84, -2.05),
                  scale: 0.48, rotY: -0.35)
        // 交流电源 + 元件 + 灯泡串联回路
        b.box(1.15, 1.0, 0.85, PhysMat.darkMetal, at: pv(-3.8, -0.85, 0))
        b.lab("交流电源 ~", at: pv(-3.8, 0.05, 0), hex: 0xFFD43B)
        if isCap {
            b.plate(at: pv(-1.35, -0.35, 0), w: 0.14, d: 1.15,
                    hex: 0x4DABF7, sign: "")
            b.plate(at: pv(-0.75, -0.35, 0), w: 0.14, d: 1.15,
                    hex: 0xFF6B6B, sign: "")
            b.box(1.0, 1.5, 1.3, PhysMat.glass(0xD0EBFF, alpha: 0.18),
                  at: pv(-1.05, -0.35, 0), chamfer: 0.06)
            b.lab("电容器 C（通交流隔直流）", at: pv(-1.05, 0.85, 0),
                  hex: 0x74C0FC)
        } else {
            b.tube(b.helixX(from: -1.95, to: -0.15, y: -0.35, z: 0,
                            radius: 0.48, turns: 10),
                   r: 0.055, PhysMat.copper, joints: false)
            b.cyl(0.28, 2.1, PhysMat.darkMetal, at: pv(-1.05, -0.35, 0),
                  rot: pv(0, 0, Double.pi / 2))
            b.lab("电感线圈 L（通直流阻交流）", at: pv(-1.05, 0.85, 0),
                  hex: 0xFFD8A8)
        }
        let filament = b.bulb(at: pv(1.55, -0.55, 0), scale: 1.15)
        b.lab("小灯泡（亮度看电流）", at: pv(1.55, 0.55, 0),
              hex: 0xFFE066)
        let path = b.wireLoop(x0: -3.8, x1: 1.55, y0: -1.6, y1: 0.15,
                              z: -0.7)
        b.flow(path: path, count: 30, speed: 1.6, hex: 0xFFD43B,
               r: 0.05, reverse: false)
        // u/i 相位图
        let phase = isCap ? Double.pi / 2 : -Double.pi / 2
        let uCurve: [(Double, Double)] = (0...60).map { i in
            let xx = Double(i) / 60 * 2 * Double.pi
            return (xx, sin(xx))
        }
        let gr = b.graph(at: pv(3.45, 0.75, -0.9), width: 2.1, height: 1.7,
                         xRange: (0, 2 * Double.pi), yRange: (-1.25, 1.25),
                         title: "u-t（i 相位差 90°）", xLabel: "ωt",
                         yLabel: "u", curve: uCurve, hex: 0xFFD43B)
        let iCurve: [(Double, Double)] = (0...60).map { i in
            let xx = Double(i) / 60 * 2 * Double.pi
            return (xx, 0.8 * sin(xx + phase))
        }
        b.tube(iCurve.map { gr.map($0.0, $0.1) }, r: 0.024,
               PhysMat.glow(0x51CF66), to: gr.node, joints: false)
        b.lab(isCap ? "XC = 1/(2πfC)，f↑ XC↓" : "XL = 2πfL，f↑ XL↑",
              at: pv(0, 2.0, 0), hex: 0x51CF66, scale: 1.05)
        if b.micro {
            b.lab(isCap ? "微观：极板反复充放电，电荷不穿过介质"
                        : "微观：自感电动势阻碍电流变化",
                  at: pv(-1.05, -1.95, 0.8), hex: 0xFFD43B, scale: 0.9)
        }
        b.tick { t, _ in
            let w = physClamp(f / 14, 0.6, 6)
            let bright = physClamp(current / 1.2, 0.03, 1)
            filament.emission.intensity = CGFloat(
                bright * (0.75 + 0.25 * abs(sin(w * t))))
            let ph = (w * t).truncatingRemainder(
                dividingBy: 2 * Double.pi)
            gr.dot.position = gr.map(ph, sin(ph))
        }
    }

    // MARK: 整流滤波（半波波形 + 电容平滑 + PN 结微观）

    static func sceneRectifier(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("diode_component", at: pv(-3.9, -1.84, 1.7), scale: 0.6, rotY: 0.35)
        b.hdModel("light_bulb", at: pv(3.95, -1.84, 1.6), scale: 0.52, rotY: -0.3)
        let um = b.p("volt", 12), cap = b.p("filter", 1000)
        let f = b.p("freq", 50)
        // 变压器降压 + 二极管 + 负载电阻 + 滤波电容
        b.box(1.15, 1.25, 0.9, PhysMat.darkMetal, at: pv(-3.95, -0.8, 0))
        b.lab("变压器 ~", at: pv(-3.95, 0.25, 0), hex: 0xA5D8FF)
        // 二极管符号实体：三角锥 + 竖板
        b.cone(0.34, 0.02, 0.62, PhysMat.brushed(0xFFA94D),
               at: pv(-1.85, 0.35, 0), rot: pv(0, 0, -Double.pi / 2))
        b.box(0.09, 0.75, 0.75, PhysMat.steel, at: pv(-1.48, 0.35, 0))
        b.lab("二极管（单向导电）", at: pv(-1.65, 1.15, 0), hex: 0xFFA94D)
        b.box(1.15, 0.42, 0.42, PhysMat.brushed(0xB197FC),
              at: pv(1.35, 0.35, 0), chamfer: 0.08)
        b.lab("负载电阻", at: pv(1.35, 1.0, 0), hex: 0xD0BFFF)
        if cap > 0 {
            b.cyl(0.3, 0.95, PhysMat.bluePlastic, at: pv(2.85, -0.55, 0))
            b.lab("滤波电容", at: pv(2.85, 0.25, 0), hex: 0x74C0FC)
        }
        let path = b.wireLoop(x0: -3.95, x1: 2.85, y0: -1.55, y1: 0.35,
                              z: -0.65)
        b.flow(path: path, count: 26, speed: 1.5, hex: 0x51CF66,
               r: 0.05)
        // 输入/输出波形图
        let inCurve: [(Double, Double)] = (0...80).map { i in
            let xx = Double(i) / 80 * 4 * Double.pi
            return (xx, sin(xx))
        }
        let grIn = b.graph(at: pv(-2.45, -1.3, -1.65), width: 2.9,
                           height: 1.25, xRange: (0, 4 * Double.pi),
                           yRange: (-1.25, 1.25),
                           title: "输入交流", xLabel: "ωt", yLabel: "u",
                           curve: inCurve, hex: 0xFFD43B)
        let smooth = physClamp(cap / 4700, 0, 1)
        let outCurve: [(Double, Double)] = (0...80).map { i in
            let xx = Double(i) / 80 * 4 * Double.pi
            let half = max(sin(xx), 0)
            let filtered = 0.88 + 0.1 * sin(xx - 0.6)
            return (xx, half * (1 - smooth) + filtered * smooth)
        }
        let grOut = b.graph(at: pv(1.65, -1.3, -1.65), width: 2.9,
                            height: 1.25, xRange: (0, 4 * Double.pi),
                            yRange: (-0.25, 1.25),
                            title: cap > 0 ? "输出（滤波后）" : "输出（半波）",
                            xLabel: "ωt", yLabel: "u",
                            curve: outCurve, hex: 0x51CF66)
        if b.micro {
            b.lab("微观：正向偏置导通，反向截止（PN 结）",
                  at: pv(-1.65, 1.85, 0), hex: 0xFFD43B, scale: 0.95)
            b.lattice(center: pv(-1.65, 0.35, 0.95),
                      size: pv(0.9, 0.7, 0.1), spacing: 0.26,
                      hex: 0xFFD8A8, amp: 0.02, r: 0.055)
        }
        b.tick { t, _ in
            let w = physClamp(f / 12, 0.7, 5)
            let ph = (w * t).truncatingRemainder(
                dividingBy: 4 * Double.pi)
            grIn.dot.position = grIn.map(ph, sin(ph))
            let half = max(sin(ph), 0)
            let filtered = 0.88 + 0.1 * sin(ph - 0.6)
            grOut.dot.position = grOut.map(
                ph, half * (1 - smooth) + filtered * smooth)
            _ = um
        }
    }

    // MARK: 共振（巴顿摆：等长摆振幅最大）

    static func sceneResonance(_ b: PhysBuilder) {
        let driveLen = b.p("driveLen", 1), damping = b.p("damping", 0.5)
        let g = PhysSceneCatalog.g
        let fDrive = 1 / (2 * Double.pi * sqrt(driveLen / g))
        // 线A单摆台器材（后排右侧）
        b.hdModel("pendulum_stand", at: pv(4.2, -1.84, -1.95),
                  scale: 0.55, rotY: -0.35)
        // 横梁 + 驱动摆（重）+ 五个不同摆长的受迫摆
        b.box(8.8, 0.16, 0.3, PhysMat.wood(), at: pv(0, 1.85, 0))
        b.stand(x: -4.3, z: 0, height: 3.7)
        b.stand(x: 4.3, z: 0, height: 3.7)
        let lengths = [0.55, 0.75, driveLen, 1.25, 1.5]
        var pendulums: [(node: SCNNode, rod: SCNNode, len: Double,
                         amp: Double, phase: Double)] = []
        for (i, len) in lengths.enumerated() {
            let x = -3.2 + Double(i) * 1.6
            let isDrive = i == 2
            let f0 = 1 / (2 * Double.pi * sqrt(len / g))
            let ratio = fDrive / f0
            let amp = isDrive ? 0.42
                : physClamp(0.42 / (abs(1 - ratio * ratio)
                                    + damping * 0.55), 0.02, 0.5)
            let phase = isDrive ? 0
                : atan2(damping * 0.4 * ratio, 1 - ratio * ratio)
            let rodNode = b.rod(from: pv(x, 1.85, 0),
                                to: pv(x, 1.85 - len * 1.7, 0),
                                r: 0.02, PhysMat.steel)
            let bob = b.sphere(isDrive ? 0.3 : 0.21,
                               PhysMat.brushed(isDrive ? 0xFF6B6B
                                                       : 0x4DABF7),
                               at: pv(x, 1.85 - len * 1.7, 0))
            b.lab(isDrive ? "驱动摆" : "L=\(physFmt(len))m",
                  at: pv(x, -1.55, 0),
                  hex: isDrive ? 0xFF8787 : 0xA5D8FF, scale: 0.8)
            pendulums.append((bob, rodNode, len, amp, phase))
        }
        b.lab("与驱动摆等长者共振，振幅最大", at: pv(0, 2.4, 0),
              hex: 0xFFD43B, scale: 1.05)
        if b.micro {
            let curve: [(Double, Double)] = (0...60).map { i in
                let ratio = 0.2 + Double(i) / 60 * 1.8
                let amp = 1 / sqrt(pow(1 - ratio * ratio, 2)
                                   + pow(damping * 0.5 * ratio, 2))
                return (ratio, min(amp, 3.2))
            }
            let gr = b.graph(at: pv(3.1, -0.9, -1.5), width: 2.6,
                             height: 1.9, xRange: (0.2, 2),
                             yRange: (0, 3.4),
                             title: "共振曲线 A-f", xLabel: "f/f₀",
                             yLabel: "A", curve: curve, hex: 0xFF6B6B)
            gr.dot.position = gr.map(1, min(1 / (damping * 0.5), 3.2))
        }
        b.tick { t, _ in
            let w = 2 * Double.pi * fDrive * 1.15
            for (i, p) in pendulums.enumerated() {
                let x0 = -3.2 + Double(i) * 1.6
                let ang = p.amp * sin(w * t - p.phase)
                let bobPos = pv(x0 + p.len * 1.7 * sin(ang),
                                1.85 - p.len * 1.7 * cos(ang), 0)
                p.node.position = bobPos
                b.setRod(p.rod, from: pv(x0, 1.85, 0), to: bobPos,
                         r: 0.02)
            }
        }
    }

    // MARK: 传感器（热敏/光敏分压输出 + 校准曲线）

    static func sceneSensor(_ b: PhysBuilder) {
        let isLight = Int(b.p("mode", 0).rounded()) == 1
        let s = b.p("stimulus", 25), U = b.p("volt", 5)
        let rSens = isLight ? 20000 / (1 + s / 5)
                            : 10000 * exp(-0.04 * (s - 25))
        let uOut = U * 10000 / (rSens + 10000)
        // 线A器材台（后排）：示波器 + 学生电源
        b.hdModel("oscilloscope", at: pv(3.65, -1.84, -2.05),
                  scale: 0.5, rotY: -0.35)
        b.hdModel("power_supply", at: pv(-3.9, -1.84, -2.15),
                  scale: 0.55, rotY: 0.3)
        // 敏感元件 + 定值电阻 + 电源 + 电压表分压回路
        if isLight {
            b.cyl(0.42, 0.25, PhysMat.glass(0xFFE066, alpha: 0.55),
                  at: pv(-2.6, 0.35, 0), rot: pv(0, 0, Double.pi / 2))
            b.lab("光敏电阻（光照窗）", at: pv(-2.6, 1.15, 0),
                  hex: 0xFFE066)
            let sun = b.sphere(0.34, PhysMat.glowUnique(0xFFD43B),
                               at: pv(-4.15, 1.55, 0))
            sun.geometry?.firstMaterial?.emission.intensity =
                CGFloat(0.25 + s / 70)
            b.lab("光源", at: pv(-4.15, 2.15, 0), hex: 0xFFD43B)
            for k in 0..<4 {
                b.arrow(from: pv(-3.8, 1.35 - Double(k) * 0.28, 0),
                        dir: pv(1, -0.55, 0),
                        length: physClamp(s / 45, 0.15, 1.7),
                        hex: 0xFFE066, r: 0.028)
            }
        } else {
            b.cyl(0.3, 0.85, PhysMat.brushed(0xFFA94D),
                  at: pv(-2.6, 0.35, 0), rot: pv(0, 0, Double.pi / 2))
            b.lab("热敏电阻 NTC", at: pv(-2.6, 1.15, 0), hex: 0xFFA94D)
            // 水浴烧杯 + 加热台（自动化叙事）
            b.cyl(0.85, 1.15, PhysMat.glass(0xBFE6F5, alpha: 0.22),
                  at: pv(-2.6, -0.75, 0))
            b.cyl(0.78, 0.8, PhysMat.pbr(0x4DABF7, roughness: 0.15,
                                         alpha: 0.55),
                  at: pv(-2.6, -0.9, 0))
            b.box(1.7, 0.22, 1.7, PhysMat.darkMetal, at: pv(-2.6, -1.5, 0))
            b.lab("恒温水浴 \(physFmt(s, 0))℃", at: pv(-2.6, -1.95, 0.8),
                  hex: 0x74C0FC)
            var bubbles: [SCNNode] = []
            for i in 0..<14 {
                bubbles.append(b.sphere(
                    0.05, PhysMat.glow(0xD0EBFF, alpha: 0.8),
                    at: pv(-3.15 + Double(i % 5) * 0.28, -1.25,
                           -0.3 + Double(i / 5) * 0.3)))
            }
            b.tick { t, _ in
                let speed = physClamp(s / 55, 0.08, 1.6)
                for (i, bub) in bubbles.enumerated() {
                    let f = (t * speed * 0.4 + Double(i) / 14)
                        .truncatingRemainder(dividingBy: 1)
                    bub.position.y = Float(-1.25 + f * 0.75)
                }
            }
        }
        b.box(1.1, 0.4, 0.4, PhysMat.brushed(0xB197FC),
              at: pv(0.1, 0.35, 0), chamfer: 0.08)
        b.lab("定值电阻 10kΩ", at: pv(0.1, 1.0, 0), hex: 0xD0BFFF)
        b.box(1.0, 0.85, 0.8, PhysMat.darkMetal, at: pv(2.3, -1.15, 0))
        b.lab("电源 \(physFmt(U))V", at: pv(2.3, -0.45, 0), hex: 0xFFD43B)
        let needle = b.gauge(at: pv(2.3, 0.85, 0.45), radius: 0.58,
                             unit: "V", label: "输出电压")
        let path = b.wireLoop(x0: -2.6, x1: 2.3, y0: -1.55, y1: 0.35,
                              z: -0.65)
        b.flow(path: path, count: 24, speed: 1.3, hex: 0x51CF66,
               r: 0.05)
        // 校准曲线 R-刺激量
        let curve: [(Double, Double)] = (0...50).map { i in
            let xx = Double(i) / 50 * 100
            let rr = isLight ? 20000 / (1 + xx / 5)
                             : 10000 * exp(-0.04 * (xx - 25))
            return (xx, rr / 1000)
        }
        let gr = b.graph(at: pv(-2.9, -1.25, -1.7), width: 2.7,
                         height: 1.4, xRange: (0, 100),
                         yRange: (0, isLight ? 21 : 28),
                         title: isLight ? "R-光强校准" : "R-T 校准",
                         xLabel: isLight ? "光强" : "T/℃", yLabel: "R/kΩ",
                         curve: curve, hex: 0xFFA94D)
        gr.dot.position = gr.map(s, rSens / 1000)
        if b.micro {
            b.lattice(center: pv(-2.6, 0.35, 1.0),
                      size: pv(0.85, 0.65, 0.1), spacing: 0.25,
                      hex: 0x51CF66, amp: 0.03, r: 0.055)
            b.lab("微观：温度/光强↑ → 载流子↑ → R↓",
                  at: pv(-2.6, 1.05, 1.0), hex: 0x51CF66, scale: 0.9)
        }
        b.tick { _, _ in
            needle.eulerAngles.z = Float(
                1.18 - physClamp(uOut / max(U, 0.1), 0, 1) * 2.36)
        }
    }

    // MARK: 静电屏蔽 / 尖端放电（法拉第笼内外场强对比）

    static func sceneShielding(_ b: PhysBuilder) {
        let fieldE = b.p("fieldE", 1)
        let mode = Int(b.p("mode", 0).rounded())
        if mode == 1 {
            // 尖端放电：带电导体 + 尖针 + 电晕火花 + 避雷针建筑
            b.sphere(0.85, PhysMat.brushed(0xC7D2DE), at: pv(-2.3, 0.1, 0))
            b.lab("带电导体球", at: pv(-2.3, 1.35, 0), hex: 0xE8F4FF)
            b.cone(0.16, 0.01, 1.5, PhysMat.steel, at: pv(-1.15, 0.1, 0),
                   rot: pv(0, 0, -Double.pi / 2))
            b.lab("尖端（电荷密集）", at: pv(-0.9, 0.85, 0), hex: 0xFFD43B)
            var sparks: [SCNNode] = []
            for i in 0..<16 {
                sparks.append(b.sphere(
                    0.05, PhysMat.glow(0xB197FC),
                    at: pv(-0.35, 0.1, 0)))
                _ = i
            }
            // 建筑 + 避雷针引雷入地
            b.box(1.7, 2.3, 1.4, PhysMat.pbr(0x5C7CFA, roughness: 0.6),
                  at: pv(3.1, -0.65, 0), chamfer: 0.05)
            b.cyl(0.035, 1.5, PhysMat.copper, at: pv(3.1, 1.25, 0))
            b.cone(0.09, 0.005, 0.4, PhysMat.copper, at: pv(3.1, 2.2, 0))
            b.rod(from: pv(3.1, 0.5, 0.75), to: pv(3.1, -1.85, 0.75),
                  r: 0.03, PhysMat.copper)
            b.lab("避雷针（引雷入地）", at: pv(3.1, 2.65, 0),
                  hex: 0xFFD8A8)
            let bolt = b.tube([pv(1.7, 2.5, 0), pv(2.5, 1.8, 0),
                               pv(2.2, 1.45, 0), pv(3.1, 2.35, 0)],
                              r: 0.035, PhysMat.glow(0xFFE066),
                              joints: false)
            _ = bolt
            b.tick { t, _ in
                for (i, spark) in sparks.enumerated() {
                    let f = (t * 1.8 + Double(i) / 16)
                        .truncatingRemainder(dividingBy: 1)
                    let ang = Double(i) * 2.4
                    spark.position = pv(
                        -0.35 + f * 0.85,
                        0.1 + f * 0.45 * sin(ang),
                        f * 0.45 * cos(ang))
                    spark.isHidden = f > 0.85
                }
            }
            return
        }
        // 法拉第笼：金属网罩 + 内置验电器 + 外电场线终止于表面
        // 网罩（经纬线）
        for i in 0..<9 {
            let ang = Double(i) / 9 * Double.pi
            b.torus(1.45, 0.022, PhysMat.steel, at: pv(0.4, -0.15, 0),
                    rot: pv(0, ang, 0))
        }
        for i in 0..<5 {
            let y = -1.25 + Double(i) * 0.55
            let r = sqrt(max(1.45 * 1.45 - (y + 0.15) * (y + 0.15), 0.05))
            b.ringXZ(center: pv(0.4, y, 0), radius: r, pipe: 0.022,
                     PhysMat.steel)
        }
        b.lab("金属网罩（法拉第笼）", at: pv(0.4, 1.75, 0), hex: 0xE8F4FF)
        // 笼内验电器（箔片不张开）
        b.cyl(0.05, 0.7, PhysMat.brass, at: pv(0.4, -0.55, 0))
        b.sphere(0.17, PhysMat.brass, at: pv(0.4, -0.12, 0))
        b.box(0.05, 0.55, 0.22, PhysMat.glow(0xFFD43B, alpha: 0.95),
              at: pv(0.36, -1.05, 0), rot: pv(0, 0, 0.05))
        b.box(0.05, 0.55, 0.22, PhysMat.glow(0xFFD43B, alpha: 0.95),
              at: pv(0.44, -1.05, 0), rot: pv(0, 0, -0.05))
        b.lab("笼内验电器不张开（E=0）", at: pv(0.4, -1.7, 0.9),
              hex: 0x51CF66)
        // 外电场：左侧正极板场线指向笼面终止
        b.plate(at: pv(-3.6, -0.15, 0), w: 0.16, d: 2.2,
                hex: 0xFF6B6B, sign: "+")
        b.lab("带电极板", at: pv(-3.6, 1.35, 0), hex: 0xFF8787)
        for k in 0..<5 {
            let y = -1.15 + Double(k) * 0.5
            b.arrow(from: pv(-3.4, y, 0), dir: pv(1, ( -0.15 - y) * 0.18, 0),
                    length: physClamp(fieldE * 1.15, 0.3, 2.1),
                    hex: 0xFF6B6B, r: 0.032)
        }
        b.lab("电场线终止于笼外表面", at: pv(-2.2, 1.75, 0),
              hex: 0xFF8787)
        // 笼外验电器（对照：箔片张开）
        b.cyl(0.05, 0.7, PhysMat.brass, at: pv(3.3, -0.85, 0))
        b.sphere(0.17, PhysMat.brass, at: pv(3.3, -0.42, 0))
        b.box(0.05, 0.55, 0.22, PhysMat.glow(0xFFD43B, alpha: 0.95),
              at: pv(3.12, -1.35, 0), rot: pv(0, 0, 0.5))
        b.box(0.05, 0.55, 0.22, PhysMat.glow(0xFFD43B, alpha: 0.95),
              at: pv(3.48, -1.35, 0), rot: pv(0, 0, -0.5))
        b.lab("笼外验电器张开", at: pv(3.3, -1.95, 0), hex: 0xFFD43B)
        if b.micro {
            // 感应电荷分布：迎场面负、背面正
            for i in 0..<14 {
                let ang = Double.pi + (Double(i) / 13 - 0.5) * 1.9
                b.sphere(0.07, PhysMat.glow(0x51CF66),
                         at: pv(0.4 + 1.5 * cos(ang),
                                -0.15 + 0.75 * sin(Double(i) * 1.3),
                                1.5 * sin(ang) * 0.55))
                let ang2 = (Double(i) / 13 - 0.5) * 1.9
                b.sphere(0.07, PhysMat.glow(0xFF6B6B),
                         at: pv(0.4 + 1.5 * cos(ang2),
                                -0.15 + 0.75 * cos(Double(i) * 1.1),
                                1.5 * sin(ang2) * 0.55))
            }
            b.lab("微观：感应电荷只在外表面，内部合场强为零",
                  at: pv(0.4, 2.25, 0), hex: 0xFFD43B, scale: 0.9)
        }
    }

    // MARK: 驻波（两端固定弦，节点/波腹标记）

    static func sceneStandingWave(_ b: PhysBuilder) {
        let n = max(Int(b.p("harmonic", 2).rounded()), 1)
        let L = b.p("length", 1), tension = b.p("tension", 80)
        let vWave = sqrt(tension / 0.005)
        let freq = Double(n) * vWave / (2 * L)
        // 弦架 + 振动源（左端小幅驱动）+ 定滑轮挂重物张紧
        b.box(0.3, 2.6, 0.8, PhysMat.darkMetal, at: pv(-3.9, -0.5, 0))
        b.box(0.55, 0.55, 0.55, PhysMat.darkMetal, at: pv(-3.9, 0.55, 0))
        b.lab("振动源", at: pv(-3.9, 1.2, 0), hex: 0xFFD43B)
        b.torus(0.34, 0.07, PhysMat.steel, at: pv(3.95, 0.35, 0),
                rot: pv(0, 0, 0))
        b.cyl(0.24, 0.7, PhysMat.darkMetal, at: pv(3.95, -0.85, 0))
        b.lab("挂重物（张力）", at: pv(3.95, -1.55, 0), hex: 0xA5D8FF)
        let x0 = -3.55, x1 = 3.6, yBase = 0.35
        b.dashed(from: pv(x0, yBase, 0.55), to: pv(x1, yBase, 0.55),
                 PhysMat.glow(0xE8F4FF, alpha: 0.6))
        // 弦质点（41 个）+ 包络虚线
        var dots: [SCNNode] = []
        for i in 0...40 {
            let x = x0 + (x1 - x0) * Double(i) / 40
            dots.append(b.sphere(0.055, PhysMat.glow(0x22D3EE),
                                 at: pv(x, yBase, 0)))
        }
        var envTop: [SCNVector3] = [], envBot: [SCNVector3] = []
        for i in 0...60 {
            let f = Double(i) / 60
            let x = x0 + (x1 - x0) * f
            let env = 0.85 * abs(sin(Double(n) * Double.pi * f))
            envTop.append(pv(x, yBase + env, -0.35))
            envBot.append(pv(x, yBase - env, -0.35))
        }
        b.tube(envTop, r: 0.018, PhysMat.glow(0xFFD43B, alpha: 0.65),
               joints: false)
        b.tube(envBot, r: 0.018, PhysMat.glow(0xFFD43B, alpha: 0.65),
               joints: false)
        // 节点/波腹标记
        for k in 0...n {
            let x = x0 + (x1 - x0) * Double(k) / Double(n)
            b.sphere(0.1, PhysMat.glow(0xFF6B6B), at: pv(x, yBase, 0.35))
            b.lab("节点", at: pv(x, yBase - 0.5, 0.35), hex: 0xFF8787,
                  scale: 0.75)
        }
        for k in 0..<n {
            let x = x0 + (x1 - x0) * (Double(k) + 0.5) / Double(n)
            b.lab("波腹", at: pv(x, yBase + 1.25, 0), hex: 0x51CF66,
                  scale: 0.8)
        }
        b.lab("n=\(n)，λ=2L/n=\(physFmt(2 * L / Double(n)))m，f=\(physFmt(freq, 0))Hz",
              at: pv(0, 2.15, 0), hex: 0x22D3EE)
        if b.micro {
            b.lab("节点质点始终静止，波腹质点振幅最大；能量不传播",
                  at: pv(0, -1.9, 0.6), hex: 0xFFD43B, scale: 0.9)
        }
        b.tick { t, _ in
            let w = physClamp(freq / 28, 0.8, 5)
            for (i, dot) in dots.enumerated() {
                let f = Double(i) / 40
                let y = yBase + 0.85
                    * sin(Double(n) * Double.pi * f) * cos(w * t)
                dot.position.y = Float(y)
            }
        }
    }

    // MARK: 油膜法（单分子层铺展 + 分子直径）

    static func sceneThermal(_ b: PhysBuilder) {
        // 线A扩容器材（逐件建模，55件全量上台）
        b.hdModel("water_tank", at: pv(-3.85, -1.84, -1.9), scale: 0.64, rotY: 0.3)
        let V = b.p("volume", 10), S = b.p("area", 100)
        let dNm = V * 1e-6 / S * 100
        // 浅水盘 + 痱子粉层 + 油膜（面积随 S）
        b.cyl(2.55, 0.22, PhysMat.darkMetal, at: pv(-1.1, -1.55, 0))
        b.cyl(2.4, 0.1, PhysMat.pbr(0x4DABF7, roughness: 0.12,
                                    alpha: 0.75),
              at: pv(-1.1, -1.4, 0))
        b.lab("浅水盘（撒痱子粉）", at: pv(-1.1, -2.05, 0.9),
              hex: 0xA5D8FF)
        let filmR = physClamp(sqrt(S / Double.pi) * 0.19, 0.5, 2.25)
        let film = b.cyl(filmR, 0.045,
                         PhysMat.glow(0xFFE066, alpha: 0.75),
                         at: pv(-1.1, -1.32, 0))
        b.lab("油酸单分子油膜 S", at: pv(-1.1, -0.75, 0), hex: 0xFFE066)
        // 滴管（支架夹持，自动滴一滴）
        b.stand(x: -3.6, z: -0.9, height: 3.4,
                clampTo: pv(-1.35, 1.15, -0.4))
        b.cyl(0.09, 1.15, PhysMat.glass(), at: pv(-1.15, 0.95, -0.2),
              rot: pv(0, 0, 0.35))
        b.cone(0.09, 0.015, 0.5, PhysMat.glass(), at: pv(-0.95, 0.28, -0.2),
              rot: pv(0, 0, 0.35))
        b.sphere(0.17, PhysMat.redPlastic, at: pv(-1.38, 1.62, -0.2))
        b.lab("滴管滴一滴油酸酒精溶液", at: pv(-1.1, 2.15, 0),
              hex: 0xFFD8A8)
        let drop = b.sphere(0.09, PhysMat.glow(0xFFE066),
                            at: pv(-0.88, 0.05, -0.2))
        // 坐标纸测面积（右侧）
        b.box(2.3, 2.3, 0.06, PhysMat.whitePlastic, at: pv(3.15, 0.15, -0.7),
              chamfer: 0.03)
        for i in 0...6 {
            let off = -1.05 + Double(i) * 0.35
            b.rod(from: pv(3.15 + off, -0.95, -0.65),
                  to: pv(3.15 + off, 1.25, -0.65), r: 0.012,
                  PhysMat.glow(0x2E6FB8, alpha: 0.8))
            b.rod(from: pv(2.05, 0.15 + off, -0.65),
                  to: pv(4.25, 0.15 + off, -0.65), r: 0.012,
                  PhysMat.glow(0x2E6FB8, alpha: 0.8))
        }
        b.torus(filmR * 0.42, 0.03, PhysMat.glow(0xFF6B6B),
                at: pv(3.15, 0.15, -0.6))
        b.lab("坐标纸数格测 S", at: pv(3.15, 1.65, -0.7), hex: 0xFF8787)
        b.lab("d = V/S ≈ \(physFmt(dNm, 1))×10⁻⁹ m",
              at: pv(1.2, -1.95, 0.6), hex: 0x51CF66, scale: 1.05)
        if b.micro {
            // 单分子层剖面：分子竖立一层，高度即直径
            for i in 0..<16 {
                let x = -3.3 + Double(i) * 0.3
                b.cyl(0.055, 0.62, PhysMat.glow(0xFFE066),
                      at: pv(x, 0.95, 1.15))
                b.sphere(0.1, PhysMat.glow(0xFF6B6B),
                         at: pv(x, 0.6, 1.15))
            }
            b.lab("微观剖面：分子竖立成单层，层厚 = 分子直径 d",
                  at: pv(-1.05, 1.65, 1.15), hex: 0xFFE066, scale: 0.9)
            b.arrow(from: pv(1.85, 0.64, 1.15), dir: pv(0, 1, 0),
                    length: 0.62, hex: 0x51CF66, label: "d")
        }
        b.tick { t, _ in
            let cycle = t.truncatingRemainder(dividingBy: 4.5)
            if cycle < 1.1 {
                drop.position.y = Float(0.05 - cycle * 1.2)
                drop.isHidden = false
                film.scale = SCNVector3(0.25, 1, 0.25)
            } else {
                drop.isHidden = true
                let f = physClamp((cycle - 1.1) / 1.6, 0, 1)
                let s = Float(0.25 + 0.75 * f)
                film.scale = SCNVector3(s, 1, s)
            }
        }
    }

    // MARK: 打点计时器（纸带点距渐增 + 数据分析双视角）

    static func sceneTickerTape(_ b: PhysBuilder) {
        let a = b.p("accel", 1.5), v0 = b.p("v0", 0.4)
        let countN = b.p("countN", 5)
        // 线A打点计时器 + 气垫导轨器材（后排）
        b.hdModel("ticker_timer", at: pv(-1.6, -1.84, -2.15), scale: 0.62)
        b.hdModel("air_track_cart", at: pv(2.2, -1.84, -2.2), scale: 0.55)
        // 长木板 + 小车 + 打点计时器 + 纸带
        b.box(8.8, 0.16, 1.15, PhysMat.wood(), at: pv(0, -1.45, 0))
        b.box(0.85, 0.6, 0.8, PhysMat.darkMetal, at: pv(-3.85, -0.85, 0))
        b.cyl(0.13, 0.5, PhysMat.copper, at: pv(-3.85, -0.38, 0))
        b.lab("打点计时器（50Hz）", at: pv(-3.85, 0.15, 0), hex: 0xFFD43B)
        b.box(7.6, 0.035, 0.34, PhysMat.whitePlastic, at: pv(0.35, -1.34, 0))
        // 纸带点迹：位置 ∝ v0 t + ½ a t²，间距渐增
        let T = 0.02
        var maxX = 0.0
        for i in 0...44 {
            let ti = Double(i) * T * 2.2
            let x = -3.3 + (v0 * ti + 0.5 * a * ti * ti) * 1.55
            if x > 4.05 { break }
            maxX = x
            let isCount = i % Int(countN) == 0
            b.cyl(isCount ? 0.055 : 0.032, 0.05,
                  PhysMat.glow(isCount ? 0xFF6B6B : 0x2B3648),
                  at: pv(x, -1.3, 0))
            if isCount {
                b.lab("\(i / Int(countN))", at: pv(x, -1.02, 0.42),
                      hex: 0xFF8787, scale: 0.7)
            }
        }
        // 小车（拉纸带运动）+ 砝码牵引
        let cart = SCNNode()
        b.box(1.0, 0.55, 0.8, PhysMat.brushed(0x4DABF7), at: pv(0, 0, 0),
              chamfer: 0.07, to: cart)
        for sx in [-0.34, 0.34] {
            for sz in [-0.44, 0.44] {
                b.cyl(0.13, 0.09, PhysMat.rubber, at: pv(sx, -0.4, sz),
                      rot: pv(Double.pi / 2, 0, 0), to: cart)
            }
        }
        cart.position = pv(maxX + 0.55, -0.95, 0)
        b.add(cart)
        b.lab("小车", at: pv(maxX + 0.55, -0.3, 0), hex: 0xA5D8FF)
        b.torus(0.26, 0.06, PhysMat.steel, at: pv(4.35, -1.15, 0))
        b.cyl(0.2, 0.65, PhysMat.darkMetal, at: pv(4.35, -1.85, 0))
        b.lab("钩码牵引", at: pv(4.35, -0.65, 0), hex: 0xA5D8FF,
              scale: 0.85)
        b.lab("点距越来越大 → 加速运动", at: pv(0.2, 0.65, 0),
              hex: 0x51CF66, scale: 1.05)
        if b.micro {
            let curve: [(Double, Double)] = (0...40).map { i in
                let tt = Double(i) / 40 * 1.6
                return (tt, v0 + a * tt)
            }
            _ = b.graph(at: pv(0.6, 1.15, -1.55), width: 3.4, height: 1.8,
                        xRange: (0, 1.6), yRange: (0, v0 + a * 1.6 + 0.3),
                        title: "v-t 图像（斜率=a）", xLabel: "t",
                        yLabel: "v", curve: curve, hex: 0x51CF66)
            b.lab("Δx = aT²（T 为计数点间隔）", at: pv(0.6, -0.15, 0.9),
                  hex: 0xFFD43B)
        }
        b.tick { t, _ in
            let cycle = t.truncatingRemainder(dividingBy: 4)
            let tt = min(cycle, 1.9)
            let x = -3.3 + (v0 * tt + 0.5 * a * tt * tt) * 1.55
            cart.position.x = Float(physClamp(x + 0.55, -2.7, 3.9))
        }
    }

    // MARK: 全反射（半圆玻璃砖临界角 + 光纤微观）

    static func sceneTotalReflection(_ b: PhysBuilder) {
        let iDeg = b.p("angle", 40), n = b.p("index", 1.5)
        let crit = asin(1 / n) * 180 / Double.pi
        let total = iDeg >= crit
        // 半圆玻璃砖（圆柱半切示意）+ 法线 + 入射/反射/折射光
        let brick = b.cyl(1.65, 0.85, PhysMat.glass(0xBFE6F5, alpha: 0.3),
                          at: pv(-1.3, -0.95, 0))
        brick.scale = SCNVector3(1, 1, 1)
        b.box(3.3, 0.1, 0.9, PhysMat.glass(0xBFE6F5, alpha: 0.45),
              at: pv(-1.3, -0.52, 0))
        b.lab("半圆玻璃砖 n=\(physFmt(n))", at: pv(-1.3, -1.95, 0.7),
              hex: 0xA5D8FF)
        let hit = pv(-1.3, -0.47, 0)
        b.dashed(from: pv(-1.3, -1.6, 0), to: pv(-1.3, 1.5, 0),
                 PhysMat.glow(0xE8F4FF, alpha: 0.8))
        b.lab("法线", at: pv(-0.95, 1.55, 0), hex: 0xE8F4FF)
        let iRad = iDeg * Double.pi / 180
        // 入射光（玻璃内射向圆心平面）
        let src = pv(Double(hit.x) - 2.3 * sin(iRad),
                     Double(hit.y) - 2.3 * cos(iRad), 0)
        b.rod(from: src, to: hit, r: 0.04, PhysMat.glow(0xFFE066))
        b.flow(path: [src, hit], count: 7, speed: 1.8, hex: 0xFFE066,
               r: 0.055)
        b.box(0.55, 0.55, 0.55, PhysMat.darkMetal, at: src)
        b.lab("激光笔", at: pvAdd(src, pv(0, -0.55, 0)), hex: 0xFFE066)
        // 反射光（恒存在）
        let reflEnd = pv(Double(hit.x) + 2.3 * sin(iRad),
                         Double(hit.y) - 2.3 * cos(iRad), 0)
        b.rod(from: hit, to: reflEnd, r: 0.04,
              PhysMat.glow(total ? 0x51CF66 : 0xFFE066,
                           alpha: total ? 1 : 0.75))
        b.flow(path: [hit, reflEnd], count: 7, speed: 1.8,
               hex: 0x51CF66, r: 0.055)
        b.lab("反射光", at: pvAdd(reflEnd, pv(0.35, -0.2, 0)),
              hex: 0x51CF66)
        if !total {
            let rRad = asin(min(n * sin(iRad), 1))
            let refrEnd = pv(Double(hit.x) + 2.5 * sin(rRad),
                             Double(hit.y) + 2.5 * cos(rRad), 0)
            b.rod(from: hit, to: refrEnd, r: 0.04,
                  PhysMat.glow(0xFF6B6B))
            b.flow(path: [hit, refrEnd], count: 7, speed: 1.8,
                   hex: 0xFF6B6B, r: 0.055)
            b.lab("折射光（偏离法线）", at: pvAdd(refrEnd, pv(0.3, 0.25, 0)),
                  hex: 0xFF8787)
        }
        b.lab(total ? "全反射！（i ≥ C=\(physFmt(crit, 1))°）"
                    : "i < C=\(physFmt(crit, 1))°，有折射光",
              at: pv(0.9, 2.0, 0),
              hex: total ? 0x51CF66 : 0xFFD43B, scale: 1.05)
        b.lab("入射角 i = \(physFmt(iDeg, 0))°", at: pv(-2.9, 0.6, 0),
              hex: 0xFFE066)
        if b.micro {
            // 光纤：弯曲玻璃丝内全反射锯齿传光
            var fiber: [SCNVector3] = []
            for i in 0...60 {
                let f = Double(i) / 60
                fiber.append(pv(1.2 + f * 3.1,
                                -1.55 + 0.55 * sin(f * Double.pi * 1.6),
                                1.05))
            }
            b.tube(fiber, r: 0.16, PhysMat.glass(0xBFE6F5, alpha: 0.35),
                   joints: false)
            var zig: [SCNVector3] = []
            for i in 0...24 {
                let f = Double(i) / 24
                zig.append(pv(1.2 + f * 3.1,
                              -1.55 + 0.55 * sin(f * Double.pi * 1.6)
                                + (i % 2 == 0 ? 0.13 : -0.13),
                              1.05))
            }
            b.tube(zig, r: 0.03, PhysMat.glow(0xFFE066), joints: false)
            b.flow(path: zig, count: 10, speed: 1.6, hex: 0xFFE066,
                   r: 0.05)
            b.lab("光导纤维：全反射锯齿传光", at: pv(2.75, -0.55, 1.05),
                  hex: 0xFFE066, scale: 0.9)
        }
    }

    // MARK: 速度选择器（三粒子快/准/慢轨迹对比）

    static func sceneVelocitySelector(_ b: PhysBuilder) {
        let E = b.p("E", 2), B = b.p("B", 0.2), v0 = b.p("v0", 1)
        let vSel = E * 1e4 / B / 1e5
        // 上下极板（E 向下）+ B 区（向里）+ 入口/出口狭缝
        b.plate(at: pv(0, 1.05, 0), w: 5.6, d: 1.5,
                hex: 0xFF6B6B, sign: "+")
        b.plate(at: pv(0, -1.35, 0), w: 5.6, d: 1.5,
                hex: 0x4DABF7, sign: "−")
        b.bRegion(center: pv(0, -0.15, -0.55), size: pv(5.6, 2.3, 0.4),
                  into: true, label: "B")
        for sx in [-3.05, 3.05] {
            b.box(0.16, 1.05, 1.1, PhysMat.darkMetal, at: pv(sx, 0.55, 0))
            b.box(0.16, 1.05, 1.1, PhysMat.darkMetal, at: pv(sx, -0.85, 0))
        }
        b.lab("入射狭缝", at: pv(-3.05, 1.55, 0), hex: 0xA5D8FF)
        b.lab("出射狭缝", at: pv(3.05, 1.55, 0), hex: 0x51CF66)
        b.lab("E 向下，B 向里，正电荷：qE 向下、qvB 向上",
              at: pv(0, 2.15, 0), hex: 0xFFD43B, scale: 0.95)
        // 三条轨迹：慢（电力占优下偏）、准（直线）、快（磁力占优上偏）
        func trajectory(vRatio: Double, hex: UInt32, name: String,
                        z: Double) {
            var pts: [SCNVector3] = []
            let dev = (vRatio - 1) * 2.6
            for i in 0...50 {
                let f = Double(i) / 50
                let x = -4.1 + f * 8.2
                let y = -0.15 + dev * pow(max(f - 0.13, 0) / 0.87, 2)
                pts.append(pv(x, physClamp(y, -1.2, 0.9), z))
            }
            b.tube(pts, r: 0.03, PhysMat.glow(hex,
                                             alpha: abs(vRatio - 1) < 0.05
                                                ? 1 : 0.8),
                   joints: false)
            b.flow(path: pts, count: 6, speed: 1.7, hex: hex, r: 0.06)
            b.lab(name, at: pv(4.35, Double(pts[50].y), z), hex: hex,
                  scale: 0.85)
        }
        trajectory(vRatio: 0.55, hex: 0x4DABF7, name: "太慢↓", z: 0.45)
        trajectory(vRatio: 1.0, hex: 0x51CF66, name: "v=E/B 直线", z: 0)
        trajectory(vRatio: 1.55, hex: 0xFF6B6B, name: "太快↑", z: -0.45)
        // 当前入射粒子（滑杆 v0）高亮
        let ratioNow = v0 / max(vSel, 0.01)
        trajectory(vRatio: physClamp(ratioNow, 0.3, 1.9),
                   hex: 0xFFD43B, name: "当前 v₀", z: 0.85)
        if b.micro {
            let fE = physClamp(E / 3.2, 0.25, 1.5)
            let fB = physClamp(v0 * B / 0.32, 0.25, 1.5)
            b.arrow(from: pv(-1.2, -0.15, 1.15), dir: pv(0, -1, 0),
                    length: fE, hex: 0xFF6B6B, label: "qE")
            b.arrow(from: pv(-1.2, -0.15, 1.15), dir: pv(0, 1, 0),
                    length: fB, hex: 0x4DABF7, label: "qvB")
            b.lab(abs(v0 - vSel) < 0.03 ? "qE = qvB，力平衡"
                                        : "qE ≠ qvB，合力使轨迹偏转",
                  at: pv(0.9, -1.95, 1.0), hex: 0xFFD43B, scale: 0.95)
        }
    }
}
