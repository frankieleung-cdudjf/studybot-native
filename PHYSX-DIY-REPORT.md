# 物境 PhysX · DIY 实验台与步骤动画线报告（2026-12-17）

分支 `physx-diy-1217`（基线 acb7fbfd），只写 4 个文件，未合 main：
- `phys-app/shared/phys-diy.json`
- `phys-app/shared/phys-steps.json`
- `phys-app/ios/PhysLab/PhysDiy.swift`
- `PHYSX-DIY-REPORT.md`（本文件）

## 计数（脚本校验通过）

| 指标 | 要求 | 实际 |
|---|---|---|
| DIY 大类 | ≥8 | 8（力学测量/牛顿定律/动量能量/电学电路/电磁复合场/光学/热学/波动振动） |
| 覆盖实验 | ≥60 | **69**（测量8/牛顿8/动量8/电路10/电磁10/光学8/热学8/波动9） |
| 实验槽位 | ≥240 | **290**（普通实验 4 槽位，重点实验 6 槽位） |
| 选项 | ≥800 | **1160**（每槽位 1 正确 + 3 错误，正确项位置按实验哈希轮转，不固定首位） |
| 条件滑杆 | 每实验联动读数 | **145**（普通 2 个，重点 3 个；公式族 linear/inverse/invSquare/sqrt/square/sinDeg/cosHalfDeg/tanDeg/cosSquare/rational/expRise/expDecay/resonance，生成端逐滑杆在 min/default/max 三点求值断言有限） |
| 点揭晓问题 | 每实验有 | **144**（普通 2 个，重点 3 个） |
| 步骤编排实验 | ≥60 | **69**，共 **367 步**，每实验 4–8 步 |
| 动作枚举 | clampLift/pour/ignite/connect/measure/adjust/read 等 | 10 种：assemble69 / adjust77 / measure64 / read69 / ignite28 / release21 / connect20 / clampLift15 / pour3 / weigh1；每步含 title/action/description/cameraHint/automation/duration/narration |

校验断言：每槽位恰 1 个正确项；每个错误选项都有具体后果（consequence）+ 纠错提示
（correctionHint，点「看纠错提示」才显示）+ 后果演出类型（effect：
smoke/spark/shortCircuit/readingAnomaly/noMotion/overflow/splash/blur/dimLight/
heatGlow/tilt/shake）；实验 id 无重复；步骤每实验 4–8 步。

## 重点补充（按架构 physx-detailed-architecture.md 四大专区）

7 个 featured 重点实验（6 槽位 + 3 滑杆 + 3 揭晓，首页「重点实验」横滑专区置顶）：
1. **电路交直流**：`circ-acdc-build` 交直流电路搭建台（直流侧/交流侧电源、电表选择、
   同阻值发热对比有效值、桥式整流、并联电容滤波；滑杆 Um→有效值、f→周期、
   直流电压→发热功率；微观双屏电子漂移 vs 往复振荡）、
   `circ-ac-generator` 交流发电机与正弦电动势（中性面、Em=NBSω、滑环引出）。
2. **复合场**：`em-velocity-selector` 速度选择器（正交场、v=E/B 与电荷无关、
   快慢偏转、质谱仪连接）、`em-composite-three` 三场叠加·电磁流量计与磁流体
   （U=Bdv、磁流体发电、带电液滴三场平衡/等效重力）。
3. **单摆测 g**：`wave-pendulum-g`（摆长测到球心、悬点固定、摆角<5°、
   最低点累积计时 30–50 次、T²-L 图斜率求 g；滑杆 L→T、L→T²、次数→误差）。
4. **波长测量**：`opt-doubleslit` 双缝干涉测光波长（光路顺序、测 n 条总宽除以 n−1、
   λ=dΔx/L；滑杆 L/d/λ 三量联动条纹间距）、
   `wave-wavelength-measure` 机械波波长与波速测量（波形图/振动图互译、
   v=λf 三量联动、多解讨论、质点不随波迁移）。

## PhysDiy.swift（自包含 SwiftUI + SceneKit，1272 行）

- 接口 `struct PhysDiyView: View`，读 Bundle Resources `phys-diy.json`，
  缺失/损坏时内置兜底（交直流重点实验一台），不崩；`phys-steps.json` 可选读取，
  缺失不显示步骤播放器。集成线需把两个 JSON 放入 App Resources 并把本文件加入 target。
- 首页：计数总览、外观三档（跟随系统/浅色/深色，@AppStorage 持久化，不锁暗）、
  重点实验横滑专区、8 大类筛选 chips、实验卡片列表（槽位/滑杆/揭晓数标注）。
- 台面页：SceneKit 深蓝台面（发光网格、定向光+环境光、槽位器材块：
  空=半透明、正确=青绿发光、选错=红色倾斜抖动 + 粒子后果——冒烟灰烟/
  短路橙黄火花/读数异常青色闪烁/溢出蓝色水花），相机可旋转缩放。
- 选器材：器材卡点选吸附（弹簧动画）或上拖吸附落位；选错弹后果横幅
  （具体后果文字 + 抖动动画）+ 纠错提示按需展开；选对显示原理说明；
  触觉：吸附 rigid、选错 error、全对 success。
- 调条件：滑杆实时联动读数（公式文本 + 读数 numericText 过渡 + 关系注记），
  如斜面倾角→加速度、电压→电流、摆长→周期、Um→有效值。
- 宏观台面 ↔ 微观/场视角切换：SceneKit 台面器材半透明 + 漂浮粒子层，
  下方实体卡（身份标签/角色/轨迹/注记，带颜色点）。
- 步骤动画播放器：上一步/下一步/自动播放（2.6s/步），显示动作枚举、
  镜头提示、自动化叙事（机械臂夹具/悬浮工具/器材自演，无手）。
- 点揭晓：问题卡点开才显示答案。
- 进度条：正确槽位计数，全对成功横幅。

## 缺口与未验证（如实标注）

1. **未编译、未真机验证**：本机无 swiftc/xcodebuild，PhysDiy.swift 未经编译；
   已按保守 API 编写（onChange 单参数、contentTransition 需 iOS 16+），
   集成线首次编译可能需小修，截图闸门（深浅两档、大字体）未过。
2. **台面器材是抽象建模**（底座+球腔+颈的通用器材块按状态变色），不是逐实验
   真实装置建模（电路板、单摆、双缝等专属 3D 模型待模型线/集成线补）；
   后果演出为粒子+抖动+横幅，未做逐实验专属动画（如纸带点迹异常特写）。
3. 步骤动画目前是**编排数据 + 文字播放器**（动作/镜头/自动化叙事齐全），
   3D 场景内按 action 驱动夹具升降/倾倒/点火的逐帧演出待集成线接
   SceneKit 动画系统（actionLibrary 已给出 duration/automation/cameraHint）。
4. 部分滑杆读数为教学近似（formulaText/note 已注明「近似演示」处），
   如小灯泡 I∝√U、共振曲线归一峰值 10；精确物理模型待模型线校准。
5. 未做：DIY 进度持久化/收藏、与题库例题联动、安卓版（先 IPA 按令）。
