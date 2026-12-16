# 化境 ChemX iOS 整改线 D：去掉大手，实验步骤自动化演出

基线：`chemx-ios-super-integration-1216 @ 6482e324`（1.4.0）；分支：
`chemx-ios-automation-1216`（独立 worktree，未合 main、未出 IPA、未付费）。
Victoria 2026-12-16 21:26 指令：「实验逼真质感重中之重，去掉大手，
自动化另想办法：器材自演、机械臂/悬浮工具等不违和方案。」

**明说：机械臂/悬浮工具/器材自演均为替代演出，不冒充真人操作**；
播放器每步新增「演出 · 器材自演/悬浮工具/小型机械臂/悬浮点火/
全链自流转」标签明示。未真机点验，不得称已修复验收。

## 1. 大手全量清零（计数证明）

旧演出主体：`StepAnimationHand.swift`（269 行丁腈手套骨骼手：
掌/五指三节/拇指/腕/前臂/袖口）+ `HandGripKind` 9 种手势 +
编排表每步 `grip` 字段 + 35 步解说含「手」+ 1 个动作名
「形象手点燃酒精灯」。

本线处置：

- 删除 `StepAnimationHand.swift` 整文件（git rm），新增
  `StepAnimationAutomation.swift`（209 行小型机械臂/悬浮稳定环 rig）；
  pbxproj 与 `gen_pbxproj.py` 注册同步改名。
- `HandGripKind`（9 手势/五指弯曲表）→ `StepAutomationKind`
  （5 种自动化演出）；`usesHand` → `StepActionKind.automation`
  48 动作逐个映射；编排表字段 `grip` → `automation`（version 2），
  生成器 `gen_step_choreography.py` 同步并重跑生成。
- 327 步旧手势分布清零：gripTube 155 / pinchDropper 60 /
  gripRod 30 / gripBeaker 26 / switchGrip 16 / spatula 14 /
  tweezers 13 / matchGrip 13（openPalm 编排未用）→ 全部改自动化。
- 解说/动作名去手：35 步含「手」解说 +「形象手点燃酒精灯」
  全部重写（如「手持容器凑近观察」→「容器自移凑近观察位」、
  「一手压塞一手托底」→「容器自起倒转摇匀（塞子自锁）」）。
- 审计脚本新增大手残留硬检查：扫描 4 个 StepAnimation Swift +
  编排表 JSON + 生成器，禁词（StepAnimationHand / HandGripKind /
  handSegments / 各旧手势名 / 手套 / 形象手 / 手持 / 手扶 / 一手 /
  手指 / 五指 / fingerCurl）任一命中即 FAIL。实测 **0 残留**
  （禁词仅存在于审计脚本自身的禁词表）。
- 代码中仅剩 `handle` 变量名 2 处 = 铂丝木柄/药匙柄（工具柄，
  非手部演出）；DIY 台面的抽屉拉手、电极绝缘柄、「松手吸附」
  拖拽提示、`hand.tap` 图标是 UI/家具，不是实验演出，未动。

## 2. 自动化方案选型（按动作物理性质取最自然的一种）

| 方式 | 选型理由 | 主动作步 | 含次动作演出 |
| --- | --- | ---: | ---: |
| selfActing 器材自演 | 容器/棒/灯自身运动即可讲清（倾倒/振荡/搅拌/加热/观察），加操作者只会遮液面现象 | 125 | 209 |
| hoverTool 悬浮工具 | 工具本身是主角（滴管/药匙/温度计/铂丝/漏斗/坩埚钳），悬浮定位+微型稳定环，逐滴/读数看得清 | 99 | 110 |
| selfFlow 全链自流转 | 气体/蒸馏整链自流转，气流/馏分沿链呈现，操作者只会挡链路 | 57 | 64 |
| roboticArm 小型机械臂 | 确需操作者夹持/压紧/接线/合闸（接口压紧、镊子夹金属、电极插入、导线端子），小臂自右后侧伸入 | 33 | 41 |
| hoverIgniter 悬浮点火 | 悬浮火柴走规范点燃顺序，火苗在灯芯处生长 | 13 | 47 |
| **合计** | 111 实验 / 327 步 + 144 次动作 = 471 段演出全覆盖 | **327** | **471** |

具体演出：

- **器材自演**：试管/烧杯自起倾倒（入场加减速+微停顿、倾斜
  液柱成股、**源液面反倾趋水平**的重力感、回正）、玻璃棒自转
  搅拌、容器自振荡/倒转摇匀、酒精灯自燃加热（加热步不再有
  火柴道具）、水浴自降、观察容器自移并排。
- **悬浮工具**：滴管/移液管悬浮逐滴（胶头自挤压）、滴定管悬浮
  定位活塞自旋半滴、药匙悬浮取样称量自动读数、温度计/pH
  悬浮自动读数、漏斗悬浮定位滤液自流、分液活塞自旋、铂丝
  悬浮入焰、坩埚钳悬浮、谱图悬浮指示光点。稳定环为拉丝钢
  金属环+三小翼+低亮状态珠（自发光 0.25），只标示就位。
- **小型机械臂**：倒角基座盘+滚花环+双连杆+球铰关节+双钳口
  垫，拉丝钢/石墨铸铁 PBR（对齐立体周期表金属键帽质感），
  体积约旧主体 1/3，右后偏移不挡主反应器液面；钳口闭合
  渐入/释放渐开，关节弹簧插值带微停顿。
- **悬浮点火规范顺序**：点燃酒精灯步读数牌分段明示
  「查灯芯 · 酒精量 1/4～2/3」→「悬浮火柴划燃」→
  「凑近灯芯点燃」；加热步读数「外焰加热 · 熄灯用灯帽盖灭」；
  解说同步写明灯帽盖灭不用嘴吹。
- **全链自流转**：气体发生/洗气干燥/收集/尾气吸收/蒸馏整链
  自流转，现象池沿链呈现。
- 禁止项落实：无卡通手、无 emoji 图标、无 PPT 箭头闪烁；
  声音不做（无资产不伪造）。

## 3. 逼真细节与曝光配合（线 A）

- 现象池自发光下调：本体 0.35→0.16、火花/火焰 1.3→0.85，
  alpha 0.85→0.75/0.78；标注引线自发光 0.55→0.30；rig 状态珠
  0.25。气泡/沉淀/变色靠本体色与透光在容器内看清，不靠发光
  糊成白曝光；本线不新增光源、不提高任何材质亮度。
- rig 右后偏移（+0.18x/+0.10z）且自演/自流转步 rig 完全隐藏
  （471 段中 273 段零操作者），不遮容器内容。
- 落点接触阴影：柔和暗盘贴台面随演员高度缩放淡出，器材自演/
  悬浮不漂移；入场轨道加微停顿（16% 快到位→停稳→弹簧落位），
  不瞬移、不穿模通道沿用前方通道。
- 暂停/拖进度/单步/重播与参数联动（浓度/温度/电压→速率/
  气泡/显色/读数）未动，帧仍为纯函数派生。

## 4. 覆盖与 DIY 同步

- 111/111 实验、327/327 步、48/48 动作、144 次动作全部更新；
  Swift `StepActionKind.automation` 与编排表逐动作对账 48/48
  一致（脚本实测 mismatch 0），每步 automation 与动作库一致。
- DIY：111 实验 / 381 槽（diy-lab.json 实测）；DIY 宏观演出走
  同一 `ExperimentScene3DView` + `animationOutcome`（选错冒烟
  灰液后果/搭对全过程），故自动化演出自动同步，无第二套手部
  演出。DIY 台面本身无手部模型。
- 性能红线沿用既有封顶未改：60fps（`min(effectiveFPS, 60)`）、
  MSAA ≤2x、阴影 ≤1024（True3DEngine 既有）；rig 几何段数走
  预算分档（automationSegments 40/28/18），粒子池分档与发热
  降档明示沿用播放器档位说明；不缩水资产（道具/现象池不变，
  仅演出主体换型）。

## 5. 动作映射表（旧手势 → 新自动化，48 动作全量）

| 动作 | 旧手势 | 新自动化 | 主步数 |
| --- | --- | --- | ---: |
| assembleCheck 组装装置·查气密性 | gripTube | roboticArm | 3 |
| weigh 天平称量 | spatula | hoverTool | 2 |
| measureVolume 量筒量取·读数 | gripTube | selfActing | 5 |
| pourTube 试管自起倾倒 | gripTube | selfActing | 38 |
| pourBeaker 烧杯倾倒·玻璃棒引流 | gripBeaker | selfActing | 2 |
| dropperAdd 胶头滴管滴加 | pinchDropper | hoverTool | 8 |
| buretteTitrate 滴定管滴定·半滴 | pinchDropper | hoverTool | 5 |
| pipetteTransfer 移液管移取 | pinchDropper | hoverTool | 1 |
| addSolid 药匙加固体 | spatula | hoverTool | 12 |
| cutMetal 镊子取金属·小刀切取 | tweezers | roboticArm | 3 |
| stir 玻璃棒搅拌 | gripRod | selfActing | 7 |
| shake 振荡摇匀 | gripTube | selfActing | 6 |
| capInvertShake 盖塞倒转摇匀 | gripBeaker | selfActing | 2 |
| igniteLamp 酒精灯规范点燃·悬浮点火 | matchGrip | hoverIgniter | 1 |
| heatLamp 酒精灯加热 | gripTube | selfActing | 16 |
| waterBath 水浴加热 | gripTube | selfActing | 8 |
| evaporate 蒸发浓缩·结晶 | gripRod | selfActing | 4 |
| filter 过滤 | gripBeaker | hoverTool | 13 |
| distill 蒸馏·冷凝收集 | gripTube | selfFlow | 8 |
| extractionShake 萃取振荡·放气 | gripBeaker | hoverTool | 1 |
| separateLayers 分液·静置分层 | gripBeaker | hoverTool | 3 |
| gasGenerate 气体发生 | gripTube | selfFlow | 22 |
| gasWashDry 洗气·干燥 | gripTube | selfFlow | 10 |
| gasCollect 气体收集 | gripTube | selfFlow | 13 |
| tailGasAbsorb 尾气吸收 | gripTube | selfFlow | 4 |
| igniteTest 点燃检验·验满验纯 | matchGrip | hoverIgniter | 9 |
| flameColor 焰色试验 | gripRod | hoverTool | 4 |
| electrolysis 通电电解 | switchGrip | roboticArm | 13 |
| galvanicConnect 原电池接通 | switchGrip | roboticArm | 3 |
| connectWire 连接导线·盐桥 | pinchDropper | roboticArm | 2 |
| insertElectrode 插入电极·金属片 | tweezers | roboticArm | 9 |
| precipitateForm 沉淀生成 | pinchDropper | selfActing | 10 |
| precipitateDissolve 沉淀溶解 | gripTube | selfActing | 1 |
| colorObserve 变色观察·对比 | gripTube | selfActing | 6 |
| phPaper pH 试纸测定 | gripRod | hoverTool | 5 |
| phMeter pH 计测定 | gripRod | hoverTool | 2 |
| thermometerRead 温度计测温 | gripRod | hoverTool | 7 |
| lightBeam 激光丁达尔效应 | gripTube | hoverTool | 3 |
| chromatography 纸层析展开 | pinchDropper | selfActing | 3 |
| crystallizeCool 冷却结晶 | gripBeaker | selfActing | 2 |
| grind 研钵研磨 | gripRod | hoverTool | 1 |
| washRinse 洗涤·润洗 | gripBeaker | selfActing | 3 |
| dryCool 干燥器冷却 | tweezers | hoverTool | 1 |
| burnCombust 燃烧反应 | matchGrip | hoverIgniter | 3 |
| buildModel 搭建分子/晶胞模型 | pinchDropper | hoverTool | 7 |
| spectrumRead 谱图识读 | pinchDropper | hoverTool | 2 |
| calcPlot 计算·作图分析 | pinchDropper | hoverTool | 22 |
| observeCompare 观察对比 | gripTube | selfActing | 12 |

## 6. 验证（实测）与未验证项

已跑：

- `python3 scripts/gen_step_choreography.py` → 111 实验/327 步/
  动作 48/48/现象 25/方程式对应 120；`--check` → MATCH。
- `python3 scripts/audit_step_choreography.py` → **AUDIT PASS**
  （含新增大手残留 0 检查、自动化分布打印）。
- Swift↔编排表 automation 映射脚本对账 48/48、327 步 0 不一致；
  DIY 111/381 槽计数实测；四文件括号平衡 0。

未验证（如实）：

- **无 Xcode/Swift 工具链，未编译、未真机**：机械臂比例/钳口
  对位、稳定环位置、液面反倾幅度、接触阴影强度、悬浮微动
  是否违和，须 CI 编译 + iPhone 真机截图逐类校准（倾倒/滴加/
  点燃/机械臂接线/气体链各抽 1 个）后才能称可用。
- 与线 A 曝光修复的叠加效果未验（本线只降自发光、不加光源，
  合并后需同屏看容器内容是否清晰）。
- 锚点沿用上一轮估算，个别手工组装场景 rig 落点可能偏位。

## 7. 改动文件

- 新增 `StepAnimationAutomation.swift`；删除 `StepAnimationHand.swift`。
- `StepAnimationEngine.swift`（自动化枚举/映射/预算改名）、
  `StepAnimationActions.swift`（rig 接线/液面反倾/接触阴影/
  点燃顺序读数/自发光下调）、`StepAnimationPlayer.swift`
  （演出方式标签）、`SceneControllers3D.swift`（注释 3 处）。
- `Resources/step-choreography.json`（version 2 重生成）、
  `scripts/gen_step_choreography.py`、`scripts/audit_step_choreography.py`、
  `project.pbxproj`、`gen_pbxproj.py`（注册改名）。
