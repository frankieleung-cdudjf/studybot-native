# StudyBot v9.38 Lane E：真 3D 抽查 + 语文/地理零残留复核报告

- 基线：`origin/main = 0b51107`（v9.37 合入后；本地旧检出 `2cc9540` 未作准据）。
  分支 `v938-review`，独立 worktree `app-native-v938-review`，自 `origin/main` 新建。
- 范围：只写本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）未动；
  未发 IPA/APK、未付费、未动账单。
- 结论：分层抽查 **32 个全部通过（0 新增返工）**；公式独立复算 18 项全部吻合；
  O1–O3 回归全部通过；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题
  （观察项 4 条见 §8，均非返工）；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条 / 2D 图 16 个）逐项核验在位；
  PENDING 对账闭合（已结构化 178 套 / 3747 题、待 33 套、目标 211 套，合入前基线口径）。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有“通过”均为
  代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，全部复抽，0 返工）

四科样本池均已枯竭（185 个已全部深抽），本轮 32 个**全部为复抽并在此明示**，
不声称是新样本。抽样口径：以历轮抽查报告（V910–V927、docs-v923）中模型 id
末次出现轮次为“末次深抽”代理，并扣除 v9.30–v9.37 顺序复抽已覆盖的
batch1 全部 13 个、batch2 全部 10 个、batch3 前 12 个；每科取最久者 8 个，
必查返工项（氢键、离子晶格、DNA、光合作用、神经脉冲、有丝分裂）强制入选，
占位时替换该科最久队列末位。

| 学科 | 抽查模型（8 个/科，全部复抽） | 末次深抽 | 结果 |
|---|---|---|---|
| 物理 | `phys-current`、`phys-sound`、`phys-standing-wave`、`phys-thermo1`、`phys-uniformly-acc` | V920 | 通过 |
| 物理 | `phys-collision`、`phys-decay`、`phys-interference` | V922 | 通过 |
| 数学 | `math-func-quadratic`、`math-solid-tetra` | V917 | 通过 |
| 数学 | `math-conic-hyperbola-asym`、`math-conic-parabola-focus` | V918 | 通过 |
| 数学 | `math-chart-normal`、`math-conic-ellipse-focus`、`math-conic-parabola-up`、`math-func-cubic` | V919 | 通过 |
| 化学 | `chem-electrolysis-water` | V917 | 通过 |
| 化学 | `chem-h2-burn` | V918 | 通过 |
| 化学 | `chem-neutralization`、`chem-protein` | V920 | 通过 |
| 化学 | `chem-caco3`、`chem-caco3-hcl` | V921 | 通过 |
| 化学（必查） | `chem-hbond`（氢键）、`chem-nacl`（离子晶格） | 每轮必查项 | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 每轮必查项 | 通过 |
| 生物 | `bio-genetic-code`、`bio-hormone`、`bio-phototropism` | V922 | 通过 |
| 生物 | `bio-cell-structure` | V925 | 通过 |

注：数学最久队列中的 `math-sphere-tetra-3d`（末次报告出现 V917）已于 v9.30
顺序复抽（batch1 第 3 个），故不重复入选，顺延取 `math-func-cubic`；
化学最久队列中的 6 个 `chem-rxn-*-3d` 工业反应已于 v9.31/v9.33 顺序复抽
（batch1 第 6–11 个），故不入选。v9.30–v9.37 顺序队列下一位为 batch3
第 13 个 `phys-mech-energy`，与本轮分层口径不同，两队列并行不冲突。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android `True3DView.kt` 两端
  均有分发分支；形状字面量两端均在位，设计例外 4 处与历轮口径一致——
  `phys-collision`（`collision3d` 单形状场景，iOS `:934` 分发、Android `:923`）、
  `phys-decay`（`decay3d` 单形状场景，iOS `:931`、Android `:920`）、
  `chem-hbond`（`mol3d` 通用渲染，`buildMol` 两端直接读 `atoms`/`bonds`，
  不按 shape 分支）、`bio-mitosis-3d`（`mitosis3d` 单形状场景，无 shape 键）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，0 缺失；
  默认值均在 [min, max] 内且落在步进网格（全库口径见 §4）。
- 文案：32 个样本 `steps` 均为 4 条，`formula`/`desc`/`point`/`q` 均非空；
  必查项文案与课本一致——氢键 O—H…O（`chem-hbond`，氢键在 `bonds` 中
  type 0 表示虚线，属设计）；NaCl 配位数 6、晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；
  DNA 反向平行、A—T 2 个氢键 / G—C 3 个氢键、螺距 3.4 nm / 10 对碱基、
  直径 2 nm；光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂（光反应供 ATP 与 NADPH）；
  神经静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV、
  电信号 → 化学信号 → 电信号；有丝分裂默认 phase=2（中期）46 条染色体 /
  92 条染色单体 / 4C，人体细胞 46 条。

## 2. 公式独立复算（默认参数，18 项全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-current` | U=6 V、R=10 Ω | I=U/R=0.60 A | 同式 |
| P2 | `phys-sound` | f=440 Hz | λ=340/440≈0.77 m | `soundLambda` 两端 v=340 m/s 同式 |
| P3 | `phys-standing-wave` | L=1、n=2 | λₙ=2L/n=1.0 m，波节间距 0.5 m | 同式 |
| P4 | `phys-thermo1` | Q=200 J、W=−120 J | ΔU=Q+W=80 J | 同式（W 为外界对系统做功） |
| P5 | `phys-uniformly-acc` | v₀=2、a=2 | v(3)=8 m/s，x(3)=15 m | v=v₀+at 同式 |
| P6 | `phys-collision` | m₁=m₂=2、v₁=4、mode=0 | 弹性等质量交换速度（0 / 4 m/s）；动量 8 kg·m/s、动能 16 J 守恒 | 同式 |
| P7 | `phys-decay` | N₀=1000、T½=5 | N(5)=500，N(10)=250 | N=N₀·(1/2)^(t/T½) 同式 |
| P8 | `phys-interference` | λ=1、d=5、L=30 | 条纹间距 Δx=λL/d=6（模型单位）；Δr=kλ 加强 | 同式 |
| M1 | `math-func-quadratic` | a=1、b=0、c=0 | 顶点 (0,0)，y(2)=4 | `expr` 求值一致 |
| M2 | `math-solid-tetra` | a=3 | V=√2/12·a³≈3.18，h=a√(2/3)≈2.45 | 同式 |
| M3 | `math-conic-hyperbola-asym` | a=2、b=1 | 渐近线 y=±(b/a)x=±0.5x，c=√5≈2.24，e≈1.12 | 同式 |
| M4 | `math-conic-parabola-focus` / `-up` | p=2 | x²=4y，焦点 (0,1)，准线 y=−1 | 同式（两样本同口径） |
| M5 | `math-chart-normal` | μ=0、σ=1 | P(μ±σ)≈68.27%，峰值 1/√(2π)≈0.399 | X ~ N(μ, σ²) 同式 |
| M6 | `math-conic-ellipse-focus` | a=4、b=3 | c=√(a²−b²)=√7≈2.65，e≈0.66 | 同式 |
| M7 | `math-func-cubic` | a=1、b=0、c=0 | y(2)=8，y′=3x²，奇函数 | `expr` 求值一致 |
| C1 | `chem-electrolysis-water` | c=0.5、prog=50 | 2H₂O = 2H₂↑ + O₂↑ 配平（H 4、O 2），H₂:O₂ 体积比 2:1 | 同式 |
| C2 | `chem-h2-burn` / `chem-neutralization` / `chem-caco3-hcl` | c=2 / 0.5 / 1 | 三式均配平：2H₂+O₂=2H₂O；HCl+NaOH=NaCl+H₂O；CaCO₃+2HCl=CaCl₂+H₂O+CO₂↑（离子式 CaCO₃+2H⁺=Ca²⁺+H₂O+CO₂↑） | 同式 |
| C3 | `chem-nacl` | n=2 | 晶胞 4 Na⁺ + 4 Cl⁻、配位数 6；由 a=563 pm 反算密度 ≈2.18 g/cm³，与 NaCl 实际密度 2.16 g/cm³ 相符 | 同式 |
| B1 | `bio-dna` | turns=2、bp=10 | 每对转 36°，螺距 3.4 nm / 10 对 | 同式 |
| B2 | `bio-photosynthesis` | phase=0、light=2 | 方程式两边 C 6、H 12、O 18 配平 | 同式 |
| B3 | `bio-nerve` / `bio-mitosis-3d` / `bio-genetic-code` / `bio-hormone` | 默认 | 电位摆幅 −70→+30 mV 共 100 mV；中期（46，92，4C）；密码子 4³=64 种；血糖默认 5.5 mmol/L 在 3.9–6.1 正常区间内 | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 25 处
  `axesNode(...)` / `axesDraws(...)` 调用（iOS `True3DViews.swift:1031` 起、
  Android `True3DView.kt` 对应处，含 `bio3d` 顶层 1 处），加 2 处手动坐标系
  （`field3d`、`groove3d`，成组 `name == "coords"` / `kind == "coords"`），
  合计 27/27 场景均受坐标系开关控制，默认关（`flags.coords = false` 两端一致）。
- **O2 点位字母开关**：iOS `flags.letters` 默认开，`lbl-letter` 节点按开关
  隐藏（`True3DViews.swift:905`）；Android `true3DLetterLines(model, params)`
  在位（`True3DView.kt:5151`，27 个场景字母行齐全，含 v9.27 圆锥截面
  实时参数文案），读数面板按 `flags.letters` 显示/隐藏（`:5224`），
  与数值开关相互独立。两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系
  （iOS `:4340`、Android `:3693` 附近），其后 18 个 shape 分支
  （`dna`/`dna-replication` 合并为 1 分支，其余 17 个各 1 分支：
  gene-expression、genetic-code、blood-type、mendel、evolution、cell、
  photosynthesis、respiration、meiosis、immunity、hormone、nerve、
  ecosystem、energy-flow、population、phototropism、protein）
  两端逐一对应，覆盖全部 19 个 bio3d 模型（含化学 `chem-protein`）。

## 4. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本口径与历轮一致（本轮 `/tmp/v938_audit.py` 等，未入仓）：

- 计数：batch1–7 = 13/10/35/31/28/50/18，合计 185；分科 math 69 /
  chem 50 / physics 47 / bio 19；地理 2D 16（subject 全为 geo）。
  id 全库唯一 201，0 重复。
- 结构：185 个真 3D 均为 13 键（`id/kind/subject/grade/name/kw/desc/
  formula/point/q/params/data/engine`），`engine=scenekit` 185/185；
  16 个地理 2D 为 12 键（无 `engine`，属 2D 设计）；全部字段 0 缺失/空。
- steps：真 3D 分布 183×4、1×5、1×7；地理 16×6。formula 0 空。
- 参数：真 3D 423 个 + 地理 32 个参数，键集均为 `{k,label,min,max,step,def}`，
  同模型内 k 0 重复，默认值全部在 [min, max] 内；步进网格仅 1 处例外
  （`phys-ideal-gas` 的 V 默认 22.4、step 1，见 §8 观察项 2）。
- 场景：27 个真 3D 场景（curve3d 51、bio3d 19、mol3d 17、solid3d 15、
  beaker3d 13 等）；地理 4 个场景（globe 6、atmosphere 4、mountain 4、water 2）。
  无 shape 键 11 个，均为单形状场景设计。
- 分子：17 个 mol3d 模型 atoms/bonds 索引全部合法，键级 ∈ {1,2,3}，
  唯一例外 `chem-hbond` 氢键 type 0（虚线，设计如此）。
- 函数：19 个 `expr` 模型默认参数求值，5 个定义域/渐近线模型在样本点
  出现预期无定义（log-shift、sqrt-shift、hook、reciprocal、frac-linear），
  与 V927 口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 demo-packs 数据 JSON 中 0 命中。
- 三镜像：`shared-data` 共 297 个文件，其中数据文件与 Android
  `assets/`、iOS `Resources/` 两镜像逐文件 md5 一致，0 不一致；
  32 个仅存于 shared-data 的文件均为报告 .md、审计脚本与
  `questions/vector-bank.json`（iOS 镜像另有根目录 `vector-bank.json`），
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7 `d252fe7a`、
  demo-geo `d5e0d32a`、papers-index `ef8add47`、papers-structured/index
  `af97a5fc`、mock index `80db6ede`、review-catalog `ad588f1c`、
  review-lessons `3de2aef7`、formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 805 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身
（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 502 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文 |
| 2 模拟卷 README + PENDING 历史 | 31 | mock README 27 + PENDING 4，均为历史日志 |
| 3 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词（如“语文课”语境），非语文题 |
| 4 模拟卷 index.json | 51 | 17×3 镜像，批次日志“语文零新增”等 |
| 5 模拟卷数据文件 | 117 | answerNote 等“语文零新增”注记，×3 镜像 |
| 6 OCR 依赖与测试 | 23 | ML Kit 中文 OCR（gradle 1 + `PhotoSolveService.kt` 2）+ 测试注释/函数名 20 |
| **合计** | **805** | |

**live 残留 0**：全部 JSON 中 `"subject": "语文"` 命中 0（27 处命中全在 .md
报告正文）；papers-index 483 条分科为物理 296 / 化学 56 / 数学 53 /
生物 49 / 英语 29，语文 0；真题结构化 178 套、模拟卷 75 套分科均无语文；
review-catalog 科目为 physics/math/chem/bio/geo，无语文；formulas 140 条
为 math/physics/chem，无语文；Swift 源码 0 处，Kotlin 主源码 2 处均为
ML Kit 中文 OCR 识别器引用，属 OCR 依赖、非语文题目数据；无语文数据文件。

## 6. 地理核验（grep 实测 548 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 304 | 各轮 REVIEW / REPORT 正文（含地理删除报告） |
| 2 README + PENDING | 34 | mock README 24、根 README 2、android README 3、ios README 2、PENDING 3 |
| 3 模拟卷 index.json | 159 | 53×3 镜像：批次日志、excluded/gaps 中的地理条目说明 |
| 4 真题/模拟数据内容 | 30 | 生物/化学/英语题干中的“地理”一词（如“地理隔离”“地理标志”），非地理题 |
| 5 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 6 代码/测试 | 15 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 1 处 |
| **合计** | **548** | |

### 6a. 保留项逐项核验——全部在位（本 worktree 实测）

- 地理菜单 64 模块：`review-catalog.json` 中 id 801–864，subject=geo，
  按册计数必修一 18 / 必修二 13 / 选必一 18 / 选必二 9 / 选必三 6，合计 64；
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
  （rotation/revolution/daylength/climate）svg 为空，靠场景渲染（见 §8 观察项 3）。
- 代码侧保留入口在位：Android `DemoScreen.kt:243` 科目筛选含 geo、
  `HomeScreen.kt:429` geo→地理映射；iOS `Stores.swift` 科目顺序含地理。
  测试 `PhotoSolveProtocolV931Test` 以“地理”作未知学科回落到数学的用例，
  属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

全部 JSON 中 `"subject": "地理"` 命中 0（12 处命中全在 .md 报告正文）；
papers-index 483 条无地理；真题结构化 178 套（物理 110 / 数学 20 /
化学 20 / 英语 16 / 生物 12）、模拟卷 75 套（生物 21 / 化学 17 /
数学 16 / 物理 16 / 英语 5）均无地理；question-manifest
（builtin 1 / downloadable 16 / pdfPacks 2）科目为物理/数学/化学，无地理；
demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. PENDING 对账（合入前基线口径，闭合）

- 实测：`papers-structured/index.json` 178 套，`totalQuestions` 字段 3747，
  各套 count 合计 3747，逐文件 questions 实数合计 3747，三者一致，0 不符；
  目录内 JSON（除 index）178 个与 index 条目一一对应，无孤儿文件。
- 对账：目标 211 套 = 已结构化 178 + 待 33；待 33 = gaps 2
  （2025 上海物理、2024 浙江生物，无可用公开全文，留 gaps 未编造）
  + 2020 批次 10 + 2019/2018/2017 各 7。2021 批次已于 v9.37 收尾。
  PENDING.md 顶部段落口径（178 套 / 3747 题 / 剩余 33）与实测一致。
- 模拟卷旁证：mock index 75 套 / 结构化 68 套 / 1252 题
  （数学 235、英语 223、物理 244、化学 242、生物 308），
  逐文件实数 1252，与 v9.37 报告一致；语文/地理零新增。

## 8. 观察项（4 条，均非返工，未改数据）

1. **PENDING 章节滞后**：PENDING.md 顶部段落已更新至 178/3747/33，但
   “## 已结构化（160 套 / 3396 题）”节仍为 160 条（缺 v9.29–v9.37 的 18 套），
   “## 待结构化（51 套）”节 144 条中标“待结构化”36 条，其中 2021 福建/
   辽宁/重庆物理 3 套已于 v9.37 入库仍标待，扣除后真待 33 与对账一致。
   建议下轮入库时顺带刷新两节标题与条目；本轮只写报告，未改 PENDING。
2. **理想气体默认值离网格**：全库 455 个参数中仅 `phys-ideal-gas` 的
   V 默认 22.4（摩尔体积）不在 step=1 的网格上；滑杆拖动后无法回到 22.4。
   属既有设计取舍，记录备查。
3. **地理 2D 中 4 个 svg 为空**：geo-rotation / geo-revolution /
   geo-daylength / geo-climate 的 `data.svg` 为空字符串，靠 globe 场景渲染；
   若 svg 是无场景时的兜底图，这 4 个无兜底。无真机无法确认实际呈现，
   不声称有问题，记录备查。
4. **抽查队列口径**：分层最久队列与 v9.30 起的 batch 顺序队列并行，
   两队列样本会交叉（如 batch3 前 12 个已顺序复抽、物理最久队列已跳过）。
   下轮建议协调人定单一队列，避免重复复抽同一批。

## 9. 分支

- 分支 `v938-review`，基线 `origin/main = 0b51107`，本报告为唯一改动文件
  （`shared-data/demo-packs/V938-REVIEW.md`），push 该分支，不合入 main。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3 未动。
