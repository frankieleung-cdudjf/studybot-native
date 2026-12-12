# StudyBot v9.71 Lane E：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`cfdee38`（v9.70 final，origin/main）。分支 `v971-review`
  基于该基线（独立 worktree `app-native-v971-review`）。同分支含拍照解题
  +40 用例（`docs-v971-photosolve-laneE.md`，合计 2083，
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

## 0. 队列顺延（承 V970-REVIEW 预告起点）

V970 报告已入仓（`shared-data/demo-packs/V970-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-lens-concave` 起
8 个、数学 `math-solid-prism-tri` 起 8 个、化学
`chem-rxn-ammonia-3d` 起 6 个，生物 `bio-phototropism` 起 4 个
（队尾回卷队首，必查项 `bio-mitosis-3d`/`bio-dna` 不占名额、
跳过后补齐 `bio-gene-expression`/`bio-genetic-code`/
`bio-blood-type`），必查 6 项（氢键 `chem-hbond`、NaCl 晶格
`chem-nacl`、DNA `bio-dna`、光合作用 `bio-photosynthesis`、神经调节
`bio-nerve`、有丝分裂 `bio-mitosis-3d`）强制入选且不占队列名额，
合计 32 个、互不重复。185 个已全部逐项深抽过一遍，样本池已枯竭，
本轮 32 个均为复抽，在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-lens-concave`、`phys-refraction`、`phys-freefall`、`phys-efield`、`phys-capacitor`、`phys-transformer`、`phys-ac`、`phys-power` | 通过 |
| 数学 | `math-solid-prism-tri`、`math-solid-pyramid-tri`、`math-solid-pyramid-quad`、`math-solid-cylinder-unfold`、`math-solid-cone-unfold`、`math-solid-sphere-section`、`math-solid-prism-hex`、`math-func-log-shift` | 通过 |
| 化学 | `chem-rxn-ammonia-3d`、`chem-rxn-ethylene-3d`、`chem-co`、`chem-hcl`、`chem-h2s`、`chem-so2` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-phototropism`、`bio-gene-expression`、`bio-genetic-code`、`bio-blood-type` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-efield-lines` 起，数学
`math-func-tan-shift` 起，化学 `chem-pcl3` 起，生物
`bio-mendel` 起（其后队尾回卷队首，必查项不占队列名额、
顺延跳过后从其下一项补齐）；其余名额按 batch 顺序顺延补齐
（队尾回卷队首），必查 6 项每轮强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-hbond`/`chem-h2s`/`chem-so2`
  （`mol3d` 通用渲染，两端直接读 `atoms`/`bonds`，shape 字面量
  两端均缺席）、单形状/按 id 分发场景
  （`drop3d`/`efield3d`/`mitosis3d` 靠场景分发、
  `reaction3d` 两个制气模型靠 id 字面量两端分发，shape
  字面量可缺席）。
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
| P1 | `phys-lens-concave`/`phys-refraction` | f=10（凹透镜取负）、u=20；θ₁=30°、n=1.5 | 1/v=−1/10−1/20=−3/20，v≈−6.67（同侧虚像、缩小）；sinθ₂=sin30°/1.5=1/3，θ₂≈19.5° | 同式 |
| P2 | `phys-freefall`/`phys-efield` | h=20、g=9.8；Q=2、r=0.5 | t=√(2h/g)=√(40/9.8)≈2.02 s，v=gt≈19.8 m/s；E=kQ/r²（Q 以 μC 计 ≈7.2×10⁴ N/C），与 r² 成反比 | 同式 |
| P3 | `phys-capacitor`/`phys-transformer` | C=100、U=6；N₁=200、N₂=400、U₁=110 | Q=CU（C 以 μF 计 Q=600 μC），E=½CU²≈1.8 mJ；U₂=U₁N₂/N₁=220 V（升压） | 同式 |
| P4 | `phys-ac`/`phys-power` | f=50、Em=220；U=12、R=10 | ω=2πf=100π、T=0.02 s，有效值 Em/√2≈155.6 V；I=U/R=1.2 A，P=U²/R=14.4 W | 同式 |
| M1 | `math-solid-prism-tri`/`math-solid-pyramid-tri` | a=3、h=4；a=3、h=3 | 底 S=√3/4·9=9√3/4，棱柱 V=Sh=9√3≈15.59；棱锥 V=Sh/3=9√3/4≈3.90 | 同式 |
| M2 | `math-solid-pyramid-quad`/`math-solid-cylinder-unfold` | a=3、h=4；r=2、h=3 | 底 S=9，V=9×4/3=12；侧面展开宽 2πr=4π，S侧=2πrh=12π≈37.70 | 同式 |
| M3 | `math-solid-cone-unfold`/`math-solid-sphere-section` | r=2、h=3；R=3、d=1 | 母线 l=√(r²+h²)=√13≈3.61，S侧=πrl=2√13π≈22.65，扇形圆心角 360°r/l≈199.7°；截面圆 r=√(R²−d²)=√8≈2.83 | 同式 |
| M4 | `math-solid-prism-hex`/`math-func-log-shift` | a=2、h=4；a=1、b=0、c=0 | 底 S=6×√3/4×4=6√3，V=Sh=24√3≈41.57；y=ln x，渐近线 x=0、零点 x=1 | 同式 |
| C1 | `chem-rxn-ammonia-3d`/`chem-rxn-ethylene-3d` | T=100、m=5；T=170、V=10 | 2NH₄Cl+Ca(OH)₂=△=CaCl₂+2NH₃↑+2H₂O 配平 N2/H10/Cl2/Ca1/O2；CH₃CH₂OH=浓硫酸170℃=CH₂=CH₂↑+H₂O 配平 C2/H6/O1 | 同 formula |
| C2 | `chem-co`/`chem-hcl` | rot=0、scale=1（两模型同） | 原子坐标复算 C≡O 键长 1.13 Å（键级 3）；H—Cl 键长 1.27 Å（键级 1，极性共价键） | 同 atoms/bonds |
| C3 | `chem-h2s`/`chem-so2` | rot=0、scale=1（两模型同） | 坐标复算 S—H=1.35 Å、键角 92.0°（折线形）；S=O=1.43 Å、键角 119.0°（折线形） | 同 atoms/bonds |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-phototropism`/`bio-gene-expression` | light=2、t=6；phase=0 | 单侧光使生长素向背光侧运输、背光侧生长快而向光弯曲；转录 DNA→mRNA、翻译 mRNA→蛋白质，密码子为 mRNA 上三个相邻碱基 | 同式 |
| B2 | `bio-genetic-code`/`bio-blood-type` | codon=0；father=1、mother=4 | 密码子 64 种（61 种编码+3 种终止 UAA/UAG/UGA），决定 20 种氨基酸，起始 AUG；IA/IB 对 i 显性，IAi×ii→A:O=1:1 | 同 formula |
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
  内含其中 5 个：ammonia/ethylene/freefall/efield/mitosis）。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级
  ∈ {1,2,3}，唯一例外 `chem-hbond` 氢键 type 0（虚线，
  设计如此）。
- 向量：向量禁词叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 739 个文件，其中 667 个与
  Android `assets/` 逐文件 md5 一致、666 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 72/73 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1892 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。
增量全部来自模拟卷扩库的批次日志与数据注记（×3 镜像）、
papers-index 扩容（814 → 846 条）及 V970 报告正文入仓；
0 新增 live 内容。

**live 残留 0**：三镜像数据 JSON（shared-data 677 个、两端各
667 个）递归扫描 `"subject":"语文"`（含带空格写法）命中 0；
papers-index 846 条分科为物理 339 / 数学 141 / 化学 131 /
英语 119 / 生物 116，语文 0；模拟卷索引 444 套 / 7897 题
（数学 104 套、英语 101、化学 92、生物 88、物理 59）分科均无
语文；review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1607 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V970 报告正文入仓；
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

三镜像数据 JSON（shared-data 677 个、两端各 667 个）递归扫描
`"subject":"地理"`（含带空格写法）命中 0；papers-index 846 条
无地理；模拟卷 444 套 / 7897 题均无地理；question-manifest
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
3. **单形状/通用渲染 shape 键冗余或缺失**：`chem-hbond`/
   `chem-h2s`/`chem-so2` 的 `data.shape` 两端不按 shape 字面量
   分支（mol3d 通用渲染读 atoms/bonds），`phys-freefall`/
   `phys-efield`/`bio-mitosis-3d` 靠场景分发，`reaction3d`
   制气模型靠 id 分发；同属设计例外，记录备查，不算返工。

## 8. 分支

- 分支 `v971-review`，基线 `cfdee38`，改动文件 3 个：本报告
  （`shared-data/demo-packs/V971-REVIEW.md`）+ 拍照解题测试
  （`PhotoSolveProtocolV971Test.kt`）+ 拍照 docs
  （`docs-v971-photosolve-laneE.md`）；真 3D 生产代码与数据
  0 改动。push 该分支，不合入 main。报告入仓保住下一轮队列
  起点记录（见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
