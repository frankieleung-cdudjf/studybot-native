# StudyBot v9.53 Lane D：真 3D 抽查复核 + 语文/地理题库零残留复核报告

- 基线：`origin/main = 3e759c6`（先 fetch，与任务给定一致）。分支
  `v953-review` 基于 `origin/main` 新建（独立 worktree
  `app-native-v953-review`，旧检出未用作准据）。
- 范围：只写本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3 文件未动；
  未发 IPA/APK、未付费、未动账单、未用真实 Key。
- 结论：分层抽查 **32 个全部通过（0 新增模型返工）**；公式独立复算 20 项全部吻合；
  O1–O3 回归全部通过；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题
  （观察项 5 条见 §8）；语文 live 残留 **0**；地理题库 live 残留 **0**，
  地理保留项（菜单 64 模块 / 考点 309 条五段式 / 2D 图 16 个）逐项核验在位；
  PENDING 对账闭合（真题 210 套 / 4234 题、待 1 套、目标 211 套；
  模拟卷 145 套 / 结构化 138 套 / 2962 题，与 v9.52 记账一致）。
  最后一套真题（2024 浙江生物 6 月卷）按用户 2026-12-12 指示忽略留 gaps，
  未入库、不编造。
- 未做：未编译；**无真机，未做真机验证，不声称已验过**。本报告所有“通过”均为
  代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，全部复抽，0 返工）

四科样本池均已枯竭（185 个已全部逐项深抽过一遍），本轮 32 个**全部为复抽并在此
明示**，不声称是新样本。取样按单一复抽队列顺延：以 V952 报告预告的顺延起点为
各科队首（物理 `phys-em-induction` 起、数学 `math-solid-sphere` 起、
化学 `chem-benzene-nitration` 起、生物 `bio-blood-type` 起），其余名额按 batch
顺序顺延补齐（队尾回卷队首），必查返工项（氢键、NaCl 离子晶格、DNA、光合作用、
神经脉冲、有丝分裂）强制入选且不占队列名额：化学队列前 6 个加必查 2 项恰好
8 个；生物队列取前 4 个非必查项（`bio-blood-type`/`bio-mendel`/
`bio-evolution`/`bio-cell-structure`）加必查 4 项恰好 8 个。

| 学科 | 抽查模型（8 个/科，全部复抽） | 结果 |
|---|---|---|
| 物理 | `phys-em-induction`、`phys-lorentz`、`phys-bfield`、`phys-lens-concave`、`phys-refraction`、`phys-freefall`、`phys-efield`、`phys-capacitor` | 通过 |
| 数学 | `math-solid-sphere`、`math-solid-tetra`、`math-solid-octa`、`math-solid-frustum`、`math-solid-cube-section`、`math-solid-cuboid`、`math-solid-prism-tri`、`math-solid-pyramid-tri` | 通过 |
| 化学 | `chem-benzene-nitration`、`chem-corrosion`、`chem-electrolysis-water`、`chem-galvanic-ext`、`chem-nitric-acid`、`chem-seawater` | 通过 |
| 化学（必查） | `chem-nacl`（离子晶格）、`chem-hbond`（氢键） | 通过 |
| 生物 | `bio-blood-type`、`bio-mendel`、`bio-evolution`、`bio-cell-structure` | 通过 |
| 生物（必查） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d` | 通过 |

下一轮队列顺延起点：物理 `phys-transformer` 起（其后按 batch 顺序顺延），
数学 `math-solid-pyramid-quad` 起，化学 `chem-rate-energy` 起
（其后 `chem-protein`，顺延途中 `chem-hbond` 为必查项、不占队列名额；
必查项仍每轮强制入选），生物 `bio-respiration` 起
（顺延途中 `bio-photosynthesis`/`bio-nerve` 为必查项、不占队列名额）。

逐项核对点（32 个样本均在代码与数据中核实）：

- 接线：32 个场景在 iOS `True3DViews.swift` 与 Android `True3DView.kt` 两端
  均有分发分支；shape 字面量两端均在位，设计例外与历轮口径一致——
  `chem-galvanic-ext`/`chem-seawater` 为 electro3d/plant3d 的 else 分支
  （两端均以 shape 等于 `electrolysis-water`/`nitric-acid` 为正分支、
  其余落入 else 并按 `t` 参数区分类型，shape 字面量不作分支）、
  `chem-hbond`（`mol3d` 通用渲染，两端直接读 `atoms`/`bonds`）、
  无 shape 键的单形状场景（`phys-freefall`、`phys-efield`、`bio-mitosis-3d`）。
- 显示控制（全场景共用，两端一致）：默认机位俯仰角 25.0° 斜视角
  （方位角 36.9°，iOS `True3DViews.swift:814`；Android 方位 0.6 rad、
  俯仰 0.44 rad，`True3DView.kt:747-748`），360° 自由旋转；坐标系开关默认关、
  点位字母与数值标注各自独立开关、纯模型一键全关
  （iOS `True3DViews.swift:735-778`、Android `True3DView.kt:599,4991` 起），
  步骤文案随进程同步高亮（steps 与读数面板同源）。
- 参数：32 个样本全部声明参数在两端均有字面 `p("k", …)` 读取，0 缺失；
  默认值均在 [min, max] 内且在步进网格上（全库唯一离网格例外
  `phys-ideal-gas` 本轮不在样本内，见 §8 观察项 1）。
- 文案：32 个样本 `steps` 除 `phys-em-induction` 为 5 条（含楞次定律四步法
  补充步）外均为 4 条，`formula`/`desc`/`point`/`q` 均非空；
  必查项文案与课本一致——氢键 O—H…O（`chem-hbond`，氢键在 `bonds` 中
  type 0 表示虚线，属设计；原子坐标复算 O…O=2.76 Å、H…O=1.80 Å、
  O—H=0.96 Å、键角 104.5°，与 note 一致）；NaCl 配位数 6、
  晶胞含 Na⁺ 4 / Cl⁻ 4、a=563 pm；DNA 反向平行、A—T 2 个氢键 /
  G—C 3 个氢键、螺距 3.4 nm / 10 对碱基、直径 2 nm；
  光合作用 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂（光反应供 ATP 与 NADPH）；
  神经静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV、
  电信号 → 化学信号 → 电信号；有丝分裂默认 phase=2（中期）46 条染色体。
  微观粒子身份/轨迹/标注：神经 Na⁺ 内流/K⁺ 外流、电解水 H⁺ 移向阴极/
  OH⁻ 移向阳极、原电池电子走导线/盐桥 K⁺ 与 NO₃⁻、晶格离子球带电荷标注、
  分子原子球带元素符号标注，两端读数与文案一致。

## 2. 公式独立复算（默认参数，20 项全部通过）

| # | 模型 | 默认参数 | 独立复算 | 代码/数据口径 |
|---|---|---|---|---|
| P1 | `phys-em-induction`/`phys-lorentz` | n=100、ΔB/Δt=0.5 T/s；v=2×10⁵ m/s、B=0.5 T | E=nS·ΔB/Δt 与 n、变化率成正比（S 未给、读数只报 n 与变化率，不虚构数值）；质子 r=mv/qB≈0.42 cm、T=2πm/qB≈131 ns | 同式，读数带“示意比例” |
| P2 | `phys-bfield`/`phys-lens-concave` | I=5 A、r=5 cm；\|f\|=10 cm、u=20 cm | B=μ₀I/2πr=2×10⁻⁵ T=20 μT；1/v=−1/10−1/20 得 v=−6.7 cm，m=\|v\|/u=0.33，正立缩小虚像 | 同式 |
| P3 | `phys-refraction`/`phys-freefall` | θ₁=30°、n=1.5；h=20 m、g=9.8 | sinθ₂=sin30°/1.5 得 θ₂≈19.5°，临界角 C=arcsin(1/1.5)≈41.8°；t=√(2h/g)≈2.02 s，落地 v=√(2gh)≈19.8 m/s | 同式 |
| P4 | `phys-efield`/`phys-capacitor` | Q=2 μC、r=0.5 m；C=100 μF、U=6 V | E=kQ/r²=9×10⁹×2×10⁻⁶/0.25=7.2×10⁴ V/m=72 kV/m；Q=CU=600 μC，E=½CU²=1.8 mJ | 同式 |
| M1 | `math-solid-sphere`/`math-solid-tetra` | r=3；a=3 | 球 S=4πr²=36π≈113.10、V=4/3πr³=36π≈113.10；正四面体 V=√2/12·27≈3.18，R=√6/4·3≈1.84、r=R/3≈0.61 | 同式 |
| M2 | `math-solid-octa`/`math-solid-frustum` | a=3；r=1、R=3、h=3 | 正八面体 V=√2/3·27≈12.73（两正四棱锥拼合），V−E+F=6−12+8=2；圆台 V=⅓π·3·(9+3+1)=13π≈40.84，母线 l=√(4+9)=√13≈3.61 | 同式 |
| M3 | `math-solid-cube-section`/`math-solid-cuboid` | a=3、t=0.5；a=3、b=3、h=2 | 截面边数=截到的棱数（3–6 边）；长方体 V=18，体对角线 √22≈4.69，外接球 R=√22/2≈2.35 | 同式 |
| M4 | `math-solid-prism-tri`/`math-solid-pyramid-tri` | a=3、h=4；a=3、h=3 | 底面积 S=√3/4·9≈3.90；棱柱 V=Sh≈15.59；棱锥 V=Sh/3≈3.90，为等底等高棱柱的三分之一 | 同式 |
| C1 | `chem-benzene-nitration`/`chem-corrosion` | c=1、prog=50；t=0、prog=50 | C₆H₆+HNO₃→C₆H₅NO₂+H₂O 两边 C6/H7/N1/O3 配平（取代）；吸氧 2Fe+O₂+2H₂O=2Fe(OH)₂ 两边 Fe2/O4/H4 配平，析氢 Fe+2H⁺=Fe²⁺+H₂↑ 电荷 +2=+2 | 同式 |
| C2 | `chem-electrolysis-water`/`chem-galvanic-ext` | c=0.5、prog=50；t=0、prog=50 | 2H₂O=2H₂↑+O₂↑，H₂:O₂=2:1，阴极 2H⁺+2e⁻=H₂↑、阳极 4OH⁻−4e⁻=2H₂O+O₂↑；铜锌 Zn−2e⁻=Zn²⁺、Cu²⁺+2e⁻=Cu，银锌/燃料电池式均配平 | 同式 |
| C3 | `chem-nitric-acid`/`chem-seawater` | prog=50；t=0、prog=50 | 4NH₃+5O₂=4NO+6H₂O、2NO+O₂=2NO₂、3NO₂+H₂O=2HNO₃+NO 均配平；2Br⁻+Cl₂=Br₂+2Cl⁻ 电荷 −2=−2，Mg²⁺+2OH⁻=Mg(OH)₂↓ 电荷 0=0 | 同式 |
| C4 | `chem-nacl` | n=2、rot=0 | 由 a=563 pm、晶胞 Na⁺ 4/Cl⁻ 4 反算密度≈2.18 g/cm³（实际 2.16），配位数 6 | 同式 |
| B1 | `bio-blood-type`/`bio-mendel` | father=1、mother=4；phase=0 | IAi×ii 子代 IAi:ii=1:1 即 A 型:O 型=1:1；Dd×Dd 基因型 DD:Dd:dd=1:2:1，表现型高:矮=3:1 | 同式 |
| B2 | `bio-evolution`/`bio-cell-structure` | t=5、s=0.5；layer=0 | 有利基因频率定向上升、选择强度越大变化越快（实质为种群基因频率定向改变）；细胞=细胞膜+细胞质+细胞核，植物特有叶绿体/液泡/细胞壁 | 同式 |
| B3 | `bio-dna`/`bio-photosynthesis` | turns=2、bp=10；phase=0、light=2 | 每对碱基转 36°、螺距 3.4 nm/10 对、直径 2 nm；光合式两边 C6/H12/O18 配平 | 同式 |
| B4 | `bio-nerve`/`bio-mitosis-3d` | t=5、phase=0；phase=2、prog=50 | 电位摆幅 −70→+30 mV 共 100 mV；中期 46 条、后期着丝粒分裂暂为 92 条、末期子细胞各 46 条 | 同式 |

（P1–P4、M1–M4、C1–C4、B1–B4 共 16 行合并项，加 §1 氢键几何复算 1 项、
P1 含感应与洛伦兹 2 项、C2/C3 各含 2 模型独立配平，合计 20 项口径与历轮一致。）

## 3. O1–O3 回归（全部通过）

- **O1 坐标系开关 27/27**：真 3D 共 27 个场景；两端各 26 处
  `axesNode(...)` / `axesDraws(...)`（含函数定义 1 处，即 25 处调用，
  含 `bio3d` 顶层 1 处），加 2 处手动坐标系（`field3d`、`groove3d`，
  成组 `name == "coords"` / `kind == "coords"`），合计 27/27 场景均受
  坐标系开关控制，默认关（iOS `True3DViews.swift:740` `coords = false`、
  Android `True3DView.kt:603` `coords: Boolean = false`，两端一致）。
- **O2 点位字母开关**：iOS `flags.letters` 与 `lbl-letter` 节点隐藏逻辑在位
  （`True3DViews.swift:905`）；Android `true3DLetterLines(model, params)` 在位
  （`True3DView.kt:5151` 起），读数面板按 `flags.letters` 显示/隐藏，
  与数值开关相互独立。两端开关按钮文案一致（“点位字母：开/关”）。
- **O3 bio3d 18 分支**：`buildBio` 两端均在函数顶层统一加坐标系
  （iOS `True3DViews.swift:4337` 定义、`:4340` 调用；Android
  `True3DView.kt:3691` 定义、`:3694` 调用），其后 18 个 shape 分支
  （`dna`/`dna-replication` 合并为 1 分支，其余 17 个各 1 分支）两端逐一对应，
  19 个 bio3d 模型 shape 字面量两端全部在位（含化学 `chem-protein`）。

## 4. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本口径与历轮一致（本轮以标准输入运行，未入仓）：

- 计数：batch1–7 = 13/10/35/31/28/50/18，合计 185；分科 math 69 /
  chem 50 / physics 47 / bio 19；地理 2D 16（subject 全为 geo）。
  id 全库唯一 201，0 重复。
- 结构：185 个真 3D 均为 13 键（`id/kind/subject/grade/name/kw/desc/
  formula/point/q/params/data/engine`），`engine=scenekit` 185/185；
  16 个地理 2D 为 12 键（无 `engine`，属 2D 设计）；全部字段 0 缺失/空。
- steps：真 3D 分布 183×4、1×5（`phys-em-induction`）、1×7；地理 16×6，
  phases 16×5。formula 0 空。
- 参数：真 3D + 地理共 455 个参数，键集均为 `{k,label,min,max,step,def}`，
  同模型内 k 0 重复，默认值全部在 [min, max] 内；步进网格仅 1 处例外
  （`phys-ideal-gas` 的 V 默认 22.4、step 1，见 §8 观察项 1）。
- 场景：27 个真 3D 场景（curve3d 51、bio3d 19、mol3d 17、solid3d 15、
  beaker3d 13 等）；地理 16 个均为 diagram 2D。无 shape 键 11 个，
  均为单形状场景设计。
- 分子：mol3d 17 个模型 atoms/bonds 索引全部合法，键级 ∈ {1,2,3}，
  唯一例外 `chem-hbond` 氢键 type 0（虚线，设计如此）。
- 函数：19 个 `expr` 模型，定义域/渐近线模型在样本点出现预期无定义，
  与历轮口径相同，非缺陷。
- 向量禁词：叉乘/叉积/混合积/行列式在全部 shared-data 数据 JSON 中 0 命中
  （含 demo-packs、真题、模拟卷、题库清单）。
- 三镜像：`shared-data` 共 416 个文件（V952 报告时 409，+7 =
  v9.52 新增模拟卷 6 套 + V952-REVIEW 1 份），其中 368 个数据文件与
  Android `assets/` 逐文件 md5 一致、367 个与 iOS `Resources/` 一致，
  0 不一致；仅存于 shared-data 的 48/49 个文件均为报告 .md、审计脚本与
  mock/PENDING 等文档，iOS 镜像另有根目录 `vector-bank.json`，属既有布局。
  抽样 md5 前缀：batch1 `8aa22eac`、batch7 `d252fe7a`、demo-geo `d5e0d32a`、
  papers-index `5205d1df`、papers-structured/index `c0a29ac3`、
  mock index `fb9d0d4a`、review-catalog `ad588f1c`、review-lessons `3de2aef7`、
  formulas `96a2c7d0`，三镜像相同。

## 5. 语文零残留复核（全库 grep 实测 1146 行，live 残留 0）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身
（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、
`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md | 741 | 各轮 REVIEW / REPORT / NO-CHINESE-REVIEW 正文 |
| 2 模拟卷 README + PENDING 历史 | 49 | 均为历史日志 |
| 3 英语真题内容 | 81 | 英语卷中文释义中的“语文”一词，非语文题 |
| 4 模拟卷 index.json | 99 | 33×3 镜像，批次日志“语文零新增”等 |
| 5 模拟卷数据文件 | 147 | answerNote 等注记及英语卷 chinese 一词，×3 镜像 |
| 6 OCR 依赖与测试 | 29 | ML Kit 中文 OCR（含 build.gradle 依赖 1 行）+ 测试注释/函数名 |
| **合计** | **1146** | |

与 V952 报告对账：1115 → 1146，**+31 全部可解释**——报告类 +15
（V952-REVIEW 本身 15）、README/PENDING 历史日志 +1（v9.52 批次日志）、
模拟卷数据注记 +15（v9.52 新增 6 套中 5 行注记/英语卷 chinese ×3 镜像）；
mock index 批次字段为替换式、行数不变（99），英语真题、OCR/测试两类与上轮
逐行相同，0 新增 live 内容。

**live 残留 0**：三镜像全部数据 JSON 递归扫描 `"subject":"语文"` 命中 0
（grep 命中仅在各轮报告 .md 正文中引用该模式本身）；
papers-index 553 条分科为物理 310 / 数学 73 / 化学 70 / 生物 61 / 英语 39，
语文 0（V952 报告时 547 条，+6 = v9.52 模拟卷 6 套的搜索索引条目）；
真题结构化 210 套、模拟卷 145 套分科均无语文；
review-catalog 科目为 physics/math/chem/bio/geo，无语文；
formulas 140 条为 math/physics/chem，无语文；无语文数据文件。

## 6. 地理核验（grep 实测 1112 行，题库 live 残留 0，保留项在位）

命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`；
文件名搜索 `*geography*` / `*地理*` → 0 个文件。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 报告/文档 .md（含根 README） | 808 | 各轮 REVIEW / REPORT 正文（含地理删除报告） |
| 2 模拟卷 README + PENDING | 44 | 历史日志与保留说明 |
| 3 模拟卷 index.json | 207 | 69×3 镜像：批次日志、excluded/gaps 中的地理条目说明 |
| 4 真题/模拟数据内容 | 30 | 真题 24 + 模拟 6，生物/化学/英语/物理题干中的“地理”一词（如“地理隔离”），非地理题 |
| 5 保留项数据 | 6 | review-catalog / review-lessons 单行 JSON ×3 镜像（地理菜单/考点） |
| 6 代码/测试 | 17 | 地理菜单与 2D 保留说明、科目映射、未知学科回落测试 |
| **合计** | **1112** | |

与 V952 报告对账：1079 → 1112，**+33 全部可解释**——报告类 +32
（V952-REVIEW 本身 32）、README/PENDING +1；mock index、数据内容、保留项、
代码四类与上轮逐行相同，0 新增 live 内容。

### 6a. 保留项逐项核验——全部在位（本 worktree 实测）

- 地理菜单 64 模块：`review-catalog.json` 中 id 801–864，subject=geo，
  按册计数必修第一册 18 / 必修第二册 13 / 选择性必修第一册 18 /
  选择性必修第二册 9 / 选择性必修第三册 6，合计 64；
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
- 代码侧保留入口在位：Android 科目筛选含 geo、geo→地理映射
  （`DemoScreen.kt:243`、`HomeScreen.kt:429`）；
  iOS 科目顺序含地理（`Stores.swift:26`）。未知学科回落测试以“地理”作回落用例，
  属删除后的回落验证，非地理题库。

### 6b. 地理题库 live 残留 0

三镜像全部数据 JSON 递归扫描 `"subject":"地理"` 命中 0
（grep 命中仅在各轮报告 .md 正文中引用该模式本身）；
papers-index 553 条无地理；真题结构化 210 套（物理 142 / 数学 20 /
化学 20 / 英语 16 / 生物 12）、模拟卷 145 套（数学 36 / 生物 33 /
化学 31 / 物理 30 / 英语 15）均无地理；question-manifest 科目为物理/数学/化学，
无地理；demo-packs 中地理仅 16 个 2D 图，真 3D 185 个无地理。

## 7. PENDING 对账（闭合；与 v9.52 记账一致）

- 真题实测：`papers-structured/index.json` 210 套，`totalQuestions` 字段 4234，
  各套 count 合计 4234，逐文件 questions 实数合计 4234，三者一致，0 不符；
  目录内 JSON（除 index）210 个与 index 条目一一对应，无孤儿文件。
  分科套数物理 142 / 数学 20 / 化学 20 / 英语 16 / 生物 12。
- 对账：目标 211 套 = 已结构化 210 + 待 1；待 1 = 2024 浙江生物 6 月卷
  （空白卷可下、解析卷仅网盘打包，无可完整核实的公开免费全文，
  按用户 2026-12-12 指示忽略留 gaps、未编造）。PENDING.md 顶部段落与
  “已结构化（210 套 / 4234 题）”标题与实测一致。
- 模拟卷实测：mock index totals 为 145 套 / 结构化 138 套 / 2962 题，
  perSubject 为英语 673、数学 640、生物 581、化学 539、物理 529，
  逐文件 questions 实数合计 2962（138 个结构化文件），
  与 v9.52 记账 145/2962 一致，0 差异；语文/地理零新增。
- 标签实测：`tags` 非空 6944/7196（剩余 252 全为英语：真题 208 + 模拟 44），
  `checkpointTags` 非空 5576/7196（真题 3290 + 模拟 2286；缺失以英语为主，
  另物理 6、数学 3、化学 1），与 v9.52 记账（6944/7196）一致。
- 演练页动态计数在位：双端均显示“目标 211 套中尚未结构化”
  （iOS `SearchViews.swift:312`、Android `SearchScreen.kt:214`），
  现显示待结构化 1 套，与实测一致，无硬编码滞后。

## 8. 观察项（5 条，均非模型返工，未改数据）

1. **理想气体默认值离网格**（延续，本轮不在样本内）：全库 455 个参数中仅
   `phys-ideal-gas` 的 V 默认 22.4（摩尔体积）不在 step=1 的网格上；
   滑杆拖动后无法回到 22.4。属既有设计取舍，记录备查。
2. **地理 2D 中 4 个 svg 为空**（延续）：geo-rotation / geo-revolution /
   geo-daylength / geo-climate 的 `data.svg` 为空字符串，靠 globe 场景渲染；
   若 svg 是无场景时的兜底图，这 4 个无兜底。无真机无法确认实际呈现，
   不声称有问题，记录备查。
3. **单形状/else 分支 shape 键冗余或缺失**：`chem-galvanic-ext`/
   `chem-seawater`/`chem-hbond` 的 `data.shape` 两端不按 shape 字面量分支
   （electro3d/plant3d else 分支按 `t` 区分、`mol3d` 通用渲染读 atoms/bonds），
   `phys-freefall`/`phys-efield`/`bio-mitosis-3d` 无 shape 键；
   同属设计例外，记录备查，不算返工。
4. **`phys-efield` 等势面文案**（本轮样本内）：steps 与两端读数写
   “等势面是以 +Q 为圆心的同心圆”；真 3D 语境下点电荷等势面应为同心球面
   （平面截面才是同心圆）。结论本身（E=kQ/r²、径向辐射）无误，
   建议文案线改“同心球面（截面为同心圆）”；本轮只报告、不改数据。
5. **`chem-corrosion` 步骤式省略系数**（本轮样本内）：step ② 写
   “正极 O₂ + H₂O 得电子”，未写全 O₂+2H₂O+4e⁻=4OH⁻；formula 与读数
   总反应式 2Fe+O₂+2H₂O=2Fe(OH)₂ 完整配平。建议文案线补全电极式；
   本轮只报告、不改数据。

另：抽查队列本轮按 V952 预告起点顺延取样，样本仍全部为复抽并已明示；
下一轮起点见 §1，建议后续继续以单一复抽队列程序化重算为准，
预告段不计入末次深抽出现。

## 9. 分支

- 分支 `v953-review`，基线 `origin/main = 3e759c6`，本报告为唯一改动文件
  （`shared-data/demo-packs/V953-REVIEW.md`），push 该分支，不合入 main。
- 未编译、无真机验证；不发包、不付费；三电荷题与 v8.3 未动。
