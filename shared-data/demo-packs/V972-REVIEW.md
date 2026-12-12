# StudyBot v9.72 Lane E：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`bdc6e47`（v9.71 final，origin/main）。分支 `v972-review`
  基于该基线（独立 worktree）。同分支含拍照解题
  +40 用例（`docs-v972-photosolve-laneE.md`，合计 2123，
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

## 0. 队列顺延（承 V971-REVIEW 预告起点）

V971 报告已入仓（`shared-data/demo-packs/V971-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-efield-lines` 起
8 个、数学 `math-func-tan-shift` 起 8 个、化学
`chem-pcl3` 起 6 个，生物 `bio-mendel` 起 4 个，
必查 6 项（氢键 `chem-hbond`、NaCl 晶格
`chem-nacl`、DNA `bio-dna`、光合作用 `bio-photosynthesis`、神经调节
`bio-nerve`、有丝分裂 `bio-mitosis-3d`）强制入选且不占队列名额，
合计 32 个、互不重复。185 个已全部逐项深抽过一遍，样本池已枯竭，
本轮 32 个均为复抽，在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-efield-lines`、`phys-centripetal`、`phys-kepler`、`phys-satellite`、`phys-reflection`、`phys-total-reflection`、`phys-photoelectric`、`phys-hooke` | 通过 |
| 数学 | `math-func-tan-shift`、`math-func-sincos-sum`、`math-func-sqrt-shift`、`math-func-hook`、`math-func-comp-cos`、`math-func-quartic`、`math-func-exp-linear`、`math-conic-parabola-right` | 通过 |
| 化学 | `chem-pcl3`、`chem-c2h4`、`chem-c2h2`、`chem-benzene`、`chem-h2o2`、`chem-nh3` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-mendel`、`bio-evolution`、`bio-cell-structure`、`bio-respiration` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-mech-energy` 起，数学
`math-conic-parabola-down` 起，化学 `chem-co2` 起，生物
`bio-meiosis` 起（其后队尾回卷队首，必查项不占队列名额、
顺延跳过后从其下一项补齐）；其余名额按 batch 顺序顺延补齐
（队尾回卷队首），必查 6 项每轮强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-pcl3`/`chem-c2h4`/`chem-c2h2`/
  `chem-h2o2`/`chem-nh3`/`chem-hbond`（`mol3d` 通用渲染，两端
  直接读 `atoms`/`bonds`，shape 字面量两端均缺席）、单形状场景
  （`mitosis3d` 靠场景分发，shape 字面量可缺席）；
  `chem-benzene` shape 字面量两端在位（特殊渲染）。
- 显示控制（全场景共用，两端一致）：默认机位斜视角、360° 自由
  旋转；坐标系开关默认关、点位字母与数值标注各自独立开关、
  纯模型一键全关，步骤文案随进程同步高亮（steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，
  0 缺失；默认值均在 [min, max] 内。
- 文案：32 个样本 `steps` 均为 4 条，`formula`/`desc`/`point`/`q`
  均非空；必查项文案与课本一致——
  氢键 O—H…O（`chem-hbond`，氢键在 `bonds` 中 type 0 表示虚线，
  属设计；原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、
  键角 104.5°，与 note 一致）；NaCl 配位数 6、晶胞含 Na⁺ 4 /
  Cl⁻ 4、a=563 pm；DNA 反向平行、A—T 2 个氢键 / G—C 3 个氢键、
  螺距 3.4 nm / 10 对碱基、直径 2 nm；光合作用
  6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂（光反应供 ATP 与 NADPH）；
  神经静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV、
  电信号 → 化学信号 → 电信号；有丝分裂默认 phase=2（中期）
  46 条染色体。微观粒子身份/轨迹/标注：神经 Na⁺ 内流/K⁺ 外流、
  晶格离子球带电荷标注、分子原子球带元素符号标注，两端读数与
  文案一致。

## 2. 公式独立复算（默认参数，32 个样本逐项，全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-efield-lines`/`phys-centripetal` | Q=2、r=0.5；m=1、r=1、w=3 | E=kQ/r²（Q 以 μC 计 =9×10⁹×2×10⁻⁶/0.25=7.2×10⁴ N/C），电场线疏密表强弱；F=mω²r=9 N，v=ωr=3 m/s，mv²/r=9 N 一致 | 同式 |
| P2 | `phys-kepler`/`phys-satellite` | a=2、e=0.5；h=400 | T=√a³=2√2≈2.83（相对单位），近日点 a(1−e)=1、远日点 a(1+e)=3；v=√(GM/(R+h))=√(3.986×10¹⁴/6.771×10⁶)≈7.67 km/s＜7.9 km/s | 同式 |
| P3 | `phys-reflection`/`phys-total-reflection` | theta=45；n=1.5、theta=50 | 反射角=入射角=45°；临界角 C=arcsin(1/1.5)≈41.8°，入射角 50°＞C，发生全反射 | 同式 |
| P4 | `phys-photoelectric`/`phys-hooke` | nu=8、W=2；k=100、x=0.2 | hν（ν 以 10¹⁴ Hz 计）≈3.31 eV＞W₀=2 eV，E_k=hν−W₀≈1.31 eV，有光电子；F=kx=20 N，弹性势能 ½kx²=2 J | 同式 |
| M1 | `math-func-tan-shift`/`math-func-sincos-sum` | a=1、b=1、c=0；a=1、b=1 | y=tan x，周期 π、渐近线 x=π/2+kπ；y=sin x+cos x=√2 sin(x+π/4)，最大值 √2 | 同式 |
| M2 | `math-func-sqrt-shift`/`math-func-hook` | a=1、b=0、c=0；a=1、b=1 | y=√x，定义域 x≥0、过原点；y=x+1/x，x＞0 时由均值不等式最小值 2（x=1 处） | 同式 |
| M3 | `math-func-comp-cos`/`math-func-quartic` | a=1、b=1、c=0、d=0；a=1、b=0、c=0 | y=cos x，周期 2π、值域 [−1,1]；y=x⁴，偶函数、最小值 0（x=0 处） | 同式 |
| M4 | `math-func-exp-linear`/`math-conic-parabola-right` | a=1、b=0、c=0；p=2 | y=eˣ，过 (0,1)、渐近线 y=0；y²=4x，焦点 (1,0)、准线 x=−1 | 同式 |
| C1 | `chem-pcl3`/`chem-c2h4` | rot=0、scale=1（两模型同） | 原子坐标复算 P—Cl=2.04 Å、键角约 100.0°（三角锥形）；C=C=1.34 Å（键级 2）、C—H=1.09 Å，六原子共平面 | 同 atoms/bonds |
| C2 | `chem-c2h2`/`chem-benzene` | rot=0、scale=1（两模型同） | 坐标复算 C≡C=1.20 Å（键级 3）、C—H=1.06 Å、四原子共线（直线形）；苯环 C—C=1.39 Å（介于单双键之间）、C—H=1.09 Å，平面正六边形 | 同 atoms/bonds |
| C3 | `chem-h2o2`/`chem-nh3` | rot=0、scale=1（两模型同） | 坐标复算 O—O=1.45 Å（过氧键）、O—H=0.96 Å，两 H 不共平面（书页形）；N—H=1.01 Å、键角约 107.0°（三角锥形） | 同 atoms/bonds |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-mendel`/`bio-evolution` | phase=0；t=5、s=0.5 | DD×dd→F₁ 全 Dd，F₁ 自交 F₂ 高:矮=3:1、DD:Dd:dd=1:2:1；进化实质为种群基因频率定向改变，选择强度越大频率变化越快 | 同式 |
| B2 | `bio-cell-structure`/`bio-respiration` | layer=0；phase=0 | 细胞=细胞膜+细胞质+细胞核，植物特有叶绿体/液泡/细胞壁；有氧呼吸式配平 C₆H₁₂O₆+6O₂=6CO₂+6H₂O+能量，三阶段场所依次细胞质基质→线粒体基质→线粒体内膜 | 同 formula |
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
  shape 字面量两端全部在位。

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
  无 shape 键 11 个，均为单形状/按 id 分发场景设计（本轮样本
  内含其中 1 个：mitosis）。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级
  ∈ {1,2,3}，唯一例外 `chem-hbond` 氢键 type 0（虚线，
  设计如此）。
- 向量：向量禁词叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 757 个文件，其中 684 个与
  Android `assets/` 逐文件 md5 一致、683 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 73/74 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1912 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。
增量全部来自模拟卷扩库的批次日志与数据注记（×3 镜像）、
papers-index 扩容（846 → 863 条）及 V971 报告正文入仓；
0 新增 live 内容。

**live 残留 0**：三镜像数据 JSON（shared-data 694 个、两端各
684 个）递归扫描 `"subject":"语文"`（含带空格写法）命中 0；
papers-index 863 条分科为物理 341 / 数学 144 / 化学 134 /
英语 125 / 生物 119，语文 0；模拟卷索引 461 套 / 7995 题
（数学 107 套、英语 107、化学 95、生物 91、物理 61）分科均无
语文；review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1635 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V971 报告正文入仓；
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

三镜像数据 JSON（shared-data 694 个、两端各 684 个）递归扫描
`"subject":"地理"`（含带空格写法）命中 0；papers-index 863 条
无地理；模拟卷 461 套 / 7995 题均无地理；question-manifest
无地理科目条目；demo-packs 中地理仅 16 个 2D 图，真 3D 185 个
无地理。

## 7. 观察项（均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续）：全库 455 个参数中仅
   `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）不在 step=1 的
   网格上；滑杆拖动后无法回到 22.4。属既有设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation /
   geo-revolution / geo-daylength / geo-climate 的 `data.svg`
   为空字符串，靠 globe 场景渲染；若 svg 是无场景时的兜底图，
   这 4 个无兜底。无真机无法确认实际呈现，不声称有问题，
   记录备查。
3. **单形状/通用渲染 shape 键冗余或缺失**：`chem-pcl3`/
   `chem-c2h4`/`chem-c2h2`/`chem-h2o2`/`chem-nh3`/`chem-hbond`
   的 `data.shape` 两端不按 shape 字面量分支（mol3d 通用渲染读
   atoms/bonds），`bio-mitosis-3d` 靠场景分发；同属设计例外，
   记录备查，不算返工。苯环 bonds 以单双键交替表示（Kekulé 式），
   formula 已注明大 π 键、键长 1.39 Å 均等，记录备查。

## 8. 分支

- 分支 `v972-review`，基线 `bdc6e47`，改动文件 3 个：本报告
  （`shared-data/demo-packs/V972-REVIEW.md`）+ 拍照解题测试
  （`PhotoSolveProtocolV972Test.kt`）+ 拍照 docs
  （`docs-v972-photosolve-laneE.md`）；真 3D 生产代码与数据
  0 改动。push 该分支，不合入 main。报告入仓保住下一轮队列
  起点记录（见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
