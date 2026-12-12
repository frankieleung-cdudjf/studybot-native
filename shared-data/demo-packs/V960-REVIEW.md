# StudyBot v9.60 Lane F：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：先 `git fetch origin`，`origin/main = 4a2b59a`（与任务给定一致）。
  分支 `v960-review` 基于 `origin/main` 新建（独立 worktree
  `app-native-v960-review`）。
- 范围：本报告 + 1 处真问题修复（`math-conic-section` 截面判定容差，
  iOS/Android 两端共 4 处，见 §1 返工项）；数据内容未改；三电荷题、
  v8.3 文件（`app/`）未动；未发 IPA/APK 中间包、未付费、未动账单、
  未用真实 Key。
- 结论：分层抽查 **32 个，31 个直接通过，1 个发现真问题并已修复
  （修复后 32/32 通过，返工 1 个模型）**；公式独立复算覆盖全部
  32 个样本，全部吻合；O1–O3 回归全部通过；程序化审计覆盖全部
  185 个真 3D + 16 个地理 2D，除上述 1 处外 0 真问题（观察项见 §7）；
  向量禁词 0 命中；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条五段式 / 2D 图 16 个）
  逐项核验在位。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有
  “通过”均为代码与数据静态核对结论，不是真机效果结论。

## 0. 队列顺延（承 V959-REVIEW 预告起点）

V959 报告已入仓（`shared-data/demo-packs/V959-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-ac` 起 8 个、数学
`math-vector-angle` 起 8 个、化学 `chem-mg-hcl` 起 6 个、生物
`bio-gene-expression` 起 4 个（batch 顺序、队尾回卷队首），必查 6 项
（氢键 `chem-hbond`、NaCl 晶格 `chem-nacl`、DNA `bio-dna`、光合作用
`bio-photosynthesis`、神经调节 `bio-nerve`、有丝分裂
`bio-mitosis-3d`）强制入选且不占队列名额，合计 32 个。
185 个已全部逐项深抽过一遍，样本池已枯竭，本轮 32 个均为复抽，
在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，返工 1 个）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-ac`、`phys-power`、`phys-efield-lines`、`phys-centripetal`、`phys-kepler`、`phys-satellite`、`phys-reflection`、`phys-total-reflection` | 通过 |
| 数学 | `math-vector-angle`、`math-vector-collinear`、`math-chart-scatter`、`math-chart-regression`、`math-chart-arith-sum`、`math-chart-median`、`math-conic-section`、`math-sphere-cuboid-3d` | 7 通过；`math-conic-section` 返工后通过（见下） |
| 化学 | `chem-mg-hcl`、`chem-neutralization`、`chem-photosynthesis`、`chem-respiration`、`chem-salt-hydrolysis`、`chem-esterification` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-gene-expression`、`bio-genetic-code`、`bio-blood-type`、`bio-mendel` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**返工项（真问题，已修复）**：`math-conic-section` 截面类型判定容差
过宽。参数 θ、α 步进均为 5°，iOS builder 原以
`abs(theta - alpha) < 0.09`（弧度，≈5.2°）判抛物线，于是
θ = α − 5°（如 θ=25°、α=30°）时场景钉字显示“抛物线”，而同机
读数面板（容差 <5° 严格小于）显示“双曲线”，且与 steps 文案
“θ<α 得双曲线、θ=α 得抛物线”矛盾。修复：两端 4 处判定容差统一
收至 0.01（iOS builder 弧度、iOS/Android 读数与 Android 字母行
角度），抛物线只在 θ=α 时判定；α ∈ {20,25,30,35,40}° 全网格
复算 θ=α−5°→双曲线、θ=α→抛物线、θ=α+5°→椭圆、θ=90°→圆，
与文案一致。改动文件：`ios/StudyBot/True3DViews.swift`（2 处）、
`android/.../True3DView.kt`（2 处，含 1 处注释口径同步）。

**下一轮队列顺延起点**：物理 `phys-photoelectric` 起，数学
`math-sphere-tetra-3d` 起，化学 `chem-benzene-nitration` 起（顺延
途中 `chem-hbond`/`chem-nacl` 为必查项、不占队列名额），生物
`bio-evolution` 起（顺延途中 `bio-photosynthesis`/`bio-nerve` 为
必查项、不占队列名额）；其余名额按 batch 顺序顺延补齐（队尾回卷
队首），必查 6 项每轮强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-hbond`（`mol3d` 通用渲染，
  两端直接读 `atoms`/`bonds`，shape 字面量不作分支）、无 shape
  键的单形状场景（`bio-mitosis-3d`）。
- 显示控制（全场景共用，两端一致）：默认机位斜视角（iOS 方位角
  36.9°、俯仰角 25.0°，`True3DViews.swift:813-822`；Android
  方位 0.6 rad、俯仰 0.44 rad，`True3DView.kt:747-748`），
  360° 自由旋转；坐标系开关默认关、点位字母与数值标注各自独立
  开关、纯模型一键全关（iOS `True3DViews.swift:735-778`、
  Android `True3DView.kt:599-607,4985-5000`），步骤文案随进程
  同步高亮（steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，
  0 缺失；默认值均在 [min, max] 内且在步进网格上（全库唯一离
  网格例外 `phys-ideal-gas` 本轮不在样本内，见 §7 观察项 1）。
- 文案：32 个样本 `steps` 均为 4 条，`formula`/`desc`/`point`/`q`
  均非空；必查项文案与课本一致——氢键 O—H…O（`chem-hbond`，
  氢键在 `bonds` 中 type 0 表示虚线，属设计；原子坐标复算
  O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，与 note
  一致）；NaCl 配位数 6、晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；
  DNA 反向平行、A—T 2 个氢键 / G—C 3 个氢键、螺距 3.4 nm /
  10 对碱基、直径 2 nm；光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂
  （光反应供 ATP 与 NADPH）；神经静息电位约 −70 mV（外正内负）、
  动作电位峰值约 +30 mV、电信号 → 化学信号 → 电信号；有丝分裂
  默认 phase=2（中期）46 条染色体。微观粒子身份/轨迹/标注：
  神经 Na⁺ 内流/K⁺ 外流、晶格离子球带电荷标注、分子原子球带
  元素符号标注，两端读数与文案一致。

## 2. 公式独立复算（默认参数，32 个样本逐项，全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-ac`/`phys-power` | f=50 Hz、E_m=220 V；U=12 V、R=10 Ω | ω=2πf≈314 rad/s、T=0.02 s、有效值 220/√2≈155.6 V；I=U/R=1.2 A、P=U²/R=14.4 W | 同式（`acEff`、`power`） |
| P2 | `phys-efield-lines`/`phys-centripetal` | Q=2 μC、r=0.5 m；m=1 kg、r=1 m、ω=3 rad/s | E=kQ/r²=7.2×10⁴ V/m=72 kV/m；F=mω²r=9 N、v=ωr=3 m/s | 同式（`pointE`、`centripetal`） |
| P3 | `phys-kepler`/`phys-satellite` | a=2 AU、e=0.5；h=400 km | T=√a³≈2.83 年，c=ae=1 AU，近日/远日距 1/3 AU；v=√(GM/(R+h))≈7.67 km/s（< 第一宇宙速度 7.9 km/s），周期 ≈92.4 min | 同式（`keplerPeriod`、`satelliteV`，GM=3.986×10¹⁴、R=6371 km） |
| P4 | `phys-reflection`/`phys-total-reflection` | θ=45°；n=1.5、θ=50° | 反射角 = 入射角 = 45°，物像镜面对称；临界角 C=arcsin(1/1.5)≈41.8°，θ=50° ≥ C，全反射 | 同式（`refraction`） |
| M1 | `math-vector-angle`/`math-vector-collinear` | a=(3,1)、b=(1,3)；a=(2,1)、λ=2 | a·b=6、\|a\|=\|b\|=√10、cosθ=0.6、θ≈53.1°，只用点积；b=λa=(4,2)，x₁y₂−x₂y₁=2×2−4×1=0 共线 | 同式 |
| M2 | `math-chart-scatter`/`math-chart-regression` | r=0.8、n=20；b̂=0.8、â=0 | r∈[−1,1]、r²=0.64 正相关；ŷ=0.8x，过样本中心点 (x̄,ȳ) | 同式 |
| M3 | `math-chart-arith-sum`/`math-chart-median` | a₁=1、d=1、n=5；w=1、n=5 组 | aₙ=5、Sₙ=5×(1+5)/2=15=na₁+n(n−1)d/2；示意频率 0.1/0.2/0.4/0.2/0.1 和为 1，中位数在第 3 组内插 (2+0.2/0.4)×1=2.50，众数组中值同为 2.5 | 同式（builder 与读数同分布） |
| M4 | `math-conic-section`/`math-sphere-cuboid-3d` | θ=60°、α=30°；a=3、b=2、c=4 | θ>α 且 θ≠90° 得椭圆（边界网格复算见 §1 返工项）；外接球 R=½√(9+4+16)=√29/2≈2.69，a≠b≠c 无内切球，球心为体对角线中点 | 同式（`cuboidSphere`；截面判定已修复） |
| C1 | `chem-mg-hcl`/`chem-neutralization` | c=1、prog=50；c=0.5、prog=50 | Mg+2H⁺=Mg²⁺+H₂↑ 电荷 +2=+2、原子配平；HCl+NaOH=NaCl+H₂O 配平，酚酞酸性无色、碱性变红，终点浅红 30 s 不褪 | 同式 |
| C2 | `chem-photosynthesis`/`chem-respiration` | c=2、prog=50（两模型同） | 光合式两边 C6/H12/O18 配平；呼吸式 C₆H₁₂O₆+6O₂=6CO₂+6H₂O 两边 C6/H12/O18 配平，互为逆过程 | 同式 |
| C3 | `chem-salt-hydrolysis`/`chem-esterification` | c=0.5、prog=50；体积比 2、prog=50 | CH₃COO⁻+H₂O⇌CH₃COOH+OH⁻ 电荷 −1=−1、原子配平，pH>7；CH₃COOH+C₂H₅OH⇌CH₃COOC₂H₅+H₂O 两边 C4/H10/O3 配平，浓硫酸催化吸水、饱和 Na₂CO₃ 吸收 | 同式 |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-gene-expression`/`bio-genetic-code` | phase=0；codon=0（AUG） | DNA→mRNA→蛋白质，转录在核、翻译在核糖体；密码子 4³=64 种、决定 20 种氨基酸，AUG 起始（甲硫氨酸）、UAA/UAG/UGA 终止，UUU 苯丙氨酸、GCU 丙氨酸 | 同式 |
| B2 | `bio-blood-type`/`bio-mendel` | 父 IAi × 母 ii；phase=0 | 子代 IAi : ii = 1:1，即 A 型 : O 型 = 1:1；F₁ Dd 自交 F₂ 高:矮=3:1、DD:Dd:dd=1:2:1 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式配平同 C2，光反应（类囊体）供 ATP 与 NADPH、暗反应在基质 | 同式 |
| B4 | `bio-nerve`/`bio-mitosis-3d` | t=5、phase=0；phase=2、prog=50 | 电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期着丝粒分裂暂为 92 条、末期子细胞各 46 条，DNA 2C→4C→2C | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处
  调用，含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、
  `groove3d`，成组 `name == "coords"` / `kind == "coords"`），
  合计 27/27 场景均受坐标系开关控制，默认关（iOS
  `True3DViews.swift:740` `coords = false`、Android
  `True3DView.kt:603` `coords: Boolean = false`，两端一致）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点
  隐藏逻辑在位（`True3DViews.swift:905`）；Android
  `true3DLetterLines(model, params)` 在位（`True3DView.kt:5151`
  起），读数面板按 `flags.letters` 显示/隐藏（`:5223-5227`），
  与数值开关相互独立。两端开关按钮文案一致（“点位字母：开/关”）。
  本轮截面修复同步了 Android 字母行中的截面判定口径（§1）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系
  （iOS `True3DViews.swift:4337` 定义、`:4340` 调用；Android
  `True3DView.kt:3691` 定义、`:3694` 调用），其后 18 个 shape
  分支（`dna`/`dna-replication` 合并为 1 分支，其余 17 个各
  1 分支）两端逐一对应，19 个 bio3d 模型 shape 字面量两端全部
  在位（含化学 `chem-protein`）。

## 4. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本口径与历轮一致（本轮以标准输入运行，未入仓）：

- 计数：batch1–7 = 13/10/35/31/28/50/18，合计 185；分科
  math 69 / chem 50 / physics 47 / bio 19；地理 2D 16
  （subject 全为 geo）。id 全库唯一 201，0 重复。
- 结构：185 个真 3D 均为 13 键（`id/kind/subject/grade/name/kw/
  desc/formula/point/q/params/data/engine`），`engine=scenekit`
  185/185；16 个地理 2D 为 12 键（无 `engine`，属 2D 设计）；
  全部字段 0 缺失/空。
- steps：真 3D 分布 183×4、1×5（`phys-em-induction`）、1×7
  （`phys-groove-momentum-3d`）；地理 16×6，phases 16×5。
  formula 0 空。
- 参数：真 3D + 地理共 455 个参数，键集均为
  `{k,label,min,max,step,def}`，同模型内 k 0 重复，默认值全部
  在 [min, max] 内；步进网格仅 1 处例外（`phys-ideal-gas` 的
  V 默认 22.4、step 1，见 §7 观察项 1）。
- 场景：27 个真 3D 场景（curve3d 51、bio3d 19、mol3d 17、
  solid3d 15、beaker3d 13 等）；地理 16 个均为 diagram 2D。
  无 shape 键 11 个，均为单形状场景设计。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级
  ∈ {1,2,3}，唯一例外 `chem-hbond` 氢键 type 0（虚线，
  设计如此）。
- 函数：19 个 `expr` 模型，定义域/渐近线模型在样本点出现预期
  无定义，与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 499 个文件，其中 449 个数据
  文件与 Android `assets/` 逐文件 md5 一致、448 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 50/51 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`、papers-index `094fefc4`、
  papers-structured/index `c0a29ac3`、mock index `b34441d9`、
  review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1468 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告入仓前实测；本报告自身为文档类增量）；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告
自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 827 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文及 mock README/PENDING 历史日志 |
| 2 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词，非语文题（与 V959 逐行相同） |
| 3 模拟卷 index.json | 111 | 37×3 镜像，批次日志“语文零新增”等（与 V959 相同） |
| 4 模拟卷数据文件 | 420 | answerNote 等注记及英语卷 chinese 一词，×3 镜像 |
| 5 OCR 依赖与测试 | 29 | ML Kit 中文 OCR + 拍照解题测试注释/函数名（与 V959 逐行相同） |
| **合计** | **1468** | |

与 V959 报告对账：1394 → 1468，增量全部来自模拟卷扩库
（212 套 → 226 套）的批次日志与数据注记（×3 镜像）及 V959
报告正文入仓；英语真题、模拟卷 index、OCR/测试三类与 V959
逐行相同，0 新增 live 内容。

**live 残留 0**：三镜像各 449 个数据 JSON 递归扫描
`"subject":"语文"` 命中 0；papers-index 634 条分科为物理 315 /
数学 92 / 化学 86 / 生物 81 / 英语 60，语文 0；真题结构化
210 套 / 4234 题（物理 142 / 数学 20 / 化学 20 / 英语 16 /
生物 12）、模拟卷 226 套（数学 55 / 生物 53 / 化学 47 /
英语 36 / 物理 35，结构化 219 套 / 5224 题）分科均无语文；
review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1260 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 922 | 各轮 REVIEW / REPORT 正文（含地理删除报告）及 mock README/PENDING 历史日志 |
| 2 模拟卷 index.json | 219 | 73×3 镜像：批次日志、excluded/gaps 中的地理条目说明（与 V959 相同） |
| 3 真题/模拟数据内容 | 96 | 真题 24（与 V959 相同）+ 模拟 72，生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”）及注记，非地理题 |
| 4 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 5 代码/测试 | 17 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 |
| **合计** | **1260** | |

与 V959 报告对账：1207 → 1260，增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V959 报告正文入仓；真题
内容、模拟卷 index、保留项、代码四类与 V959 逐行相同，
0 新增 live 内容。

### 6a. 保留项逐项核验——全部在位（本 worktree 实测）

- 地理菜单 64 模块：`review-catalog.json` 中 id 801–864，
  subject=geo，按册计数必修第一册 18 / 必修第二册 13 /
  选择性必修第一册 18 / 选择性必修第二册 9 / 选择性必修
  第三册 6，合计 64；全库模块 463（物理 150 / 数学 91 /
  生物 88 / 化学 70 / 地理 64）。
- 地理考点 309 条：64 模块 points 合计 309；
  `review-lessons.json` 中 801–864 前缀键 309 条（全库
  2503 条），五段式核心四件（conclusion / steps / example /
  pitfall）309/309 齐全，figureSvg 309/309 齐全。
- 地理 2D 图 16 个：`demo-geo.json` 16 条
  （geo-atmos-circulation、geo-water-cycle、geo-monsoon、
  geo-plate、geo-rock-cycle、geo-ocean-current、
  geo-pressure-wind、geo-front-cyclone、geo-river-landform、
  geo-seawater、geo-soil、geo-population、geo-rotation、
  geo-revolution、geo-daylength、geo-climate），steps 均为
  6 条、phases 均为 5 个；其中 12 个带 svg，4 个 globe 场景
  （rotation/revolution/daylength/climate）svg 为空，靠场景
  渲染（见 §7 观察项 2）。三镜像 md5 一致（`d5e0d32a`，
  见 §4）。
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射
  （`DemoScreen.kt:243`、`HomeScreen.kt:429`）；iOS 科目顺序
  含地理（`Stores.swift:26`）。未知学科回落测试以“地理”作
  回落用例，属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

三镜像各 449 个数据 JSON 递归扫描 `"subject":"地理"` 命中 0；
papers-index 634 条无地理；真题结构化 210 套 / 4234 题、
模拟卷 226 套 / 结构化 219 套 / 5224 题均无地理；
question-manifest 科目为物理/数学等，无地理；demo-packs 中
地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. 观察项（均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续，本轮不在样本内）：全库
   455 个参数中仅 `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）
   不在 step=1 的网格上；滑杆拖动后无法回到 22.4。属既有
   设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation /
   geo-revolution / geo-daylength / geo-climate 的 `data.svg`
   为空字符串，靠 globe 场景渲染；若 svg 是无场景时的兜底图，
   这 4 个无兜底。无真机无法确认实际呈现，不声称有问题，
   记录备查。
3. **单形状/else 分支 shape 键冗余或缺失**：`chem-hbond` 的
   `data.shape` 两端不按 shape 字面量分支（`mol3d` 通用渲染
   读 atoms/bonds），`bio-mitosis-3d` 无 shape 键；同属设计
   例外，记录备查，不算返工。
4. **`phys-efield-lines` 等势面文案**（本轮样本内，与 V959
   `phys-efield` 同类）：desc/steps 写“等势面是以电荷为圆心
   的同心圆”，读数 −Q 分支同；真 3D 语境下点电荷等势面应为
   同心球面（平面截面才是同心圆）。结论本身（E=kQ/r²、径向
   辐射/收敛）无误，建议文案线改“同心球面（截面为同心圆）”；
   另 Q 滑杆可取 0，读数按 Q≥0 显示“+Q 电场线向外辐射”
   （此时 E=0、无电场线），建议一并处理。本轮只报告、
   不改数据。
5. **`chem-salt-hydrolysis` steps 末句**（本轮样本内）：
   “越弱越水解；水解程度很小，以电离为主的盐不水解”后半句
   表述含混，易被理解为电离占优的盐不水解；建议文案线改为
   “强酸强碱盐不水解”一类明确表述。本轮只报告、不改数据。

## 8. 分支

- 分支 `v960-review`，基线 `origin/main = 4a2b59a`，改动文件
  3 个：本报告（`shared-data/demo-packs/V960-REVIEW.md`）+
  截面判定修复（`ios/StudyBot/True3DViews.swift`、
  `android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt`），
  push 该分支，不合入 main。报告入仓保住下一轮队列起点记录
  （见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
