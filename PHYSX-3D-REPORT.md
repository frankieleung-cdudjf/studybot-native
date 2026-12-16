# 物境 PhysX 真 3D 引擎线报告（physx-3d-1217）

基线：`acb7fbfd`（化境 ChemX 1.5.1 集成线）。本分支只新增两个文件，不合 main：

- `phys-app/ios/PhysLab/Phys3D.swift` — 单文件自包含引擎（约 5100 行，集成时整文件拷入 PhysLab target 即可，无外部资产、无第三方依赖，仅 SwiftUI/SceneKit/UIKit）
- `PHYSX-3D-REPORT.md` — 本报告

## 公开接口

```swift
struct PhysSceneView: View {
    init(sceneKind: String,
         params: [String: Double] = [:],
         dualView: Bool = false)
}
```

- `params` 为初始参数（key 见下表，越界自动钳制、缺失用默认值、规格外 key 保留但不生成滑杆）；内部 `@State` 滑杆实时改参数，轨迹几何与读数用同一套物理公式同步重算（重建节流 45ms，停手必补建，场景与读数不脱节）。
- `dualView = true` 显示「宏观 ↔ 微观/场/分离视角」切换钮（各场景第二视角见下表）；`false` 时只有宏观视角。
- 顶部控件：播放/暂停、重演、视角复位、参数面板折叠；参数面板含实时读数网格、滑杆、矢量箭头开关、标签开关、0.5/1/2× 速度、公式行。
- 建议集成高度 ≥ 640pt（3D 区 minHeight 360 + 参数面板）；卡片内嵌时可先折叠参数面板。`sceneKind` 变化时自动重置参数与视角状态。

## sceneKind 清单（25 种 + 未知兜底）

任务要求的 20 种全覆盖，另按架构重点补充 5 种（uniformAccel / orbitTransfer / compositeField / capacitor / transformer）。未知 kind 显示通用展台（支架+线圈+透镜+矢量+轨道球）并标注 kind 名，不崩。

| sceneKind | 场景 | 滑杆参数 | 双视角（dualView） |
|---|---|---|---|
| incline | 斜面滑块受力（mg/N/f/mg·sinθ 跟随滑块、量角器） | angle, mu, mass | 接触面微观（凹凸啮合+分子晶格+放大环） |
| projectile | 平抛/斜抛（轨迹管、vx/vy 分量、投影、落点靶） | v0, height, angle | 分运动分离（水平匀速/竖直自由落体幽灵球） |
| uniformAccel | 匀变速+打点纸带（点距 Δx=aT²、频闪幽灵、v-t 同步图+面积阴影） | a, v0 | x-t / a-t 图像 |
| circular | 水平圆周（转盘、v 切线、F向） | r, omega, mass | 竖直面圆周（绳模型 ODE 变速、拉力实时缩放） |
| orbit | 天体圆轨道（地球、卫星、v/F引、周期随高度） | altitude, mass | 引力场视角（径向场箭头+等势面球壳） |
| orbitTransfer | 卫星变轨（低轨/椭圆转移/高轨、P/Q 加速、开普勒变速） | h1, h2 | 能量视角（动能/势能/总能柱，活力公式） |
| collision | 碰撞（气垫导轨、光电门、动量箭头、恢复系数） | m1, m2, v1, v2, e | 碰撞微观（半透明车身+分子晶格） |
| pendulum | 单摆（双摆等时性、θ-t 同步图） | length, angle, mass | 质点振动分离（水平投影点+位移标尺+x-t 图） |
| spring | 弹簧振子（螺旋弹簧拉伸、F=−kx、能量柱） | k, mass, amp | 分子热运动晶格 |
| wave | 机械波（37 质点、红质点平衡十字、λ 括号跟随波峰） | lambda, freq, amp | 纵波（疏密相间）+ 红质点振动图像 y-t 同步 |
| friction | 传送带（条纹带面、相对滑行痕、同步后摩擦箭头消失） | beltV, mu, mass | 摩擦微观（接触面啮合） |
| atwood | 连接体（定滑轮、绳长联动、T/mg 矢量） | m1, m2 | 隔离法受力图（半透明+方程标注） |
| damped | 阻尼共振（曲柄驱动、阻尼器、共振曲线工作点） | fDrive, f0, zeta | 能量耗散微观（阻尼液分子+热粒子） |
| circuit | 直流电路（电池组、滑变滑片随 R、双电表指针、灯泡亮度∝功率、U-I 同步图） | emf, r, R | 微观电子流（与电流反向、电源内非静电力、漂移vs场速） |
| capacitor | 电容器（极板电荷分布随充电缩放、板间 E 箭头、i-t 指数衰减同步图） | eps, area, dist, volt | 电荷搬运微观（电介质极化偶极子+电子流） |
| electricField | 电场线（数值积分 3 平面）+等势线（marching squares）+试探电荷沿场线 | mode(0异种/1同种/2匀强), Q, dist, q | 试探电荷微观（E 矢量网格+电势能柱） |
| magneticField | 带电粒子磁场圆周/螺旋（B⊗ 区域、洛伦兹力⊥v） | B, v, qm, pitch | 条形磁铁磁感线（偶极子积分+小磁针阵列） |
| compositeField | 复合场速度选择器（三场轨迹数值积分、qE/qvB 箭头、狭缝） | v0, E, B, gFactor | 电荷分离微观（正负离子反向偏转，霍尔/磁流体） |
| induction | 电磁感应（磁铁往复、螺线管、灵敏电流计指针、Φ-t/e-t 双曲线同步） | speed, turns, B | 感生电场微观（涡旋电场箭头+线圈电子） |
| acGenerator | 交流发电机（线圈旋转、法线 n、滑环电刷、灯泡亮度\|e\|、正弦图同步点+连接线） | B, area, turns, freq | 线圈电子流（每半周期反向） |
| transformer | 变压器（铁芯、原副线圈匝数比、磁通环流、U 柱对比） | n1, n2, u1, power | 磁通耦合微观 |
| opticsLens | 透镜成像（三条特殊光线、F/2F、实像光屏/虚像延长线自动切换） | f, u, h | 光子流视角 |
| interference | 双缝干涉（条纹纹理按 Δx=Lλ/d 实时生成、光程差线） | lambda, d, L | 光子逐个到达（拒绝采样落点累积成图样） |
| gas | 气体分子热运动（分子碰撞器壁模拟、速率配色、温度计/压强表） | temp, vol, n | p-V 等温线图像+工作点 |
| photoelectric | 光电效应（真空管、光子流、光电子、Ek-ν 图像、截止频率判定） | freq, intensity, work | 光子撞电子微观（金属晶格+波包+逸出） |

## Victoria 四大重点的落地方式

1. **电学双层**：electricField 微观（E 矢量网格、试探电荷 F=qE、电势能柱）↔ circuit 宏观（E/r/R 滑杆、U-I 图像截距斜率、工作点）↔ circuit 微观电子流（与电流反向、非静电力、漂移速度 vs 电场传播）；acGenerator 线圈旋转与 e-t 正弦图同相位同步（同步点+连接虚线+灯泡亮度），中性面/峰值/有效值读数齐全；capacitor/transformer 补齐充放电与磁通耦合。
2. **磁场复合场**：magneticField 圆周/螺旋（螺距随入射角）+ 条形磁铁磁感线；compositeField 三场（E↓、B⊗、可选 mg）轨迹数值积分，v₀=E/B 时严格直线（平衡条件已校核），偏离则偏转/打板，qE 与 qvB 箭头长度随参数。
3. **天体变轨/圆周/匀变速**：orbitTransfer 霍曼转移（开普勒方程求解，近地点快远地点慢）+ 能量柱证明「加速后终速更小」；circular 水平/竖直双模型；uniformAccel 纸带点距+v-t 面积+x-t/a-t。
4. **波动波长/单摆质点分离**：wave 红质点平衡十字+竖直轨迹线证明只振动不迁移，λ 括号跟随波峰，纵波疏密+振动图像互译；pendulum 投影点+位移箭头+x-t 图，质点振动与摆动分离呈现。

## 质感与化境教训对策

- **PBR 程序材质**：拉丝金属（程序粗糙度纹理）、铜/黄铜、玻璃（单面剔除防发白成实心柱）、木纹（程序年轮纹理）、橡胶、塑料；程序生成 IBL 环境图（暗蓝天+暖地平线+窗光条）给金属真实反射，零外部资产。
- **防白曝光**：曝光封顶 +0.3EV、Bloom 阈值 0.85 只给自发光轨迹起辉、标量 PBR（不用贴图金属防品红）。
- **360° 旋转**：自研轨道相机，yaw 无钳制、pitch ±80°、惯性、捏合缩放、双指平移、双击复位；不用 allowsCameraControl（其俯仰钳制是化境「旋转受阻」根源之一）。
- **标签正读**：billboard sprite（生成纹理），任意角度正对相机、永不镜像；不用 SCNText。
- **展台**：深蓝倒角厚台面+发光收边+网格（对齐立体周期表机械键盘质感）、SCNFloor 反射地面、背景渐变+中央辉光、环境光+主光阴影+冷补光+轮廓光+点光。
- **无大手**：夹具/支架/电机曲柄/场本身演出一切动作。
- **降档明说**：60fps 封顶、MSAA 2x 封顶、阴影图 1024/8 采样、单投影光；弹簧拉伸用组缩放（线径微变）；场线/等势线节点设预算（采样步长 3、网格 0.26）；气体分子上限 85、光子落点 130。效果不缩水，防发烫闪退。

## 自查与未验证项（如实）

- 本地无 Xcode，未编译。已做：括号/圆括号/方括号配平（545/4254/351 全平衡）、25 个 dispatch 与 specs/readouts 一一对应核对、类型名无冲突（全 phys/Phys 前缀）、物理公式逐项手算核对（复合场平衡、变轨活力公式、U-I 截距、Δx、Ek 等）。
- 未真机验证：SceneKit API 细节（bloom/阴影/反射地面在目标 iOS 版本的表现）、滑杆拖动重建流畅度、电场线场景节点数下的帧率、标签在小屏的可读性、深浅色下参数面板（regularMaterial 自动适配，3D 舞台恒深蓝展厅风——与化境一致，但需 Victoria 确认是否接受 3D 区不随浅色变）。
- 已知简化（非缩水、已标注）：atwood 位移用正弦往复演示（防撞地，方向与 a 符号一致）；projectile 坐标轴非等比例缩放（保证轨迹入画）；induction 电动势峰值为估算模型；circular 竖直面为轨道约束模型（绳松弛不模拟脱离，读数会提示临界状态）。
- 集成注意：文件内所有符号带 Phys/phys 前缀，与 ChemX 的 uiColor/v3 等不冲突；若 PhysLab 已有同名 PhysSceneView 需先删旧文件再拷入。
