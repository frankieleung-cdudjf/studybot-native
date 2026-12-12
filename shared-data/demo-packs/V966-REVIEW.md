# StudyBot v9.66 Lane E：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = c887e2b`（与任务给定一致）。分支
  `v966-review` 基于该基线（独立 worktree `app-native-v966-review`）。
  同分支含拍照解题 +40 用例（`docs-v966-photosolve-laneE.md`，
  合计 1883，kotlinc 全量 OK）。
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

## 0. 队列顺延（承 V965-REVIEW 预告起点）

V965 报告已入仓（`shared-data/demo-packs/V965-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-power` 起 8 个、
数学 `math-func-cos` 起 8 个、化学 `chem-kcl` 起 6 个（V965 预告
化学起点为必查项 `chem-nacl`，不占队列名额，实际首个队列样本为
其后 `chem-kcl`），生物 `bio-hormone` 起 4 个（顺延途中
`bio-nerve` 为必查项、不占队列名额，队列为 hormone/ecosystem/
energy-flow/population；batch 顺序、队尾回卷队首），必查 6 项
（氢键 `chem-hbond`、NaCl 晶格 `chem-nacl`、DNA `bio-dna`、
光合作用 `bio-photosynthesis`、神经调节 `bio-nerve`、有丝分裂
`bio-mitosis-3d`）强制入选且不占队列名额，合计 32 个、互不重复。
185 个已全部逐项深抽过一遍，样本池已枯竭，本轮 32 个均为复抽，
在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-power`、`phys-efield-lines`、`phys-centripetal`、`phys-kepler`、`phys-satellite`、`phys-reflection`、`phys-total-reflection`、`phys-photoelectric` | 通过 |
| 数学 | `math-func-cos`、`math-func-exp`、`math-func-power`、`math-func-reciprocal`、`math-func-quadratic`、`math-func-cubic`、`math-func-abs`、`math-func-exp-decay` | 通过 |
| 化学 | `chem-kcl`、`chem-cao`、`chem-mgo`、`chem-fe2o3`、`chem-caco3`、`chem-graphite` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-hormone`、`bio-ecosystem`、`bio-energy-flow`、`bio-population` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-hooke` 起，数学
`math-func-frac-linear` 起，化学 `chem-crystal` 起，生物
`bio-dna-replication` 起（顺延途中遇必查 6 项不占队列名额）；
其余名额按 batch 顺序顺延补齐（队尾回卷队首），必查 6 项每轮
强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-hbond`（`mol3d` 通用渲染，
  两端直接读 `atoms`/`bonds`，shape 字面量不作分支）、单形状场景
  （`bio-mitosis-3d` 的 `mitosis3d` 按场景分发，无 shape 键）。
  数学 8 个函数模型同为 `curve3d`/`func` 通用渲染，靠 `expr`
  区分，两端一致。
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
| P1 | `phys-power`/`phys-efield-lines` | U=12 V、R=10 Ω；Q=2 μC、r=0.5 m | I=U/R=1.2 A，P=UI=U²/R=14.4 W；E=kQ/r²=9×10⁹×2×10⁻⁶/0.25=7.2×10⁴ N/C，方向沿半径向外 | 同式 |
| P2 | `phys-centripetal`/`phys-kepler` | m=1 kg、r=1 m、ω=3 rad/s；a=2、e=0.5 | F=mω²r=9 N，v=ωr=3 m/s，T=2π/ω≈2.09 s；b=a√(1−e²)≈1.73，T∝a^1.5≈2.83（相对单位），太阳在焦点 | 同式 |
| P3 | `phys-satellite`/`phys-reflection` | h=400 km；θ=45° | v=√(GM/(R+h))≈7.67 km/s（<第一宇宙速度 7.9），T≈92.4 min；反射角=入射角=45° | 同式 |
| P4 | `phys-total-reflection`/`phys-photoelectric` | n=1.5、θ=50°；ν=8×10¹⁴ Hz、W₀=2 eV | 临界角 C=arcsin(1/1.5)≈41.8°，50°>C 发生全反射；hν≈3.31 eV，E_k=hν−W₀≈1.31 eV>0，有光电子 | 同式 |
| M1 | `math-func-cos`/`math-func-exp` | a=b=1、c=0（两模型同） | y=cos x：y(0)=1、y(1)≈0.54、周期 2π、值域 [−1,1]；y=e^x：y(0)=1、y(1)≈2.72，单调递增、渐近线 y=0 | 同式 |
| M2 | `math-func-power`/`math-func-reciprocal` | a=1、b=2、c=0；a=1、b=c=0 | y=x²：y(0)=0、y(2)=4，偶函数；y=1/x：x=0 无定义（渐近线 x=0），y(1)=1、y(2)=0.5 | 同式 |
| M3 | `math-func-quadratic`/`math-func-cubic` | a=1、b=c=0（两模型同） | y=x² 顶点 (0,0)、开口向上；y=x³+x：y(1)=2、y(2)=10，导数 3x²+1>0 恒单调递增、奇函数 | 同式 |
| M4 | `math-func-abs`/`math-func-exp-decay` | a=1、b=c=0；a=2、b=0.5、c=0 | y=\|x\| 折点 (0,0)、左右斜率 ∓1；y=2e^(−0.5x)：y(0)=2、y(2)≈0.74，半衰期 ln2/0.5≈1.39，渐近线 y=0 | 同式 |
| C1 | `chem-kcl`/`chem-cao` | n=2、rot=0（两模型同） | NaCl 型配位数 6、晶胞各含 4/4；由 a=629 pm 反算 KCl 密度 ≈1.99 g/cm³（实际 1.98），a=481 pm 反算 CaO ≈3.35（实际 3.34） | 同 formula |
| C2 | `chem-mgo`/`chem-fe2o3` | n=2、rot=0（两模型同） | a=421 pm 反算 MgO 密度 ≈3.59 g/cm³（实际 3.58），配位数 6；Fe³⁺ 占 2/3 八面体空隙得 Fe:O=2:3，电荷 2×(+3)+3×(−2)=0 | 同 formula |
| C3 | `chem-caco3`/`chem-graphite` | n=2、rot=0（两模型同） | Ca²⁺:CO₃²⁻=1:1 电荷守恒，CO₃²⁻ 平面三角形键角 120°；石墨层内 C—C 142 pm、键角 120°（sp²），层间距 335 pm≈2.36 倍层内键长，层间范德华力 | 同 formula |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-hormone`/`bio-ecosystem` | glucose=5.5、phase=0；level=0 | 5.5 在正常空腹 3.9–6.1 mmol/L 内，胰岛素降血糖（唯一）、胰高血糖素升血糖，负反馈；生态系统=生物群落+非生物环境，生产者→消费者→分解者 | 同式 |
| B2 | `bio-energy-flow`/`bio-population` | level=0；t=5、K=500 | 传递效率 10%–20%：生产者 1000 kJ → 初级消费者 100–200 kJ → 次级 10–40 kJ，单向逐级递减；S 形趋近 K=500，K/2=250 时增长速率最大 | 同式 |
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
- 函数：本轮 8 个函数模型 `expr` 与 formula 一致，定义域/渐近线
  模型（`math-func-reciprocal` 的 x=b 处）在样本点出现预期
  无定义，与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 606 个文件，其中 550 个数据
  文件与 Android `assets/` 逐文件 md5 一致、549 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 56/57 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`、papers-index `b4d53dea`、
  review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1729 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。
增量全部来自模拟卷扩库（309 套 → 327 套）的批次日志与数据注记
（×3 镜像）、papers-index 扩容（717 → 735 条）及 V965 报告正文
入仓；0 新增 live 内容。

**live 残留 0**：三镜像数据 JSON 递归扫描
`"subject":"语文"`（含带空格写法）命中 0；papers-index 735 条
分科为物理 323 / 数学 116 / 化学 107 / 生物 101 / 英语 88，
语文 0；模拟卷 327 套 / 结构化 6456 题（数学 79 套/1170 题、
生物 73/1147、化学 68/974、英语 64/2468、物理 43/697）分科
均无语文；review-catalog 科目为 physics/math/chem/bio/geo，
无语文；formulas 140 条为 math/physics/chem，无语文；
无语文数据文件。

## 6. 地理核验（grep 实测 1453 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V965 报告正文入仓；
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

三镜像数据 JSON 递归扫描 `"subject":"地理"`（含带空格写法）
命中 0；papers-index 735 条无地理；模拟卷 327 套 / 结构化
6456 题均无地理；question-manifest 无地理科目条目；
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
   atoms/bonds），`bio-mitosis-3d` 靠场景分发，数学 8 个函数
   模型同 shape 靠 `expr` 区分；同属设计例外，记录备查，
   不算返工。
4. **`phys-efield-lines` 的 Q 可为负**（本轮样本内）：Q 参数
   范围 −2~2 μC，默认 +2；Q=0 时 E=0、电场线消失，Q<0 时
   场线方向反转，公式 E=kQ/r² 口径自洽。记录备查。
5. **`math-func-exp` 的 b 可为负**（本轮样本内）：b 范围
   −2~2，默认 1；b<0 时变为衰减型、与 `math-func-exp-decay`
   形态重叠，b=0 时退化常数。属参数探索设计，记录备查。

## 8. 分支

- 分支 `v966-review`，基线 `origin/main = c887e2b`，改动文件
  3 个：本报告（`shared-data/demo-packs/V966-REVIEW.md`）+
  拍照解题测试（`PhotoSolveProtocolV966Test.kt`）+ 拍照 docs
  （`docs-v966-photosolve-laneE.md`）；真 3D 生产代码与数据
  0 改动。push 该分支，不合入 main。报告入仓保住下一轮队列
  起点记录（见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
