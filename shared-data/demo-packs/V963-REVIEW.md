# StudyBot v9.63 Lane E：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = 0c4593f`（与任务给定一致）。分支
  `v963-review` 基于该基线（独立 worktree `app-native-v963-review`）。
  同分支含拍照解题 +40 用例（`docs-v963-photosolve-laneE.md`，
  合计 1763，kotlinc 全量 OK）。
- 范围：本报告 + 拍照解题测试文件与 docs；**真 3D 生产代码与数据
  本轮 0 改动**（未发现需返工的真问题，观察项见 §7）；18 道三电荷题、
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

## 0. 队列顺延（承 V962-REVIEW 预告起点）

V962 报告已入仓（`shared-data/demo-packs/V962-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-lens` 起 8 个、
数学 `math-solid-sphere-section` 起 8 个、化学
`chem-rxn-ammonia-3d` 起 6 个，生物 `bio-population` 起 4 个
（batch 顺序、队尾回卷队首；顺延途中 `bio-mitosis-3d`/`bio-dna`
为必查项、不占队列名额），必查 6 项（氢键 `chem-hbond`、
NaCl 晶格 `chem-nacl`、DNA `bio-dna`、光合作用 `bio-photosynthesis`、
神经调节 `bio-nerve`、有丝分裂 `bio-mitosis-3d`）强制入选且不占
队列名额，合计 32 个。185 个已全部逐项深抽过一遍，样本池已枯竭，
本轮 32 个均为复抽，在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-lens`、`phys-pv`、`phys-ideal-gas`、`phys-thermo1`、`phys-sound`、`phys-buoyancy`、`phys-pendulum`、`phys-doubleslit` | 通过 |
| 数学 | `math-solid-sphere-section`、`math-solid-prism-hex`、`math-func-log-shift`、`math-func-tan-shift`、`math-func-sincos-sum`、`math-func-sqrt-shift`、`math-func-hook`、`math-func-comp-cos` | 通过 |
| 化学 | `chem-rxn-ammonia-3d`、`chem-rxn-ethylene-3d`、`chem-co`、`chem-hcl`、`chem-h2s`、`chem-so2` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-population`、`bio-dna-replication`、`bio-phototropism`、`bio-gene-expression` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-collision` 起，数学
`math-func-quartic` 起，化学 `chem-pcl3` 起
（顺延途中 `chem-nacl`/`chem-hbond` 为必查项、不占队列名额），
生物 `bio-genetic-code` 起（顺延途中 `bio-photosynthesis`/
`bio-nerve`/`bio-mitosis-3d`/`bio-dna` 为必查项、不占队列名额）；
其余名额按 batch 顺序顺延补齐（队尾回卷队首），必查 6 项每轮
强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-hbond`/`chem-co`/`chem-hcl`/
  `chem-h2s`/`chem-so2`（`mol3d` 通用渲染，两端直接读
  `atoms`/`bonds`，shape 字面量不作分支）、单形状场景
  （`phys-pendulum` 的 `pendulum3d`、`phys-doubleslit` 的
  `doubleslit3d`、`bio-mitosis-3d` 的 `mitosis3d` 按场景分发）、
  无 shape 键的 `chem-rxn-ammonia-3d`/`chem-rxn-ethylene-3d`
  （`reaction3d` 按模型 id 分发，两端 id 字面量均在位）。
- 显示控制（全场景共用，两端一致）：默认机位斜视角（iOS 方位角
  36.9°、俯仰角 25.0°，`True3DViews.swift:813-814`；Android
  方位 0.6 rad、俯仰 0.44 rad），360° 自由旋转；坐标系开关
  默认关、点位字母与数值标注各自独立开关、纯模型一键全关，
  步骤文案随进程同步高亮（steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，
  0 缺失；默认值均在 [min, max] 内；步进网格唯一例外
  `phys-ideal-gas` 的 V=22.4 本轮在样本内（见 §7 观察项 1）。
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
| P1 | `phys-lens`/`phys-pv` | f=10、u=30；p=100、V=2 | 1/v=1/10−1/30，v=15，m=−v/u=−0.5，u>2f 倒立缩小实像；pV=200 为常量，等温双曲线 | 同式 |
| P2 | `phys-ideal-gas`/`phys-thermo1` | n=1、T=300 K、V=22.4 L；Q=200 J、W=−120 J | p=nRT/V≈111.3 kPa（≈1.1 atm，22.4 L 为 273 K 摩尔体积，300 K 时略高，方向无误）；ΔU=200−120=80 J，与 steps 结论一致 | 同式 |
| P3 | `phys-sound`/`phys-buoyancy` | f=440 Hz；ρ=1.0、V排=500 cm³ | λ=340/440≈0.77 m；F浮=ρgV排=1.0×9.8×0.5 kg 重量=4.9 N | 同式 |
| P4 | `phys-pendulum`/`phys-doubleslit` | L=1 m、θ=5°；λ=600 nm、d=0.25 mm、l=0.8 m | T=2π√(1/9.8)≈2.01 s，与摆角（小角）无关；Δx=lλ/d=0.8×600 nm/0.25 mm=1.92 mm | 同式 |
| M1 | `math-solid-sphere-section`/`math-solid-prism-hex` | R=3、d=1；a=2、h=4 | r=√(9−1)=2√2≈2.83；正六边形 S=(3√3/2)a²=6√3≈10.39，V=Sh≈41.57 | 同式 |
| M2 | `math-func-log-shift`/`math-func-tan-shift` | a=1、b=0、c=0；a=1、b=1、c=0 | y=ln x，定义域 x>0、渐近线 x=0、零点 x=1；y=tan x，周期 π、渐近线 x=π/2+kπ | 同式 |
| M3 | `math-func-sincos-sum`/`math-func-sqrt-shift` | a=b=1；a=1、b=c=0 | R=√2≈1.41，y=√2 sin(x+π/4)，最大值 √2；y=√x，定义域 x≥0、起点 (0,0) | 同式 |
| M4 | `math-func-hook`/`math-func-comp-cos` | a=b=1；a=b=1、c=d=0 | x>0 时 x=√(b/a)=1 取最小值 2√(ab)=2，渐近线 x=0 与 y=x；y=cos x，振幅 1、周期 2π、最大值 1/最小值 −1 | 同式 |
| C1 | `chem-rxn-ammonia-3d`/`chem-rxn-ethylene-3d` | T=100、m=5；T=170 ℃、V=10 | 2NH₄Cl+Ca(OH)₂=△=CaCl₂+2NH₃↑+2H₂O 配平 N2/H10/O2/Ca1/Cl2，向下排空气法（NH₃ 密度小于空气且极易溶于水）；CH₃CH₂OH=浓硫酸170℃=CH₂=CH₂↑+H₂O 配平 C2/H6/O1，140 ℃ 主产物乙醚 | 同式 |
| C2 | `chem-co`/`chem-hcl` | rot=0、scale=1（两模型同） | 原子坐标复算 C–O 键长 1.13 Å（C≡O 三键，1σ+2π）；H–Cl 键长 1.27 Å，极性共价键、极性分子 | 同 note |
| C3 | `chem-h2s`/`chem-so2` | rot=0、scale=1（两模型同） | 坐标复算 H–S 键长 1.35 Å、键角 92.0°，折线形；S–O 键长 1.43 Å、键角 119.0°，折线形、S=O 双键 | 同 formula |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-population`/`bio-dna-replication` | t=5、K=500；phase=0、turns=2、bp=10 | S 形趋近 K=500、K/2=250 时增长速率最大，J 形 Nₜ=N₀λᵗ；半保留复制子代各含一条母链，边解旋边复制 | 同式 |
| B2 | `bio-phototropism`/`bio-gene-expression` | light=2、t=6；phase=0 | 单侧光→背光侧生长素多、生长快→向光弯曲；转录（核内）→mRNA→翻译（核糖体），密码子 64 种、mRNA 上三相邻碱基 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式配平 C6/H12/O18 两边相等，光反应（类囊体）供 ATP 与 NADPH、暗反应在基质 | 同式 |
| B4 | `bio-nerve`/`bio-mitosis-3d` | t=5、phase=0；phase=2、prog=50 | 电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期着丝粒分裂暂为 92 条、末期子细胞各 46 条，DNA 2C→4C→2C | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处
  调用，含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、
  `groove3d`，成组 `name == "coords"` / `kind == "coords"`），
  合计 27/27 场景均受坐标系开关控制，默认关（iOS
  `True3DViews.swift:740` `coords = false`，Android 同口径）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点
  隐藏逻辑在位；Android `true3DLetterLines(model, params)` 在位，
  读数面板按 `flags.letters` 显示/隐藏，与数值开关相互独立。
  两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系，
  其后 18 个 shape 分支（`dna`/`dna-replication` 合并为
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
  solid3d 15、beaker3d 13 等）；地理 16 个 scene 为
  globe 6 / atmosphere 4 / mountain 4 / water 2（2D 渲染）。
  无 shape 键 11 个，均为单形状/按 id 分发场景设计。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级
  ∈ {1,2,3}，唯一例外 `chem-hbond` 氢键 type 0（虚线，
  设计如此）。
- 函数：含 `expr` 的模型 19 个，定义域/渐近线模型在样本点出现
  预期无定义，与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 556 个文件，其中 503 个数据
  文件与 Android `assets/` 逐文件 md5 一致、502 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 53/54 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`、papers-index `0a8e1f6c`、
  papers-structured/index `c0a29ac3`、mock index `d1d71443`、
  review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1685 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。
其中 .md 文档 871 行、模拟卷 index.json 141 行（47×3 镜像，
批次日志“语文零新增”等），其余为真题/模拟数据注记（英语卷中文
释义、answerNote 等 ×3 镜像）与 OCR 依赖/测试注释。

与 V962 报告对账：1636 → 1685，增量全部来自模拟卷扩库
（267 套 → 280 套）的批次日志与数据注记（×3 镜像）、papers-index
扩容（675 → 688 条）及 V962 报告正文入仓；0 新增 live 内容。

**live 残留 0**：三镜像数据 JSON 递归扫描
`"subject":"语文"` 命中 0；papers-index 688 条分科为物理 319 /
数学 105 / 化学 98 / 生物 94 / 英语 72，语文 0；真题结构化
210 套 / 4234 题（物理 142 / 数学 20 / 化学 20 / 英语 16 /
生物 12）、模拟卷 280 套 / 结构化 273 套 / 6222 题（数学 68 /
生物 66 / 化学 59 / 英语 48 / 物理 39）分科均无语文；
review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1378 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。其中 .md 文档 1021 行、
模拟卷 index.json 240 行（80×3 镜像：批次日志、excluded/gaps
中的地理条目说明），其余为真题/模拟数据注记、review-catalog /
review-lessons 单行 JSON（地理菜单/考点，×3 镜像）及代码侧
地理菜单/2D 保留说明、科目映射、未知学科回落测试，非地理题。

与 V962 报告对账：1343 → 1378，增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V962 报告正文入仓；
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
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射；
  iOS 科目顺序含地理。未知学科回落测试以“地理”作
  回落用例，属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

三镜像数据 JSON 递归扫描 `"subject":"地理"` 命中 0；
papers-index 688 条无地理；真题结构化 210 套 / 4234 题、
模拟卷 280 套 / 结构化 273 套 / 6222 题均无地理；
question-manifest 科目为物理/数学等，无地理；demo-packs 中
地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. 观察项（均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续，本轮在样本内）：全库
   455 个参数中仅 `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）
   不在 step=1 的网格上；滑杆拖动后无法回到 22.4。属既有
   设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation /
   geo-revolution / geo-daylength / geo-climate 的 `data.svg`
   为空字符串，靠 globe 场景渲染；若 svg 是无场景时的兜底图，
   这 4 个无兜底。无真机无法确认实际呈现，不声称有问题，
   记录备查。
3. **单形状/按 id 分发 shape 键冗余或缺失**：`mol3d` 5 个样本
   的 `data.shape` 两端不按 shape 字面量分支（通用渲染读
   atoms/bonds），`phys-pendulum`/`phys-doubleslit`/
   `bio-mitosis-3d` 与 2 个 `chem-rxn-*-3d` 靠场景/模型 id
   分发；同属设计例外，记录备查，不算返工。
4. **`phys-pendulum` 摆角口径不一致**（本轮样本内）：desc 写
   “摆角 <5°”，但 theta 参数默认 5°、范围 2–10°，steps 写
   “≤10° 时近似简谐”；周期结论本身无误。建议文案线统一为
   “小摆角（≤10°）”。本轮只报告、不改数据。
5. **`phys-buoyancy` 考点归属存疑**（本轮样本内）：point 写
   “必修一·力的合成与分解”，浮力在高中课本无独立章节（初中
   内容、必修一受力分析中应用）；公式与结论无误。建议文案线
   改注“受力分析应用”。本轮只报告、不改数据。
6. **`chem-so2` 杂化表述**（本轮样本内）：steps 写“S 采用 sp²
   杂化，有一对孤电子对”，高中课本（选必二）口径可接受，
   键角 119° 复算吻合；记录备查。

## 8. 分支

- 分支 `v963-review`，基线 `origin/main = 0c4593f`，改动文件
  3 个：本报告（`shared-data/demo-packs/V963-REVIEW.md`）+
  拍照解题测试（`PhotoSolveProtocolV963Test.kt`）+ 拍照 docs
  （`docs-v963-photosolve-laneE.md`）；真 3D 生产代码与数据
  0 改动。push 该分支，不合入 main。报告入仓保住下一轮队列
  起点记录（见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
