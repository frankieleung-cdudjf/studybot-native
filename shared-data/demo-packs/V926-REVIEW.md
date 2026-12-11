# StudyBot v9.26 Lane E：真 3D 抽查复核 + 语文零残留 + 地理题库零残留复核 + PENDING 对账报告

- 基线：`origin/main = be825eb`（v9.25 合入后）。分支 `v926-review`；worktree `app-native-v926-review`（独立检出，主检出未动）
- 复核日期：2026-12-12
- 范围：只读复核 + 本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；不合入 main，不发包
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 716 行命中逐项分类，与 v9.25 的 671 行差额 +45 行全部可解释）；地理题库 live 残留 **0**（全库 451 行命中逐项分类，与 v9.25 的 420 行差额 +31 行全部可解释）；地理保留项全部在位（64 模块 / 309 条五段式 / 16 个 2D 图示）；PENDING 对账全部一致（138 = 138 = 138，2947 题，138 + 73 = 211），**本轮无记账修正**（PENDING.md 无需改动）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格（`chem-kcl`、`chem-cao`、`chem-fe2o3`）、DNA（`bio-dna`）、光合作用（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。样本新旧按六轮样本表（v9.17–v9.22 + v9.25，脚本 `/tmp/v926_pool.py`）逐项比对。

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-buoyancy`、`phys-doppler`、`phys-doubleslit`、`phys-efield`、`phys-power`、`phys-satellite`、`phys-transformer`、`phys-capacitor` | 通过（全部复抽） |
| 数学 | `math-chart-regression`、`math-chart-sum-geo`、`math-conic-section`、`math-conic-tangent`、`math-func-exp-linear`、`math-func-odd`、`math-func-poly-quad`、`math-func-reciprocal` | 通过（六轮口径新抽；见下注） |
| 化学 | `chem-hbond`、`chem-kcl`、`chem-cao`、`chem-fe2o3`、`chem-c2h2`、`chem-corrosion`、`chem-fe-cuso4`、`chem-so2` | 通过（氢键 + 3 晶格复抽，其余 4 个六轮口径新抽） |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-dna-replication`、`bio-energy-flow`、`bio-evolution`、`bio-ecosystem` | 通过（必查 4 项复抽 + 最久 4 项复抽） |

物理复抽说明：物理全库 47 个模型，六轮已抽遍全部 47 个，本轮已无全新样本可选。故 8 个全部复抽距今最久的样本：v9.18 首抽 7 个（`buoyancy`、`doppler`、`doubleslit`、`efield`、`power`、`satellite`、`transformer`，上轮 v9.25 已复抽过同批中的 `adiabatic`，本轮不再重复）+ v9.19 首抽 1 个（`capacitor`，v9.19 物理 8 个中按字母序取首个，其余 7 个同为 v9.19 轮次）。本轮物理 8 个均在此明示为复抽，不声称是新样本。

生物复抽说明：生物全库仅 19 个模型，六轮已抽遍全部 19 个，本轮已无全新样本可选。故 8 个全部复抽：必查 4 项（每轮必查）+ 距今最久的非必查 4 项（`dna-replication`、`energy-flow`、`evolution`，均为 v9.20 末抽；`ecosystem`，v9.21 末抽）。本轮生物 8 个均在此明示为复抽，不声称是新样本。

数学新抽说明（六轮口径）：数学全库 69 个，六轮已抽 56 个，未抽过的剩 13 个；本轮 8 个全部取自未抽池（`chart-regression`、`chart-sum-geo`、`conic-section`、`conic-tangent`、`func-exp-linear`、`func-odd`、`func-poly-quad`、`func-reciprocal`）。数学未抽池还剩 5 个（`func-frac-linear`、`func-quartic`、`solid-cone-unfold`、`solid-cylinder-unfold`、`sphere-frustum-3d`），下一轮仍可新抽。

化学新抽说明（六轮口径）：化学全库 50 个，六轮已抽 32 个，未抽过的剩 18 个；本轮新抽 4 个（`c2h2`、`corrosion`、`fe-cuso4`、`so2`），其余 4 个为必查返工复抽。化学未抽池还剩 14 个（`benzene-nitration`、`c2h6`、`crystal`、`esterification`、`h2o2`、`n2`、`nitric-acid`、`o2`、`pcl3`、`photosynthesis`、`rate-energy`、`respiration`、`salt-hydrolysis`、`seawater`），下一轮仍可新抽。

六轮口径注记（本轮新增核实，见 §10 观察项 7）：上述“未抽池”与“新抽”沿用 v9.25 的六轮口径（v9.17–v9.22 + v9.25 的 32 样本分层轮次），未计入 v9.10 的 126 模型深抽与 v9.14–v9.16 的分层轮次。按全历史口径，本轮数学 8 个与化学 3 个（`c2h2`、`corrosion`、`fe-cuso4`）均在 v9.10 深抽中出现过；`chem-so2` 是全历史中唯一从未作为抽查样本深抽过的模型（v9.10 仅作为场景分支修复的顺带覆盖提及），本轮首次对它做样本级深抽。六轮口径与全历史口径的计数差异不影响本轮“通过”结论，只影响“新抽”标签的含义，特此明示。

逐项核对点（抽查项均在代码与数据中核实）：

- 浮力（`phys-buoyancy`，复抽）：`vessel3d` 下默认分支两端均在位（builder iOS `:3088` 起 `shape ?? "buoyancy"`、Android `:2579` 起；读数 iOS `:4897`、Android `:4171`）；`buoyancy` 两端同式（iOS `:212`、Android `:455`：F=ρ·V·g·1e-3），默认 ρ=1.0、V=500 时 F=4.9 N（见 §2）；builder 用 V 驱动浸入比例（`ratio=V/200` 钳制 0.1–0.9），读数给阿基米德原理文案。
- 多普勒效应（`phys-doppler`，复抽）：`wave3d`/`doppler` 分支两端均在位（builder iOS `:2892`、Android `:2424`；读数 iOS `:4873`、Android `:4129`）；`dopplerF` 两端同式（iOS `:193`、Android `:444`：f′=f₀v/(v−v_s)，v=340 m/s），默认 f₀=800、v_s=20 时 f′=850 Hz（见 §2）；builder 用 `progress` 驱动波源右移、前密后疏波前。
- 双缝干涉（`phys-doubleslit`，复抽）：单形状场景，分发两端均在位（iOS `:933`、Android `:921`；builder iOS `:3228`、Android `:2698`；读数 iOS `:4910`、Android `:4192`）；`doubleslitDx` 两端同式（iOS `:244`、Android `:473`：Δx=lλ/d），默认 l=0.8、λ=600、d=0.25 时 Δx=1.92 mm（见 §2）。
- 点电荷电场（`phys-efield`，复抽）：`efield3d` 单场景（无 shape，默认分支）两端均在位（分发 iOS `:924`、Android `:912`；builder iOS `:2450`、Android `:2095`；读数 iOS `:5029`、Android `:4377`）；`pointE` 两端同式（iOS `:152`、Android `:418`：E=kQ/r²，k=9.0×10⁹），默认 Q=2 μC、r=0.5 m 时 E=72 kV/m（见 §2）；`efield-lines` 分支两端均按 Q 符号翻转电场线方向。
- 电功率（`phys-power`，复抽）：`circuit3d`/`power` 分支两端均在位（builder iOS `:1838`、Android `:1571`；读数 iOS `:4983`、Android `:4317`）；`power` 两端同式（iOS `:226`、Android `:462`：P=U²/R、I=U/R），默认 U=12、R=10 时 P=14.4 W、I=1.2 A（见 §2）；电阻发热光晕半径随 P 变。
- 卫星（`phys-satellite`，复抽）：`orbit3d`/`satellite` 分支两端均在位（builder iOS `:3018`、Android `:2524`；读数 iOS `:4889`、Android `:4156`）；`satelliteV` 两端同式（iOS `:208`、Android `:454`：v=√(GM/(R+h))，GM=3.986×10¹⁴），默认 h=400 km 时 v≈7.67 km/s（见 §2）；轨道半径按 `rO=1+h/400×1.2` 画。
- 变压器（`phys-transformer`，复抽）：`circuit3d`/`transformer` 分支两端均在位（builder iOS `:1777`、Android `:1521`；读数 iOS `:4977`、Android `:4303`）；`transformerU2` 两端同式（iOS `:220`、Android `:459`：U₂=U₁N₂/N₁），默认 U₁=110、N₁=200、N₂=400 时 U₂=220 V（见 §2）；线圈环数按 N/50 画（上限 8 环）。
- 电容器（`phys-capacitor`，复抽）：`circuit3d`/`capacitor` 分支两端均在位（builder iOS `:1747`、Android `:1500`；读数 iOS `:4973`、Android `:4296`）；`capacitor` 两端同式（iOS `:216`、Android `:458`：Q=CU、E=½CU²/1000），默认 C=100 μF、U=6 V 时 Q=600 μC、E=1.8 mJ（见 §2）；`prog` 驱动充放电进程，两端均读。
- 回归直线（`math-chart-regression`，六轮口径新抽）：`curve3d` 下与 `chart-scatter` 合组分支两端均在位（builder iOS `:4309`、Android `:3663`；读数 iOS `:5275`、Android `:4742`）；回归线 ŷ=bx+a，数据默认 b=0.8、a=0（见 §2；builder 与读数兜底 b=0.7 与数据默认不一致，见 §10 观察项 1，live 值取自数据）；散点按 r 控离散度（r、n 为合组分支共享兜底参数，数据未声明，取默认值 r=0.8、n=10）。
- 等比数列求和（`math-chart-sum-geo`，六轮口径新抽）：`curve3d` 下与 `chart-arith-sum` 合组分支两端均在位（builder iOS `:4222`、Android `:3593`；读数 iOS `:5228`、Android `:4675`）；`geoSum` 两端同式（Sₙ=a₁(1−qⁿ)/(1−q)），默认 a₁=1、q=2、n=10 时 S₁₀=1023（见 §2；builder 与读数兜底 q=0.5、n=5 与数据默认不一致，见 §10 观察项 1，live 值取自数据）；逐项柱高 = 项值 ×0.35。
- 圆锥截面（`math-conic-section`，六轮口径新抽）：`curve3d` 下该分支两端均在位（builder iOS `:4119`、Android `:3524`；读数 iOS `:5184`、Android `:4606`）；分类两端同口径（θ>89° 圆、θ>α 椭圆、|θ−α|<5° 抛物线、其余双曲线），默认 θ=60°、α=30° 时为椭圆（见 §2）；builder 按 θ 倾斜切割平面，读数与 builder 分类一致（弧度/角度换算：builder 抛物线判据 0.09 rad ≈ 5.16°，与读数 5° 仅边界 0.16° 之差，默认参数下结论相同）。
- 圆的切线（`math-conic-tangent`，六轮口径新抽）：`curve3d` 下该分支两端均在位（builder iOS `:4094`、Android `:3507`；读数 iOS `:5173`、Android `:4589`）；切点公式两端同式（φ=atan2(−1,k)，切点 (r·cosφ, r·sinφ)），默认 r=3、k=1 时切点 (2.12, −2.12)，半径斜率 −1、切线斜率 1=k，垂直关系成立（见 §2；r 兜底 2 与数据默认 3 不一致，见 §10 观察项 1，live 值取自数据）。
- 指数+一次 / 奇函数 / 二次函数 / 反比例函数（`math-func-exp-linear`、`math-func-odd`、`math-func-poly-quad`、`math-func-reciprocal`，六轮口径新抽）：`curve3d`/`func` 通用分支两端均在位（builder iOS `:3991`、Android `:3404`；读数 iOS `:5128`、Android `:4506`；`expr` 求值器两端同口径，均支持 `exp`：iOS `ExprEval.swift:95`、Android `DemoScreen.kt` 的 `ExprEval`）；y=eˣ：y(0)=1、y(1)≈2.72；y=x³：y(2)=8、y(−2)=−8（奇函数）；y=x²：顶点 (0,0)、y(2)=4、对称轴 x=0；y=1/x：y(1)=1、y(2)=0.5、x=0 为渐近线（见 §2；四式在 §4 求值审计中全采样点通过，仅 reciprocal 在 x=0 处求值失败属渐近线定义域所致，见 §4）。
- 氢键几何（`chem-hbond`，必查返工项）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；供体角 O–H…O = 180.0°（近直线）；两水分子 H–O–H 键角由坐标向量点积算得 104.49° / 104.47°（与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`mol3d` 的 shape 字面量（`hbond`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（iOS `:3524`、Android `:3000`），不按 shape 分支（与 v9.16–v9.25 口径一致）。
- 离子晶格（`chem-kcl`、`chem-cao`、`chem-fe2o3`，必查返工项）：`latticeInfo` 两端同表核对（iOS `:555`–`:563`、Android `:533`–`:540`）——KCl a=629 pm、配位 6、K⁺ 4/Cl⁻ 4、ρ=1.98（独立复算 1.99，有效数字内相符）；CaO a=481 pm、配位 6、Ca²⁺ 4/O²⁻ 4、ρ=3.34（独立复算 3.35）；Fe₂O₃ 六方晶胞 a=503/c=1375 pm、Fe³⁺:O²⁻ = 2:3、Fe³⁺ 配位 6/O²⁻ 配位 4、ρ=5.26（独立复算 5.28）；与数据 `note`/`formula` 逐字一致。`lattice3d` builder 分支两端均在位（iOS `:3631` 起的 NaCl 型合组与 `:3648` 起的 `fe2o3`、Android `:3161` 起与 `:3174` 起）；Android `true3DLetterLines` 的 `kcl`/`cao`/`fe2o3` 子分支在位（见 §3 O2）。
- 乙炔（`chem-c2h2`，六轮口径新抽）：`mol3d` 通用渲染（同 `chem-hbond` 设计，shape 字面量 0 命中）；坐标自洽——C≡C = 1.20 Å、C–H = 1.06 Å、H–C–C = 180.0°（直线形），三键 `bonds [1,2,3]`；与标准键长（C≡C 1.20 Å、C–H 1.06 Å）一致。
- 电化学腐蚀（`chem-corrosion`，六轮口径新抽）：`beaker3d` 下该分支两端均在位（builder iOS `:3815`、Android `:3297`；读数 iOS `:5095`、Android `:4463`）；`prog` 驱动铁锈点数（`max(1, Int(prog×5))`，两端同式），`t` 切换腐蚀类型（t<0.5 吸氧腐蚀、≥0.5 析氢腐蚀，两端同口径）；方程式配平核对——吸氧腐蚀 2Fe + O₂ + 2H₂O = 2Fe(OH)₂（Fe 2、O 4、H 4，两边相等），析氢腐蚀 Fe + 2H⁺ = Fe²⁺ + H₂↑（电荷：左 +2、右 +2）。
- 铁与硫酸铜（`chem-fe-cuso4`，六轮口径新抽）：`beaker3d` 下与 `zn-cuso4` 合组分支两端均在位（builder iOS `:3759`、Android `:3263`；读数 iOS `:5052`、Android `:4409`）；方程式配平核对——Fe + CuSO₄ = FeSO₄ + Cu（Fe/Cu/S/O 均守恒），离子方程式 Fe + Cu²⁺ = Fe²⁺ + Cu（电荷：左 +2、右 +2）；`c` 与 `prog` 两端均读（读数第一行 Cu²⁺ 剩余浓度 ≈ c×(1−progress)；`c` 兜底见 §10 观察项 1，live 值取自数据默认 0.5）。
- 二氧化硫（`chem-so2`，六轮口径新抽；全历史唯一未深抽样本，本轮首次样本级深抽）：`mol3d` 通用渲染（同 `chem-hbond` 设计，shape 字面量 0 命中）；坐标自洽——S=O = 1.43 Å、∠O–S–O ≈ 119.0°（与标准键长 1.43 Å、键角 119° 一致），双键 `bonds [0,1,2]、[0,2,2]`。
- DNA（`bio-dna`，必查返工项）：每对转 36°（iOS `:4363` `ang = i·π/5`；Android `:3712` `ang = i·PI/5`，同式）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；`bio3d`/`dna` 分支两端均在位（builder iOS `:4352` 的 `dna`/`dna-replication` 合组、Android `:3701` 同组；读数 iOS `:5285`、Android `:4749`）。
- 光合作用（`bio-photosynthesis`，必查返工项）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→暗反应→产物积累→全过程），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质；`bio3d`/`photosynthesis` 分支两端均在位（builder iOS `:4484`、Android `:3778`；读数 iOS `:5324`、Android `:4812`）。v9.9 返工的 `phase`/`light` 接线仍在：`light` 驱动 O₂ 气泡数，读数给当前阶段 + 光照强度与 O₂ 速率关系。
- 神经冲动（`bio-nerve`，必查返工项）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号；`bio3d`/`nerve` 分支两端均在位（builder iOS `:4558`、Android `:3837`；读数 iOS `:5320`、Android `:4803`）。v9.9 返工的 `t`/`phase` 接线仍在：`t` 驱动动作电位脉冲点沿轴突移动，`phase` 标当前阶段。
- 有丝分裂（`bio-mitosis-3d`，必查返工项）：`mitosisReadouts` 两端同表（iOS `:543`、Android `:524`）——间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位（iOS `:917` 分发、`:1307` `buildMitosis`；Android `:905` 分发、`:1137` `buildMitosis`；读数 iOS `:4797`、Android `:4011`），单形状场景，无 shape 分支（与 `pendulum`/`doubleslit` 同设计）；`phase` 与 `prog` 两端均读。
- DNA 复制（`bio-dna-replication`，复抽）：与 `dna` 合组分支两端均在位（builder iOS `:4352`、Android `:3701`；读数 iOS `:5288`、Android `:4753`）；复制叉标注与 4 阶段（解旋→合成新链→两个子代 DNA→完成）两端均在位；`turns`/`bp`/`rot`/`phase` 四参数两端均读。
- 能量流动（`bio-energy-flow`，复抽）：`bio3d` 下该分支两端均在位（builder iOS `:4594`、Android `:3876`；读数 iOS `:5308`、Android `:4784`）；三级能量塔（生产者 100 → 初级消费者 10–20 → 次级消费者 1–4），传递效率 10%–20%（两级传递各 10%–20%，与示意数一致）；`level` 高亮当前营养级，两端同式。
- 生物进化（`bio-evolution`，复抽）：`bio3d` 下该分支两端均在位（builder iOS `:4455`、Android `:3761`；读数 iOS `:5350`、Android `:4854`）；基因频率公式两端同式（freq = 0.5/(1+exp(−s(t−5))) + 0.1），默认 t=5、s=0.5 时 freq=0.35（见 §2）；builder 曲线与读数同公式，`t`/`s` 两端均读（Android builder 只读 `s`，`t` 见读数，见 §10 观察项 4）。
- 生态系统（`bio-ecosystem`，复抽）：`bio3d` 下该分支两端均在位（builder iOS `:4580`、Android `:3861`；读数 iOS `:5343`、Android `:4844`）；4 节点（生产者→初级消费者→次级消费者→分解者）+ 非生物环境，`level` 高亮当前节点，两端同式。
- 其余抽查项：参数键与调用一致（32 个样本全部 71 个参数在两端代码中均有字面读数，见 §4 死参数扫描）、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；全库 201 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，20 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-buoyancy` 浮力 | ρ=1.0、V=500 | F=4.9 N | F=ρgV（ρ g/cm³、V cm³），两端同式 |
| `phys-doppler` 多普勒 | f₀=800、v_s=20 | f′=850 Hz | f′=f₀v/(v−v_s)（v=340），两端同式 |
| `phys-doubleslit` 双缝干涉 | l=0.8、λ=600、d=0.25 | Δx=1.92 mm | Δx=lλ/d，两端同式 |
| `phys-efield` 点电荷电场 | Q=2、r=0.5 | E=72 kV/m | E=kQ/r²（k=9.0×10⁹），两端同式 |
| `phys-power` 电功率 | U=12、R=10 | P=14.4 W、I=1.2 A | P=U²/R、I=U/R，两端同式 |
| `phys-satellite` 卫星 | h=400 | v≈7.67 km/s | v=√(GM/(R+h))，两端同式 |
| `phys-transformer` 变压器 | U₁=110、N₁=200、N₂=400 | U₂=220 V | U₂=U₁N₂/N₁，两端同式 |
| `phys-capacitor` 电容器 | C=100、U=6 | Q=600 μC、E=1.8 mJ | Q=CU、E=½CU²，两端同式 |
| `math-chart-regression` 回归直线 | b=0.8、a=0 | ŷ=0.8x，y(2)=1.6 | ŷ=bx+a，两端同式 |
| `math-chart-sum-geo` 等比求和 | a₁=1、q=2、n=10 | S₁₀=1023 | Sₙ=a₁(1−qⁿ)/(1−q)，两端同式 |
| `math-conic-section` 圆锥截面 | θ=60°、α=30° | θ>α：椭圆 | θ>α 椭圆、θ=90° 圆、θ=α 抛物线、θ<α 双曲线，两端同式 |
| `math-conic-tangent` 圆的切线 | r=3、k=1 | 切点 (2.12, −2.12) | φ=atan2(−1,k)，切线 ⊥ 半径，两端同式 |
| `math-func-exp-linear` 指数+一次 | a=1、b=0、c=0 | y=eˣ，y(0)=1、y(1)≈2.72 | y=a·eˣ+b·x+c，两端求值器同口径 |
| `math-func-odd` 奇函数 | a=1、b=0 | y=x³，y(2)=8、y(−2)=−8 | y=a·x³+b·x，两端求值器同口径 |
| `math-func-poly-quad` 二次函数 | a=1、b=0、c=0 | y=x²，顶点 (0,0)、y(2)=4 | y=a·x²+b·x+c，两端求值器同口径 |
| `math-func-reciprocal` 反比例 | a=1、b=0、c=0 | y=1/x，y(1)=1、y(2)=0.5、x=0 渐近线 | y=a/(x−b)+c，两端求值器同口径 |
| `chem-hbond` 氢键 | — | O…O 2.76 Å、H…O 1.80 Å、O–H 0.96 Å、供体角 180.0°、两键角 104.49°/104.47° | 坐标向量点积复算，与 note 一致 |
| `chem-kcl` / `chem-cao` / `chem-fe2o3` 离子晶格 | — | KCl ρ≈1.99（标 1.98）、CaO ρ≈3.35（标 3.34）、Fe₂O₃ ρ≈5.28（标 5.26） | ρ=Z·M/(N_A·V)，两端同表 |
| `chem-c2h2` / `chem-so2` 分子 | — | C₂H₂：C≡C 1.20 Å、C–H 1.06 Å、180°；SO₂：S=O 1.43 Å、∠O–S–O ≈119.0° | 坐标距离/点积复算，与标准值一致 |
| `chem-corrosion` / `chem-fe-cuso4` 反应 | t=0、c=0.5、prog=50 | 吸氧腐蚀 2Fe+O₂+2H₂O=2Fe(OH)₂；Fe+Cu²⁺=Fe²⁺+Cu（电荷 +2=+2） | 配平核对，两端同式 |

化学/生物其余公式复算见 §1（DNA 36°/对、光合/呼吸方程式配平、神经 −70/+30 mV、有丝分裂染色体数、进化基因频率 freq(t=5)=0.35、能量流动 10%–20%）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 26 处（含定义行 `:3584`，即调用点 25 处）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处（iOS `:954`、`:1412` 的 `coords` 节点）= 27/27；Android `axesDraws(` 调用点 26 处（含定义行 `:3109`，即调用点 25 处）+ 同两处手工 `coords`（`:938` 起的 field3d 坐标线、`:1219` 起的 groove3d 坐标线）= 27/27。调用点数量与 v9.25 完全一致，无行号漂移。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5116` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支（`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。本轮抽查的 `kcl`/`cao`/`fe2o3` 均在子分支内。
- `True3DReadout` 按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4352`、Android `True3DView.kt:3701` 均为 `dna`/`dna-replication` 合组；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。本轮样本中 `dna`（组合组）、`dna-replication`（组合组）、`photosynthesis`、`nerve`、`energy-flow`、`evolution`、`ecosystem` 七组均在抽查覆盖内。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4334`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3684`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。行号与 v9.25 相比：iOS builder 定义 `:4331`（v9.25 为 `:4331`，未变）、顶部调用 `:4334`（未变）；Android builder 定义 `:3681`（v9.25 为 `:3681`，未变）、顶部调用 `:3684`（未变）。

### 读数接线抽查（本轮新增核对）

- 读数函数全区间机械比对：iOS `True3DReadoutView`（`True3DViews.swift:4710` 起）、Android `true3DReadouts`（`True3DView.kt:3946` 起）各自覆盖全部 27 个真 3D 场景字符串，0 缺失、两端清单完全一致（iOS 读数 `bio3d` 分支 `:5281`、Android `:4748`；v9.25 的“27/27”结论复核成立）。
- 抽查 32 个模型的 scene/shape 接线：32 个场景字符串两端均在位；builder 函数区间逐项核对（`buildField/buildGroove/buildWave/buildTrack/buildOrbit/buildPiston/buildPendulum/buildCurve/buildSolid/buildBio/buildLattice/buildMol/buildBeaker/buildMitosis`），抽查 shape 字面量除 4 处设计如此的 0 命中外（`hbond`/`c2h2`/`so2` 的 `mol3d` 通用渲染与 `galvanic-ext` 同理，见 §1；`phys-doubleslit`/`phys-efield`/`bio-mitosis-3d` 为单形状/无 shape 场景，见 §1）全部两端在位。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v926_audit.py`，只读；与 v9.25 脚本同口径）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.25 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 分布：183 个 4 条、16 个 6 条（地理）、1 个 5 条、1 个 7 条（圆槽），均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（以正确参数键名 `k` 计：无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.25 口径一致），键端点全部在原子下标范围内。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：采样 x∈[−5, 5]（步长 0.5），5 个在部分采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.25 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4505`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.25 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
- 死参数扫描（本轮口径）：32 个抽查样本的全部 71 个参数键，在两端代码中均有字面读数（`p("k", …)`），0 死参数；其中 `func` 四模型的 `c` 经表达式求值器整份传参消费（iOS `sampleFunction(expr, params)`、Android `ExprEval.eval(expr, x, params)` 均传全量参数表），`prog` 由详情页读作初始进程，`rot`/`scale` 由 `buildMol`/`buildLattice` 通用渲染消费。未对全部 185 个模型做分支级死参数扫描（v9.9 的分支级扫描结论 27→16 项、本轮未复跑全量分支级扫描；抽查样本级 0 死参数 + 程序化审计 0 结构问题）。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。
- 三镜像同步：12 个 demo-packs JSON 在 shared-data / iOS Resources / 安卓 assets 三处 md5 全部一致（12/12；batch1 `8aa22eac`、batch2 `ec2aad0f`、batch3 `fcf47f66`、batch4 `e73906d1`、batch5 `2b226bb1`、batch6 `db595405`、batch7 `d252fe7a`、demo-geo `d5e0d32a`，其余 4 个为空列表文件三处同 md5）；`papers-index.json`（`38b25211…`）、`papers-structured/index.json`（`a888c106…`）、`mock-papers/index.json`（`85af65c9…`）、`question-manifest.json`（`b12f7e09…`）、`review-catalog.json`（`ad588f1c…`）、`review-lessons.json`（`3de2aef7…`）、`formulas.json`（`96a2c7d0…`）三处 md5 亦全部一致。
- 向量禁词复核：全部数据 JSON（三镜像 `demo-packs`/`papers-structured`/`mock-papers`）与两端真 3D 代码（`True3DViews.swift`、`True3DView.kt`）中 `叉乘`/`叉积`/`混合积`/`行列式` 0 命中。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **716 行，全部已分类，live 残留 0**（测量于本报告写入之前；本报告自身含 17 行命中，按往轮口径计入下一轮的“复核报告自身引用”）。与 v9.25 的 671 行差额 **+45 行，逐项可解释，无任何新增 live 残留**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 424 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916/V917/V918/V919/V920/V921/V922-REVIEW.md`（24/21/17/16/15/16/16/16/16/16/17）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）、`docs-v923-no-chinese-review.md`（21）、`V923-GEO-DELETE-REPORT.md`（5）、`V924-MOCK-REPORT.md`（2）、`V922-FIX-REVIEW.md`（2）、`V922-MOCK-REPORT.md`（1）、`docs-v923-true3d-review.md`（1）、`V925-REVIEW.md`（18）、`V925-MOCK-REPORT.md`（3）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 81 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 138 | 模拟卷 `index.json` 三镜像各 15 行（批次说明与版本日志中的“语文零新增”删除声明）+ 31 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 5 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 模拟卷 README | 25 | `shared-data/mock-papers/README.md`：v9.5–v9.25 版本日志，含语文删除记录与“语文零新增” |
| 6 | PENDING（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 1 行标题注记与第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |
| 7 | 中文 OCR 依赖与测试 | 26 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV915Test.kt`、`PhotoSolveProtocolV916Test.kt`、`PhotoSolveProtocolV917Test.kt`（2 行）、`PhotoSolveProtocolV918Test.kt`（3 行）、`PhotoSolveProtocolV919Test.kt`、`PhotoSolveProtocolV920Test.kt`、`PhotoSolveProtocolV921Test.kt`、`PhotoSolveProtocolV922Test.kt`、`PhotoSolveProtocolV923Test.kt`、`PhotoSolveProtocolV925Test.kt` 各 1 行，`PhotoSolveProtocolV914Test.kt` 2 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916/V917/V918Test.kt` 各 1 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md`、`docs-v921-fix-laneA.md`、`docs-v925-photosolve-laneD.md` 各 1 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |

差额 +45 行的构成（逐项核对）：报告自身 +21 行（`V925-REVIEW.md` +18、`V925-MOCK-REPORT.md` +3；以上报告均写于 v9.25 测量之后，故未计入 671 行）+ 英语真题 +3 行（v9.25 Lane B 新增 2022 全国乙卷英语 1 文件 × 三镜像）+ 模拟卷数据 +18 行（模拟卷数据文件 +5 套 × 三镜像 = 15：v9.25 Lane C 新增常德化学、西安中学物理、金华高二物理、诸暨化学 4 套 + 长沙物理补题重写 `answerNote` 新增 1 套；模拟卷 `index.json` 每镜像 +1 行 v9.25 Lane C 日志，3×1=3）+ 模拟卷 README +1 行（v9.25 Lane C 条目）+ OCR/测试 +2 行（`PhotoSolveProtocolV925Test.kt` 1 行、`docs-v925-photosolve-laneD.md` 1 行）。合计 21+3+18+1+2 = 45，与 671 → 716 一致。

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 15 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V917/V918/V919/V920/V921/V922/V925-REVIEW、`docs-v923-no-chinese-review.md`、`V914-NO-CHINESE-REVIEW.md` 各 1 行；v9.25 时为 14 行，本轮 +1 行即 `V925-REVIEW.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` 仅复核报告文件命中，live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 4 个，全部为复核报告文件本身（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`），无语文数据文件 |

补充：`shared-data/papers-index.json` 477 条（分科物理 293、数学 53、化学 53、生物 49、英语 29），**语文科目条目 0**；其中 mock 条目 65 条（`examType: mock`），与模拟卷 `index.json` 的 `totals.searchIndexEntries: 65` 一致（v9.25 时 473 条 / mock 61 条，+4 条净增均为模拟卷条目：新增常德化学、诸暨化学、金华高二物理、西安中学物理、长沙物理新版 5 条 − 长沙物理旧版 1 条；v9.25 Lane B 新增 7 套真题未新增 papers-index 条目，其搜索条目此前已在库）。`shared-data/papers-structured/index.json` 已结构化 138 套 / 2947 题，语文 0；`shared-data/mock-papers/index.json` 60 套，分科数学 16、物理 9、生物 21、英语 4、化学 10，语文 0。Swift 源码中 `语文` 0 命中；Kotlin 命中均为上表 #7 的 OCR 依赖与测试注释/断言，无语文科目逻辑。

## 6. 地理核验

### 6a. 保留项逐项核验——全部在位

| 保留项 | 实测 | 结论 |
|---|---|---|
| 地理一级/二级/三级菜单（64 模块） | `shared-data/review-catalog.json`：模块总数 463，`subject == "geo"` 64 个，id 801–864 唯一、无缺号；分册分布：必修第一册 18、必修第二册 13、选择性必修第一册 18、选择性必修第二册 9、选择性必修第三册 6；三镜像 md5 一致（`ad588f1c…`） | 在位 |
| 考点五段式（309 条） | 地理 64 模块 `points` 合计 309 条；`review-lessons.json` 键 `"<moduleId>-<pointIndex>"` 逐项核对：309/309 在位，0 缺失；五段（`conclusion` 结论 / `steps` 推导 / `figureSvg` 图示 / `example` 例题 / `pitfall` 易错提醒）字段齐全且非空，0 缺失；`figureSvg` 全部非空；全库 2503 条 = 463 模块 `points` 合计 2503，三镜像 md5 一致（`3de2aef7…`） | 在位 |
| 地理 2D 图示（16 个） | `shared-data/demo-packs/demo-geo.json`：16 个模型，id 唯一，场景 `globe` 6 / `atmosphere` 4 / `mountain` 4 / `water` 2，`subject` 均为 `geo`；三镜像 md5 一致（`d5e0d32a…`）；`review-lessons.json` 内地理图示（`figureSvg`）同上 309 条全部非空 | 在位 |

### 6b. 地理题库 live 残留 0——逐项 grep 核对并分类

- 科目字段：全部数据 JSON（三镜像 `papers-structured` / `mock-papers` / `papers-index.json` / `question-manifest.json` / `demo-packs` / `review-catalog.json` / `review-lessons.json` / `formulas.json`）中 `"subject": "地理"` / `"subject": "geography"` **0 命中**（全库唯一 1 处命中位于 `V925-REVIEW.md` 正文，即本检查模式的文字描述本身）；逐题 `subject` 字段扫描：真题结构化 2947 题（物理 1270、数学 400、英语 833、化学 272、生物 172），模拟卷结构化 942 题（生物 308、数学 235、化学 106、英语 176、物理 117），**地理题 0**；`papers-index.json` 分科条目地理 0；模拟卷 `index.json` 的 `papers` / `perSubject` / `totals` 中地理 0（`perSubject` 已无“地理”键）。
- 考点匹配池：无独立数据文件，运行时以 `papers-structured/index.json` + `mock-papers/index.json` 为准加载；两处索引地理条目均为 0，地理题即已退出匹配池。匹配池总数 = 2947 + 942 = **3889 题**（v9.25 的 3694 题 + v9.25 Lane B 真题 151 题 + v9.25 Lane C 模拟卷 44 题 = 3889，一致）。
- 习题 / 练习 / 演练 / 错题 / 收藏 / 搜索 Tab：无内置地理题数据文件（错题/收藏为用户端运行时数据）；搜索索引 `papers-index.json` 地理条目 0（见上）。
- 全库 `地理` / `geography` / `Geography` grep 命中 **451 行**（测量于本报告写入之前；本报告自身含 28 行命中，按往轮口径计入下一轮的“复核报告自身引用”），全部分类如下，**无一题为地理题库数据**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 模拟卷 `index.json` 历史日志 | 159（53 行 × 三镜像） | `batch` / `gaps` / `excluded` 字段内的批次历史日志原文（按语文删除先例保留原文，仅追加最新注记；`excluded` 条目无一题入库）；`papers` / `perSubject` / `totals` 中地理 0 |
| 2 | 复核报告自身引用 | 219 | `V925-REVIEW.md`（29）、`V923-GEO-DELETE-REPORT.md`（25）、`V917–V922-REVIEW.md`（14/16/12/14/14/14）、`V922-MOCK-REPORT.md`（10）、`V916-REVIEW.md`（9）、`V915-REVIEW.md`（8）、`TRUE3D-INVENTORY.md`（7）、`V97-NO-CHINESE-REVIEW.md`（6）、`V96-LANE2-REPORT.md`（5）、`PAPERS-MOCK-REPORT.md`（4）、`V914-NO-CHINESE-REVIEW.md`（3）、`V914/V912-TRUE3D-REVIEW.md`（3/3）、`docs-v923-no-chinese-review.md`（3）、`V99-NO-CHINESE-REVIEW.md`（2）、`V913-REVIEW.md`（2）、`V924-MOCK-REPORT.md`（2）、`docs-v923-true3d-review.md`（2）、`V911-REVIEW.md`（1）、`V922-FIX-REVIEW.md`（1）、`docs-v921-fix-laneA.md`（1）、`MATH/CHEMISTRY/BIOLOGY-REFERENCE-REVIEW.md`（各 1）、`V910-TRUE3D-REVIEW.md`（1）、`V95-LANE2-REPORT.md`（1）、`V97/V99-TRUE3D-REVIEW.md`（各 1）、`V925-MOCK-REPORT.md`（2）等历史报告正文（删除令、删除记录、“地理保留 2D”等措辞） |
| 3 | 模拟卷 README 历史日志 | 24 | `shared-data/mock-papers/README.md`：v9.5–v9.25 版本日志，含地理删除记录 |
| 4 | 其他科目卷题干/解析用词 | 27（9 行 × 三镜像） | 生物卷题干/解析用词（2024 甘肃生物 4 行、2024 辽宁生物 2 行、2024 河北生物 1 行：“地理隔离”“国家地理标志产品”等，`subject` 均为生物）、物理卷题干用词（2023 福建物理 1 行：“磁感线由地理南极附近发出”，`subject` 为物理）、英语模拟卷题干用词（2025 广州英语 1 行）；均属他科内容本身，非地理题 |
| 5 | 地理保留内容（菜单/考点/2D 图） | 6（2 行 × 三镜像） | `review-catalog.json` / `review-lessons.json` 内的地理复习内容（科目名 `"geo": "地理"`、地理考点文案、地磁“地理北极”等），均为 §6a 的保留项本身（`demo-geo.json` 本身 0 行含“地理”二字，其 16 个模型以 `subject: geo` 标识，核验见 §6a） |
| 6 | 代码内科目名与注释 | 9 | iOS `Stores.swift`（科目顺序与 `subjects` 映射，2 行）、`HomeViews.swift`（图形演示副标题“函数 / 物理 / 化学 / 生物 / 地理动态”，1 行）、`True3DViews.swift`（注释“地理 16 个模型不在真 3D 范围内”，1 行）；安卓 `DemoScreen.kt`（学科筛选，1 行）、`HomeScreen.kt`（科目名映射，2 行）、`Repository.kt`（注释，1 行）、`True3DView.kt`（注释，1 行）；均为科目名/注释，无地理题逻辑 |
| 7 | README 历史表述 | 4 | `ios/README.md`、`android/README.md` 各 2 行（旧版 demo-packs 模型数统计，含地理 12 个的历史数字；与实测 16 个地理 2D 不符，见 §10 观察项 6） |
| 8 | PENDING 历史日志 | 3 | `shared-data/papers-structured/PENDING.md` 第 1 行标题注记与第 3 行滚动日志原文（地理删除记录），历史记录而非待办 |

差额 +31 行的构成：报告自身 +31 行（`V925-REVIEW.md` +29、`V925-MOCK-REPORT.md` +2；以上报告均写于 v9.25 测量之后，故未计入 420 行）；其余 7 类 0 变化。合计 31，与 420 → 451 一致。

- 拍照解题 mock 地理示例清理复核（v9.24 已修，本轮复核仍在）：`温带季风` 全库出现 18 处（shared-data 内：`demo-geo.json` 3 处 + `review-lessons.json` 15 处；三镜像共 54 处），另 `V925-REVIEW.md` 引用 1 行，全部位于地理保留内容；`PhotoSolveService.swift` / `PhotoSolveService.kt` / `PhotoSolveProtocol.kt` 中 `温带季风` 0 命中、`地理` 0 命中，v9.24 的清理（改为数学解方程示例）仍在。

## 7. PENDING 对账（全部一致；本轮无记账修正）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 138 条 = `index.json` 138 套 = 数据文件 138 个（`index.json` 的 `file` 字段与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.25 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2947` = `count` 字段求和 2947 = 各数据文件 `questions` 数组长度求和 2947；分科题数：物理 1270、数学 400、英语 833、化学 272、生物 172（合计 2947；较 v9.25 的 1206/377/781/260/172，增量 +64/+23/+52/+12/0 = +151，即 v9.25 Lane B 新增 7 套 151 题；2947 = 2796 + 151，一致）；分科套数：物理 80、数学 19、化学 16、英语 14、生物 9（合计 138） |
| 待结构化 | 211 − 138 = 73；“待结构化”节实为 73 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `papers-structured/index.json` md5 完全一致（`a888c106…` 起）；三份 `mock-papers/index.json` md5 亦完全一致（`85af65c9…` 起）；三份 `papers-index.json` md5 亦完全一致（`38b25211…` 起）；三份 `question-manifest.json` md5 亦完全一致（`b12f7e09…` 起，`totalStructured: 9115`，`builtAt: 2026-12-12 03:13`，与 v9.25 相同、未变） |
| 模拟卷 | `mock-papers/index.json`：60 套 / 结构化 53 套 / 942 题（`totals.structuredPapers: 53` = 结构化数据文件 53 个；`totals.searchIndexEntries: 65` 与 `papers-index.json` 的 mock 条目 65 一致；7 套仅索引（`questionCount: 0`，广东化学 01/02、广州生物、绍兴/台州高一数学、石景山物理、广州生物 G2，与 v9.25 同名）；分科套数：生物 21、数学 16、化学 10、物理 9、英语 4；分科题数：生物 308、数学 235、英语 176、物理 117、化学 106；距每科 5000 道目标合计差 24058 道，与 `index.json` 的 `batch` 最新一条（v9.25 Lane C）一致） |

计数口径说明（与 v9.25 一致，未变）：直接对全文数 `- ` 行会得到 282——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“已结构化”节 138 行 + “待结构化”节 144 行 = 282 行 bullets；“待结构化”节共 144 行 bullets（71 行标注“已结构化”的历史留痕 + 73 行未结构化）；73 行未结构化与“已结构化”节 0 重叠。138 + 73 = 211，与目标总数一致。

记账检查：滚动日志（第 1 行标题注记）最新一条为 v9.25 Lane B（211 套；已结构化 138 套 / 2947 题；剩余 73 套），与实测一致；“已结构化”节标题已为“138 套 / 2947 题”、“待结构化”节标题已为“73 套”。全文 “243” 出现 18 次，全部位于第 3 行历史滚动日志（v9.5/v9.6 当时的 243 套状态及随后 243→227→226→211 的扣减记录），是历史记录而非过期记账，不改。**本轮 PENDING.md 无需任何修正。**

## 8. 返工清单

**新增返工 0 项。** 32 个抽查样本全部通过；程序化审计 0 真问题；O1–O3 全部通过；语文、地理、PENDING 全部对账通过。

## 9. 未抽查的剩余数与已知局限

- 深抽未覆盖 **153 个**模型（185 − 32），仅程序化审计覆盖，结构与表达式层面 0 问题；深抽未覆盖不等于已验证。数学六轮未抽池剩 5 个、化学六轮未抽池剩 14 个；物理、生物两科样本池已枯竭，下一轮仍需复抽（六轮口径下全历史唯一从未样本深抽的 `chem-so2` 已由本轮覆盖；按全历史口径，仅剩 `math-solid-cylinder-unfold` 从未作为样本深抽过——它在 v9.9 的 59 模型深抽清单内，见 §1 注记与 §10 观察项 7）。
- 形状级扫描对共享分支（向量组、DNA 组）的 PARTIAL 提示均为提取器伪影，已逐项人工核实两端同口径（v9.9 口径，本轮未变）。
- 直方图组距映射的已知局限：w∈[1,2] 均对应 10 组、w∈[8,10] 均对应 3 组（整数组数 3–10 档、滑杆 10 档所致，属离散化取整；滑杆全程拖动仍可见 10→8→6→5→4→3 六档变化；v9.9 已注明，本轮未变）。
- 安卓 GL 层无 3D 钉住文字是设计如此：文字类信息（阶段名、中位数数值、反应效果）由读数区呈现，GL 只做几何可见变化。
- 本复核未做真机验证（无云端模拟、无 IPA/APK），iOS/Android 代码以静态校验为准；未编译，未发任何 IPA/APK。

## 10. 观察项（非返工，供协调人定夺）

1. 读数/builder 兜底默认值与数据默认不一致（与 v9.25 观察项 1 同类，本轮新增 4 处；live 值取自数据，无 live 影响；建议后续顺手统一兜底，不立返工）：`math-chart-sum-geo` 两端 builder 与读数均用 q=0.5、n=5 作兜底，数据默认 q=2、n=10（iOS `:4222` 栏与 `:5228`、Android `:3593` 栏与 `:4675`）；`math-chart-regression` 两端 builder 与读数均用 b=0.7 作兜底，数据默认 b=0.8（iOS `:4309` 栏与 `:5275`、Android `:3663` 栏与 `:4742`）；`math-conic-tangent` 两端 builder 与读数均用 r=2 作兜底，数据默认 r=3（iOS `:4094` 栏与 `:5173`、Android `:3507` 栏与 `:4589`）；`chem-fe-cuso4` 所在 `beaker3d` 读数两端均用 c=1 作兜底（iOS `:5044` 的 `let c = p("c", 1)`、Android `:4409` 的 `p("c", 1.0)`），数据默认 c=0.5。v9.25 已注明的 `math-conic-line-ellipse` 同类项（读数兜底 a=3/b=2/k=0.5/d=1，数据默认 a=4/b=3/k=0/d=1）本轮未复查该模型，仍为待修（v9.26-fix 线在修，见 §10 观察项 6 末）。
2. 安卓浮力 builder 读未声明参数：Android `buildVessel` 浮力分支用 `p("m", 1.0)` 算浮体上浮比例（`True3DView.kt:2602` 栏），`phys-buoyancy` 数据未声明 `m`，iOS 同分支无此读数；兜底 1.0，两端默认参数下结论一致（F=4.9 N）。建议后续顺手去掉或补声明，不立返工。
3. 安卓圆锥截面 builder 不画截面类型文案：iOS `conic-section` builder 在画面钉“截面：椭圆”与 θ/α 读数（`:4119` 栏），Android 同分支只画圆锥与切割平面、不计算 `typeText`；类型文案由两端读数区同口径给出（iOS `:5184`、Android `:4606`）。属 GL 文字缺省的设计差异（与 §9 安卓 GL 无钉住文字同口径），不立返工。
4. 安卓进化 builder 不读 `t`：Android `evolution` builder 只读 `s` 画频率曲线（`:3761` 栏），`t` 仅出现在 iOS builder 的 `t=%.0f 代` 标注与两端读数（iOS `:5350`、Android `:4854`，公式同式）；曲线横轴为 tt 0–10 代，与 `t` 的语义（当前代数）不冲突。建议后续顺手补读，不立返工。
5. 地理分册计数口径差异：本轮按 `chapter` 字段实测地理 64 模块分册为必修第一册 18、必修第二册 13、选择性必修第一册 18、选择性必修第二册 9、选择性必修第三册 6；v9.25 报告写的是 19/14/16/9/6。总数同为 64、id 801–864 连续无缺号，差异仅在分册归属口径（疑为 v9.25 计数口径不同），无模块丢失，不立返工；后续报告沿用本轮 `chapter` 字段口径。
6. README 历史表述过期（v9.25 已 flag，本轮复核仍在）：根目录 `README.md:12` 仍写 `papers-index.json` “243 套”，实测为 477 条；`ios/README.md` 与 `android/README.md` 仍写 demo-packs “地理 12 个”，实测地理 2D 为 16 个。本线按任务只写报告，未改 README；据 MEMORY，v9.26-fix 线已在修这两处，留待该线合入后复核。
7. 六轮池口径注记（见 §1）：v9.25 的“未抽池”按六轮（v9.17–v9.22）计，未含 v9.10 的 126 模型深抽与 v9.14–v9.16 的分层轮次；本轮沿用该口径执行任务书的“数学 13、化学 18”前提，并在 §1 明示了全历史口径下的真实状态（本轮 12 个“新抽”中有 11 个在 v9.10 深抽中出现过，`chem-so2` 为全历史唯一未深抽样本、本轮已覆盖；全历史仅剩 `math-solid-cylinder-unfold` 未作为样本深抽过，它在 v9.9 的 59 模型清单内）。建议协调人定下一轮口径：继续沿用六轮口径（下一轮数学 5、化学 14 可新抽），或改按全历史口径排队（下一轮优先 `math-solid-cylinder-unfold` + 化学 14）。
8. `bio-mitosis-3d` 默认分支染色单体数（v9.25 已注明，本轮未变）：`mitosisReadouts` 默认（末期）分支返回 (46, 46, "2C")，即每子细胞 46 条染色体、46 条染色单体（每条染色体含 1 条染色单体），与 v9.25 记录的同一张表一致；表述上“染色单体 46 条”易被误读为仍有姐妹染色单体，建议后续在读数文案中补一句“每条染色体 1 条染色单体”，不立返工。
