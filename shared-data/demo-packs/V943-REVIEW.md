# StudyBot v9.43 Lane D：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = 6921f84`（v9.42 合入后；本地旧检出 `2cc9540` 含地理旧数据，
  未作准据）。分支 `v943-review`，独立 worktree `app-native-v943-review`，
  自 `origin/main` 新建。
- 范围：只写本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3 文件未动；
  未发 IPA/APK、未付费、未动账单。
- 结论：分层抽查 **32 个全部通过（0 新增返工）**；公式独立复算 20 项全部吻合；
  O1–O3 回归全部通过；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题
  （观察项 4 条见 §8，均非模型返工）；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条 / 2D 图 16 个）逐项核验在位；
  PENDING 对账闭合（已结构化 207 套 / 4192 题、待 4 套、目标 211 套；
  模拟卷 94 套 / 1713 题）。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有“通过”均为
  代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，全部复抽，0 返工）

四科样本池均已枯竭（185 个已全部逐项深抽过一遍），本轮 32 个**全部为复抽并在此
明示**，不声称是新样本。取样按单一复抽队列顺延：以 V942 报告预告的顺延起点为
各科队首（物理 `phys-satellite`/`phys-reflection` 起的 batch3 顺序组、数学
`math-chart-scatter`/`math-chart-regression` 起、化学 `chem-crystal`/
`chem-zn-cuso4` 起的 batch5 顺序组、生物 `bio-evolution`/`bio-respiration` 起），
其余名额按同组/batch 顺序顺延补齐（数学顺延至队尾后回绕至外接球组、
生物顺延取减数分裂/生态系统），必查返工项（氢键、离子晶格、DNA、光合作用、
神经脉冲、有丝分裂）强制入选，占位时替换该科队列末位。

| 学科 | 抽查模型（8 个/科，全部复抽） | 结果 |
|---|---|---|
| 物理 | `phys-satellite`、`phys-reflection`、`phys-total-reflection`、`phys-photoelectric`、`phys-hooke`、`phys-mech-energy`、`phys-harmonic`、`phys-interference` | 通过 |
| 数学 | `math-chart-scatter`、`math-chart-regression`、`math-chart-arith-sum`、`math-chart-median`、`math-conic-section`、`math-sphere-cuboid-3d`、`math-sphere-tetra-3d`、`math-sphere-cylinder-cone-3d` | 通过 |
| 化学 | `chem-crystal`、`chem-zn-cuso4`、`chem-caco3-hcl`、`chem-h2-burn`、`chem-al-hcl`、`chem-fe-cuso4` | 通过 |
| 化学（必查） | `chem-hbond`（氢键）、`chem-nacl`（离子晶格） | 通过 |
| 生物 | `bio-evolution`、`bio-respiration`、`bio-meiosis`、`bio-ecosystem` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

下一轮队列顺延：物理 batch3 顺序组 `phys-standing-wave`/`phys-doppler` 起，
数学外接球组之后 `math-sphere-frustum-3d` 起，
化学 batch5 顺序组 `chem-mg-hcl`/`chem-neutralization` 起，
生物 `bio-energy-flow`/`bio-population` 起（必查项仍每轮强制入选）。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android `True3DView.kt` 两端
  均有分发分支；形状字面量两端均在位，设计例外与历轮口径一致——
  `chem-hbond`（`mol3d` 通用渲染，`buildMol` 两端直接读 `atoms`/`bonds`，
  不按 shape 分支）、`bio-mitosis-3d`（单形状场景，无 shape 键）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，0 缺失；
  默认值均在 [min, max] 内且落在步进网格（全库口径见 §4）。
- 文案：32 个样本 `steps` 均为 4 条，`formula`/`desc`/`point`/`q` 均非空；
  必查项文案与课本一致——氢键 O—H…O（`chem-hbond`，氢键在 `bonds` 中
  type 0 表示虚线，属设计；原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、
  键角 104.5°，与 note 一致）；NaCl 配位数 6、晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；
  DNA 反向平行、A—T 2 个氢键 / G—C 3 个氢键、螺距 3.4 nm / 10 对碱基、
  直径 2 nm；光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂（光反应供 ATP 与 NADPH）；
  神经静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV、
  电信号 → 化学信号 → 电信号；有丝分裂默认 phase=2（中期）46 条染色体。

## 2. 公式独立复算（默认参数，20 项全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-satellite` | h=400 km | v=√(GM/(R+h))≈7.67 km/s < 第一宇宙速度 7.9 km/s | 同式（`satelliteV(hKm:)`） |
| P2 | `phys-reflection`/`phys-total-reflection` | θ=45°；n=1.5、θ=50° | 反射角=入射角 45°；临界角 C=arcsin(1/1.5)≈41.8°，50°>C 全反射 | 同式 |
| P3 | `phys-photoelectric` | ν=8×10¹⁴ Hz、W₀=2 eV | E_k=hν−W₀≈3.31−2=1.31 eV>0，有光电流 | 同式（`photoEk(nu14:)`） |
| P4 | `phys-hooke` | k=100 N/m、x=0.2 m | F=kx=20 N | 同式 |
| P5 | `phys-mech-energy` | m=2 kg、h=5 m | E_p=mgh=98 J，落地 v=√(2gh)≈9.9 m/s（与质量无关） | 同式（见 §8 观察项 3） |
| P6 | `phys-harmonic` | A=0.3、T=2 s | ω=2π/T=π≈3.14 rad/s，x=0.3sin(πt) | 同式 |
| P7 | `phys-interference` | λ=1、d=5、L=30 | 条纹间距 Δx=Lλ/d=6；Δr=kλ 加强、(2k+1)λ/2 减弱 | 同式 |
| M1 | `math-chart-scatter`/`math-chart-regression` | r=0.8、n=20；b̂=0.8、â=0 | r∈[−1,1] 正相关；ŷ=0.8x 过样本中心点 (x̄,ȳ) | 同式 |
| M2 | `math-chart-arith-sum` | a₁=1、d=1、n=5 | a₅=5，S₅=5(1+5)/2=15=na₁+n(n−1)d/2 | 同式 |
| M3 | `math-chart-median` | w=1、n=5 | 中位数为累计频率 0.5 的面积平分点，众数为最高矩形组中值 | 同式 |
| M4 | `math-conic-section` | θ=60°、α=30° | θ>α 截面为椭圆（θ=90° 圆、θ=α 抛物线、θ<α 双曲线） | 同式 |
| M5 | `math-sphere-cuboid-3d` | a=3、b=2、c=4 | 外接球 R=½√(a²+b²+c²)=√29/2≈2.69，球心为体对角线中点；非正方体无内切球 | 同式 |
| M6 | `math-sphere-tetra-3d` | a=2 | R=a√6/4≈1.22，r=a√6/12≈0.41，R:r=3:1 | 同式 |
| M7 | `math-sphere-cylinder-cone-3d` | r=1、h=3 | 圆柱外接 R=√(r²+(h/2)²)≈1.80（h≠2r 无内切球）；圆锥外接 R=(r²+h²)/2h≈1.67、内切 r=rh/(r+√(r²+h²))≈0.72 | 同式 |
| C1 | `chem-crystal` | t=0（CsCl） | CsCl 配位数 8；金刚石配位数 4、C—C 154 pm | 同式 |
| C2 | `chem-zn-cuso4`/`chem-fe-cuso4` | c=1 / 0.5，prog=50 | Zn+Cu²⁺=Zn²⁺+Cu、Fe+Cu²⁺=Fe²⁺+Cu 均配平，活动性 Zn>Fe>Cu | 同式 |
| C3 | `chem-caco3-hcl`/`chem-h2-burn`/`chem-al-hcl` | 默认 | CaCO₃+2H⁺=Ca²⁺+H₂O+CO₂↑；2H₂+O₂=2H₂O；2Al+6H⁺=2Al³⁺+3H₂↑，三式均配平 | 同式 |
| C4 | `chem-hbond`/`chem-nacl` | 默认 / n=2 | 氢键几何见 §1；NaCl 由 a=563 pm 反算密度≈2.18 g/cm³（实际 2.16） | 同式 |
| B1 | `bio-evolution`/`bio-respiration`/`bio-meiosis`/`bio-ecosystem` | 默认 | 进化实质为种群基因频率定向改变；有氧呼吸 C₆H₁₂O₆+6O₂=6CO₂+6H₂O 两边 C6/H12/O18 配平、三阶段场所正确；2n=46 复制后 92 条染色单体、减数分裂后 n=23；生态系统=生物群落+非生物环境 | 同式 |
| B2 | `bio-dna`/`bio-photosynthesis`/`bio-nerve`/`bio-mitosis-3d` | 默认 | 每对转 36°、螺距 3.4 nm/10 对；光合式两边 C6/H12/O18 配平；电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期 92 条 | 同式 |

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
  （iOS `True3DViews.swift:4337`、Android `True3DView.kt:3691`），其后
  18 个 shape 分支（`dna`/`dna-replication` 合并为 1 分支，其余 17 个
  各 1 分支）两端逐一对应，19 个 bio3d 模型 shape 字面量两端全部在位
  （含化学 `chem-protein`）。

## 4. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本口径与历轮一致（本轮 `/tmp/v943/audit.py`、`/tmp/v943/sample.py`，未入仓）：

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
- 三镜像：`shared-data` 共 350 个文件（上轮 345，+5 为 v9.42 新增真题 1 套 +
  模拟卷 3 套 + V942 报告 1 份），其中 314 个数据文件与 Android `assets/`
  逐文件 md5 一致、313 个与 iOS `Resources/` 一致，0 不一致；仅存于
  shared-data 的 36/37 个文件均为报告 .md、审计脚本与 mock/PENDING 等文档，
  iOS 镜像另有根目录 `vector-bank.json`，属既有布局。
  抽样 md5 前缀：batch1 `8aa22eac`、batch7 `d252fe7a`、demo-geo `d5e0d32a`、
  papers-index `71dd19e4`、papers-structured/index `88c4a5c6`、
  mock index `1615e5ca`、review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 917 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身
（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 587 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文 |
| 2 模拟卷 README + PENDING 历史 | 36 | 均为历史日志 |
| 3 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词，非语文题 |
| 4 模拟卷 index.json | 66 | 22×3 镜像，批次日志“语文零新增”等 |
| 5 模拟卷数据文件 | 123 | answerNote 等“语文零新增”注记，×3 镜像 |
| 6 OCR 依赖与测试 | 24 | ML Kit 中文 OCR + 测试注释/函数名 |
| **合计** | **917** | |

与上轮对账：896 → 917，**+21 全部可解释**——报告类 +16
（V942-REVIEW 本身 15 + docs-v942-photosolve 1）、
README/PENDING 历史日志 +1、mock index 批次日志 +3（1 条×3 镜像）、
OCR/测试 +1（v9.42 新增拍照解题测试文件 1 处）；
英语真题、模拟卷数据两类与上轮逐行相同，0 新增 live 内容。

**live 残留 0**：全部数据 JSON 中 subject=语文 命中 0（字面命中仅在 .md
报告正文引用检查模式本身）；papers-index 502 条分科为物理 300 / 化学 61 /
数学 58 / 生物 51 / 英语 32，语文 0；真题结构化 207 套、模拟卷 94 套分科
均无语文；review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 739 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 481 | 各轮 REVIEW / REPORT 正文（含地理删除报告） |
| 2 模拟卷 README + PENDING | 31 | 历史日志与保留说明 |
| 3 模拟卷 index.json | 174 | 58×3 镜像：批次日志、excluded/gaps 中的地理条目说明 |
| 4 真题/模拟数据内容 | 30 | 生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”），非地理题 |
| 5 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 6 代码/测试 | 17 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 |
| **合计** | **739** | |

与上轮对账：701 → 739，**+38 全部可解释**——报告类 +34
（V942-REVIEW 本身 33 + docs-v942-photosolve 1）、
README/PENDING +1、mock index 批次日志 +3（1 条×3 镜像）；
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
  （rotation/revolution/daylength/climate）svg 为空，靠场景渲染（见 §8 观察项 2）。
  三镜像 md5 一致（`d5e0d32a`，见 §4）。
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射；
  iOS 科目顺序含地理。未知学科回落测试以“地理”作回落用例，
  属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

全部数据 JSON 中 subject=地理 命中 0（字面命中仅在 .md 报告正文）；
papers-index 502 条无地理；真题结构化 207 套（物理 139 / 数学 20 /
化学 20 / 英语 16 / 生物 12）、模拟卷 94 套（生物 23 / 化学 22 / 数学 21 /
物理 20 / 英语 8）均无地理；question-manifest 科目为物理/数学/化学，无地理；
demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. PENDING 对账（闭合）

- 实测：`papers-structured/index.json` 207 套，`totalQuestions` 字段 4192，
  各套 count 合计 4192，逐文件 questions 实数合计 4192，三者一致，0 不符；
  目录内 JSON（除 index）207 个与 index 条目一一对应，无孤儿文件。
- 对账：目标 211 套 = 已结构化 207 + 待 4；待 4 = gaps 2
  （2025 上海物理、2024 浙江生物 6 月卷，无可用公开全文，留 gaps 未编造）
  + 2020 山东/海南物理 2 套（无可完整核实的公开全文）。
  PENDING.md 顶部段落、两节标题（`PENDING.md:8`“已结构化（207 套 / 4192 题）”、
  `:175`“待结构化（4 套）”）与 v9.42 记账核对注口径与实测一致。
- 模拟卷旁证：mock index 94 套 / 结构化 87 套 / 1713 题
  （英语 355、生物 350、化学 343、数学 341、物理 324），
  逐文件实数 1713，index totals/perSubject 与实测一致；语文/地理零新增。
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
3. **机械能公式串表述**：`phys-mech-energy` 的 formula 字段作
   “E_k+E_p=mgh+½mv²”，字面读法易误解为势能重复计入；steps 与双端读数
   （v=√(2gh)、mgh）均正确，属文案简写歧义，不算返工，记录备查。
4. **抽查队列**：本轮按 V942 预告起点顺延取样，样本仍全部为复抽并已明示；
   建议后续继续以单一复抽队列程序化重算为准，预告段不计入末次深抽出现。

## 9. 分支

- 分支 `v943-review`，基线 `origin/main = 6921f84`，本报告为唯一改动文件
  （`shared-data/demo-packs/V943-REVIEW.md`），push 该分支，不合入 main。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3 未动。
