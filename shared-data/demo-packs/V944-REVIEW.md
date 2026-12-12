# StudyBot v9.44 Lane D：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = 3b2eedf`（v9.43 合入后；本地旧检出 `2cc9540` 含地理旧数据，
  未作准据）。分支 `v944-review`，独立 worktree `app-native-v944-review`，
  自 `origin/main` 新建（先 `git fetch` 确认基线一致）。
- 范围：只写本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3 文件未动；
  未发 IPA/APK、未付费、未动账单。
- 结论：分层抽查 **32 个全部通过（0 新增返工）**；公式独立复算 20 项全部吻合；
  O1–O3 回归全部通过；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题
  （观察项 4 条见 §8，均非模型返工）；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条 / 2D 图 16 个）逐项核验在位；
  PENDING 对账闭合（已结构化 207 套 / 4192 题、待 4 套、目标 211 套；
  模拟卷 97 套 / 1774 题）。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有“通过”均为
  代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，全部复抽，0 返工）

四科样本池均已枯竭（185 个已全部逐项深抽过一遍），本轮 32 个**全部为复抽并在此
明示**，不声称是新样本。取样按单一复抽队列顺延：以 V943 报告预告的顺延起点为
各科队首（物理 `phys-standing-wave`/`phys-doppler` 起、数学
`math-sphere-frustum-3d` 起、化学 `chem-mg-hcl`/`chem-neutralization` 起、
生物 `bio-energy-flow`/`bio-population` 起），其余名额按同组/batch 顺序顺延补齐，
必查返工项（氢键、离子晶格、DNA、光合作用、神经脉冲、有丝分裂）强制入选，
占位时替换该科队列末位。

| 学科 | 抽查模型（8 个/科，全部复抽） | 结果 |
|---|---|---|
| 物理 | `phys-standing-wave`、`phys-doppler`、`phys-pressure`、`phys-decay`、`phys-adiabatic`、`phys-carnot`、`phys-newton2`、`phys-uniformly-acc` | 通过 |
| 数学 | `math-sphere-frustum-3d`、`math-solid-cone`、`math-solid-cylinder`、`math-solid-sphere`、`math-solid-tetra`、`math-solid-octa`、`math-solid-frustum`、`math-solid-cube-section` | 通过 |
| 化学 | `chem-mg-hcl`、`chem-neutralization`、`chem-photosynthesis`、`chem-respiration`、`chem-salt-hydrolysis`、`chem-esterification` | 通过 |
| 化学（必查） | `chem-hbond`（氢键）、`chem-nacl`（离子晶格） | 通过 |
| 生物 | `bio-energy-flow`、`bio-population`、`bio-dna-replication`、`bio-phototropism` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

下一轮队列顺延：物理 `phys-friction`/`phys-momentum-theorem` 起，
数学 `math-solid-cuboid`/`math-solid-prism-tri` 起，
化学 `chem-benzene-nitration`/`chem-corrosion` 起，
生物队列已至队尾（`bio-phototropism` 后回绕至 `bio-gene-expression`/
`bio-genetic-code` 起，必查项仍每轮强制入选）。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android `True3DView.kt` 两端
  均有分发分支；形状字面量两端均在位，设计例外与历轮口径一致——
  `chem-hbond`（`mol3d` 通用渲染，`buildMol` 两端直接读 `atoms`/`bonds`，
  不按 shape 分支）、`bio-mitosis-3d`（单形状场景，无 shape 键）、
  `phys-decay`（`decay3d` 为单模型场景，两端按 scene 直达 `buildDecay()`，
  shape 键 `decay` 不参与分支，属单形状设计）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，0 缺失；
  默认值均在 [min, max] 内且落在步进网格（全库口径见 §4）。
- 文案：32 个样本 `steps` 均为 4 条，`formula`/`desc`/`point`/`q` 均非空；
  必查项文案与课本一致——氢键 O—H…O（`chem-hbond`，氢键在 `bonds` 中
  type 0 表示虚线，属设计；原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、
  O—H=0.96 Å、键角 104.5°，与 note 一致）；NaCl 配位数 6、晶胞含 Na⁺ 4 /
  Cl⁻ 4、a=563 pm；DNA 反向平行、A—T 2 个氢键 / G—C 3 个氢键、
  螺距 3.4 nm / 10 对碱基、直径 2 nm；光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂
  （光反应供 ATP 与 NADPH）；神经静息电位约 −70 mV（外正内负）、
  动作电位峰值约 +30 mV、电信号 → 化学信号 → 电信号；
  有丝分裂默认 phase=2（中期）46 条染色体。

## 2. 公式独立复算（默认参数，20 项全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-standing-wave` | L=1 m、n=2 | λₙ=2L/n=1 m，波节 3 个、波腹 2 个；代码波速口径 v=100 m/s 时 f=v/λ=100 Hz | 同式（`standingWave(L:n:)`） |
| P2 | `phys-doppler` | f₀=800 Hz、v_s=20 m/s | 靠近 f′=800×340/(340−20)=850 Hz（变高），远离 800×340/(340+20)≈756 Hz（变低） | 同式（`dopplerF(f0:vs:)`，v=340 m/s） |
| P3 | `phys-pressure` | F=50 N、S=0.05 m² | p=F/S=1000 Pa；F 一定时 S 越小 p 越大 | 同式 |
| P4 | `phys-decay` | N₀=1000、T½=5 | t=T½ 时 N=500，t=2T½ 时 N=250，每过一个半衰期减半 | 同式 |
| P5 | `phys-adiabatic` | p=100、V=2 | Q=0 ⇒ ΔU=W：外界压缩 W>0 内能增、膨胀 W<0 内能减 | 同式 |
| P6 | `phys-carnot` | T_H=600 K、T_C=300 K | η=1−T_C/T_H=50%（须用开尔文温度） | 同式 |
| P7 | `phys-newton2`/`phys-uniformly-acc` | F=10 N、m=2 kg；v₀=2、a=2 | a=F/m=5 m/s²；v=v₀+at，t=3 s 时 v=8 m/s、x=v₀t+½at²=15 m | 同式 |
| M1 | `math-sphere-frustum-3d` | R=2、r=1、h=3 | 外接球心距下底 x=(r²−R²+h²)/2h=1，R球=√(R²+x²)=√5≈2.24（上底验算 √(r²+(h−x)²)=√5 一致）；母线 l=√((R−r)²+h²)=√10≈3.16≠R+r=3，无内切球 | 同式 |
| M2 | `math-solid-cone`/`math-solid-cylinder` | r=2、h=4 | 圆锥 V=⅓πr²h≈16.76、l=√(r²+h²)≈4.47、S侧=πrl≈28.10；圆柱 V=πr²h≈50.27、S侧=2πrh≈50.27 | 同式 |
| M3 | `math-solid-sphere` | r=3 | S=4πr²≈113.10，V=4⁄3πr³≈113.10（r=3 时数值巧合相等） | 同式 |
| M4 | `math-solid-tetra`/`math-solid-octa` | a=3 | 正四面体 V=√2/12·a³≈3.18、高=√(2/3)a≈2.45；正八面体 V=√2/3·a³≈12.73（为同棱长正四面体的 4 倍） | 同式 |
| M5 | `math-solid-frustum` | r=1、R=3、h=3 | V=⅓πh(R²+Rr+r²)=13π≈40.84，母线 l=√((R−r)²+h²)=√13≈3.61 | 同式 |
| M6 | `math-solid-cube-section` | a=3、t=0.5 | 截面边数 ∈ {3,4,5,6}（三角形至六边形），体对角线 a√3≈5.20 | 同式 |
| C1 | `chem-mg-hcl` | c=1、prog=50 | Mg+2H⁺=Mg²⁺+H₂↑ 配平；活动性 Mg>Al，与酸反应更剧烈 | 同式 |
| C2 | `chem-neutralization`/`chem-salt-hydrolysis` | c=0.5 | HCl+NaOH=NaCl+H₂O 1∶1，酚酞终点浅红 30 s 不褪；CH₃COO⁻+H₂O⇌CH₃COOH+OH⁻，溶液呈碱性 | 同式 |
| C3 | `chem-photosynthesis`/`chem-respiration` | 默认 | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 与 C₆H₁₂O₆+6O₂=6CO₂+6H₂O 两边 C6/H12/O18 均配平，互为逆过程（场所/条件不同） | 同式 |
| C4 | `chem-esterification`/`chem-hbond`/`chem-nacl` | 默认 / n=2 | CH₃COOH+C₂H₅OH⇌CH₃COOC₂H₅+H₂O（浓硫酸催化、吸水，可逆）；氢键几何见 §1；NaCl 由 a=563 pm 反算密度≈2.18 g/cm³（实际 2.16） | 同式 |
| B1 | `bio-energy-flow` | level=0 | 生产者 100 → 初级消费者 10–20 → 次级消费者 1–4，传递效率 10%–20%、单向逐级递减 | 同式 |
| B2 | `bio-population`/`bio-dna-replication`/`bio-phototropism` | K=500、t=5；默认 | S 形趋近 K=500、K/2=250 时增长速率最大，J 形 Nₜ=N₀λᵗ；半保留复制子代 DNA=母链+新链；单侧光下背光侧生长素多、向光弯曲 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis`/`bio-nerve`/`bio-mitosis-3d` | 默认 | 每对转 36°、螺距 3.4 nm/10 对；光合式两边 C6/H12/O18 配平；电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期 92 条 | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处调用，
  含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、`groove3d`，
  成组 `name == "coords"` / `kind == "coords"`），合计 27/27 场景均受
  坐标系开关控制，默认关（iOS `True3DViews.swift:740` `coords = false`、
  Android `True3DView.kt:603` `coords: Boolean = false`，两端一致）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点隐藏逻辑在位
  （`True3DViews.swift:905`）；Android `true3DLetterLines(model, params)` 在位
  （`True3DView.kt:5151`），读数面板按 `flags.letters` 显示/隐藏，
  与数值开关相互独立。两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系
  （iOS `True3DViews.swift:4337` 定义、`:4340` 调用；Android
  `True3DView.kt:3691` 定义、`:3694` 调用），其后 18 个 shape 分支
  （`dna`/`dna-replication` 合并为 1 分支，其余 17 个各 1 分支）两端逐一对应，
  19 个 bio3d 模型 shape 字面量两端全部在位（含化学 `chem-protein`）。

## 4. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本口径与历轮一致（本轮 `/tmp/v944/audit.py`、`/tmp/v944/sample.py`，未入仓）：

- 计数：batch1–7 = 13/10/35/31/28/50/18，合计 185；分科 math 69 /
  chem 50 / physics 47 / bio 19；地理 2D 16（subject 全为 geo）。
  id 全库唯一 201，0 重复。
- 结构：185 个真 3D 均为 13 键（`id/kind/subject/grade/name/kw/desc/
  formula/point/q/params/data/engine`），`engine=scenekit` 185/185；
  16 个地理 2D 为 12 键（无 `engine`，属 2D 设计）；全部字段 0 缺失/空。
- steps：真 3D 分布 183×4、1×5、1×7；地理 16×6，phases 16×5。formula 0 空。
- 参数：真 3D 423 个 + 地理 32 个参数，键集均为 `{k,label,min,max,step,def}`，
  同模型内 k 0 重复，默认值全部在 [min, max] 内；步进网格仅 1 处例外
  （`phys-ideal-gas` 的 V 默认 22.4、step 1，见 §8 观察项 1）。
- 场景：27 个真 3D 场景（curve3d 51、bio3d 19、mol3d 17、solid3d 15、
  beaker3d 13 等）；地理 16 个均为 diagram 2D。无 shape 键 11 个，
  均为单形状场景设计。
- 分子：mol3d 模型 atoms/bonds 索引全部合法，键级 ∈ {1,2,3}，
  唯一例外 `chem-hbond` 氢键 type 0（虚线，设计如此）。
- 函数：19 个 `expr` 模型，定义域/渐近线模型在样本点出现预期无定义，
  与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 demo-packs 数据 JSON 中 0 命中。
- 三镜像：`shared-data` 共 354 个文件（上轮 350，+4 为 v9.43 新增模拟卷
  3 套 + V943 报告 1 份），其中 317 个数据文件与 Android `assets/`
  逐文件 md5 一致、316 个与 iOS `Resources/` 一致，0 不一致；仅存于
  shared-data 的 37/38 个文件均为报告 .md、审计脚本与 mock/PENDING 等文档，
  iOS 镜像另有根目录 `vector-bank.json`，属既有布局。
  抽样 md5 前缀：batch1 `8aa22eac`、batch7 `d252fe7a`、demo-geo `d5e0d32a`、
  papers-index `5a3a91b6`、papers-structured/index `88c4a5c6`、
  mock index `edabcb51`、review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 940 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身
（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 601 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文 |
| 2 模拟卷 README + PENDING 历史 | 37 | 均为历史日志 |
| 3 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词，非语文题 |
| 4 模拟卷 index.json | 69 | 23×3 镜像，批次日志“语文零新增”等 |
| 5 模拟卷数据文件 | 123 | answerNote 等“语文零新增”注记，×3 镜像 |
| 6 OCR 依赖与测试 | 29 | ML Kit 中文 OCR + 测试注释/函数名 |
| **合计** | **940** | |

与上轮对账：917 → 940，**+23 全部可解释**——报告类 +14
（V943-REVIEW 本身 14）、README/PENDING 历史日志 +1、
mock index 批次日志 +3（1 条×3 镜像）、OCR/测试 +5
（v9.43 新增拍照解题测试文件 `PhotoSolveProtocolV943Test.kt` 5 处）；
英语真题、模拟卷数据两类与上轮逐行相同，0 新增 live 内容。

**live 残留 0**：全部数据 JSON 中 subject=语文 命中 0（字面命中仅在 .md
报告正文引用检查模式本身）；papers-index 505 条分科为物理 302 / 化学 61 /
数学 59 / 生物 51 / 英语 32，语文 0（上轮 502 条，+3 为 v9.43 模拟卷
3 套的搜索索引条目，物理 +2、数学 +1）；真题结构化 207 套、模拟卷 97 套
分科均无语文；review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 775 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 513 | 各轮 REVIEW / REPORT 正文（含地理删除报告） |
| 2 模拟卷 README + PENDING | 32 | 历史日志与保留说明 |
| 3 模拟卷 index.json | 177 | 59×3 镜像：批次日志、excluded/gaps 中的地理条目说明 |
| 4 真题/模拟数据内容 | 30 | 生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”），非地理题 |
| 5 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 6 代码/测试 | 17 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 |
| **合计** | **775** | |

与上轮对账：739 → 775，**+36 全部可解释**——报告类 +32
（V943-REVIEW 本身 32）、README/PENDING +1、mock index 批次日志 +3
（1 条×3 镜像）；数据内容、保留项、代码三类与上轮逐行相同，
0 新增 live 内容。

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
  （rotation/revolution/daylength/climate）svg 为空，靠场景渲染（见 §8 观察项 2）。
  三镜像 md5 一致（`d5e0d32a`，见 §4）。
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射；
  iOS 科目顺序含地理。未知学科回落测试以“地理”作回落用例，
  属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

全部数据 JSON 中 subject=地理 命中 0（字面命中仅在 .md 报告正文）；
papers-index 505 条无地理；真题结构化 207 套（物理 139 / 数学 20 /
化学 20 / 英语 16 / 生物 12）、模拟卷 97 套（生物 23 / 数学 22 /
物理 22 / 化学 22 / 英语 8）均无地理；question-manifest 科目为物理/数学/化学，
无地理；demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. PENDING 对账（闭合）

- 实测：`papers-structured/index.json` 207 套，`totalQuestions` 字段 4192，
  各套 count 合计 4192，逐文件 questions 实数合计 4192，三者一致，0 不符；
  目录内 JSON（除 index）207 个与 index 条目一一对应，无孤儿文件。
- 对账：目标 211 套 = 已结构化 207 + 待 4；待 4 = gaps 2
  （2025 上海物理、2024 浙江生物 6 月卷，无可用公开全文，留 gaps 未编造）
  + 2020 山东/海南物理 2 套（无可完整核实的公开全文）。
  PENDING.md 顶部段落、两节标题（`PENDING.md:8`“已结构化（207 套 / 4192 题）”、
  `:175`“待结构化（4 套）”）与 v9.43 记账口径与实测一致。
- 模拟卷旁证：mock index 97 套 / 结构化 90 套 / 1774 题
  （数学 362、物理 364、生物 350、英语 355、化学 343），
  逐文件实数 1774，index totals/perSubject 与实测一致；语文/地理零新增。
- 演练页动态计数在位：双端均显示“目标 211 套中尚未结构化”
  （iOS `SearchViews.swift:312`、Android `SearchScreen.kt:210`），
  现显示待结构化 4 套，与实测一致，无硬编码滞后。

## 8. 观察项（4 条，均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续）：全库 455 个参数中仅 `phys-ideal-gas` 的
   V 默认 22.4（摩尔体积）不在 step=1 的网格上；滑杆拖动后无法回到 22.4。
   属既有设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation / geo-revolution /
   geo-daylength / geo-climate 的 `data.svg` 为空字符串，靠 globe 场景渲染；
   若 svg 是无场景时的兜底图，这 4 个无兜底。无真机无法确认实际呈现，
   不声称有问题，记录备查。
3. **单形状场景 shape 键冗余**：`phys-decay` 的 `data.shape="decay"` 两端均不
   按 shape 分支（`decay3d` 单模型场景按 scene 直达）；与 `chem-hbond`、
   `bio-mitosis-3d` 同属设计例外，记录备查，不算返工。
4. **抽查队列**：本轮按 V943 预告起点顺延取样，样本仍全部为复抽并已明示；
   生物队列已回绕，建议后续继续以单一复抽队列程序化重算为准，
   预告段不计入末次深抽出现。

## 9. 分支

- 分支 `v944-review`，基线 `origin/main = 3b2eedf`，本报告为唯一改动文件
  （`shared-data/demo-packs/V944-REVIEW.md`），push 该分支，不合入 main。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3 未动。
