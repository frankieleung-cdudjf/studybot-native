# StudyBot v9.41 Lane E：真 3D 抽查 + 语文/地理零残留复核报告

- 基线：`origin/main = c211a89`（v9.40 合入后；本地旧检出 `2cc9540` 未作准据）。
  分支 `v941-review`，独立 worktree `app-native-v941-review`，自 `origin/main` 新建。
- 范围：只写本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）未动；
  未发 IPA/APK、未付费、未动账单。
- 结论：分层抽查 **32 个全部通过（0 新增返工）**；公式独立复算 20 项全部吻合；
  O1–O3 回归全部通过；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题
  （观察项 5 条见 §8，均非模型返工）；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条 / 2D 图 16 个）逐项核验在位；
  PENDING 对账闭合（已结构化 199 套 / 4068 题、待 12 套、目标 211 套，
  合入前基线口径）。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有“通过”均为
  代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，全部复抽，0 返工）

四科样本池均已枯竭（185 个已全部深抽），本轮 32 个**全部为复抽并在此明示**，
不声称是新样本。单一复抽队列口径与 v9.40 相同：以历轮抽查报告
（V910–V940、docs-v923）中模型 id 末次出现轮次为“末次深抽”代理
（各轮“下一轮队列顺延”预告段不计入出现），并把 v9.30–v9.37 的
batch 顺序复抽（batch1 全部 13 个、batch2 全部 10 个、batch3 前 12 个）
按其实际轮次并入同一队列取最大值；每科取最久者 8 个，必查返工项
（氢键、离子晶格、DNA、光合作用、神经脉冲、有丝分裂）强制入选，
占位时替换该科最久队列末位。本轮按此口径程序化重算队列，
与 V940 预告的顺延起点一致（物理 batch2 顺序组、数学 V922 组、
化学 `chem-rate-energy`/`chem-seawater`、生物 `bio-gene-expression` 组）。

| 学科 | 抽查模型（8 个/科，全部复抽） | 末次深抽 | 结果 |
|---|---|---|---|
| 物理 | `phys-efield`、`phys-em-induction`、`phys-freefall`、`phys-lens-concave`、`phys-lorentz`、`phys-ohm`、`phys-parallel`、`phys-refraction` | batch2 顺序复抽 | 通过 |
| 数学 | `math-conic-line-circle`、`math-conic-parabola-left`、`math-func-abs`、`math-func-comp-cos`、`math-solid-prism-hex`、`math-vector-add`、`math-vector-angle`、`math-vector-collinear` | V922 | 通过 |
| 化学 | `chem-rate-energy`、`chem-seawater` | V923 | 通过 |
| 化学 | `chem-ch4`、`chem-mg-hcl`、`chem-nh3`、`chem-c2h2` | V925/V926 | 通过 |
| 化学（必查） | `chem-hbond`（氢键）、`chem-nacl`（离子晶格） | 每轮必查项 | 通过 |
| 生物 | `bio-gene-expression`、`bio-immunity`、`bio-mendel` | V927 | 通过 |
| 生物 | `bio-cell-structure` | V938 | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 每轮必查项 | 通过 |

下一轮队列顺延：物理 `phys-series`（batch2 顺序组末位）及 batch3 前 12 个
（`phys-ac`、`phys-centripetal`、`phys-efield-lines` 等）起，
数学 `math-vector-dot`/`math-vector-proj`（V922）起，
化学 `chem-cao`/`chem-corrosion`（V926）起，
生物 `bio-genetic-code`/`bio-hormone`/`bio-phototropism`（V938）起。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android `True3DView.kt` 两端
  均有分发分支；形状字面量两端均在位，设计例外与历轮口径一致——
  `chem-ch4`/`chem-nh3`/`chem-c2h2`/`chem-hbond`（`mol3d` 通用渲染，
  `buildMol` 两端直接读 `atoms`/`bonds`，不按 shape 分支）、
  `chem-seawater`（`plant3d` 通用渲染，靠参数 `t` 切换提溴/提镁）、
  `phys-efield`/`phys-freefall`/`bio-mitosis-3d`（单形状场景，无 shape 键）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，0 缺失；
  默认值均在 [min, max] 内且落在步进网格（全库口径见 §4）。
- 文案：32 个样本 `steps` 为 4 条（`phys-em-induction` 5 条，属设计），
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
| P1 | `phys-efield` | Q=2、r=0.5 | E=kQ/r²=9.0×10⁹×2/0.25=7.2×10¹⁰ N/C（相对量纲口径同式） | 同式 |
| P2 | `phys-em-induction` | n=100、dB/dt=0.5 | E=nΔΦ/Δt，Φ=BS，导体棒 E=BLv | 同式 |
| P3 | `phys-freefall` | h=20 m、g=9.8 | t=√(2h/g)≈2.02 s，v=gt≈19.8 m/s | 同式 |
| P4 | `phys-lens-concave` | f=10 cm、u=20 cm | 凹透镜 f 取负：1/v=−1/10−1/20 ⇒ v≈−6.67 cm（正立缩小虚像） | 同式 |
| P5 | `phys-lorentz` | v=2、B=0.5 | f=qvB，r=mv/(qB)，左手定则判向 | 同式 |
| P6 | `phys-ohm` | U=6 V、R=10 Ω、Rh=5 Ω | I=U/R 口径；串入 Rh 时回路电流 6/(10+5)=0.40 A | 同式 |
| P7 | `phys-parallel` | U=6 V、R1=5 Ω、R2=10 Ω | R=10/3≈3.33 Ω，I1=1.2 A、I2=0.6 A（电流与电阻成反比） | 同式 |
| P8 | `phys-refraction` | θ1=30°、n=1.5 | sinθ2=sin30°/1.5 ⇒ θ2≈19.5° | 同式 |
| M1 | `math-conic-line-circle` | r=3、d=1 | d<r 相交，弦长 2√(r²−d²)=4√2≈5.66 | 同式 |
| M2 | `math-conic-parabola-left` | p=2 | y²=−4x，焦点 (−1,0)，准线 x=1 | 同式 |
| M3 | `math-func-abs` | a=1、b=0、c=0 | y=\|x\|，尖点 (0,0) | `expr` 求值一致 |
| M4 | `math-func-comp-cos` | a=1、b=1、c=0、d=0 | y=cos x，振幅 1，周期 2π | `expr` 求值一致 |
| M5 | `math-solid-prism-hex` | a=2、h=4 | V=(3√3/2·a²)h≈41.57 | 同式 |
| M6 | `math-vector-add`/`math-vector-angle` | a=(2,1)、b=(1,2)；a=(3,1)、b=(1,3) | a+b=(3,3)；cosθ=6/10=0.6，θ≈53.1°（只用坐标运算与数量积，无超纲工具） | 同式 |
| M7 | `math-vector-collinear` | a=(2,1)、k=2 | b=ka=(4,2)，同向共线 | 同式 |
| C1 | `chem-rate-energy`/`chem-seawater` | t=0、Ea=100 / t=0 | 催化剂降低活化能、反应热不变；2Br⁻+Cl₂=Br₂+2Cl⁻、Mg²⁺+2OH⁻=Mg(OH)₂↓ 均配平 | 同式 |
| C2 | `chem-ch4`/`chem-nh3`/`chem-c2h2` | rot=0、scale=1 | CH₄ 正四面体键角 arccos(−1/3)≈109.5°；NH₃ 三角锥形约 107°；C₂H₂ 直线形、C≡C 三键 | atoms/bonds 索引合法 |
| C3 | `chem-mg-hcl`/`chem-hbond`/`chem-nacl` | c=1 / 默认 / n=2 | Mg+2HCl=MgCl₂+H₂↑ 配平；氢键 O—H…O 虚线 type 0；NaCl 由 a=563 pm 反算密度 ≈2.18 g/cm³（实际 2.16） | 同式 |
| B1 | `bio-gene-expression`/`bio-immunity`/`bio-mendel`/`bio-cell-structure` | 默认 | DNA→mRNA→蛋白质、密码子 3 碱基；体液免疫抗体/细胞免疫效应 T 细胞；F₂ 高:矮=3:1、DD:Dd:dd=1:2:1；细胞=膜+质+核 | 同式 |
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

脚本口径与历轮一致（本轮 `/tmp/v941_audit*.py`，未入仓）：

- 计数：batch1–7 = 13/10/35/31/28/50/18，合计 185；分科 math 69 /
  chem 50 / physics 47 / bio 19；地理 2D 16（subject 全为 geo）。
  id 全库唯一 201，0 重复。
- 结构：185 个真 3D 均为 13 键（`id/kind/subject/grade/name/kw/desc/
  formula/point/q/params/data/engine`），`engine=scenekit` 185/185；
  16 个地理 2D 为 12 键（无 `engine`，属 2D 设计）；全部字段 0 缺失/空。
- steps：真 3D 分布 183×4、1×5、1×7；地理 16×6。formula 0 空。
- 参数：真 3D 423 个 + 地理 32 个参数，键集均为 `{k,label,min,max,step,def}`，
  同模型内 k 0 重复，默认值全部在 [min, max] 内；步进网格仅 1 处例外
  （`phys-ideal-gas` 的 V 默认 22.4、step 1，见 §8 观察项 3）。
- 场景：27 个真 3D 场景（curve3d 51、bio3d 19、mol3d 17、solid3d 15、
  beaker3d 13 等）；地理 4 个场景（globe 6、atmosphere 4、mountain 4、water 2）。
  无 shape 键 11 个，均为单形状场景设计。
- 分子：17 个 mol3d 模型 atoms/bonds 索引全部合法，键级 ∈ {1,2,3}，
  唯一例外 `chem-hbond` 氢键 type 0（虚线，设计如此）。
- 函数：19 个 `expr` 模型，定义域/渐近线模型在样本点出现预期无定义，
  与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 demo-packs 数据 JSON 中 0 命中。
- 三镜像：`shared-data` 共 335 个文件（上轮 324，+11 为 v9.40 新增真题 7 套 +
  模拟卷 3 套 + V940 报告 1 份），其中 300 个数据文件与 Android `assets/`、
  iOS `Resources/` 两镜像逐文件 md5 一致，0 不一致；35 个仅存于 shared-data
  的文件均为报告 .md、审计脚本与 `questions/vector-bank.json`
  （该文件仅 Android 镜像有，iOS 镜像另有根目录 `vector-bank.json`），属既有布局。
  抽样 md5 前缀：batch1 `8aa22eac`、batch7 `d252fe7a`、demo-geo `d5e0d32a`、
  papers-index `64c4b1aa`、papers-structured/index `a6f2e7f8`、
  mock index `c436478d`、review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 875 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身
（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 554 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文 |
| 2 模拟卷 README + PENDING 历史 | 34 | 均为历史日志 |
| 3 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词，非语文题 |
| 4 模拟卷 index.json | 60 | 20×3 镜像，批次日志“语文零新增”等 |
| 5 模拟卷数据文件 | 123 | answerNote 等“语文零新增”注记，×3 镜像 |
| 6 OCR 依赖与测试 | 23 | ML Kit 中文 OCR + 测试注释/函数名 |
| **合计** | **875** | |

与上轮对账：854 → 875，**+21 全部可解释**——报告类 +17
（V940-REVIEW 本身 15 + V940-PAPERS-REPORT / docs-v940-photosolve 合计 2）、
README/PENDING 历史日志 +1、mock index 批次日志 +3（1 条×3 镜像）；
英语真题、模拟卷数据、OCR/测试三类与上轮逐行相同，0 新增 live 内容。

**live 残留 0**：全部 JSON 中 `"subject": "语文"` 命中 0；papers-index
497 条分科为物理 299 / 化学 60 / 数学 57 / 生物 49 / 英语 32，语文 0；
真题结构化 199 套、模拟卷 89 套分科均无语文；review-catalog 科目为
physics/math/chem/bio/geo，无语文；formulas 140 条为 math/physics/chem，
无语文；无语文数据文件。

## 6. 地理核验（grep 实测 661 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 413 | 各轮 REVIEW / REPORT 正文（含地理删除报告） |
| 2 模拟卷 README + PENDING | 29 | 历史日志与保留说明 |
| 3 模拟卷 index.json | 168 | 56×3 镜像：批次日志、excluded/gaps 中的地理条目说明 |
| 4 真题/模拟数据内容 | 30 | 生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”），非地理题 |
| 5 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 6 代码/测试 | 15 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 |
| **合计** | **661** | |

与上轮对账：624 → 661，**+37 全部可解释**——报告/README/PENDING 合计 +34
（V940-REVIEW 本身 31 + V940-PAPERS-REPORT / docs-v940-photosolve 合计 2 +
模拟卷 README 历史日志 1；上轮该三类合计口径与本轮分类边界略有出入，
合计对账闭合）、mock index 批次日志 +3（1 条×3 镜像）；
数据内容、保留项、代码三类与上轮逐行相同，0 新增 live 内容。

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
  （rotation/revolution/daylength/climate）svg 为空，靠场景渲染（见 §8 观察项 4）。
  三镜像 md5 一致（`d5e0d32a`，见 §4）。
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射；
  iOS 科目顺序含地理。未知学科回落测试以“地理”作回落用例，
  属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

全部 JSON 中 `"subject": "地理"` 命中 0；papers-index 497 条无地理；
真题结构化 199 套（物理 131 / 数学 20 / 化学 20 / 英语 16 / 生物 12）、
模拟卷 89 套（生物 21 / 化学 21 / 数学 20 / 物理 19 / 英语 8）均无地理；
question-manifest 科目为物理/数学/化学，无地理；
demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. PENDING 对账（闭合，合入前基线口径）

- 实测：`papers-structured/index.json` 199 套，`totalQuestions` 字段 4068，
  各套 count 合计 4068，逐文件 questions 实数合计 4068，三者一致，0 不符；
  目录内 JSON（除 index）199 个与 index 条目一一对应，无孤儿文件。
- 对账：目标 211 套 = 已结构化 199 + 待 12；待 12 = gaps 2
  （2025 上海物理、2024 浙江生物，无可用公开全文，留 gaps 未编造）
  + 2020 批次 3（上海/山东/海南，本地卷中文缺字待公开全文交叉核对）
  + 2017 批次 7。PENDING.md 顶部段落与两处 v9.40 记账核对注
  （“已结构化 199 套 / 4068 题，待结构化 12 套，199 + 12 = 211”）
  口径与实测一致；两节标题仍为旧数（见 §8 观察项 2）。
- 模拟卷旁证：mock index 89 套 / 结构化 82 套 / 1612 题
  （英语 355、数学 319、化学 326、生物 308、物理 304），
  逐文件实数 1612，与 v9.40 报告一致；语文/地理零新增。

## 8. 观察项（5 条，均非模型返工，未改数据）

1. **双端演练页硬编码 227 套（延续，live UI 文案错误）**：
   iOS `SearchViews.swift:307` 与 Android `SearchScreen.kt:206` 均写
   “其余 \(227 - 已结构化数) 套仅有 PDF 未结构化”，目标已于地理删除后
   改为 211 套，现显示 227−199=28 套，实际待结构化 12 套。
   建议下轮顺带改为 211 或动态目标数；本轮只写报告，未改代码。
   另 iOS 关于页硬编码 480 条已于 v9.40 改动态计数（本轮核实），
   仅剩注释记账过期：`Models.swift:65` / Android `Models.kt:66` 写
   “472 条”、iOS `SearchViews.swift:1` 写“480 条”，实测 papers-index 497 条。
2. **PENDING 两节标题滞后**：`PENDING.md:8`“已结构化（192 套 / 3964 题）”、
   `:175`“待结构化（19 套）”仍为 v9.39 数；顶部段落与两处记账核对注
   已更新为 199/4068/12 并注明标题下清单为历史列示。属记账标题过期，
   建议下轮入库时刷新标题。
3. **理想气体默认值离网格**：全库 455 个参数中仅 `phys-ideal-gas` 的
   V 默认 22.4（摩尔体积）不在 step=1 的网格上；滑杆拖动后无法回到 22.4。
   属既有设计取舍，记录备查。
4. **地理 2D 中 4 个 svg 为空**：geo-rotation / geo-revolution /
   geo-daylength / geo-climate 的 `data.svg` 为空字符串，靠 globe 场景渲染；
   若 svg 是无场景时的兜底图，这 4 个无兜底。无真机无法确认实际呈现，
   不声称有问题，记录备查。
5. **抽查队列预告与重算口径**：本轮程序化重算与 V940 预告顺延起点一致，
   样本仍全部为复抽；建议后续继续以程序化重算为准
   （预告段跨行，末次出现代理须整段排除，否则会误判
   `chem-seawater`/`bio-gene-expression` 等为当轮已抽）。

## 9. 分支

- 分支 `v941-review`，基线 `origin/main = c211a89`，本报告为唯一改动文件
  （`shared-data/demo-packs/V941-REVIEW.md`），push 该分支，不合入 main。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3 未动。
