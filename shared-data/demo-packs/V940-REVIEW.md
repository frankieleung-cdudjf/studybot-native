# StudyBot v9.40 Lane E：真 3D 抽查 + 语文/地理零残留复核报告

- 基线：`origin/main = c9ea54e`（v9.39 合入后；本地旧检出 `2cc9540` 未作准据）。
  分支 `v940-review`，独立 worktree `app-native-v940-review`，自 `origin/main` 新建。
- 范围：只写本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）未动；
  未发 IPA/APK、未付费、未动账单。
- 结论：分层抽查 **32 个全部通过（0 新增返工）**；公式独立复算 20 项全部吻合；
  O1–O3 回归全部通过；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题
  （观察项 4 条见 §8，均非返工）；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条 / 2D 图 16 个）逐项核验在位；
  PENDING 对账闭合（已结构化 192 套 / 3964 题、待 19 套、目标 211 套）。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有“通过”均为
  代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，全部复抽，0 返工）

四科样本池均已枯竭（185 个已全部深抽），本轮 32 个**全部为复抽并在此明示**，
不声称是新样本。单一复抽队列口径与 v9.39 相同：以历轮抽查报告
（V910–V939、docs-v923）中模型 id 末次出现轮次为“末次深抽”代理
（V939 报告的“下一轮队列顺延”预告行不计入出现），并把 v9.30–v9.37 的
batch 顺序复抽（batch1 全部 13 个、batch2 全部 10 个、batch3 前 12 个）
按其实际轮次并入同一队列取最大值；每科取最久者 8 个，必查返工项
（氢键、离子晶格、DNA、光合作用、神经脉冲、有丝分裂）强制入选，
占位时替换该科最久队列末位。本轮按此口径程序化重算队列，与 V939
预告的顺延起点略有出入（重算发现 `phys-harmonic`/`phys-doppler`、
化学 V923 组等更久未抽者），以重算结果为准并在此明示。

| 学科 | 抽查模型（8 个/科，全部复抽） | 末次深抽 | 结果 |
|---|---|---|---|
| 物理 | `phys-harmonic` | V925 | 通过 |
| 物理 | `phys-doppler` | V926 | 通过 |
| 物理 | `phys-lens`、`phys-pressure`、`phys-pv` | V927 | 通过 |
| 物理 | `phys-field-composite-3d`、`phys-groove-momentum-3d` | batch1 顺序复抽 | 通过 |
| 物理 | `phys-bfield` | batch2 顺序复抽 | 通过 |
| 数学 | `math-solid-pyramid-quad` | V919 | 通过 |
| 数学 | `math-chart-arith-sum`、`math-solid-prism-tri` | V920 | 通过 |
| 数学 | `math-conic-parabola-down`、`math-func-sincos-sum`、`math-solid-octa`、`math-solid-pyramid-tri`、`math-vector-coord` | V921 | 通过 |
| 化学 | `chem-graphite`、`chem-mgo`、`chem-n2`、`chem-nitric-acid`、`chem-o2`、`chem-pcl3` | V923 | 通过 |
| 化学（必查） | `chem-hbond`（氢键）、`chem-nacl`（离子晶格） | 每轮必查项 | 通过 |
| 生物 | `bio-dna-replication`、`bio-energy-flow`、`bio-evolution` | V926 | 通过 |
| 生物 | `bio-blood-type` | V927 | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 每轮必查项 | 通过 |

下一轮队列顺延：物理 batch2 顺序组其余（`phys-efield` 等）起，
数学 `math-conic-line-circle` 等 V922 组起，化学 `chem-rate-energy`/
`chem-seawater`（V923）起，生物 `bio-gene-expression` 等 V927 组起。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android `True3DView.kt` 两端
  均有分发分支；形状字面量两端均在位，设计例外与历轮口径一致——
  `chem-n2`/`chem-o2`/`chem-pcl3`/`chem-hbond`（`mol3d` 通用渲染，
  `buildMol` 两端直接读 `atoms`/`bonds`，不按 shape 分支）、
  `phys-field-composite-3d`/`phys-groove-momentum-3d`/`bio-mitosis-3d`
  （单形状场景，无 shape 键）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，0 缺失；
  默认值均在 [min, max] 内且落在步进网格（全库口径见 §4）。
- 文案：32 个样本 `steps` 为 4 条（`phys-groove-momentum-3d` 7 条，属设计），
  `formula`/`desc`/`point`/`q` 均非空；必查项文案与课本一致——
  氢键 O—H…O（`chem-hbond`，氢键在 `bonds` 中 type 0 表示虚线，属设计）；
  NaCl 配位数 6、晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；
  DNA 反向平行、A—T 2 个氢键 / G—C 3 个氢键、螺距 3.4 nm / 10 对碱基、
  直径 2 nm；光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂（光反应供 ATP 与 NADPH）；
  神经静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV、
  电信号 → 化学信号 → 电信号；有丝分裂默认 phase=2（中期）46 条染色体。

## 2. 公式独立复算（默认参数，20 项全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-harmonic` | A=0.3、T=2 s | ω=2π/T=π rad/s，x=0.3sin(πt) | 同式 |
| P2 | `phys-doppler` | f₀=800 Hz、vs=20 m/s | f′=800×340/(340−20)=850 Hz（声源靠近、频率升高） | 同式 |
| P3 | `phys-lens` | f=10 cm、u=30 cm | 1/v=1/10−1/30 ⇒ v=15 cm，放大率 0.50 | 同式 |
| P4 | `phys-pressure` | F=50 N、S=0.05 m² | p=F/S=1000 Pa | 同式 |
| P5 | `phys-pv` | p=100、V=2 | pV=200（等温 pV=C） | 同式 |
| P6 | `phys-field-composite-3d` | θ=90°、v=4、B=0.6、E=0 | E=0 时纯磁场回旋 r=mv/qB、T=2πm/qB；漂移 v=E/B=0 | 同式 |
| P7 | `phys-groove-momentum-3d` | v₀=8、m=1、M=3 | V₁=mv₀/(m+M)=2 m/s；h_max=v₀²/2g·M/(m+M)≈2.45 m（g=9.8） | 同式 |
| P8 | `phys-bfield` | I=5 A、r=5 cm | B=μ₀I/(2πr)=2.0×10⁻⁵ T=20 μT | 同式 |
| M1 | `math-solid-pyramid-quad` | a=3、h=4 | V=a²h/3=12 | 同式 |
| M2 | `math-chart-arith-sum` | a₁=1、d=1、n=5 | a₅=5，S₅=5(1+5)/2=15 | 同式 |
| M3 | `math-solid-prism-tri` | a=3、h=4 | V=(√3/4·a²)h≈15.59 | 同式 |
| M4 | `math-conic-parabola-down` | p=2 | x²=−4y，焦点 (0,−1)，准线 y=1 | 同式 |
| M5 | `math-func-sincos-sum` | a=1、b=1 | y=sin x+cos x=√2 sin(x+π/4)，振幅 √2 | `expr` 求值一致 |
| M6 | `math-solid-octa` | a=3 | V=√2/3·a³≈12.73 | 同式 |
| M7 | `math-solid-pyramid-tri` | a=3、h=3 | V=(√3/4·a²)h/3≈3.90 | 同式 |
| M8 | `math-vector-coord` | a=(2,1)、b=(1,2) | a+b=(3,3)，a·b=4（只用坐标运算与数量积，无超纲工具） | 同式 |
| C1 | `chem-graphite`/`chem-mgo`/`chem-nacl` | n=2 | 石墨层内 C—C 142 pm/120°、层距 335 pm；MgO 配位数 6、晶胞 4 Mg²⁺+4 O²⁻、a=421 pm 反算密度 ≈3.59 g/cm³（实际 3.58）；NaCl 由 a=563 pm 反算 ≈2.18 g/cm³（实际 2.16） | 同式 |
| C2 | `chem-n2`/`chem-o2`/`chem-pcl3` | rot=0、scale=1 | N≡N 三键、O=O 双键、PCl₃ 三角锥形键角约 100°（孤电子对） | atoms/bonds 索引合法 |
| C3 | `chem-nitric-acid`/`chem-hbond` | prog=50 / 默认 | 4NH₃+5O₂=4NO+6H₂O、3NO₂+H₂O=2HNO₃+NO 均配平；氢键 O—H…O 虚线 type 0 | 同式 |
| B1 | `bio-dna-replication`/`bio-energy-flow`/`bio-evolution`/`bio-blood-type` | 默认 | 半保留复制（母链+新链）；传递效率 10%–20%、单向逐级递减；进化实质为基因频率定向改变；IAi×ii → A:O=1:1 | 同式 |
| B2 | `bio-dna`/`bio-photosynthesis`/`bio-nerve`/`bio-mitosis-3d` | 默认 | 每对转 36°、螺距 3.4 nm/10 对；光合式两边 C6/H12/O18 配平；电位摆幅 −70→+30 mV 共 100 mV；中期 46 条染色体 | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处调用，
  含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、`groove3d`，
  成组 `name == "coords"` / `kind == "coords"`），合计 27/27 场景均受
  坐标系开关控制，默认关（iOS `True3DViews.swift:740` `coords = false`、
  Android `True3DView.kt:603` `coords: Boolean = false`，两端一致）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点隐藏逻辑在位；
  Android `true3DLetterLines(model, params)` 在位（`True3DView.kt:5151`），
  读数面板按 `flags.letters` 显示/隐藏，与数值开关相互独立。
  两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系
  （iOS `True3DViews.swift:4337`、Android `True3DView.kt:3691`），其后
  18 个 shape 分支（`dna`/`dna-replication` 合并为 1 分支，其余 17 个
  各 1 分支）两端逐一对应，19 个 bio3d 模型 shape 字面量两端全部在位
  （含化学 `chem-protein`）。

## 4. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本口径与历轮一致（本轮 `/tmp/v940_audit*.py`，未入仓）：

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
- 函数：19 个 `expr` 模型，定义域/渐近线模型在样本点出现预期无定义，
  与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 demo-packs 数据 JSON 中 0 命中。
- 三镜像：`shared-data` 共 324 个文件（上轮 310，+14 为 v9.39 新增真题 7 套 +
  模拟卷 6 套 + V939 报告 1 份），其中 290 个数据文件与 Android `assets/`、
  iOS `Resources/` 两镜像逐文件 md5 一致，0 不一致；34 个仅存于 shared-data
  的文件均为报告 .md、审计脚本与 `questions/vector-bank.json`
  （该文件仅 Android 镜像有，iOS 镜像另有根目录 `vector-bank.json`），属既有布局。
  抽样 md5 前缀：batch1 `8aa22eac`、batch7 `d252fe7a`、demo-geo `d5e0d32a`、
  papers-index `a6157645`、papers-structured/index `ae5c4738`、
  mock index `81edf6eb`、review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 854 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身
（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 537 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文 |
| 2 模拟卷 README + PENDING 历史 | 33 | 均为历史日志 |
| 3 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词，非语文题 |
| 4 模拟卷 index.json | 57 | 19×3 镜像，批次日志“语文零新增”等 |
| 5 模拟卷数据文件 | 123 | answerNote 等“语文零新增”注记，×3 镜像 |
| 6 OCR 依赖与测试 | 23 | ML Kit 中文 OCR + 测试注释/函数名 |
| **合计** | **854** | |

与上轮对账：827 → 854，**+27 全部可解释**——报告类 +17
（V939-REVIEW 本身 15 + V939-PAPERS-REPORT 1 + docs-v939-photosolve 1）、
README/PENDING 历史日志 +1、mock index 批次日志 +3（1 条×3 镜像）、
mock 数据注记 +6（v9.39 新增模拟卷注记 ×3 镜像）；英语真题、OCR/测试
两类与上轮逐行相同，0 新增 live 内容。

**live 残留 0**：全部 JSON 中 `"subject": "语文"` 命中 0；papers-index
494 条分科为物理 298 / 化学 58 / 数学 57 / 生物 49 / 英语 32，语文 0；
真题结构化 192 套、模拟卷 86 套分科均无语文；review-catalog 科目为
physics/math/chem/bio/geo，无语文；formulas 140 条为 math/physics/chem，
无语文；无语文数据文件。

## 6. 地理核验（grep 实测 624 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 373 | 各轮 REVIEW / REPORT 正文（含地理删除报告） |
| 2 README + PENDING | 35 | 历史日志与保留说明 |
| 3 模拟卷 index.json | 165 | 55×3 镜像：批次日志、excluded/gaps 中的地理条目说明 |
| 4 真题/模拟数据内容 | 30 | 生物/化学/英语题干中的“地理”一词（如“地理隔离”），非地理题 |
| 5 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 6 代码/测试 | 15 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 |
| **合计** | **624** | |

与上轮对账：587 → 624，**+37 全部可解释**——报告类 +34
（V939-REVIEW 本身 32 + V939-PAPERS-REPORT 1 + docs-v939-photosolve 1）、
mock index 批次日志 +3（1 条×3 镜像）；README/PENDING、数据内容、
保留项、代码四类与上轮逐行相同，0 新增 live 内容。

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
  三镜像 md5 一致（`d5e0d32a`，见 §4）。
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射；
  iOS 科目顺序含地理。未知学科回落测试以“地理”作回落用例，
  属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

全部 JSON 中 `"subject": "地理"` 命中 0；papers-index 494 条无地理；
真题结构化 192 套（物理 124 / 数学 20 / 化学 20 / 英语 16 / 生物 12）、
模拟卷 86 套（生物 21 / 数学 20 / 化学 19 / 物理 18 / 英语 8）均无地理；
question-manifest 科目为物理/数学/化学，无地理；
demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. PENDING 对账（闭合）

- 实测：`papers-structured/index.json` 192 套，`totalQuestions` 字段 3964，
  各套 count 合计 3964，逐文件 questions 实数合计 3964，三者一致，0 不符；
  目录内 JSON（除 index）192 个与 index 条目一一对应，无孤儿文件。
- 对账：目标 211 套 = 已结构化 192 + 待 19；待 19 = gaps 2
  （2025 上海物理、2024 浙江生物，无可用公开全文，留 gaps 未编造）
  + 2020 批次 3（上海/山东/海南，本地卷中文缺字待公开全文交叉核对）
  + 2018/2017 各 7。PENDING.md 顶部段落与两节标题
  （“已结构化（192 套 / 3964 题）”“待结构化（19 套）”）口径与实测一致，
  v9.39 报告所指章节滞后已在 v9.39 入库时刷新，本轮无过期注记需改。
- 模拟卷旁证：mock index 86 套 / 结构化 79 套 / 1544 题
  （英语 355、数学 319、生物 308、化学 278、物理 284），
  逐文件实数 1544，与 v9.39 报告一致；语文/地理零新增。

## 8. 观察项（4 条，均非返工，未改数据）

1. **iOS 关于页硬编码计数滞后（延续）**：`TextbookBrowserProfileViews.swift:389`
   关于文案写“真题索引 480 条”，实测 papers-index 已 494 条
   （上轮 488 条，差距扩大）；同句结构化套数/题数走动态计数、仅此一处硬编码。
   另 `Models.swift:65` 注释写“472 条”亦为过期记账。属文案记账过期，
   建议下轮顺带改为动态或更新数字；本轮只写报告，未改代码。
2. **理想气体默认值离网格**：全库 455 个参数中仅 `phys-ideal-gas` 的
   V 默认 22.4（摩尔体积）不在 step=1 的网格上；滑杆拖动后无法回到 22.4。
   属既有设计取舍，记录备查。
3. **地理 2D 中 4 个 svg 为空**：geo-rotation / geo-revolution /
   geo-daylength / geo-climate 的 `data.svg` 为空字符串，靠 globe 场景渲染；
   若 svg 是无场景时的兜底图，这 4 个无兜底。无真机无法确认实际呈现，
   不声称有问题，记录备查。
4. **抽查队列预告与重算口径差**：V939 报告预告的顺延起点
   （物理 `phys-pressure`/`phys-pv`、化学 `chem-c2h4` 组等）与本轮按
   末次出现代理程序化重算的最久队列不完全一致（重算含 docs-v923 与
   batch 顺序轮次，取到更久未抽者）。本轮以重算为准，样本仍全部为复抽；
   建议后续统一以程序化重算为准、不再手工预告。

## 9. 分支

- 分支 `v940-review`，基线 `origin/main = c9ea54e`，本报告为唯一改动文件
  （`shared-data/demo-packs/V940-REVIEW.md`），push 该分支，不合入 main。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3 未动。
