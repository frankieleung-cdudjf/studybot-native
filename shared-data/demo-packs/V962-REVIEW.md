# StudyBot v9.62 Lane E：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：先 `git fetch origin`，`origin/main = bb9282c`（与任务给定一致）。
  分支 `v962-review` 基于 `origin/main` 新建（独立 worktree
  `app-native-v962-review`）。同分支含拍照解题 +40 用例
  （`docs-v962-photosolve-laneE.md`，合计 1723，kotlinc 全量 OK）。
- 范围：本报告 + 拍照解题测试文件与 docs；**真 3D 生产代码与数据
  本轮 0 改动**（未发现需返工的真问题，观察项见 §7）；三电荷题、
  v8.3 文件（`app/`）未动；未发 IPA/APK 中间包、未付费、未动账单、
  未用真实 Key。
- 结论：分层抽查 **32 个，32/32 通过，返工 0 个**；公式独立复算
  覆盖全部 32 个样本，全部吻合；O1–O3 回归全部通过；程序化审计
  覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题（观察项见 §7）；
  向量禁词 0 命中；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条五段式 / 2D 图 16 个）
  逐项核验在位。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有
  “通过”均为代码与数据静态核对结论，不是真机效果结论。

## 0. 队列顺延（承 V961-REVIEW 预告起点）

V961 报告已入仓（`shared-data/demo-packs/V961-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-decay` 起 8 个、
数学 `math-solid-frustum` 起 8 个、化学 `chem-rate-energy` 起 6 个
（顺延途中 `chem-hbond` 为必查项、不占队列名额），生物
`bio-immunity` 起 4 个（batch 顺序、队尾回卷队首；顺延途中
`bio-nerve` 为必查项、不占队列名额），必查 6 项（氢键 `chem-hbond`、
NaCl 晶格 `chem-nacl`、DNA `bio-dna`、光合作用 `bio-photosynthesis`、
神经调节 `bio-nerve`、有丝分裂 `bio-mitosis-3d`）强制入选且不占
队列名额，合计 32 个。185 个已全部逐项深抽过一遍，样本池已枯竭，
本轮 32 个均为复抽，在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-decay`、`phys-adiabatic`、`phys-carnot`、`phys-newton2`、`phys-uniformly-acc`、`phys-friction`、`phys-momentum-theorem`、`phys-current` | 通过 |
| 数学 | `math-solid-frustum`、`math-solid-cube-section`、`math-solid-cuboid`、`math-solid-prism-tri`、`math-solid-pyramid-tri`、`math-solid-pyramid-quad`、`math-solid-cylinder-unfold`、`math-solid-cone-unfold` | 通过 |
| 化学 | `chem-rate-energy`、`chem-protein`、`chem-rxn-haber-3d`、`chem-rxn-sulfuric-3d`、`chem-rxn-chloralkali-3d`、`chem-rxn-iron-3d` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-immunity`、`bio-hormone`、`bio-ecosystem`、`bio-energy-flow` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-lens` 起，数学
`math-solid-sphere-section` 起，化学 `chem-rxn-ammonia-3d` 起
（顺延途中 `chem-nacl`/`chem-hbond` 为必查项、不占队列名额），
生物 `bio-population` 起（顺延途中 `bio-mitosis-3d`/`bio-dna`/
`bio-photosynthesis`/`bio-nerve` 为必查项、不占队列名额）；
其余名额按 batch 顺序顺延补齐（队尾回卷队首），必查 6 项每轮
强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-hbond`（`mol3d` 通用渲染，
  两端直接读 `atoms`/`bonds`，shape 字面量不作分支）、无 shape
  键的单形状/按 id 分发场景（`chem-rxn-haber-3d`/
  `chem-rxn-sulfuric-3d`/`chem-rxn-chloralkali-3d`/
  `chem-rxn-iron-3d` 的 `reaction3d` 按模型 id 分发，
  `bio-mitosis-3d` 单形状）。
- 显示控制（全场景共用，两端一致）：默认机位斜视角（iOS 方位角
  36.9°、俯仰角 25.0°，`True3DViews.swift:813-814`；Android
  方位 0.6 rad、俯仰 0.44 rad），360° 自由旋转；坐标系开关
  默认关、点位字母与数值标注各自独立开关、纯模型一键全关，
  步骤文案随进程同步高亮（steps 与读数面板同源）。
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
| P1 | `phys-decay`/`phys-adiabatic` | N₀=1000、T½=5；p=100、V=2 | t=5/10/15 时 N=500/250/125，指数减半；绝热 Q=0，ΔU=W（压缩内能增、膨胀内能减） | 同式 |
| P2 | `phys-carnot`/`phys-newton2` | T_H=600 K、T_C=300 K；F=10 N、m=2 kg | η=1−300/600=50%；a=F/m=5 m/s² | 同式 |
| P3 | `phys-uniformly-acc`/`phys-friction` | v₀=2、a=2；F=8 N、μ=0.4、m=2 kg | t=3 s 时 v=2+2×3=8 m/s、x=2×3+½×2×9=15 m；N=mg=19.6 N，f=μN=7.84 N<F，默认即滑动 | 同式（`friction` μmg） |
| P4 | `phys-momentum-theorem`/`phys-current` | F=10 N、Δt=2 s、m=2 kg；U=6 V、R=10 Ω | I=FΔt=20 N·s=Δp，Δv=I/m=10 m/s；I=U/R=0.6 A | 同式 |
| M1 | `math-solid-frustum`/`math-solid-cube-section` | r=1、R=3、h=3；a=3、t=0.5 | 圆台 V=⅓π×3×(9+3+1)=13π≈40.84，母线 l=√((3−1)²+3²)=√13≈3.61；截面边数 3–6 由截到棱数决定，t 中段为五/六边形区 | 同式 |
| M2 | `math-solid-cuboid`/`math-solid-prism-tri` | a=3、b=3、h=2；a=3、h=4 | 长方体 V=18，体对角线 √22≈4.69；正三棱柱底 S=√3/4×9≈3.90，V=Sh≈15.59 | 同式 |
| M3 | `math-solid-pyramid-tri`/`math-solid-pyramid-quad` | a=3、h=3；a=3、h=4 | 正三棱锥 V=Sh/3≈3.90（S≈3.90）；正四棱锥 S=9，V=9×4/3=12 | 同式 |
| M4 | `math-solid-cylinder-unfold`/`math-solid-cone-unfold` | r=2、h=3（两模型同） | 圆柱展开矩形 2πr×h≈12.57×3，S侧=2πrh≈37.70；圆锥 l=√13≈3.61，S侧=πrl≈22.65，扇形圆心角 360°×r/l≈199.7° | 同式 |
| C1 | `chem-rate-energy`/`chem-protein` | t=0、Ea=100；t=1、prog=50 | 无催化剂 Ea=100、有催化剂 60 kJ/mol，ΔH=−92 kJ/mol 不变（合成氨示意，始末态相同）；肽键 —CO—NH—，变性不破坏肽键 | 同式（note） |
| C2 | `chem-rxn-haber-3d`/`chem-rxn-sulfuric-3d` | T=500、p=20；T=450、c=5 | N₂+3H₂⇌2NH₃ 两边 N2/H6 配平，放热、气体体积减小：升温左移、加压右移；2SO₂+O₂⇌2SO₃ 配平 S2/O6，450 ℃ 兼顾速率与转化率，SO₃ 用 98% 浓硫酸吸收防酸雾 | 同式 |
| C3 | `chem-rxn-chloralkali-3d`/`chem-rxn-iron-3d` | I=5、c=5；T=1500、ore=2 | 2NaCl+2H₂O=通电=2NaOH+H₂↑+Cl₂↑ 配平，阳极 2Cl⁻−2e⁻=Cl₂↑、阴极 2H₂O+2e⁻=H₂↑+2OH⁻ 电荷守恒；Fe₂O₃+3CO=高温=2Fe+3CO₂ 配平 Fe2/C3/O6 | 同式 |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-immunity`/`bio-hormone` | phase=0、line=0；glucose=5.5、phase=0 | 体液免疫浆细胞分泌抗体、细胞免疫效应 T 裂解靶细胞、记忆细胞二次应答更快更强；血糖 5.5 在 3.9–6.1 mmol/L 内，胰岛素唯一降血糖、负反馈 | 同式 |
| B2 | `bio-ecosystem`/`bio-energy-flow` | level=0；level=0 | 生态系统=生物群落+非生物环境，生产者→消费者→分解者；传递效率 10%–20%：100→10–20→1–4，单向递减 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式配平同 C2 口径，光反应（类囊体）供 ATP 与 NADPH、暗反应在基质 | 同式 |
| B4 | `bio-nerve`/`bio-mitosis-3d` | t=5、phase=0；phase=2、prog=50 | 电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期着丝粒分裂暂为 92 条、末期子细胞各 46 条，DNA 2C→4C→2C | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处
  调用，含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、
  `groove3d`，成组 `name == "coords"` / `kind == "coords"`），
  合计 27/27 场景均受坐标系开关控制，默认关（iOS
  `True3DViews.swift:740` `coords = false`，Android 同口径）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点
  隐藏逻辑在位（`True3DViews.swift:905`）；Android
  `true3DLetterLines(model, params)` 在位（`True3DView.kt:5151`
  起），读数面板按 `flags.letters` 显示/隐藏（`:5223` 起），
  与数值开关相互独立。两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系
  （iOS `True3DViews.swift:4337` 定义；Android `True3DView.kt:3691`
  定义），其后 18 个 shape 分支（`dna`/`dna-replication` 合并为
  1 分支，其余 17 个各 1 分支）两端逐一对应，19 个 bio3d 模型
  shape 字面量两端全部在位（含化学 `chem-protein`）。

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
  无 shape 键 11 个，均为单形状/按 id 分发场景设计。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级
  ∈ {1,2,3}，唯一例外 `chem-hbond` 氢键 type 0（虚线，
  设计如此）。
- 函数：含 `expr` 的模型 20 个（含 `bio-gene-expression` 的
  表达式字段），定义域/渐近线模型在样本点出现预期无定义，
  与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 542 个文件，其中 490 个数据
  文件与 Android `assets/` 逐文件 md5 一致、489 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 52/53 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`、papers-index `2bdf61c8`、
  papers-structured/index `c0a29ac3`、mock index `62cf10dd`、
  review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1636 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 857 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文及 mock README/PENDING 历史日志 |
| 2 真题/模拟数据 | 639 | 英语卷中文释义、模拟卷 answerNote 等注记及英语卷 chinese 一词，×3 镜像 |
| 3 模拟卷 index.json | 111 | 37×3 镜像，批次日志“语文零新增”等（与 V961 相同） |
| 4 OCR 依赖与测试 | 29 | ML Kit 中文 OCR + 拍照解题测试注释/函数名（与 V961 相同，本轮新测试文件 0 新增） |
| **合计** | **1636** | |

与 V961 报告对账：1520 → 1636，增量全部来自模拟卷扩库
（239 套 → 267 套）的批次日志与数据注记（×3 镜像）、papers-index
扩容及 V961 报告正文入仓；模拟卷 index、OCR/测试两类与 V961
相同，0 新增 live 内容。

**live 残留 0**：三镜像数据 JSON 递归扫描
`"subject":"语文"` 命中 0；papers-index 675 条分科为物理 319 /
数学 101 / 化学 95 / 生物 91 / 英语 69，语文 0；真题结构化
210 套 / 4234 题（物理 142 / 数学 20 / 化学 20 / 英语 16 /
生物 12）、模拟卷 267 套 / 结构化 260 套 / 6082 题（数学 64 /
生物 63 / 化学 56 / 英语 45 / 物理 39）分科均无语文；
review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1343 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 989 | 各轮 REVIEW / REPORT 正文（含地理删除报告）及 mock README/PENDING 历史日志 |
| 2 模拟卷 index.json | 219 | 73×3 镜像：批次日志、excluded/gaps 中的地理条目说明（与 V961 相同） |
| 3 真题/模拟数据与保留项 | 117 | 生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”）及注记、review-catalog / review-lessons 单行 JSON（地理菜单/考点），×3 镜像，非地理题 |
| 4 代码/测试/脚本 | 18 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试及英语标签脚本（与 V961 口径相同） |
| **合计** | **1343** | |

与 V961 报告对账：1297 → 1343，增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V961 报告正文入仓；模拟卷
index 类与 V961 相同，0 新增 live 内容。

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

三镜像数据 JSON 递归扫描 `"subject":"地理"` 命中 0；
papers-index 675 条无地理；真题结构化 210 套 / 4234 题、
模拟卷 267 套 / 结构化 260 套 / 6082 题均无地理；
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
3. **单形状/按 id 分发 shape 键冗余或缺失**：`chem-hbond` 的
   `data.shape` 两端不按 shape 字面量分支（`mol3d` 通用渲染
   读 atoms/bonds），`bio-mitosis-3d` 与 4 个 `chem-rxn-*-3d`
   无 shape 键、靠场景内按模型 id 分发；同属设计例外，
   记录备查，不算返工。
4. **`phys-friction` 静摩擦口径简化**（本轮样本内）：steps 写
   “F≤f 时静止，F>f 时木块滑动”，f=μN 实为滑动/最大静摩擦，
   静摩擦力本身随拉力变化（f静=F）；默认 F=8 N、f=7.84 N
   恰在滑动侧，结论方向无误。建议文案线补“最大静摩擦约等于
   滑动摩擦”。本轮只报告、不改数据。
5. **`phys-adiabatic` 绝热方程超纲提示**（本轮样本内）：steps
   写 pV^γ=常量，属可逆绝热理想气体关系，高中课本只要求
   ΔU=W（Q=0）；结论本身无误，建议文案线标注“拓展”或删去。
   本轮只报告、不改数据。
6. **`chem-rate-energy` 速率式简化**（本轮样本内）：formula 写
   v=k·c，速率方程级数与 k 的温度依赖未展开；活化能对比与
   ΔH 不变结论无误，建议文案线标注“示意”。本轮只报告、
   不改数据。

## 8. 分支

- 分支 `v962-review`，基线 `origin/main = bb9282c`，改动文件
  3 个：本报告（`shared-data/demo-packs/V962-REVIEW.md`）+
  拍照解题测试（`PhotoSolveProtocolV962Test.kt`）+ 拍照 docs
  （`docs-v962-photosolve-laneE.md`）；真 3D 生产代码与数据
  0 改动。push 该分支，不合入 main。报告入仓保住下一轮队列
  起点记录（见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
