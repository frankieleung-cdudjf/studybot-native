# StudyBot v9.67 Lane E：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = f329647`（≥ 任务给定 `3a6fd1f`，含小红书
  第 5 批入库）。分支 `v967-review` 基于该基线（独立 worktree
  `app-native-v967-review`）。同分支含拍照解题 +40 用例
  （`docs-v967-photosolve-laneE.md`，合计 1923，kotlinc 全量 OK）。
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

## 0. 队列顺延（承 V966-REVIEW 预告起点）

V966 报告已入仓（`shared-data/demo-packs/V966-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-hooke` 起 8 个、
数学 `math-func-frac-linear` 起 8 个、化学 `chem-crystal` 起 6 个，
生物 `bio-dna-replication` 起 4 个（顺延途中 `bio-mitosis-3d`、
`bio-dna` 为必查项、不占队列名额，队列为
dna-replication/phototropism/gene-expression/genetic-code；
batch 顺序、队尾回卷队首），必查 6 项
（氢键 `chem-hbond`、NaCl 晶格 `chem-nacl`、DNA `bio-dna`、
光合作用 `bio-photosynthesis`、神经调节 `bio-nerve`、有丝分裂
`bio-mitosis-3d`）强制入选且不占队列名额，合计 32 个、互不重复。
185 个已全部逐项深抽过一遍，样本池已枯竭，本轮 32 个均为复抽，
在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-hooke`、`phys-mech-energy`、`phys-harmonic`、`phys-interference`、`phys-standing-wave`、`phys-doppler`、`phys-pressure`、`phys-decay` | 通过 |
| 数学 | `math-func-frac-linear`、`math-func-poly-quad`、`math-func-odd`、`math-conic-ellipse`、`math-conic-hyperbola`、`math-conic-parabola-up`、`math-conic-circle-std`、`math-conic-ellipse-focus` | 通过 |
| 化学 | `chem-crystal`、`chem-zn-cuso4`、`chem-caco3-hcl`、`chem-h2-burn`、`chem-al-hcl`、`chem-fe-cuso4` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-dna-replication`、`bio-phototropism`、`bio-gene-expression`、`bio-genetic-code` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-adiabatic` 起，数学
`math-conic-hyperbola-asym` 起，化学 `chem-mg-hcl` 起，生物
`bio-blood-type` 起（顺延途中遇必查 6 项不占队列名额）；
其余名额按 batch 顺序顺延补齐（队尾回卷队首），必查 6 项每轮
强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-hbond`（`mol3d` 通用渲染，
  两端直接读 `atoms`/`bonds`）、`phys-decay`（`decay3d` 单形状
  场景按场景分发）、单形状场景（`bio-mitosis-3d` 的 `mitosis3d`
  无 shape 键）。数学函数模型同为 `curve3d`/`func` 通用渲染，
  靠 `expr` 区分，两端一致；圆锥曲线 5 个 shape 两端逐一在位。
- 显示控制（全场景共用，两端一致）：默认机位斜视角、360° 自由
  旋转；坐标系开关默认关、点位字母与数值标注各自独立开关、
  纯模型一键全关，步骤文案随进程同步高亮（steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，
  0 缺失；默认值均在 [min, max] 内且在步进网格上（全库唯一离网格
  `phys-ideal-gas` 的 V=22.4 本轮不在样本内，见 §7 观察项 1）。
- 文案：32 个样本 `steps` 均为 4 条，`formula`/`desc`/`point`/`q`
  均非空；必查项文案与课本一致——氢键 O—H…O（`chem-hbond`，
  氢键在 `bonds` 中 type 0 表示虚线，属设计；原子坐标复算
  O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，与 note
  一致）；NaCl 配位数 6、晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；DNA
  反向平行、A—T 2 个氢键 / G—C 3 个氢键、螺距 3.4 nm / 10 对
  碱基、直径 2 nm；光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂
  （光反应供 ATP 与 NADPH）；神经静息电位约 −70 mV（外正内负）、
  动作电位峰值约 +30 mV、电信号 → 化学信号 → 电信号；有丝分裂
  默认 phase=2（中期）46 条染色体。微观粒子身份/轨迹/标注：
  神经 Na⁺ 内流/K⁺ 外流、晶格离子球带电荷标注、分子原子球带
  元素符号标注，两端读数与文案一致。

## 2. 公式独立复算（默认参数，32 个样本逐项，全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-hooke`/`phys-mech-energy` | k=100 N/m、x=0.2 m；m=2 kg、h=5 m | F=kx=20 N；E_p=mgh=100 J（g=10），落地 v=√(2gh)=10 m/s 与质量无关，E_k+E_p 恒定 | 同式 |
| P2 | `phys-harmonic`/`phys-interference` | A=0.3、T=2 s；λ=1、d=5、L=30 | ω=2π/T=π，v_max=Aω≈0.94；Δr=kλ 加强、(2k+1)λ/2 减弱，条纹间距 Δx=Lλ/d=6 | 同式 |
| P3 | `phys-standing-wave`/`phys-doppler` | L=1、n=2；f₀=800 Hz、v_s=20 m/s | λₙ=2L/n=1 m；靠近时 f′=f₀·v/(v−v_s)=800×340/320=850 Hz>f₀ | 同式 |
| P4 | `phys-pressure`/`phys-decay` | F=50 N、S=0.05 m²；N₀=1000、T½=5 | p=F/S=1000 Pa；t=T½ 时 N=N₀/2=500，t=2T½ 时 250 | 同式 |
| M1 | `math-func-frac-linear`/`math-func-poly-quad` | a=b=1、c=0（两模型同） | y=(x+1)/x=1+1/x：定义域 x≠0、水平渐近线 y=1、竖直 x=0；y=x² 顶点 (0,0)、开口向上 | 同式 |
| M2 | `math-func-odd`/`math-conic-ellipse` | a=1、b=0；a=3、b=2 | y=x³ 为奇函数 f(−x)=−f(x)；椭圆 c=√(a²−b²)=√5≈2.24，e=c/a≈0.75<1，焦点 (±√5,0) | 同式 |
| M3 | `math-conic-hyperbola`/`math-conic-parabola-up` | a=2、b=1；p=2 | 双曲线 c=√(a²+b²)=√5≈2.24，渐近线 y=±(b/a)x=±x/2；抛物线 x²=4y 焦点 (0,1)、准线 y=−1 | 同式 |
| M4 | `math-conic-circle-std`/`math-conic-ellipse-focus` | r=3、a=b=0；a=4、b=3 | 圆心 (0,0) 半径 3；c=√(16−9)=√7≈2.65，焦距 2c≈5.29，e≈0.66 | 同式 |
| C1 | `chem-crystal`/`chem-zn-cuso4` | t=0、rot=0；c=1、prog=50 | CsCl 配位数 8、晶胞 Cs⁺/Cl⁻ 各 1；金刚石配位数 4、C—C 154 pm；Zn+Cu²⁺=Zn²⁺+Cu 电荷/原子守恒，蓝色变浅 | 同 formula |
| C2 | `chem-caco3-hcl`/`chem-h2-burn` | c=1、prog=50；c=2、prog=50 | CaCO₃+2H⁺=Ca²⁺+H₂O+CO₂↑ 配平；2H₂+O₂=2H₂O（点燃）配平 H4/O2 | 同 formula |
| C3 | `chem-al-hcl`/`chem-fe-cuso4` | c=1、prog=50；c=0.5、prog=50 | 2Al+6H⁺=2Al³⁺+3H₂↑ 电荷 6=6；Fe+Cu²⁺=Fe²⁺+Cu 守恒 | 同 formula |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-dna-replication`/`bio-phototropism` | phase=0、turns=2、bp=10；light=2、t=6 | 半保留：子代各含 1 条母链+1 条新链；单侧光→生长素向背光侧运输→背光侧生长快→向光弯曲 | 同式 |
| B2 | `bio-gene-expression`/`bio-genetic-code` | phase=0；codon=0 | DNA→mRNA（转录）→蛋白质（翻译），密码子在 mRNA 上；64 种密码子、61 种决定氨基酸、起始 AUG、终止 UAA/UAG/UGA | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式配平 C6/H12/O18 两边相等，光反应（类囊体）供 ATP 与 NADPH、暗反应在基质 | 同式 |
| B4 | `bio-nerve`/`bio-mitosis-3d` | t=5、phase=0；phase=2、prog=50 | 电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期着丝粒分裂暂为 92 条、末期子细胞各 46 条，DNA 2C→4C→2C | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode` / `axesDraws`（含函数定义 1 处，即 25 处调用，
  含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、
  `groove3d`，成组 `name == "coords"` / `kind == "coords"`），
  合计 27/27 场景均受坐标系开关控制，默认关（iOS
  `coords = false`，Android 同口径）。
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
- 函数：本轮函数模型 `expr` 与 formula 一致，分式函数定义域
  x≠−c 处出现预期无定义，与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 639 个文件，其中 582 个数据
  文件与 Android `assets/` 逐文件 md5 一致、581 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 57/58 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1784 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。
增量全部来自模拟卷扩库（小红书第 5 批等）的批次日志与数据注记
（×3 镜像）、papers-index 扩容（735 → 767 条）及 V966 报告正文
入仓；0 新增 live 内容。

**live 残留 0**：三镜像数据 JSON（各 582 个）递归扫描
`"subject":"语文"`（含带空格写法）命中 0；papers-index 767 条
分科为物理 326 / 数学 124 / 化学 113 / 生物 106 / 英语 98，
语文 0；模拟卷文件 352 套 / 结构化 7043 题（数学 85 套/1259 题、
生物 76/1230、化学 72/1053、英语 74/2757、物理 45/744）分科
均无语文；review-catalog 科目为 physics/math/chem/bio/geo，
无语文；formulas 140 条为 math/physics/chem，无语文；
无语文数据文件。

## 6. 地理核验（grep 实测 1490 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V966 报告正文入仓；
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

三镜像数据 JSON（各 582 个）递归扫描 `"subject":"地理"`（含带空格写法）
命中 0；papers-index 767 条无地理；模拟卷 352 套 / 结构化
7043 题均无地理；question-manifest 无地理科目条目；
demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. 观察项（均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续）：全库 455 个参数中仅
   `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）不在 step=1 的
   网格上；滑杆拖动后无法回到 22.4。属既有设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation /
   geo-revolution / geo-daylength / geo-climate 的 `data.svg`
   为空字符串，靠 globe 场景渲染；若 svg 是无场景时的兜底图，
   这 4 个无兜底。无真机无法确认实际呈现，不声称有问题，
   记录备查。
3. **单形状/通用渲染 shape 键冗余或缺失**：`chem-hbond` 的
   `data.shape` 两端不按 shape 字面量分支（mol3d 通用渲染读
   atoms/bonds），`phys-decay` 的 `decay` shape 两端无字面量
   分支（decay3d 单形状场景分发），`bio-mitosis-3d` 靠场景分发，
   数学函数模型同 shape 靠 `expr` 区分；同属设计例外，记录备查，
   不算返工。
4. **`phys-mech-energy` formula 写法**（本轮样本内）：
   `E_k+E_p=mgh+½mv²` 为恒等展开而非守恒式
   `mgh₁+½mv₁²=mgh₂+½mv₂²`；steps/desc 口径正确（总量不变、
   v=√(2gh)）。记录备查，不算返工。
5. **`math-func-frac-linear` 默认 c=0**（本轮样本内）：竖直渐近线
   x=0 与 y 轴重合，拖动 c 后分离；属参数探索设计，记录备查。

## 8. 分支

- 分支 `v967-review`，基线 `origin/main = f329647`，改动文件
  3 个：本报告（`shared-data/demo-packs/V967-REVIEW.md`）+
  拍照解题测试（`PhotoSolveProtocolV967Test.kt`）+ 拍照 docs
  （`docs-v967-photosolve-laneE.md`）；真 3D 生产代码与数据
  0 改动。push 该分支，不合入 main。报告入仓保住下一轮队列
  起点记录（见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
