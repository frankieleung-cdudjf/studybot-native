# StudyBot v9.52 Lane D：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = c1df6ad`（与任务给定一致）。分支 `v952-review` 基于
  `origin/main` 新建（独立 worktree `app-native-v952-review`，本地旧检出
  `app-native/` 停在 2cc9540，未用作准据）。
- 范围：只写本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3 文件未动；
  未发 IPA/APK、未付费、未动账单、未用真实 Key。
- 结论：分层抽查 **32 个全部通过（0 新增模型返工）**；公式独立复算 20 项全部吻合；
  O1–O3 回归全部通过；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题
  （观察项 5 条见 §8）；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条 / 2D 图 16 个）逐项核验在位；
  PENDING 对账闭合（真题 210 套 / 4234 题、待 1 套、目标 211 套；
  模拟卷 139 套 / 结构化 132 套 / 2814 题，与任务基线口径一致）。
  最后一套真题（2024 浙江生物 6 月卷）按用户 2026-12-12 指示忽略留 gaps，
  未入库、不编造。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有“通过”均为
  代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，全部复抽，0 返工）

四科样本池均已枯竭（185 个已全部逐项深抽过一遍），本轮 32 个**全部为复抽并在此
明示**，不声称是新样本。取样按单一复抽队列顺延：以 V951 报告预告的顺延起点为
各科队首（物理 `phys-pendulum` 起、数学 `math-chart-median` 起、
化学 `chem-mg-hcl` 起、生物 `bio-dna-replication` 起），其余名额按 batch 顺序
顺延补齐（队尾回卷队首），必查返工项（氢键、NaCl 离子晶格、DNA、光合作用、
神经脉冲、有丝分裂）强制入选：化学队列前 6 个加必查 2 项恰好 8 个；
生物队列取前 4 个非必查项（`bio-dna-replication`/`bio-phototropism`/
`bio-gene-expression`/`bio-genetic-code`，顺延途中遇到的必查项
`bio-mitosis-3d`/`bio-dna` 以必查身份入选、不占队列名额）加必查 4 项恰好 8 个。

| 学科 | 抽查模型（8 个/科，全部复抽） | 结果 |
|---|---|---|
| 物理 | `phys-pendulum`、`phys-doubleslit`、`phys-collision`、`phys-field-composite-3d`、`phys-groove-momentum-3d`、`phys-series`、`phys-parallel`、`phys-ohm` | 通过 |
| 数学 | `math-chart-median`、`math-conic-section`、`math-sphere-cuboid-3d`、`math-sphere-tetra-3d`、`math-sphere-cylinder-cone-3d`、`math-sphere-frustum-3d`、`math-solid-cone`、`math-solid-cylinder` | 通过 |
| 化学 | `chem-mg-hcl`、`chem-neutralization`、`chem-photosynthesis`、`chem-respiration`、`chem-salt-hydrolysis`、`chem-esterification` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-dna-replication`、`bio-phototropism`、`bio-gene-expression`、`bio-genetic-code` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

下一轮队列顺延起点：物理 `phys-em-induction` 起（其后按 batch 顺序顺延），
数学 `math-solid-sphere` 起，化学 `chem-benzene-nitration` 起
（必查项仍每轮强制入选），生物 `bio-blood-type` 起
（其后 `bio-mendel`，必查项仍每轮强制入选、不占队列名额）。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android `True3DView.kt` 两端
  均有分发分支；形状字面量两端均在位，设计例外与历轮口径一致——
  单模型场景按 scene 分发、shape 字面量不作分支
  （`phys-pendulum`/`phys-doubleslit` 两端均无 shape 字面量、
  `phys-collision` iOS 无、Android 有）、`chem-hbond`（`mol3d` 通用渲染，
  两端直接读 `atoms`/`bonds`，不按 shape 分支）、无 shape 键的单形状场景
  （`phys-field-composite-3d`、`phys-groove-momentum-3d`、`bio-mitosis-3d`）。
- 显示控制（全场景共用，两端一致）：默认机位俯仰角 25.0° 斜视角
  （方位角 36.9°，iOS `True3DViews.swift:814`；Android 方位 0.6 rad、
  俯仰 0.44 rad），360° 自由旋转；坐标系开关默认关、点位字母与数值标注
  各自独立开关、纯模型一键全关（iOS `True3DViews.swift:735-778`、
  Android `True3DView.kt:599,4991` 起），步骤文案随进程同步高亮
  （steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，0 缺失；
  默认值均在 [min, max] 内且在步进网格上（全库唯一离网格例外
  `phys-ideal-gas` 本轮不在样本内，见 §8 观察项 1）。
- 文案：32 个样本 `steps` 除 `phys-groove-momentum-3d` 为 7 条（七阶段
  全过程）外均为 4 条，`formula`/`desc`/`point`/`q` 均非空；
  必查项文案与课本一致——氢键 O—H…O（`chem-hbond`，氢键在 `bonds` 中
  type 0 表示虚线，属设计；原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、
  O—H=0.96 Å、键角 104.5°，与 note 一致）；NaCl 配位数 6、
  晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；DNA 反向平行、A—T 2 个氢键 /
  G—C 3 个氢键、螺距 3.4 nm / 10 对碱基、直径 2 nm；
  光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂（光反应供 ATP 与 NADPH）；
  神经静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV、
  电信号 → 化学信号 → 电信号；有丝分裂默认 phase=2（中期）46 条染色体。
  微观粒子身份/轨迹/标注：神经 Na⁺ 内流/K⁺ 外流、晶格离子球带电荷标注、
  分子原子球带元素符号标注、复合场质子 p⁺/v/F/E 标注，两端读数与文案一致。

## 2. 公式独立复算（默认参数，20 项全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-pendulum`/`phys-doubleslit` | l=1 m、θ=5°；λ=600 nm、d=0.25 mm、l=0.8 m | T=2π√(l/g)≈2.01 s（g=9.8）；Δx=lλ/d=0.8×600×10⁻⁹/0.25×10⁻³=1.92 mm | 同式 |
| P2 | `phys-collision` | m₁=m₂=2 kg、v₁=4 m/s、mode=0 | 弹性等质量交换速度（v₁′=0、v₂′=4）；完全非弹性共速 V=2 m/s，动能损失 16−8=8 J | 同式 |
| P3 | `phys-field-composite-3d`/`phys-groove-momentum-3d` | v=4×10⁵ m/s、B=0.6 T；m=1、M=3、R=1、v₀=8 | 质子 r=mv/qB≈0.70 cm、T=2πm/qB≈109 ns；h_max=v₀²/2g·M/(m+M)=2.4 m>R 故飞出弧口，水平共速 V₁=mv₀/(m+M)=2.00 m/s（v₀=4 时共速 1.00 m/s） | 同式，与 readout 校验锚点一致 |
| P4 | `phys-series`/`phys-parallel` | U=6 V、R₁=5 Ω、R₂=10 Ω | 串联 I=6/15=0.4 A、U₁=2 V、U₂=4 V；并联 R=10/3 Ω、I₁=1.2 A、I₂=0.6 A、I=1.8 A | 同式 |
| P5 | `phys-ohm` | U=6 V、R=10 Ω、Rh=5 Ω | I=U/(R+Rh)=0.4 A，定值电阻两端电压 4 V | 同式 |
| M1 | `math-chart-median` | w=1、n=5 | 中位数为累计频率 0.5 的面积平分点，左右面积各 0.5；众数为最高矩形组中值 | 同式 |
| M2 | `math-conic-section` | θ=60°、α=30° | θ>α 且 θ≠90° 得椭圆；θ=90° 圆、θ=α 抛物线、θ<α 双曲线 | 同式 |
| M3 | `math-sphere-cuboid-3d` | a=3、b=2、c=4 | R=½√(9+4+16)=√29/2≈2.69，球心为体对角线中点；a≠b≠c 无内切球 | 同式 |
| M4 | `math-sphere-tetra-3d`/`math-sphere-cylinder-cone-3d` | a=2；r=1、h=3 | 正四面体 R=√6/2≈1.22、r=√6/6≈0.41、R:r=3:1、h=2√(2/3)≈1.63；圆柱外接 R=√(1+2.25)≈1.80（h≠2r 无内切球），圆锥外接 R=(1+9)/6≈1.67、内切 r=3/(1+√10)≈0.72 | 同式 |
| M5 | `math-sphere-frustum-3d`/`math-solid-cone`/`math-solid-cylinder` | R=2、r=1、h=3；r=2、h=4 | 圆台球心距下底 x=(1−4+9)/6=1、R球=√5≈2.24，母线 √10≈3.16≠R+r=3 故默认无内切球；圆锥 V=16π/3≈16.76、l=2√5、S侧=4√5π≈28.10；圆柱 V=16π≈50.27、S侧=16π≈50.27 | 同式 |
| C1 | `chem-mg-hcl` | c=1、prog=50 | Mg+2H⁺=Mg²⁺+H₂↑，电荷 +2=+2、H 原子 2=2，失/得 2e⁻ | 同式 |
| C2 | `chem-neutralization` | c=0.5、prog=50 | HCl+NaOH=NaCl+H₂O，n(HCl)=n(NaOH) 时恰好中和，酚酞终点浅红 30 s 不褪 | 同式 |
| C3 | `chem-photosynthesis`/`chem-respiration` | c=2、prog=50 | 光合式两边 C6/H12/O18 配平；呼吸式 C₆H₁₂O₆+6O₂=6CO₂+6H₂O 两边 C6/H12/O18 配平，互为逆过程 | 同式 |
| C4 | `chem-salt-hydrolysis`/`chem-esterification` | c=0.5、prog=50；c=2、prog=50 | CH₃COO⁻+H₂O⇌CH₃COOH+OH⁻ 电荷 −1=−1、pH>7；CH₃COOH+C₂H₅OH⇌CH₃COOC₂H₅+H₂O 两边 C4/H10/O3 配平 | 同式 |
| C5 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| B1 | `bio-dna-replication`/`bio-phototropism` | phase=0、turns=2、bp=10；light=2、t=6 | 半保留：子代各一条母链+一条新链；单侧光下背光侧生长素多、生长快，胚芽鞘向光弯曲 | 同式 |
| B2 | `bio-gene-expression`/`bio-genetic-code` | phase=0；codon=0 | DNA→mRNA→蛋白质；密码子 4³=64 种、决定 20 种氨基酸，AUG 起始、UAA/UAG/UGA 终止 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式配平同 C3 | 同式 |
| B4 | `bio-nerve`/`bio-mitosis-3d` | t=5、phase=0；phase=2、prog=50 | 电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期着丝粒分裂暂为 92 条、末期子细胞各 46 条 | 同式 |

（P1–P5、M1–M5、C1–C5、B1–B4 共 19 行合并项，加 §1 氢键几何复算 1 项，
合计 20 项。）

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处调用，
  含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、`groove3d`，
  成组 `name == "coords"` / `kind == "coords"`），合计 27/27 场景均受
  坐标系开关控制，默认关（iOS `True3DViews.swift:740` `coords = false`、
  Android `True3DView.kt:603` `coords: Boolean = false`，两端一致）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点隐藏逻辑在位
  （`True3DViews.swift:905`）；Android `true3DLetterLines(model, params)` 在位
  （`True3DView.kt:5151` 起），读数面板按 `flags.letters` 显示/隐藏，
  与数值开关相互独立。两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系
  （iOS `True3DViews.swift:4337` 定义、`:4340` 调用；Android
  `True3DView.kt:3691` 定义、`:3694` 调用），其后 18 个 shape 分支
  （`dna`/`dna-replication` 合并为 1 分支，其余 17 个各 1 分支）两端逐一对应，
  19 个 bio3d 模型 shape 字面量两端全部在位（含化学 `chem-protein`）。

## 4. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本口径与历轮一致（本轮以标准输入运行，未入仓）：

- 计数：batch1–7 = 13/10/35/31/28/50/18，合计 185；分科 math 69 /
  chem 50 / physics 47 / bio 19；地理 2D 16（subject 全为 geo）。
  id 全库唯一 201，0 重复。
- 结构：185 个真 3D 均为 13 键（`id/kind/subject/grade/name/kw/desc/
  formula/point/q/params/data/engine`），`engine=scenekit` 185/185；
  16 个地理 2D 为 12 键（无 `engine`，属 2D 设计）；全部字段 0 缺失/空。
- steps：真 3D 分布 183×4、1×5、1×7；地理 16×6，phases 16×5。formula 0 空。
- 参数：真 3D + 地理共 455 个参数，键集均为 `{k,label,min,max,step,def}`，
  同模型内 k 0 重复，默认值全部在 [min, max] 内；步进网格仅 1 处例外
  （`phys-ideal-gas` 的 V 默认 22.4、step 1，见 §8 观察项 1）。
- 场景：27 个真 3D 场景（curve3d 51、bio3d 19、mol3d 17、solid3d 15、
  beaker3d 13 等）；地理 16 个均为 diagram 2D。无 shape 键 11 个，
  均为单形状场景设计。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级 ∈ {1,2,3}，
  唯一例外 `chem-hbond` 氢键 type 0（虚线，设计如此）。
- 函数：19 个 `expr` 模型，定义域/渐近线模型在样本点出现预期无定义，
  与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 shared-data 数据 JSON 中 0 命中
  （含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：`shared-data` 共 409 个文件（V951 报告时 402，+7 =
  v9.51 新增模拟卷 6 套 + V951-REVIEW 1 份），其中 362 个数据文件与
  Android `assets/` 逐文件 md5 一致、361 个与 iOS `Resources/` 一致，
  0 不一致；仅存于 shared-data 的 47/48 个文件均为报告 .md、审计脚本与
  mock/PENDING 等文档，iOS 镜像另有根目录 `vector-bank.json`，属既有布局。
  抽样 md5 前缀：batch1 `8aa22eac`、batch7 `d252fe7a`、demo-geo `d5e0d32a`、
  papers-index `438392de`、papers-structured/index `c0a29ac3`、
  mock index `b82409c3`、review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1115 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身
（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 726 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文 |
| 2 模拟卷 README + PENDING 历史 | 48 | 均为历史日志 |
| 3 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词，非语文题 |
| 4 模拟卷 index.json | 99 | 33×3 镜像，批次日志“语文零新增”等 |
| 5 模拟卷数据文件 | 132 | answerNote 等“语文零新增”注记及英语卷 chinese 一词，×3 镜像 |
| 6 OCR 依赖与测试 | 29 | ML Kit 中文 OCR（含 build.gradle 依赖 1 行）+ 测试注释/函数名 |
| **合计** | **1115** | |

与 V951 报告对账：1093 → 1115，**+22 全部可解释**——报告类 +15
（V951-REVIEW 本身 15）、README/PENDING 历史日志 +1（v9.51 批次日志）、
mock index 批次日志 +3（1 条×3 镜像）、模拟卷数据注记 +3（1 条×3 镜像）；
英语真题、OCR/测试两类与上轮逐行相同，0 新增 live 内容。

**live 残留 0**：三镜像全部数据 JSON 递归扫描 `"subject":"语文"` 命中 0
（grep 命中仅在各轮报告 .md 正文中引用该模式本身）；
papers-index 547 条分科为物理 310 / 数学 71 / 化学 69 / 生物 59 / 英语 38，
语文 0（V951 报告时 541 条，+6 = v9.51 模拟卷 6 套的搜索索引条目）；
真题结构化 210 套、模拟卷 139 套分科均无语文；
review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1079 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`；
文件名搜索 `*geography*` / `*地理*` → 0 个文件。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 776 | 各轮 REVIEW / REPORT 正文（含地理删除报告） |
| 2 模拟卷 README + PENDING | 43 | 历史日志与保留说明 |
| 3 模拟卷 index.json | 207 | 69×3 镜像：批次日志、excluded/gaps 中的地理条目说明 |
| 4 真题/模拟数据内容 | 30 | 真题 24 + 模拟 6，生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”），非地理题 |
| 5 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 6 代码/测试 | 17 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 |
| **合计** | **1079** | |

与 V951 报告对账：1043 → 1079，**+36 全部可解释**——报告类 +32
（V951-REVIEW 本身 32）、README/PENDING +1、mock index 批次日志 +3
（1 条×3 镜像）；数据内容、保留项、代码三类与上轮逐行相同，
0 新增 live 内容。

### 6a. 保留项逐项核验——全部在位（本 worktree 实测）

- 地理菜单 64 模块：`review-catalog.json` 中 id 801–864，subject=geo，
  按册计数必修第一册 18 / 必修第二册 13 / 选择性必修第一册 18 /
  选择性必修第二册 9 / 选择性必修第三册 6，合计 64；
  全库模块 463（物理 150 / 数学 91 / 生物 88 / 化学 70 / 地理 64）。
- 地理考点 309 条：64 模块 points 合计 309；`review-lessons.json`
  中 801–864 前缀键 309 条（全库 2503 条），五段式核心四件
  （conclusion / steps / example / pitfall）309/309 齐全，figureSvg 309/309 齐全。
- 地理 2D 图 16 个：`demo-geo.json` 16 条（geo-atmos-circulation、
  geo-water-cycle、geo-monsoon、geo-plate、geo-rock-cycle、
  geo-ocean-current、geo-pressure-wind、geo-front-cyclone、
  geo-river-landform、geo-seawater、geo-soil、geo-population、
  geo-rotation、geo-revolution、geo-daylength、geo-climate），
  steps 均为 6 条、phases 均为 5 个；其中 12 个带 svg，4 个 globe 场景
  （rotation/revolution/daylength/climate）svg 为空，靠场景渲染（见 §8 观察项 2）。
  三镜像 md5 一致（`d5e0d32a`，见 §4）。
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射
  （`DemoScreen.kt:243`、`HomeScreen.kt:422,429`）；
  iOS 科目顺序含地理（`Stores.swift:26`）。未知学科回落测试以“地理”作回落用例，
  属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

三镜像全部数据 JSON 递归扫描 `"subject":"地理"` 命中 0
（grep 命中仅在各轮报告 .md 正文中引用该模式本身）；
papers-index 547 条无地理；真题结构化 210 套（物理 142 / 数学 20 /
化学 20 / 英语 16 / 生物 12）、模拟卷 139 套（数学 34 / 生物 31 /
物理 30 / 化学 30 / 英语 14）均无地理；question-manifest 科目为物理/数学/化学，
无地理；demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. PENDING 对账（闭合；与任务基线一致）

- 真题实测：`papers-structured/index.json` 210 套，`totalQuestions` 字段 4234，
  各套 count 合计 4234，逐文件 questions 实数合计 4234，三者一致，0 不符；
  目录内 JSON（除 index）210 个与 index 条目一一对应，无孤儿文件。
  分科套数物理 142 / 数学 20 / 化学 20 / 英语 16 / 生物 12。
- 对账：目标 211 套 = 已结构化 210 + 待 1；待 1 = 2024 浙江生物 6 月卷
  （空白卷可下、解析卷仅网盘打包，无可完整核实的公开免费全文，
  按用户 2026-12-12 指示忽略留 gaps、未编造）。PENDING.md 顶部段落与
  “已结构化（210 套 / 4234 题）”标题与任务基线一致。
- 模拟卷实测：mock index totals 为 139 套 / 结构化 132 套 / 2814 题，
  perSubject 为数学 600、英语 624、生物 541、物理 529、化学 520，
  逐文件 questions 实数合计 2814（132 个结构化文件），
  与任务基线 139/2814 一致，0 差异；语文/地理零新增。
- 标签实测：`checkpointTags` 非空 3928/7048（真题 2674 + 模拟 1254），
  `tags` 非空 6166/7048，与 v9.51 记账一致；V951 观察项 4（小红书试点
  163 题缺 `checkpointTags`）已由 v9.51 标签线回填关闭，本轮复核不再出现。
- 演练页动态计数在位：双端均显示“目标 211 套中尚未结构化”
  （iOS `SearchViews.swift:312`、Android `SearchScreen.kt:210`），
  现显示待结构化 1 套，与实测一致，无硬编码滞后。

## 8. 观察项（5 条，均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续，本轮不在样本内）：全库 455 个参数中仅
   `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）不在 step=1 的网格上；
   滑杆拖动后无法回到 22.4。属既有设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation / geo-revolution /
   geo-daylength / geo-climate 的 `data.svg` 为空字符串，靠 globe 场景渲染；
   若 svg 是无场景时的兜底图，这 4 个无兜底。无真机无法确认实际呈现，
   不声称有问题，记录备查。
3. **单形状场景 shape 键冗余/缺失**：`phys-pendulum`/`phys-doubleslit`/
   `phys-collision`/`chem-hbond` 的 `data.shape` 两端不（全）按 shape
   字面量分支（单模型场景按 scene 分发、`mol3d` 通用渲染读 atoms/bonds），
   `phys-field-composite-3d`/`phys-groove-momentum-3d`/`bio-mitosis-3d`
   无 shape 键；同属设计例外，记录备查，不算返工。
4. **`phys-pendulum` 摆角口径小不一致**（本轮样本内）：desc 写“摆角 <5°”，
   参数 theta 默认 5、范围 2–10，step ② 写“摆角很小（≤10°）”；
   三处口径不完全一致（小角近似结论本身无误）。建议文案线统一为
   “摆角很小（≤10°，默认 5°）”；本轮只报告、不改数据。
5. **`phys-field-composite-3d` 公式含向量叉乘记号**（本轮样本内）：
   formula/steps/phenomenon 写 `F = q(E + v×B)`、`E×B` 漂移方向；
   向量禁词（叉乘/叉积/混合积/行列式字样）全库 0 命中，此为物理洛伦兹力
   的矢量记号、非数学向量法超纲工具，且读数口径（r=mv/qB、漂移 v=E/B）
   均为课本式标量表达。高中课本不讲叉乘记号，建议文案线评估是否改写为
   标量表述（如 F=qvB、漂移方向与 E、B 均垂直）；本轮只报告、不改数据。

另：抽查队列本轮按 V951 预告起点顺延取样，样本仍全部为复抽并已明示；
下一轮起点见 §1，建议后续继续以单一复抽队列程序化重算为准，
预告段不计入末次深抽出现。

## 9. 分支

- 分支 `v952-review`，基线 `origin/main = c1df6ad`，本报告为唯一改动文件
  （`shared-data/demo-packs/V952-REVIEW.md`），push 该分支，不合入 main。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3 未动。
