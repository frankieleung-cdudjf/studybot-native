# StudyBot v9.69 Lane E：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = db6fe43`。分支 `v969-review` 基于该基线
  （独立 worktree `app-native-v969-review`）。同分支含拍照解题
  +40 用例（`docs-v969-photosolve-laneE.md`，合计 2003，
  kotlinc 全量 OK）。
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

## 0. 队列顺延（承 V968-REVIEW 预告起点）

V968 报告已入仓（`shared-data/demo-packs/V968-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-pv` 起 8 个、数学
`math-chart-regression` 起 8 个、化学 `chem-benzene-nitration` 起
6 个，生物 `bio-respiration` 起 4 个（batch 顺序、队尾回卷队首），
必查 6 项（氢键 `chem-hbond`、NaCl 晶格 `chem-nacl`、DNA
`bio-dna`、光合作用 `bio-photosynthesis`、神经调节 `bio-nerve`、
有丝分裂 `bio-mitosis-3d`）强制入选且不占队列名额，合计 32 个、
互不重复。185 个已全部逐项深抽过一遍，样本池已枯竭，本轮 32 个
均为复抽，在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-pv`、`phys-ideal-gas`、`phys-thermo1`、`phys-sound`、`phys-buoyancy`、`phys-pendulum`、`phys-doubleslit`、`phys-collision` | 通过 |
| 数学 | `math-chart-regression`、`math-chart-arith-sum`、`math-chart-median`、`math-conic-section`、`math-sphere-cuboid-3d`、`math-sphere-tetra-3d`、`math-sphere-cylinder-cone-3d`、`math-sphere-frustum-3d` | 通过 |
| 化学 | `chem-benzene-nitration`、`chem-corrosion`、`chem-electrolysis-water`、`chem-galvanic-ext`、`chem-nitric-acid`、`chem-seawater` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-respiration`、`bio-meiosis`、`bio-immunity`、`bio-hormone` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-field-composite-3d` 起，数学
`math-solid-cone` 起，化学 `chem-rate-energy` 起，生物
`bio-nerve` 起（必查项、不占队列名额，顺延跳过后从其下一项
补齐）；其余名额按 batch 顺序顺延补齐（队尾回卷队首），必查
6 项每轮强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-hbond`（`mol3d` 通用渲染，
  两端直接读 `atoms`/`bonds`）、单形状场景（`pendulum3d`/
  `doubleslit3d`/`collision3d`/`mitosis3d` 靠场景分发，shape
  字面量可缺席）、`electro3d`/`plant3d` 双模型场景中
  `chem-galvanic-ext`/`chem-seawater` 走场景构建函数的另一
  分支（shape 字面量两端均不单独出现，场景分发在位）。
- 显示控制（全场景共用，两端一致）：默认机位斜视角、360° 自由
  旋转；坐标系开关默认关、点位字母与数值标注各自独立开关、
  纯模型一键全关，步骤文案随进程同步高亮（steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，
  0 缺失；默认值均在 [min, max] 内；本轮样本内含全库唯一离网格
  默认值 `phys-ideal-gas` 的 V=22.4（见 §7 观察项 1）。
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
| P1 | `phys-pv`/`phys-ideal-gas` | p=100、V=2；n=1、T=300 K、V=22.4 L | 等温 pV=C=200；p=nRT/V=8.314×300/22.4≈111.3 kPa（约 1.1 atm，22.4 L 为 273 K 摩尔体积，300 K 时 p 略高于 1 atm，自洽） | 同式 |
| P2 | `phys-thermo1`/`phys-sound` | Q=200、W=−120；f=440 Hz | ΔU=Q+W=80（吸热且对外做功，内能净增）；λ=v/f=340/440≈0.77 m | 同式 |
| P3 | `phys-buoyancy`/`phys-pendulum` | ρ=1.0、V=500；L=1、θ=5° | F浮=ρgV排（g=9.8 口径约 4.9 N 量级）；T=2π√(l/g)≈2.01 s，小角度近似成立 | 同式（g=9.8） |
| P4 | `phys-doubleslit`/`phys-collision` | λ=600 nm、d=0.25 mm、l=0.8 m；m₁=m₂=2、v₁=4、mode=0 | Δx=lλ/d=0.8×600×10⁻⁹/0.25×10⁻³=1.92 mm；等质量弹性碰撞交换速度 v₁′=0、v₂′=4，动量守恒 8=8 | 同式 |
| M1 | `math-chart-regression`/`math-chart-arith-sum` | b=0.8、a=0；a₁=1、d=1、n=5 | ŷ=0.8x（x=5 时 ŷ=4.0）；a₅=5，S₅=5×(1+5)/2=15 | 同式 |
| M2 | `math-chart-median`/`math-conic-section` | w=1、n=5；θ=60°、α=30° | 中位数为面积平分点（左右面积各半），众数为最高矩形组中值；θ>α 得椭圆（θ=90° 圆、θ=α 抛物线、θ<α 双曲线），默认 60°>30° 为椭圆 | 同式 |
| M3 | `math-sphere-cuboid-3d`/`math-sphere-tetra-3d` | a=3、b=2、c=4；a=2 | 外接 R=½√(9+4+16)=√29/2≈2.69；正四面体 R=a√6/4≈1.22、r=a√6/12≈0.41，R:r=3:1 | 同式 |
| M4 | `math-sphere-cylinder-cone-3d`/`math-sphere-frustum-3d` | shape=0、r=1、h=3；shape=0、R=2、r=1、h=3 | 圆柱外接 R=√(1+2.25)=√3.25≈1.80（圆锥外接 5/3≈1.67、内切 ≈0.72）；圆台外接球心距下底 x=(1−4+9)/6=1，R球=√(4+1)=√5≈2.24 | 同式 |
| C1 | `chem-benzene-nitration`/`chem-corrosion` | c=1、prog=50；t=0、prog=50 | C₆H₆+HNO₃→C₆H₅NO₂+H₂O 配平 C6/H7/N1/O3；吸氧腐蚀 2Fe+O₂+2H₂O=2Fe(OH)₂ 配平 Fe2/O4/H4 | 同 formula |
| C2 | `chem-electrolysis-water`/`chem-galvanic-ext` | c=0.5、prog=50；t=0、prog=50 | 2H₂O=2H₂↑+O₂↑（通电）体积比 2:1；燃料电池 2H₂+O₂=2H₂O 配平 H4/O2 | 同 formula |
| C3 | `chem-nitric-acid`/`chem-seawater` | prog=50；t=0、prog=50 | 4NH₃+5O₂=4NO+6H₂O 配平 N4/H12/O10；2Br⁻+Cl₂=Br₂+2Cl⁻ 电荷 −2=−2，Mg²⁺+2OH⁻=Mg(OH)₂↓ 电荷 0=0 | 同 formula |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-respiration`/`bio-meiosis` | phase=0（两模型同） | C₆H₁₂O₆+6O₂=6CO₂+6H₂O 配平，三阶段场所细胞质基质→线粒体基质→线粒体内膜；2n=46 复制后 92 条染色单体，减数分裂后 n=23，复制一次分裂两次 | 同式 |
| B2 | `bio-immunity`/`bio-hormone` | phase=0、line=0；glucose=5.5、phase=0 | 体液免疫主角抗体、细胞免疫主角效应 T 细胞、记忆细胞保留记忆；血糖 5.5 在 3.9–6.1 mmol/L 正常区间，胰岛素唯一降血糖、负反馈 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式配平，光反应（类囊体）供 ATP 与 NADPH、暗反应在基质 | 同式 |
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
- 向量：向量禁词叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 687 个文件，其中 617 个与
  Android `assets/` 逐文件 md5 一致、616 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 70/71 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1823 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。
增量全部来自模拟卷扩库的批次日志与数据注记（×3 镜像）、
papers-index 扩容（778 → 796 条）及 V968 报告正文入仓；
0 新增 live 内容。

**live 残留 0**：三镜像数据 JSON（shared-data 627 个、两端各
617 个）递归扫描 `"subject":"语文"`（含带空格写法）命中 0；
papers-index 796 条分科为物理 332 / 数学 130 / 化学 121 /
生物 109 / 英语 104，语文 0；模拟卷索引 394 套 / 7312 题
（数学 93 套、英语 86、化学 82、生物 81、物理 52）分科均无
语文；review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1551 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V968 报告正文入仓；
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

三镜像数据 JSON（shared-data 627 个、两端各 617 个）递归扫描
`"subject":"地理"`（含带空格写法）命中 0；papers-index 796 条
无地理；模拟卷 394 套 / 7312 题均无地理；question-manifest
无地理科目条目；demo-packs 中地理仅 16 个 2D 图，真 3D 185 个
无地理。

## 7. 观察项（均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续，本轮样本内）：全库 455 个
   参数中仅 `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）不在
   step=1 的网格上；滑杆拖动后无法回到 22.4。属既有设计取舍，
   记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation /
   geo-revolution / geo-daylength / geo-climate 的 `data.svg`
   为空字符串，靠 globe 场景渲染；若 svg 是无场景时的兜底图，
   这 4 个无兜底。无真机无法确认实际呈现，不声称有问题，
   记录备查。
3. **单形状/通用渲染 shape 键冗余或缺失**：`chem-hbond` 的
   `data.shape` 两端不按 shape 字面量分支（mol3d 通用渲染读
   atoms/bonds），`bio-mitosis-3d`/`phys-pendulum`/
   `phys-doubleslit`/`phys-collision` 靠场景分发，
   `chem-galvanic-ext`/`chem-seawater` 走双模型场景构建函数
   的另一分支；同属设计例外，记录备查，不算返工。
4. **`phys-buoyancy` 默认值口径**（本轮样本内）：默认 ρ=1.0、
   V=500，F浮 按 g=9.8 约 4.9 N 量级、按 g=10 估算 5.0 N；
   两端 g 口径一致（9.8），记录备查，不算返工。

## 8. 分支

- 分支 `v969-review`，基线 `origin/main = db6fe43`，改动文件
  3 个：本报告（`shared-data/demo-packs/V969-REVIEW.md`）+
  拍照解题测试（`PhotoSolveProtocolV969Test.kt`）+ 拍照 docs
  （`docs-v969-photosolve-laneE.md`）；真 3D 生产代码与数据
  0 改动。push 该分支，不合入 main。报告入仓保住下一轮队列
  起点记录（见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
