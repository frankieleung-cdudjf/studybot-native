# StudyBot v9.47 Lane D：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = e5b00bb`（v9.46 合入后；本地旧检出 `2cc9540` 含地理旧数据，
  未作准据）。分支 `v947-review`，独立 worktree `app-native-v947-review`，
  自 `origin/main` 新建（先 `git fetch` 确认基线一致）。
- 范围：只写本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3 文件未动；
  未发 IPA/APK、未付费、未动账单。
- 结论：分层抽查 **32 个全部通过（0 新增返工）**；公式独立复算 20 项全部吻合；
  O1–O3 回归全部通过；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题
  （观察项 4 条见 §8，均非模型返工）；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条 / 2D 图 16 个）逐项核验在位；
  PENDING 对账闭合（已结构化 210 套 / 4234 题、待 1 套、目标 211 套；
  模拟卷 106 套 / 2013 题），与任务基线一致。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有“通过”均为
  代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，全部复抽，0 返工）

四科样本池均已枯竭（185 个已全部逐项深抽过一遍），本轮 32 个**全部为复抽并在此
明示**，不声称是新样本。取样按单一复抽队列顺延：以 V946 报告预告的顺延起点为
各科队首（物理 `phys-ohm` 起、数学 `math-conic-parabola-right` 起、化学
`chem-rxn-ammonia-3d` 起、生物 `bio-immunity` 起），其余名额按同组/batch 顺序顺延
补齐，必查返工项（氢键、离子晶格、DNA、光合作用、神经脉冲、有丝分裂）强制入选，
占位时替换该科队列末位（化学 `chem-hbond`/`chem-nacl` 替换
`chem-pcl3`/`chem-c2h4`；生物 `bio-dna`/`bio-photosynthesis`/`bio-mitosis-3d`
替换 `bio-population`/`bio-dna-replication`/`bio-phototropism`，
被替换项顺延为下一轮队首；`bio-nerve` 在队列内顺延入选）。

| 学科 | 抽查模型（8 个/科，全部复抽） | 结果 |
|---|---|---|
| 物理 | `phys-ohm`、`phys-em-induction`、`phys-lorentz`、`phys-bfield`、`phys-lens-concave`、`phys-refraction`、`phys-freefall`、`phys-efield` | 通过 |
| 数学 | `math-conic-parabola-right`、`math-conic-parabola-down`、`math-conic-parabola-left`、`math-conic-line-circle`、`math-conic-chord`、`math-conic-tangent`、`math-vector-proj`、`math-vector-decomp` | 通过 |
| 化学 | `chem-rxn-ammonia-3d`、`chem-rxn-ethylene-3d`、`chem-co`、`chem-hcl`、`chem-h2s`、`chem-so2` | 通过 |
| 化学（必查） | `chem-hbond`（氢键）、`chem-nacl`（离子晶格） | 通过 |
| 生物 | `bio-immunity`、`bio-hormone`、`bio-ecosystem`、`bio-energy-flow` | 通过 |
| 生物（必查） | `bio-nerve`（队列内顺延入选）、`bio-dna`、`bio-photosynthesis`、`bio-mitosis-3d` | 通过 |

下一轮队列顺延：物理 `phys-capacitor`/`phys-transformer` 起，
数学 `math-vector-coord`/`math-chart-sum-geo` 起，
化学 `chem-pcl3`/`chem-c2h4` 起（必查项仍每轮强制入选），
生物 `bio-population`/`bio-dna-replication` 起（必查项仍每轮强制入选）。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android `True3DView.kt` 两端
  均有分发分支；形状字面量两端均在位，设计例外与历轮口径一致——
  `chem-h2s`/`chem-so2`/`chem-hbond`（`mol3d` 通用渲染，`buildMol` 两端直接读
  `atoms`/`bonds`，不按 shape 分支）、单形状场景无 shape 键
  （`phys-freefall`、`phys-efield`、`bio-mitosis-3d`、化学实验室制气 2 个
  `reaction3d`）。
- 显示控制（全场景共用，两端一致）：默认机位俯仰角 25.0° 斜视角
  （方位角 36.9°），360° 自由旋转；坐标系开关默认关、点位字母与数值标注
  各自独立开关、纯模型一键全关（iOS `True3DViews.swift:735-778`、
  Android `True3DView.kt:599,4960` 起），步骤文案随进程同步高亮
  （steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，0 缺失；
  默认值均在 [min, max] 内且落在步进网格（全库唯一离网格例外见 §8 观察项 1，
  不在本轮样本内）。
- 文案：32 个样本 `steps` 为 31×4 条 + `phys-em-induction` 5 条，
  `formula`/`desc`/`point`/`q` 均非空；必查项文案与课本一致——
  氢键 O—H…O（`chem-hbond`，氢键在 `bonds` 中 type 0 表示虚线，属设计；
  原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，
  与 note 一致）；NaCl 配位数 6、晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；
  DNA 反向平行、A—T 2 个氢键 / G—C 3 个氢键、螺距 3.4 nm / 10 对碱基、
  直径 2 nm；光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂
  （光反应供 ATP 与 NADPH）；神经静息电位约 −70 mV（外正内负）、
  动作电位峰值约 +30 mV、电信号 → 化学信号 → 电信号；
  有丝分裂默认 phase=2（中期）46 条染色体。
  微观粒子身份/轨迹/标注：神经 Na⁺ 内流/K⁺ 外流、免疫抗体与效应 T 细胞、
  分子原子球带元素符号标注，两端读数与文案一致。

## 2. 公式独立复算（默认参数，20 项全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-ohm` | U=6 V、R=10 Ω、Rh=5 Ω | I=U/(R+Rh)=6/15=0.4 A，定值电阻两端电压 4 V | 同式 |
| P2 | `phys-em-induction` | n=100、ΔB/Δt=0.5 T/s | E=nΔΦ/Δt 与 n、ΔB/Δt 成正比，指针偏转比例 n/100×(ΔB/Δt)/0.5=1（满偏示意），插入/拔出反向 | 同式 |
| P3 | `phys-lorentz` | v=2、B=0.5 | f=qvB，r=mv/(qB)∝v/B=4（相对量），v 切向、F 指向圆心 | 同式 |
| P4 | `phys-bfield` | I=5 A、r=5 cm | B=μ₀I/(2πr)=2×10⁻⁵ T=20 μT，安培定则判向 | 同式 |
| P5 | `phys-lens-concave` | \|f\|=10、u=20 | 虚像距 \|v\|=fu/(f+u)=200/30≈6.67，正立缩小虚像 | 同式 |
| P6 | `phys-refraction` | θ₁=30°、n=1.5 | sinθ₂=sin30°/1.5，θ₂≈19.5°；临界角 C=arcsin(1/1.5)≈41.8° | 同式 |
| P7 | `phys-freefall` | h=20 m、g=9.8 | t=√(2h/g)≈2.02 s，v=gt≈19.8 m/s | 同式 |
| P8 | `phys-efield` | Q=2 μC、r=0.5 m | E=kQ/r²=9.0×10⁹×2×10⁻⁶/0.25=7.2×10⁴ N/C，径向向外 | 同式 |
| M1 | `math-conic-parabola-right`/`-down`/`-left` | p=2 | y²=4x 焦点 (1,0)、准线 x=−1；x²=−4y 焦点 (0,−1)；y²=−4x 焦点 (−1,0)，p 越大开口越宽 | 同式 |
| M2 | `math-conic-line-circle` | r=3、d=1 | d<r 相交（两交点）；d=r 相切、d>r 相离判据正确 | 同式 |
| M3 | `math-conic-chord` | r=4、d=1 | l=2√(r²−d²)=2√15≈7.75，d=0 时最长为直径 8 | 同式 |
| M4 | `math-conic-tangent` | r=3、k=1 | 切线与过切点半径垂直，斜率示意参数与切点联动 | 同式 |
| M5 | `math-vector-proj` | a=(2,1)、b=(3,0) | 投影数量 =\|a\|cosθ=(a·b)/\|b\|=6/3=2，\|a\|=√5 | 同式 |
| M6 | `math-vector-decomp` | x=2、y=1 | a=x·e₁+y·e₂ 分解唯一（e₁、e₂ 不共线），无叉乘/行列式工具 | 同式 |
| C1 | `chem-rxn-ammonia-3d`/`chem-rxn-ethylene-3d` | T=100 ℃；T=170 ℃ | 2NH₄Cl+Ca(OH)₂=CaCl₂+2NH₃↑+2H₂O 配平，向下排空气法；CH₃CH₂OH→CH₂=CH₂↑+H₂O（浓硫酸 170 ℃，140 ℃ 主产物乙醚）配平 | 同式 |
| C2 | `chem-co`/`chem-hcl` | rot=0、scale=1 | CO 三键（1σ+2π）键长坐标距 1.13 Å；HCl 极性键键长 1.27 Å，共用电子对偏向 Cl | 同式 |
| C3 | `chem-h2s`/`chem-so2` | rot=0、scale=1 | 坐标复算键角 H₂S≈92.0°、SO₂≈119.0°，均折线形，与文案一致 | 同式 |
| C4 | `chem-hbond`/`chem-nacl` | rot=0、scale=1；n=2 | 氢键几何见 §1；NaCl 由 a=563 pm 反算密度≈2.18 g/cm³（实际 2.16） | 同式 |
| B1 | `bio-immunity`/`bio-hormone`/`bio-nerve` | phase/line 默认；glucose=5.5；t=5 | 体液免疫主角抗体、细胞免疫主角效应 T 细胞；血糖 3.9–6.1 mmol/L、胰岛素唯一降糖、负反馈；电位摆幅 −70→+30 mV 共 100 mV | 同式 |
| B2 | `bio-ecosystem`/`bio-energy-flow`/`bio-dna`/`bio-photosynthesis`/`bio-mitosis-3d` | 默认 | 生态系统=生物群落+非生物环境；传递效率 10%–20%（100→10–20→1–4）；每对碱基转 36°、螺距 3.4 nm/10 对；光合式两边 C6/H12/O18 配平；中期 46 条、后期 92 条 | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处调用，
  含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、`groove3d`，
  成组 `name == "coords"` / `kind == "coords"`），合计 27/27 场景均受
  坐标系开关控制，默认关（iOS `True3DViews.swift:740` `coords = false`、
  Android `True3DView.kt:603` `coords: Boolean = false`，两端一致）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点隐藏逻辑在位
  （`True3DViews.swift:905`）；Android `true3DLetterLines(model, params)` 在位，
  读数面板按 `flags.letters` 显示/隐藏，与数值开关相互独立。
  两端开关按钮文案一致（“点位字母：开/关”）。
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
- 向量禁词：叉乘/叉积/混合积/行列式在全部 demo-packs 数据 JSON 中 0 命中。
- 三镜像：`shared-data` 共 369 个文件（上轮 365，+4 为 v9.46 新增模拟卷
  3 套 + V946 报告 1 份），其中 329 个数据文件与 Android
  `assets/` 逐文件 md5 一致、328 个与 iOS `Resources/` 一致，0 不一致；
  仅存于 shared-data 的 40/41 个文件均为报告 .md、审计脚本与
  mock/PENDING 等文档，iOS 镜像另有根目录 `vector-bank.json`，属既有布局。
  抽样 md5 前缀：batch1 `8aa22eac`、batch7 `d252fe7a`、demo-geo `d5e0d32a`、
  papers-index `8f2e5ac0`、papers-structured/index `c0a29ac3`、
  mock index `147ba6d6`、review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1000 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身
（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 646 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文 |
| 2 模拟卷 README + PENDING 历史 | 40 | 均为历史日志 |
| 3 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词，非语文题 |
| 4 模拟卷 index.json | 78 | 26×3 镜像，批次日志“语文零新增”等 |
| 5 模拟卷数据文件 | 126 | answerNote 等“语文零新增”注记及英语卷 chinese 一词，×3 镜像 |
| 6 OCR 依赖与测试 | 29 | ML Kit 中文 OCR + 测试注释/函数名 |
| **合计** | **1000** | |

与上轮对账：980 → 1000，**+20 全部可解释**——报告类 +16
（V946-REVIEW 本身 16）、README/PENDING 历史日志 +1、
mock index 批次日志 +3（1 条×3 镜像）；
英语真题、模拟卷数据、OCR/测试三类与上轮逐行相同，0 新增 live 内容。

**live 残留 0**：全部数据 JSON 递归扫描 `"subject":"语文"` 命中 0
（grep 命中仅在各轮报告 .md 正文中引用该模式本身）；
papers-index 514 条分科为物理 303 / 化学 63 / 数学 62 / 生物 52 / 英语 34，
语文 0（上轮 511 条，+3 为 v9.46 模拟卷 3 套的搜索索引条目，
物理 +1、数学 +2）；真题结构化 210 套、模拟卷 106 套分科均无语文；
review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 883 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 609 | 各轮 REVIEW / REPORT 正文（含地理删除报告） |
| 2 模拟卷 README + PENDING | 35 | 历史日志与保留说明 |
| 3 模拟卷 index.json | 186 | 62×3 镜像：批次日志、excluded/gaps 中的地理条目说明 |
| 4 真题/模拟数据内容 | 30 | 真题 24 + 模拟 6，生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”），非地理题 |
| 5 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 6 代码/测试 | 17 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 |
| **合计** | **883** | |

与上轮对账：847 → 883，**+36 全部可解释**——报告类 +32
（V946-REVIEW 本身 32）、README/PENDING +1、mock index 批次日志 +3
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
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射；
  iOS 科目顺序含地理。未知学科回落测试以“地理”作回落用例，
  属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

全部数据 JSON 递归扫描 `"subject":"地理"` 命中 0
（grep 命中仅在各轮报告 .md 正文中引用该模式本身）；
papers-index 514 条无地理；真题结构化 210 套（物理 142 / 数学 20 /
化学 20 / 英语 16 / 生物 12）、模拟卷 106 套（生物 24 / 化学 24 /
数学 25 / 物理 23 / 英语 10）均无地理；question-manifest 科目为物理/数学/化学，
无地理；demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. PENDING 对账（闭合，与任务基线一致）

- 实测：`papers-structured/index.json` 210 套，`totalQuestions` 字段 4234，
  各套 count 合计 4234，逐文件 questions 实数合计 4234，三者一致，0 不符；
  目录内 JSON（除 index）210 个与 index 条目一一对应，无孤儿文件。
- 对账：目标 211 套 = 已结构化 210 + 待 1；待 1 = 2024 浙江生物 6 月卷
  （空白卷可下、解析卷仅网盘打包，无可完整核实的公开免费全文，
  留 gaps 未编造）。PENDING.md 顶部段落、两节标题
  （`PENDING.md:8`“已结构化（210 套 / 4234 题）”、
  `:178`“待结构化（1 套）”）与 v9.46 记账口径及任务基线
  （真题 210 套/4234 题、待 1 套、目标 211）一致。
- 模拟卷旁证：mock index 106 套 / 结构化 99 套 / 2013 题
  （数学 425、英语 425、化学 392、生物 387、物理 384），
  逐文件实数 2013（99 个结构化文件），index totals/perSubject 与实测一致，
  与任务基线（模拟卷 106 套/2013 题）一致；语文/地理零新增。
- 演练页动态计数在位：双端均显示“目标 211 套中尚未结构化”
  （iOS `SearchViews.swift:312`、Android `SearchScreen.kt:210`），
  现显示待结构化 1 套，与实测一致，无硬编码滞后。

## 8. 观察项（4 条，均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续，不在本轮样本内）：全库 455 个参数中仅
   `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）不在 step=1 的网格上；
   滑杆拖动后无法回到 22.4。属既有设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation / geo-revolution /
   geo-daylength / geo-climate 的 `data.svg` 为空字符串，靠 globe 场景渲染；
   若 svg 是无场景时的兜底图，这 4 个无兜底。无真机无法确认实际呈现，
   不声称有问题，记录备查。
3. **单形状场景 shape 键冗余/缺失**：`chem-h2s`/`chem-so2`/`chem-hbond`
   的 `data.shape` 两端均不按 shape 字面量分支（`mol3d` 通用渲染读
   atoms/bonds），`phys-freefall`、`phys-efield`、`bio-mitosis-3d`、
   实验室制气 2 个无 shape 键；同属设计例外，记录备查，不算返工。
4. **抽查队列**：本轮按 V946 预告起点顺延取样，样本仍全部为复抽并已明示；
   被必查项替换的 `chem-pcl3`/`chem-c2h4`、
   `bio-population`/`bio-dna-replication`/`bio-phototropism`
   已列为下一轮队首，建议后续继续以单一复抽队列程序化重算为准，
   预告段不计入末次深抽出现。

## 9. 分支

- 分支 `v947-review`，基线 `origin/main = e5b00bb`，本报告为唯一改动文件
  （`shared-data/demo-packs/V947-REVIEW.md`），push 该分支，不合入 main。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3 未动。
