# StudyBot v9.61 Lane D：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：先 `git fetch origin`，`origin/main = 3ea635e`（与任务给定一致）。
  分支 `v961-review` 基于 `origin/main` 新建（独立 worktree
  `app-native-v961-review`）。同分支含拍照解题 +40 用例
  （`docs-v961-photosolve-laneD.md`，合计 1683，kotlinc 全量 OK）。
- 范围：本报告 + 拍照解题测试文件与 docs；**真 3D 生产代码与数据
  本轮 0 改动**（未发现需返工的真问题，观察项见 §7）；三电荷题、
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

## 0. 队列顺延（承 V960-REVIEW 预告起点）

V960 报告已入仓（`shared-data/demo-packs/V960-REVIEW.md`），本轮直接
按其预告起点顺延，队列不断档：物理 `phys-photoelectric` 起 8 个、
数学 `math-sphere-tetra-3d` 起 8 个、化学 `chem-benzene-nitration`
起 6 个、生物 `bio-evolution` 起 4 个（batch 顺序、队尾回卷队首；
顺延途中生物 `bio-photosynthesis` 为必查项、不占队列名额），必查
6 项（氢键 `chem-hbond`、NaCl 晶格 `chem-nacl`、DNA `bio-dna`、
光合作用 `bio-photosynthesis`、神经调节 `bio-nerve`、有丝分裂
`bio-mitosis-3d`）强制入选且不占队列名额，合计 32 个。
185 个已全部逐项深抽过一遍，样本池已枯竭，本轮 32 个均为复抽，
在此明示，不声称是新样本。

## 1. 抽查样本与结果（分层 32 个，全部复抽，32/32 通过）

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 物理 | `phys-photoelectric`、`phys-hooke`、`phys-mech-energy`、`phys-harmonic`、`phys-interference`、`phys-standing-wave`、`phys-doppler`、`phys-pressure` | 通过 |
| 数学 | `math-sphere-tetra-3d`、`math-sphere-cylinder-cone-3d`、`math-sphere-frustum-3d`、`math-solid-cone`、`math-solid-cylinder`、`math-solid-sphere`、`math-solid-tetra`、`math-solid-octa` | 通过 |
| 化学 | `chem-benzene-nitration`、`chem-corrosion`、`chem-electrolysis-water`、`chem-galvanic-ext`、`chem-nitric-acid`、`chem-seawater` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-evolution`、`bio-cell-structure`、`bio-respiration`、`bio-meiosis` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

**下一轮队列顺延起点**：物理 `phys-decay` 起，数学
`math-solid-frustum` 起，化学 `chem-rate-energy` 起（顺延途中
`chem-hbond`/`chem-nacl` 为必查项、不占队列名额），生物
`bio-immunity` 起（顺延途中 `bio-nerve` 为必查项、不占队列名额）；
其余名额按 batch 顺序顺延补齐（队尾回卷队首），必查 6 项每轮
强制入选。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android
  `True3DView.kt` 两端均有分发分支；shape 字面量两端均在位，
  设计例外与历轮口径一致——`chem-hbond`（`mol3d` 通用渲染，
  两端直接读 `atoms`/`bonds`，shape 字面量不作分支）、
  `chem-galvanic-ext`（`electro3d` 的 else 分支，shape 非
  `electrolysis-water` 即原电池系列）、`chem-seawater`
  （`plant3d` 的 else 分支，shape 非 `nitric-acid` 即海水提溴/
  提镁，t 滑杆切换）、无 shape 键的单形状场景（`bio-mitosis-3d`）。
- 显示控制（全场景共用，两端一致）：默认机位斜视角（iOS 方位角
  36.9°、俯仰角 25.0°，`True3DViews.swift:813-814`；Android
  方位 0.6 rad、俯仰 0.44 rad，`True3DView.kt:747-748`），
  360° 自由旋转；坐标系开关默认关、点位字母与数值标注各自独立
  开关、纯模型一键全关（iOS `True3DViews.swift:735-778`、
  Android `True3DView.kt:599-607,4985-5000`），步骤文案随进程
  同步高亮（steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，
  0 缺失；默认值均在 [min, max] 内且在步进网格上（全库唯一离
  网格例外 `phys-ideal-gas` 本轮不在样本内，见 §7 观察项 1）。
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
| P1 | `phys-photoelectric`/`phys-hooke` | ν=8（×10¹⁴ Hz）、W₀=2 eV；k=100 N/m、x=0.2 m | hν≈3.31 eV，E_k=hν−W₀≈1.31 eV>0 有光电流；F=kx=20 N | 同式（`photoEk`、胡克读数） |
| P2 | `phys-mech-energy`/`phys-harmonic` | m=2 kg、h=5 m；A=0.3 m、T=2 s | E_p=mgh=98 J，落地 v=√(2gh)≈9.90 m/s 与 m 无关；ω=2π/T=π≈3.14 rad/s，v_max=Aω≈0.94 m/s | 同式（`harmonic`） |
| P3 | `phys-interference`/`phys-standing-wave` | λ=1、d=5、L=30；L=1 m、n=2 | Δx=Lλ/d=6.0（读数单位 cm）；λ=2L/n=1 m，波节 3 个（两端+中间）、波腹 2 个 | 同式（`interferenceDx`、`standingWave`） |
| P4 | `phys-doppler`/`phys-pressure` | f₀=800 Hz、v_s=20 m/s；F=50 N、S=0.05 m² | f′=f₀·340/(340−20)=850 Hz（靠近变高）；p=F/S=1000 Pa | 同式（`dopplerF` v=340） |
| M1 | `math-sphere-tetra-3d`/`math-sphere-cylinder-cone-3d` | a=2；r=1、h=3 | 正四面体 R=a√6/4=√6/2≈1.22、r=a√6/12=√6/6≈0.41、R:r=3:1、h=a√6/3≈1.63、球心距底 h/4；圆柱外接 R=√(1+2.25)≈1.80、h≠2r 无内切球，圆锥外接 R=(1+9)/6≈1.67、内切 r=3/(1+√10)≈0.72 | 同式（`cylConeSphere`） |
| M2 | `math-sphere-frustum-3d` | R=2（下底）、r=1（上底）、h=3 | 球心距下底 x=(r²−R²+h²)/2h=1，R球=√(R²+x²)=√5≈2.24，上底验算 r²+(h−x)²=1+4=5=R球² ✓；母线 l=√((R−r)²+h²)=√10≈3.16≠R+r=3，无内切球 | 同式（`frustumSphere`，两端一致） |
| M3 | `math-solid-cone`/`math-solid-cylinder` | r=2、h=4（两模型同） | 圆锥 V=⅓πr²h≈16.76、l=√20≈4.47、S侧=πrl≈28.10；圆柱 V=πr²h≈50.27=圆锥 3 倍、S侧=2πrh≈50.27 | 同式 |
| M4 | `math-solid-sphere`/`math-solid-tetra`/`math-solid-octa` | r=3；a=3；a=3 | 球 S=4πr²≈113.10、V=4/3πr³≈113.10（r=3 时数值巧合相等）；正四面体 V=√2/12·27≈3.18；正八面体 V=√2/3·27≈12.73，V−E+F=6−12+8=2 | 同式 |
| C1 | `chem-benzene-nitration`/`chem-corrosion` | c=1、prog=50；t=0、prog=50 | C₆H₆+HNO₃→C₆H₅NO₂+H₂O 两边 C6/H7/N1/O3 配平，浓硫酸、50–60 ℃水浴；吸氧腐蚀 2Fe+O₂+2H₂O=2Fe(OH)₂ 配平，t=1 析氢正极 2H⁺+2e⁻=H₂↑ | 同式 |
| C2 | `chem-electrolysis-water`/`chem-galvanic-ext` | c=0.5、prog=50；t=0、prog=50 | 2H₂O=2H₂↑+O₂↑ 配平，阴极 H₂:阳极 O₂ 体积比 2:1；铜锌原电池电子负极→正极，燃料电池 2H₂+O₂=2H₂O 配平 | 同式 |
| C3 | `chem-nitric-acid`/`chem-seawater` | prog=50；t=0、prog=50 | 4NH₃+5O₂=4NO+6H₂O 两边 N4/H12/O10 配平，3NO₂+H₂O=2HNO₃+NO 配平；2Br⁻+Cl₂=Br₂+2Cl⁻ 电荷 −2=−2，Mg²⁺+2OH⁻=Mg(OH)₂↓ 电荷 0 | 同式 |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度 ≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| C5 | `chem-hbond` | rot=0、scale=1 | 原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、O—H=0.96 Å、键角 104.5°，氢键近直线 | 同 note |
| B1 | `bio-evolution`/`bio-cell-structure` | t=5、s=0.5；layer=0 | 进化实质为种群基因频率定向改变、自然选择决定方向；细胞膜/细胞质/细胞核三分，植物特有叶绿体/液泡/细胞壁 | 同式 |
| B2 | `bio-respiration`/`bio-meiosis` | phase=0；phase=0 | C₆H₁₂O₆+6O₂=6CO₂+6H₂O 两边 C6/H12/O18 配平，三阶段场所依次细胞质基质→线粒体基质→线粒体内膜，32 ATP 口径已注明旧版 38；2n=46 复制后 92 条染色单体，减数分裂后 4 个精细胞各 n=23 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式配平同 C2，光反应（类囊体）供 ATP 与 NADPH、暗反应在基质 | 同式 |
| B4 | `bio-nerve`/`bio-mitosis-3d` | t=5、phase=0；phase=2、prog=50 | 电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期着丝粒分裂暂为 92 条、末期子细胞各 46 条，DNA 2C→4C→2C | 同式 |

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处
  调用，含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、
  `groove3d`，成组 `name == "coords"` / `kind == "coords"`），
  合计 27/27 场景均受坐标系开关控制，默认关（iOS
  `True3DViews.swift:740` `coords = false`、Android
  `True3DView.kt:603` `coords: Boolean = false`，两端一致）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点
  隐藏逻辑在位（`True3DViews.swift:905`）；Android
  `true3DLetterLines(model, params)` 在位（`True3DView.kt:5151`
  起），读数面板按 `flags.letters` 显示/隐藏（`:5223-5227`），
  与数值开关相互独立。两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系
  （iOS `True3DViews.swift:4337` 定义、`:4340` 调用；Android
  `True3DView.kt:3691` 定义、`:3694` 调用），其后 18 个 shape
  分支（`dna`/`dna-replication` 合并为 1 分支，其余 17 个各
  1 分支）两端逐一对应，19 个 bio3d 模型 shape 字面量两端全部
  在位（含化学 `chem-protein`）。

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
  solid3d 15、beaker3d 13 等）；地理 16 个均为 diagram 2D。
  无 shape 键 11 个，均为单形状场景设计。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级
  ∈ {1,2,3}，唯一例外 `chem-hbond` 氢键 type 0（虚线，
  设计如此）。
- 函数：含 `expr` 的模型 20 个（含 `bio-gene-expression` 的
  表达式字段），定义域/渐近线模型在样本点出现预期无定义，
  与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 shared-data 数据
  JSON 中 0 命中（含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：基线时 `shared-data` 共 513 个文件，其中 462 个数据
  文件与 Android `assets/` 逐文件 md5 一致、461 个与 iOS
  `Resources/` 一致，0 不一致；仅存于 shared-data 的 51/52 个
  文件均为报告 .md、审计脚本与 mock/PENDING 等文档（本报告
  入仓后各 +1），iOS 镜像另有根目录 `vector-bank.json`，
  属既有布局。抽样 md5 前缀：batch1 `8aa22eac`、batch7
  `d252fe7a`、demo-geo `d5e0d32a`、papers-index `0e8d5aab`、
  papers-structured/index `c0a29ac3`、mock index `293c718b`、
  review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1520 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese'
-e 'Chinese' .`（本报告与拍照 docs 入仓前实测；两份报告自身为
文档类增量）；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，
均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、
`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 843 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文及 mock README/PENDING 历史日志 |
| 2 真题/模拟数据 | 537 | 英语卷中文释义、模拟卷 answerNote 等注记及英语卷 chinese 一词，×3 镜像 |
| 3 模拟卷 index.json | 111 | 37×3 镜像，批次日志“语文零新增”等（与 V960 相同） |
| 4 OCR 依赖与测试 | 29 | ML Kit 中文 OCR + 拍照解题测试注释/函数名（与 V960 相同，本轮新测试文件 0 新增） |
| **合计** | **1520** | |

与 V960 报告对账：1468 → 1520，增量全部来自模拟卷扩库
（226 套 → 239 套）的批次日志与数据注记（×3 镜像）、papers-index
扩容及 V960 报告正文入仓；模拟卷 index、OCR/测试两类与 V960
相同，0 新增 live 内容。

**live 残留 0**：三镜像各 462 个数据 JSON 递归扫描
`"subject":"语文"` 命中 0；papers-index 647 条分科为物理 316 /
数学 95 / 化学 89 / 生物 84 / 英语 63，语文 0；真题结构化
210 套 / 4234 题（物理 142 / 数学 20 / 化学 20 / 英语 16 /
生物 12）、模拟卷 239 套 / 结构化 232 套 / 5464 题（数学 58 /
生物 56 / 化学 50 / 英语 39 / 物理 36）分科均无语文；
review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1297 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography'
-e 'Geography' .`（本报告与拍照 docs 入仓前实测）；文件名搜索
`*geography*` / `*地理*` → 0 个文件。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 956 | 各轮 REVIEW / REPORT 正文（含地理删除报告）及 mock README/PENDING 历史日志 |
| 2 模拟卷 index.json | 219 | 73×3 镜像：批次日志、excluded/gaps 中的地理条目说明（与 V960 相同） |
| 3 真题/模拟数据内容 | 99 | 生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”）及注记，×3 镜像，非地理题 |
| 4 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 5 代码/测试 | 17 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试（与 V960 相同） |
| **合计** | **1297** | |

与 V960 报告对账：1260 → 1297，增量全部来自模拟卷扩库的
批次日志与数据注记（×3 镜像）及 V960 报告正文入仓；模拟卷
index、保留项、代码三类与 V960 相同，0 新增 live 内容。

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
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射
  （`DemoScreen.kt:243`、`HomeScreen.kt:429`）；iOS 科目顺序
  含地理（`Stores.swift:26`）。未知学科回落测试以“地理”作
  回落用例，属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

三镜像各 462 个数据 JSON 递归扫描 `"subject":"地理"` 命中 0；
papers-index 647 条无地理；真题结构化 210 套 / 4234 题、
模拟卷 239 套 / 结构化 232 套 / 5464 题均无地理；
question-manifest 科目为物理/数学等，无地理；demo-packs 中
地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. 观察项（均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续，本轮不在样本内）：全库
   455 个参数中仅 `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）
   不在 step=1 的网格上；滑杆拖动后无法回到 22.4。属既有
   设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation /
   geo-revolution / geo-daylength / geo-climate 的 `data.svg`
   为空字符串，靠 globe 场景渲染；若 svg 是无场景时的兜底图，
   这 4 个无兜底。无真机无法确认实际呈现，不声称有问题，
   记录备查。
3. **单形状/else 分支 shape 键冗余或缺失**：`chem-hbond` 的
   `data.shape` 两端不按 shape 字面量分支（`mol3d` 通用渲染
   读 atoms/bonds），`bio-mitosis-3d` 无 shape 键，
   `chem-galvanic-ext`/`chem-seawater` 靠 else 分支分发；
   同属设计例外，记录备查，不算返工。
4. **`phys-mech-energy` formula 文案**（本轮样本内）：formula 写
   “E_k+E_p=mgh+½mv²”，只是动能与势能的定义式相加，未表达
   “总量不变”的守恒结论；desc/steps 结论本身无误。建议文案线
   改“E_k+E_p=常量（½mv²+mgh 不变）”。本轮只报告、不改数据。
5. **`phys-interference` 口径混搭**（本轮样本内）：desc 写机械波
   双波源干涉（Δr=kλ 加强），steps/读数却用双缝条纹间距
   Δx=Lλ/d 且单位标 cm（λ、d 无单位标注）；加强/减弱结论本身
   无误，建议文案线统一为双缝光干涉口径或补机械波条纹说明。
   本轮只报告、不改数据。
6. **`chem-galvanic-ext` 标注简化**（本轮样本内）：t=1 银锌电池
   正极标“Ag 正极”，课本为 Ag₂O 正极；t=2 氢氧燃料电池时仍
   显示“盐桥 K⁺ / NO₃⁻”标注（燃料电池无盐桥）。电子流方向与
   总反应式无误，建议文案/标注线修正。本轮只报告、不改数据。

## 8. 分支

- 分支 `v961-review`，基线 `origin/main = 3ea635e`，改动文件
  3 个：本报告（`shared-data/demo-packs/V961-REVIEW.md`）+
  拍照解题测试（`PhotoSolveProtocolV961Test.kt`）+ 拍照 docs
  （`docs-v961-photosolve-laneD.md`）；真 3D 生产代码与数据
  0 改动。push 该分支，不合入 main。报告入仓保住下一轮队列
  起点记录（见 §0/§1）。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3
  （`app/`）未动。
