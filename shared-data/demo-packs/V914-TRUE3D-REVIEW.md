# StudyBot v9.14 Lane F：真 3D 抽查复核 + 观察项 O1–O3 定夺修复

- 基线：`origin/main = a4a0dfa`（v9.13 合入后）；分支 `v914-true3d`；worktree `app-native-v914-true3d`
- 范围：真 3D 185 个（数 69 / 化 50 / 物 47 / 生 19，地理 16 个 2D 不动）；只读复核 + O1–O3 修复；18 道三电荷题、v8.3（`app/`）均未动
- 结论：抽查 36 个全部通过（0 新增返工）；程序化审计覆盖全部 185 个，0 真死参数、0 分支缺失；O1/O2/O3 全部定夺并修掉；另订正清单文档 1 处旧值（`phys-lorentz` 周期）
- 未做：本地无 Xcode/Android SDK，未编译；无真机，未做真机验证。新增代码的编译与真机效果留给云端编译验证与真机测试。

## 1. 抽查样本与结果（分层 36 个，0 返工）

按科 × 场景分层抽，每科、每类场景至少抽几个，含此前返工过的离子晶格、DNA 双螺旋、curve3d：

| 学科 | 抽查模型（9 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-field-composite-3d`、`phys-groove-momentum-3d`、`phys-series`、`phys-lorentz`、`phys-bfield`、`phys-lens-concave`、`phys-refraction`、`phys-freefall`、`phys-decay` | 通过 |
| 数学 | `math-sphere-cuboid-3d`、`math-sphere-tetra-3d`、`math-sphere-cylinder-cone-3d`、`math-sphere-frustum-3d`、`math-func-cos`、`math-conic-ellipse`、`math-vector-add`、`math-solid-tetra`、`math-solid-cube-section` | 通过 |
| 化学 | `chem-nacl`、`chem-kcl`、`chem-crystal`、`chem-benzene`、`chem-h2o`、`chem-zn-cuso4`、`chem-electrolysis-water`、`chem-rxn-haber-3d`、`chem-nitric-acid` | 通过 |
| 生物 | `bio-dna`、`bio-dna-replication`、`bio-cell-structure`、`bio-photosynthesis`、`bio-mitosis-3d`、`bio-meiosis`、`bio-gene-expression`、`bio-population`、`chem-protein`（bio3d） | 通过 |

逐项核对点（抽查项均在代码与数据中核实）：

- 离子晶格（`chem-nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）：画的是晶格非单个分子；`chem-crystal` 用 `t` 参数切 CsCl（配位 8）/金刚石（配位 4）；读数走 `latticeInfo(shape:)` 表，全形状覆盖。
- DNA 双螺旋（`bio-dna` / `bio-dna-replication`）：两条磷酸—脱氧核糖骨架 rails + 碱基横档，A—T/G—C 互补配对（每对转 36°，螺距 3.4 nm/10 对）；复制分支有解旋/合成/子代 DNA 阶段文案。两端均有 `dna` 与 `dna-replication` 合并分支，无跨端缺失。
- curve3d（`math-func-cos` 等 51 个）：函数分支走表达式求值器（`sampleFunction(expr:params:)` / `ExprEval.eval`，整份 `params` 传入）；渐近线、零点、极值点标注齐全；坐标架在 builder 顶部，全分支覆盖。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（185 个模型 `steps` 均非空，两端按进程同步高亮）。

## 2. 程序化审计（全部 185 个，脚本 `/tmp/v914_audit.py`，只读）

- 模型总数：batch1–7 合计 185，id 唯一；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；语文 0。
- 参数合法性：0 问题（无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label）。
- 死参数：初筛 35 个，逐项核实后 **0 真死参数**——19 个 `prog` 由两端详情页读作初始进程（Android `DemoScreen.kt:287`、iOS `DemoViews.swift:230`）；16 个 curve3d 的 `c` 由表达式求值器消费（表达式如 `a*cos(b*x)+c`，整份 `params` 传入求值器，正则 `p("c")` 扫不到属检测盲区，非真死参数）。
- 分支覆盖：初筛的形状“落到 default/else”全部核实为按设计处理——`sphere3d/frustum` 与 `solid3d/prism-hex` 是显式 `default: // frustum/prism-hex` 分支；`mol3d` 17 个由数据 `atoms/bonds` 驱动（逐项核实原子数 2–12、键数 1–12 均非空）；`electro3d/galvanic-ext` 与 `plant3d/seawater` 是 `if/else` 双形状分支；`decay/pendulum/doubleslit/collision` 是无形状开关的单形状场景；读数侧同理（`lattice3d` 走 `latticeInfo(shape:)` 表、`mol3d` 走场景级读数、`circuit3d/series` 等是 `else/default` 分支）。
- 读数公式抽查：独立复算 34 项，**33 项通过，1 项为文档旧值**（见下）：
  - 通过：串联 I=0.40 A、U₁=2.0 V、U₂=4.0 V；并联 1.80/1.20/0.60 A；欧姆 I=0.40 A、U_R=4.0 V；洛伦兹 r=0.42 cm；导线 B=20.0 μT；凹透镜 |v|=6.67 cm、m=0.33；折射 θ₂=19.47°、C=41.81°；自由落体 t=2.02 s、v=19.8 m/s；点电荷 E=72 kV/m；圆槽共速 v₀=8→2.00 m/s、v₀=4→1.00 m/s；长方体外接球 R=2.69；正四面体 R=1.22、r=0.41；圆台球心距下底 x=1.0、外接球 R=√5；单摆 T=2.01 s；双缝 Δx=1.92 mm；电容器 Q=600 μC、E=1.8 mJ；变压器 U₂=220 V；光电 E_k=1.31 eV；衰变 N(3T)=125；浮力 4.9 N。
  - 文档旧值（代码正确，清单写错）：`phys-lorentz` 周期。清单 Batch 2 表写 T=109 ns；模型默认 B=0.5 T 时 T=2πm/qB=131 ns，109 ns 是 `field3d` 的 B=0.6 T 口径（v9.12 复核已正确归属到 `phys-field-composite-3d`）。两端读数代码均按 B=0.5 计算（iOS `True3DViews.swift:4748`、Android `True3DView.kt:3964`），代码无误。本轮只改清单文档：`TRUE3D-INVENTORY.md` 该行改为 T=131 ns 并注明口径；历史报告（V94）未追改。

## 3. 观察项 O1–O3 定夺与修复

### O1：坐标系开关只见于 5 类场景 → 定夺：推广到全部 27 类场景，已修

- 现状核实：开关本身是全局的（显示控制条标题即“全模型通用”），但坐标架只在 5 类场景存在——`field3d`、`groove3d`（手工 `coords` 组）、`lattice3d`、`curve3d`、`bio3d`（`axesNode/axesDraws`）；其余 22 类场景拨开关无任何效果，属死开关，违反清单标准“每个 3D 场景加一个坐标系开关”。
- 定夺：全部推广。坐标系默认关，打开才显示，默认视图零变化；装置类场景（电路/烧杯/电解等）的坐标架只是空间参照架，用户不开即不可见，不产生混淆。
- 修复（两端各 22 处，均在 builder 顶部、`let g`/`val out` 创建后第一行，复用既有 `axesNode/axesDraws` 与 `coords`/`lbl-letter` 过滤机制）：
  - iOS `ios/StudyBot/True3DViews.swift`：`buildSphere:1031`、`buildReaction:1217`、`buildMitosis:1307`、`buildCircuit:1671`、`buildMagnet:1918`、`buildLens:2083`、`buildDrop:2394`、`buildEfield:2450`、`buildTrack:2543`、`buildPiston:2725`、`buildWave:2827`、`buildOrbit:2983`、`buildVessel:3084`、`buildDecay:3134`、`buildPendulum:3185`、`buildDoubleslit:3228`、`buildCollision:3287`、`buildSolid:3346`、`buildMol:3533`（放进 `inner`，随分子旋转/缩放，与 `lattice3d` 同口径）、`buildBeaker:3738`、`buildElectro:3876`、`buildPlant:3945`。长度：`mitosis3d`/`mol3d` 用 2.6，其余 3.4。
  - Android `android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt`：同 22 个 builder，行号 994/1080/1140/1443/1621/1758/2051/2094/2153/2260/2367/2491/2577/2629/2665/2701/2751/2802/3002/3247/3330/3370（`out += axesDraws(…)`，`kind == "coords"`）。`mol3d` 的 Android 侧无 `inner` 概念，坐标架放世界坐标（与 Android 的 `field3d`/`groove3d` 手工坐标架一致）。
- 例外说明：`decay3d` 场景内另有一套模型自带的 N–t 曲线坐标轴（模型内容，不进 `coords` 组），本次新增的开关坐标架与之并存，不冲突。

### O2：安卓“点位字母”开关除 sphere3d 外无可见效果 → 根因定位并修掉

- 根因：Android GL 层没有 3D 钉住文字，点位字母（O/O₁/M/A–H 等）在 Android 从未进过 3D 画面；`flags.letters` 全文件只在 1 处被读——`True3DView.kt:5041`（`sphere3d` 的一句静态提示“顶点字母与球心读数见下方实时读数”）；读数面板的字母内容从不存在，开关除 sphere3d 外自然无可见效果。iOS 不受影响（83 处 `labelNode(kind: .letter)` 由 `applyDisplayFlags` 按开关隐藏，真实有效）。
- 修复（Android only，沿用本仓库既定口径“字母/数值读数放下方读数面板”）：
  - 新增 `true3DLetterLines(model)`（`True3DView.kt:5101`，顶层函数）：按 27 类场景给出点位字母标注行，内容逐项核对过 iOS 同场景 `labelNode(kind: .letter)`（如 `field3d` 的 x/y/z·B、p⁺/v/F/E；`groove3d` 的 x/y/O 与滑块 M；`circuit3d` 的 N/S 交流发电机磁极；`lens3d` 的 O/物/阴极 K/阳极 A/e⁻；`electro3d` 的 H₂↑/O₂↑/H⁺/OH⁻/e⁻/盐桥 K⁺/NO₃⁻；`solid3d` 的顶点字母/S/O；`mol3d` 的元素符号；`lattice3d` 按 shape 分支给离子符号；无点位字母的场景如实写“无”）；`bio3d` 的 `lbl()` 默认即 `.letter`，字母行概括碱基配对与基因型字母。
  - 重写 `True3DReadout`（`True3DView.kt:5148`）：数值与字母各自独立开关——数值关只留数值提示行、字母关只留字母提示行（“点位字母已关闭——打开「点位字母」查看点位标注。”），打开时显示本场景字母行；`pure` 模式对读数面板的影响与 iOS 一致（不改读数，只影响场景内节点）。
  - 效果：开关在全部 27 类场景均有可见变化（字母行出现/消失）；`sphere3d` 的原提示行保留，内容现为真。

### O3：bio3d 坐标系只覆盖两分支 → 定夺：补齐到全部 18 分支，已修

- 现状核实：`buildBio` 的 18 个分支（`dna`、`dna-replication`、`gene-expression`、`genetic-code`、`blood-type`、`mendel`、`evolution`、`cell`、`photosynthesis`、`respiration`、`meiosis`、`immunity`、`hormone`、`nerve`、`ecosystem`、`energy-flow`、`population`、`phototropism`、`protein`）中，只有 `evolution` 与 `population`（两条曲线分支）内嵌 `axesNode/axesDraws(len: 2.6)`；其余 16 分支拨坐标系开关无效。
- 修复：改为 builder 顶部统一加一次（与 `curve3d` 顶部加坐标架的既有模式一致），删两处分支级调用，避免 `evolution`/`population` 出现双份坐标架：
  - iOS `True3DViews.swift:4323` 加 `g.addChildNode(axesNode(len: 2.6))`，删原 `evolution`/`population` 分支内两行；
  - Android `True3DView.kt:3673` 加 `out += axesDraws(2.6f)`，删原两分支内两行。

## 4. 标准复核（最终标准逐项）

- 默认机位正常 3D 斜视角（25° 左右）：iOS 默认机位 (5.4, 4.9, 7.2)→(0, 0.7, 0)，方位角 36.9°、俯仰角 25.0°；Android azimuth 0.6 rad≈34°、elevation 0.44 rad≈25°；圆槽口径一致。无固定俯视相机。
- 360° 自由旋转：iOS `allowsCameraControl`（旋转+缩放+平移），Android 单指旋转、双指缩放、双指拖动平移；详情页“重置视角”恢复默认机位。
- 坐标系开关：修后 27/27 类场景均有（O1+O3），默认关。
- 数字与字母标注各自独立开关：iOS 场景内 SCNText 按 `lbl-letter`/`lbl-number` 过滤；Android 数值走读数面板（`flags.numbers`），字母修后走新增字母行（`flags.letters`），两者独立。
- 纯模型一键全关：两端均有（iOS `applyDisplayFlags` 的 `pure` 分支隐藏 `lbl-*`/`coords`/`fx`；Android `pure` 只保留 `kind == "model"` 的 Draw）。
- 步骤文案同步高亮：185 个模型 `steps` 均非空；两端按进程高亮当前步骤（Android `DemoScreen.kt:390`、iOS `DemoViews.swift:206`）；`groove3d` 另有 7 阶段跳转。
- 微观粒子有身份、有轨迹、有标注：`field3d`（p⁺、v、F 矢量、Boris 轨迹）、`electro3d`（电子沿导线、盐桥离子、H₂/O₂ 体积比 2:1）、`lattice3d`（离子带电荷标注）、`bio3d`（碱基、染色体、mRNA/tRNA）抽查均符合。
- 地理 16 个保留 2D、不动：本轮 `git status` 只改 3 个文件，`demo-geo.json` 与地理场景代码均未动。

## 5. 静态校验

- 括号平衡：iOS `{}`/`()`/`[]` 改前改后均平衡，新增括号成对；Android 改前即有 ±1 的计数差（字符串/注释内的括号被朴素计数器误计，HEAD 同样存在），本轮新增括号成对（`{`/`}` +6/+6、`(`/`)` +54/+54），未引入新不平衡。
- 开关接线复核：iOS `axesNode` 调用点 25 处（22 O1 + lattice/curve/bio 各 1），Android `axesDraws` 调用点 25 处；`flags.letters` 在 Android 的引用由 3 处增至 8 处（新增字母行接线）。
- 未编译、未真机验证：本地无 Xcode/Android SDK（`which kotlinc xcodebuild swiftc` 均无）；新增代码留待云端编译验证。默认视图零变化（坐标系默认关；字母行默认开，内容为新增的 1 行读数文本，无布局结构改动）。

## 6. 改动清单与提交

- `ios/StudyBot/True3DViews.swift`：O1 22 处 + O3 1 加 2 删
- `android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt`：O1 22 处 + O3 1 加 2 删 + O2 新增 `true3DLetterLines` 与 `True3DReadout` 重写
- `shared-data/demo-packs/TRUE3D-INVENTORY.md`：`phys-lorentz` T=109 ns → 131 ns（注明 B=0.5 T 口径）
- 未改：`app/`（v8.3）、`demo-geo.json`、18 道三电荷题相关文件、其余数据文件

## 7. 遗留问题

1. 新增代码未编译：本地无 Xcode/Android SDK，云端编译验证待协调人安排；若编译报错，O1/O2/O3 的改动均集中在上述 3 个文件内，易定位。
2. 无真机验证：坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机（iPhone 17 Pro Max / 安卓）确认；默认关的坐标系不影响默认视图，风险限于开关打开后的观感。
3. Android 字母仍无 3D 钉住文字：O2 修的是读数面板接线（本仓库既定口径），与 iOS 的 SCNText 钉住效果仍有平台差异，已在代码注释与本报告中如实说明，非冒充同等效果。
4. `buildDecay` 的模型自带曲线坐标轴与新增开关坐标架并存（见 O1 例外说明），真机上若显杂乱可再议是否去掉其一。
5. 审计脚本的 `p("c")` 盲区（表达式求值器整份传参）与 `prog`（详情页读初始进程）已逐项核实，非问题；后续审计沿用同一口径即可。
