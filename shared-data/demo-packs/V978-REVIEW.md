# StudyBot v9.78 Lane E：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：origin/main `237d90c`（含 v9.77 Lane E 合入）。分支
  `v978-review` 基于该基线（独立克隆 `~/workspace/.v978-review/repo`）。
  同分支含拍照解题 +40 用例（`docs-v978-photosolve-laneE.md`，
  合计 2363，kotlinc 全量 OK (2363 tests)，新类 OK (40 tests)，
  静态脚本 38 passed；只用 `TEST-MOCK` 哨兵与虚构占位，
  未用真实 Key，拍照生产代码 0 改动，结论锁定
  「二面角钝角、正切 −√6/3」）。
- 范围：本报告 + 拍照解题测试文件与 docs；**真 3D 生产代码 0 改动**；
  18 道三电荷题、v8.3 文件未动；未发 IPA/APK 中间包、
  未付费、未动账单、未用真实 Key。
- 结论：分层抽查 **32 个，32/32 通过，返工 0 个**；公式独立复算
  覆盖全部 32 个样本，全部吻合；O1–O3 回归全部通过；程序化审计
  覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题（观察项见 §7）；
  向量禁词 0 命中；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条五段式 / 2D 图 16 个）
  逐项核验在位。
- 未做：未编译 App；**无真机，未做真机验证，不声称已验过**。本报告
  所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 0. 队列顺延（承 V977-REVIEW 预告起点）

V977 报告已入仓（`shared-data/demo-packs/V977-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-centripetal` 起 8 个、
数学 `math-conic-section` 起 8 个（队尾回卷队首）、化学
`chem-rate-energy` 起 6 个（其后 `chem-hbond` 为必查项、顺延跳过，
队尾回卷队首补齐），生物 `bio-population` 起 4 个（队尾回卷，
必查项 `bio-mitosis-3d`/`bio-dna` 跳过补齐），必查 6 项（氢键
`chem-hbond`、NaCl 晶格 `chem-nacl`、DNA `bio-dna`、光合作用
`bio-photosynthesis`、神经调节 `bio-nerve`、有丝分裂
`bio-mitosis-3d`）强制入选且不占队列名额，合计 32 个、互不重复。
185 个已全部逐项深抽过一遍，样本池已枯竭，本轮 32 个均为复抽，
在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-centripetal`、`phys-kepler`、`phys-satellite`、`phys-reflection`、`phys-total-reflection`、`phys-photoelectric`、`phys-hooke`、`phys-mech-energy` | 通过 |
| 数学 | `math-conic-section`、`math-sphere-cuboid-3d`、`math-sphere-tetra-3d`、`math-sphere-cylinder-cone-3d`、`math-sphere-frustum-3d`、`math-solid-cone`、`math-solid-cylinder`、`math-solid-sphere` | 通过 |
| 化学 | `chem-rate-energy`、`chem-protein`、`chem-rxn-haber-3d`、`chem-rxn-sulfuric-3d`、`chem-rxn-chloralkali-3d`、`chem-rxn-iron-3d` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-population`、`bio-dna-replication`、`bio-phototropism`、`bio-gene-expression` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-harmonic` 起，数学
`math-solid-tetra` 起，化学 `chem-rxn-ammonia-3d` 起，生物
`bio-genetic-code` 起（队尾回卷队首，必查项不占队列名额、
顺延跳过后从其下一项补齐）；必查 6 项每轮强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端在位情况与
  设计例外一致——`chem-hbond`（`mol3d` 通用渲染，两端直接读
  `atoms`/`bonds`，shape 字面量两端均无）、工业反应 4 个
  （`chem-rxn-haber-3d`/`chem-rxn-sulfuric-3d`/
  `chem-rxn-chloralkali-3d`/`chem-rxn-iron-3d` 无 shape 键、
  靠 `reaction3d` 场景内按 id 分发，id 字面量两端在位）、
  `bio-mitosis-3d`（`mitosis3d` 靠场景分发，无 shape 键）；
  其余 26 个样本 shape 字面量两端在位。
- 显示控制（全场景共用，两端一致）：默认机位斜视角、360° 自由
  旋转；坐标系开关默认关、点位字母与数值标注各自独立开关、
  纯模型一键全关，步骤文案随进程同步高亮（steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，
  0 缺失；默认值均在 [min, max] 内。
- 文案：32 个样本 `steps` 均为 4 条，`formula`/`desc`/`point`/`q`
  均非空；必查项文案与课本一致——氢键 O—H…O（`chem-hbond`，
  氢键在 `bonds` 中 type 0 表示虚线，属设计；原子坐标复算
  O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角约 104.5°，与
  note 一致）；NaCl 配位数 6、晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；
  DNA 反向平行、A—T 2 个氢键 / G—C 3 个氢键、螺距 3.4 nm /
  10 对碱基、直径 2 nm；光合作用
  6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂（光反应供 ATP 与 NADPH）；神经
  静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV、
  电信号 → 化学信号 → 电信号；有丝分裂默认 phase=2（中期）
  46 条染色体。微观粒子身份/轨迹/标注：神经 Na⁺ 内流/K⁺ 外流、
  晶格离子球带电荷标注、分子原子球带元素符号标注，两端读数与
  文案一致。

## 2. 公式独立复算（默认参数，32 个样本逐项，全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-centripetal`/`phys-kepler` | m=1、r=1、ω=3；a=2、e=0.5 | F=mω²r=9 N，方向指向圆心；T²/a³=k，a=2 时 T∝2√2≈2.83（相对单位），e=0.5 椭圆轨道 | 同式 |
| P2 | `phys-satellite`/`phys-reflection` | h=400 km；θ=45° | v=√(GM/(R+h))≈7.67 km/s（R=6371 km），小于第一宇宙速度 7.9 km/s；反射角=入射角=45° | 同式 |
| P3 | `phys-total-reflection`/`phys-photoelectric` | n=1.5、θ=50°；ν=8、W=2 | 临界角 C=arcsin(1/1.5)≈41.8°，θ=50°>C 发生全反射；E_k=hν−W₀（ν 以 10¹⁴ Hz 计 hν≈3.31 eV），E_k≈1.31 eV>0 有光电子 | 同式 |
| P4 | `phys-hooke`/`phys-mech-energy` | k=100、x=0.2；m=2、h=5 | F=kx=20 N；E_p=mgh=2×9.8×5=98 J，落底 E_k=98 J（机械能守恒） | 同式 |
| M1 | `math-conic-section`/`math-sphere-cuboid-3d` | θ=60°、α=30°；a=3、b=2、c=4 | 截面与轴夹角 θ>半顶角 α 且 θ<90°，截线为椭圆；外接球 R=½√(9+4+16)=√29/2≈2.69，球心为体对角线中点，非正方体无内切球 | 同式 |
| M2 | `math-sphere-tetra-3d`/`math-sphere-cylinder-cone-3d` | a=2；r=1、h=3（圆柱） | 正四面体 R=a√6/4=√6/2≈1.22、r=a√6/12≈0.41，R:r=3:1；圆柱外接 R=√(1+1.5²)=√3.25≈1.80，h=3≠2r 无内切球 | 同式 |
| M3 | `math-sphere-frustum-3d`/`math-solid-cone` | R=2、r=1、h=3；r=2、h=4 | 球心距下底 x=(r²−R²+h²)/2h=(1−4+9)/6=1，R球=√(4+1)=√5≈2.24；母线 l=√10≈3.16≠R+r=3 无内切球；圆锥 V=⅓πr²h=16π/3≈16.76 | 同式 |
| M4 | `math-solid-cylinder`/`math-solid-sphere` | r=2、h=4；r=3 | 圆柱 S侧=2πrh=16π≈50.27、V=πr²h=16π≈50.27；球 S=4πr²=36π≈113.10、V=4⁄3πr³=36π≈113.10 | 同式 |
| C1 | `chem-rate-energy`/`chem-protein` | t=0、Ea=100；t=1、prog=50 | 催化剂降低活化能 Ea、增大活化分子百分数、加快速率但不改变 ΔH 与平衡；肽键 —CO—NH—，一级结构为氨基酸序列、二级 α 螺旋/β 折叠、三级空间折叠 | 同式 |
| C2 | `chem-rxn-haber-3d`/`chem-rxn-sulfuric-3d` | T=500、p=20；T=450、c=5 | N₂+3H₂⇌2NH₃ 配平（高温高压、铁触媒）；2SO₂+O₂⇌2SO₃、SO₃+H₂O=H₂SO₄ 均配平（五氧化二钒催化） | 同式 |
| C3 | `chem-rxn-chloralkali-3d`/`chem-rxn-iron-3d` | I=5、c=5；T=1500、ore=2 | 2NaCl+2H₂O=通电=2NaOH+H₂↑+Cl₂↑ 配平，阴极 H₂、阳极 Cl₂；Fe₂O₃+3CO=高温=2Fe+3CO₂ 配平，CO 作还原剂 | 同式 |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角约 104.5°，氢键近直线 | 同 note |
| B1 | `bio-population`/`bio-dna-replication` | t=5、K=500；phase=0、turns=2、bp=10 | S 形趋近 K=500、K/2=250 时增长速率最大，J 形 Nₜ=N₀λᵗ 为理想模型；半保留复制子代 DNA=母链+新链，边解旋边复制 | 同式 |
| B2 | `bio-phototropism`/`bio-gene-expression` | light=2、t=6；phase=0 | 单侧光→生长素背光侧多→背光侧生长快→向光弯曲；DNA→mRNA（转录）→蛋白质（翻译），密码子为 mRNA 上三个相邻碱基 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式配平，光反应（类囊体）供 ATP 与 NADPH、暗反应在基质 | 同式 |
| B4 | `bio-nerve`/`bio-mitosis-3d` | t=5、phase=0；phase=2、prog=50 | 电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期着丝粒分裂暂为 92 条、末期子细胞各 46 条，DNA 2C→4C→2C | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode` / `axesDraws`（含函数定义 1 处，即 25 处调用，
  含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、
  `groove3d`，成组 `name == "coords"` / `kind == "coords"`），
  合计 27/27 场景均受坐标系开关控制，默认关。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点
  隐藏逻辑在位；Android `true3DLetterLines(model, params)` 在位，
  读数面板按 `flags.letters` 显示/隐藏，与数值开关相互独立。
  两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系，
  其后 18 个 shape 分支（`dna`/`dna-replication` 合并为
  1 分支，其余 17 个各 1 分支）两端逐一对应，19 个 bio3d 模型
  shape 字面量两端全部在位。本轮生物样本 4 个 + 必查 3 个
  bio3d 模型 shape 两端在位（mitosis 靠场景分发）。

## 4. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本口径与历轮一致（本轮以标准输入运行，未入仓）：

- 计数：batch1–7 = 13/10/35/31/28/50/18，合计 185；分科
  math 69 / chem 50 / physics 47 / bio 19；地理 2D 16
  （subject 全为 geo）。id 全库唯一 201，0 重复。
- 结构：185 个真 3D 均为 13 键（`id/kind/subject/grade/name/kw/`
  `desc/formula/point/q/params/data/engine`），`engine=scenekit`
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
  内含其中 5 个：工业反应 4 个、mitosis）。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级
  ∈ {1,2,3}，唯一例外 `chem-hbond` 氢键 type 0（虚线，
  设计如此）。
- 向量：向量禁词叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
  （`phys-field-composite-3d` 公式中的 v×B 为物理洛伦兹力记号，
  非数学向量法工具，不在禁词口径内；本轮数学样本为圆锥截面/
  外接内切球/立体几何，均只用课本内工具。）
- 三镜像：`shared-data` 共 898 个文件，其中 819 个与 Android
  `assets/` 逐文件 md5 一致、818 个与 iOS `Resources/` 一致，
  0 不一致；仅存于 shared-data 的 79/80 个文件均为报告 .md、
  审计脚本与 mock/PENDING 等文档（本报告入仓后各 +1），iOS
  镜像另有根目录 `vector-bank.json`，属既有布局。

## 5. 语文零残留复核（全库 grep 实测 2322 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'`
`-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身。增量全部来自模拟卷扩库的批次日志与数据注记
（×3 镜像）、papers-index 扩容（979 → 998 条）及 V977 报告正文
入仓；0 新增 live 内容。

**live 残留 0**：三镜像数据 JSON（shared-data 829 个、两端各
819 个）递归扫描 `"subject":"语文"`（含带空格写法）命中 0；
papers-index 998 条分科为物理 362 / 数学 168 / 英语 168 /
化学 159 / 生物 141，语文 0；模拟卷 mock-papers 索引 596 套 /
9301 题（英语 150 套、数学 131、化学 120、生物 113、物理 82）
分科均无语文；review-catalog 科目为 physics/math/chem/bio/geo，
无语文；formulas 140 条为 math/physics/chem，无语文；
question-manifest 无语文科目条目；无语文数据文件。

## 6. 地理核验（grep 实测 1811 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'`
`-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V977 报告正文入仓；
0 新增 live 内容。

### 6a. 保留项逐项核验——全部在位（本克隆实测）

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
  渲染（见 §7 观察项 2）。三镜像 md5 一致（见 §4）。
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射；
  iOS 科目顺序含地理。未知学科回落测试以“地理”作
  回落用例，属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

三镜像数据 JSON（shared-data 829 个、两端各 819 个）递归扫描
`"subject":"地理"`（含带空格写法）命中 0；papers-index 998 条
无地理；模拟卷 596 套 / 9301 题均无地理；question-manifest
无地理科目条目；demo-packs 中地理仅 16 个 2D 图，真 3D 185 个
无地理。

## 7. 观察项（延续记录，非返工）

1. **理想气体默认值离网格**（延续）：全库 455 个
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
   atoms/bonds），工业反应 4 个靠 `reaction3d` 场景内按 id
   分发、无 shape 键，`bio-mitosis-3d` 靠场景分发、无 shape 键；
   同属设计例外，记录备查，不算返工。

## 8. 分支

- 分支 `v978-review`，基线 origin/main `237d90c`，改动文件 3 个：
  本报告（`shared-data/demo-packs/V978-REVIEW.md`）+ 拍照解题测试
  （`PhotoSolveProtocolV978Test.kt`）+ 拍照 docs
  （`docs-v978-photosolve-laneE.md`）；真 3D 生产代码 0 改动。
  推送该分支，不合入 main、不发包。报告入仓保住下一轮队列起点
  记录（见 §0/§1）。
- 未编译 App、无真机验证；不发包、不付费；三电荷题与 v8.3
  未动。
