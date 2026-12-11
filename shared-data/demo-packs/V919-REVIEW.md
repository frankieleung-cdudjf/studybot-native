# StudyBot v9.19 Lane E：真 3D 抽查复核 + 语文零残留 + PENDING 一致性报告

- 基线：`origin/main = 1b38bcb`（v9.18 merge Lane E）；分支 `v919-review`；worktree `app-native-v919-review`
- 范围：只读复核 + 报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 494 行命中逐项分类，与 v9.18 的 461 行差额 +33 行全部可解释）；PENDING 对账全部一致（107 = 107 = 107，2366 题，107 + 119 = 226），**本轮未改任何记账文件**（见 §6 观察项 1）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格（`chem-mgo`、`chem-graphite`、`chem-nacl`）、DNA（`bio-dna`）、光合作用（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。其余 24 个与 v9.18 样本零重叠（返工项本身除外），且与 v9.17 样本亦无重叠（返工项本身除外）：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-capacitor`、`phys-series`、`phys-parallel`、`phys-lens`、`phys-friction`、`phys-pressure`、`phys-pv`、`phys-ideal-gas` | 通过 |
| 数学 | `math-solid-cube-section`、`math-solid-pyramid-quad`、`math-func-exp`、`math-func-power`、`math-conic-parabola-up`、`math-conic-ellipse-focus`、`math-vector-dot`、`math-chart-normal` | 通过 |
| 化学 | `chem-hbond`、`chem-mgo`、`chem-graphite`、`chem-nacl`、`chem-cao`、`chem-caco3`、`chem-rxn-ammonia-3d`、`chem-rxn-ethylene-3d` | 通过 |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-cell-structure`、`bio-respiration`、`bio-meiosis`、`bio-population` | 通过 |

逐项核对点（抽查项均在代码与数据中核实）：

- 电容器（`phys-capacitor`）：`circuit3d`/`capacitor` 分支两端均在位（builder iOS `True3DViews.swift:1747`、Android `True3DView.kt:1500`；读数 iOS `:4963`、Android `:4286`）；`capacitor` 纯函数两端同式（iOS `:216`、Android `:458`：Q=CU、E=½CU²/1000 mJ），默认 C=100 μF、U=6 V 时 Q=600 μC、E=1.8 mJ（见 §2）。
- 串联 / 并联（`phys-series`、`phys-parallel`）：`circuit3d` 下两分支两端均在位（builder iOS `:1675`、Android `:1444`；读数 iOS `:4980`/默认串联分支、Android `:4272`/默认串联分支）；`seriesReadouts`/`parallelReadouts` 两端同式（iOS `:107`、`:114`、Android `:370`、`:377`），默认 U=6、R₁=5、R₂=10 时串联 I=0.40 A、U₁=2 V、U₂=4 V，并联 I₁=1.20 A、I₂=0.60 A、I=1.80 A（见 §2）。
- 凸透镜（`phys-lens`）：`lens3d`/`lens` 分支两端均在位（读数 iOS `:4995`、Android `:4334`）；`convexImage` 两端同式（iOS `:230`、Android `:467`：v=uf/(u−f)，m=v/u），默认 f=10、u=30 时 v=15 cm、m=0.50，倒立缩小实像（见 §2）。
- 摩擦力（`phys-friction`）：`track3d`/`friction` 分支两端均在位（builder iOS `:2605`、Android `:2175`；读数 iOS `:4814`、Android `:4037`）；`friction` 两端同式（iOS `:165`、Android `:428`：f=μmg，g=9.8），默认 μ=0.4、m=2 时 f=7.84 N，拉力 F=8 N > f，木块滑动（见 §2）。
- 压强（`phys-pressure`）：`vessel3d`/`pressure` 分支两端均在位（builder iOS `:3090`、Android `:2586`；读数 iOS `:4888`、Android `:4161`）；`pressure` 两端同式（iOS `:214`、Android `:456`：p=F/S），默认 F=50、S=0.05 时 p=1000 Pa（见 §2）。
- 等温变化 / 理想气体（`phys-pv`、`phys-ideal-gas`）：`piston3d`/`pv`（默认分支）与 `/ideal` 分支两端均在位（读数 iOS `:4844`、Android `:4083`）；`idealGasP` 两端同式（iOS `:179`、Android `:437`：p=nRT/V，R=8.314），默认 n=1、T=300、V=22.4 L 时 p≈111.3 kPa；默认 p=100、V=2 时 pV=200 kPa·L（见 §2）。
- 正方体截面 / 正四棱锥（`math-solid-cube-section`、`math-solid-pyramid-quad`）：`solid3d` 下两分支两端均在位（builder iOS `:3422`、Android `:2929`；读数 iOS `:4933`、Android `:4231`）；截面边数读数两端同口径（`3 + Int(t·3.99)`，默认 t=0.5 时为 4 边形，t=0→3、t=1→6）；`solidVolume` 的 `pyramid-quad` 分支两端同式（iOS `:261`、Android `:485`：V=a²h/3），默认 a=3、h=4 时 V=12（见 §2）。
- 指数 / 幂函数（`math-func-exp`、`math-func-power`）：`curve3d`/`func` 通用分支两端均在位（builder iOS `:3991`、Android `:3403`；读数 iOS `:5120`、Android `:4496`；`expr` 求值器两端同口径）；默认 y=eˣ，y(0)=1、y(1)=e≈2.718，渐近线 y=0；默认 y=x²，y(1)=1、y(2)=4（见 §2）。
- 抛物线（开口向上）/ 椭圆焦点（`math-conic-parabola-up`、`math-conic-ellipse-focus`）：`curve3d` 下两分支两端均在位（builder iOS `:4053`、`:4005`、Android `:3471`、`:3433`；读数 iOS `:5142`、`:5128`、Android `:4545`、`:4521`）；默认 p=2 时焦点 (0,1)、准线 y=−1，点 (2,1) 到焦点与准线距离均为 2（抛物线定义验证）；默认 a=4、b=3 时 c=√7≈2.65、e≈0.66、焦点 (±2.65, 0)（见 §2）。
- 向量数量积（`math-vector-dot`）：`curve3d`/`vector-dot` 分支两端均在位（builder iOS `:4184`、Android `:3543` 的向量分支组；读数 iOS `:5196`、Android `:4633`）；默认 a=(3,0)、b=(2,2) 时 a·b=6、cosθ≈0.707、θ=45°（见 §2；只用坐标运算与数量积，无叉乘，全库禁词 0 命中见 §5）。
- 正态分布（`math-chart-normal`）：`curve3d`/`chart-normal` 分支两端均在位（builder iOS `:4238`、Android `:3604`；读数 iOS `:5227`、Android `:4683`）；默认 μ=0、σ=1 时曲线关于 x=0 对称，μ±σ 内约 68%，峰值 1/√(2π)≈0.399（见 §2）。
- 氢键几何（`chem-hbond`，本轮重点重算）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；水分子键角由坐标向量点积算得 104.49°（与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`mol3d` 的 shape 字面量（`hbond`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染，不按 shape 分支（与 v9.16/v9.17/v9.18 口径一致）。
- 离子晶格（`chem-mgo`、`chem-nacl`、`chem-cao`、`chem-caco3`、`chem-graphite`）：`latticeInfo` 两端同表核对（iOS `:555`、Android `:533`）——MgO a=421 pm、配位 6、Mg²⁺ 4/O²⁻ 4、ρ=3.58（独立复算 3.59，有效数字内相符）；NaCl a=563 pm、配位 6、Na⁺ 4/Cl⁻ 4、ρ=2.16（独立复算约 2.17，差值来自边长取整，标准值即 2.16）；CaO a=481 pm、配位 6、Ca²⁺ 4/O²⁻ 4、ρ=3.34（独立复算 3.35，有效数字内相符）；CaCO₃ Ca²⁺:CO₃²⁻ = 1:1、CO₃²⁻ 平面三角形、键角 120°、ρ=2.71（方解石标准值）；石墨层间距 335 pm、层内 C—C 142 pm、键角 120°、ρ=2.26；与数据 `note`/`formula` 逐字一致。`lattice3d` builder 分支两端均在位。
- 实验室制氨气 / 制乙烯（`chem-rxn-ammonia-3d`、`chem-rxn-ethylene-3d`）：`reaction3d` 通用分支按 `model.id` 分发（builder iOS `:1229/:1263`、Android `:1086/:1116`；读数 iOS `:5372`、Android `:4890`）；氨气式 2NH₄Cl + Ca(OH)₂ = CaCl₂ + 2NH₃↑ + 2H₂O 配平核对（N 2、H 10、Cl 2、Ca 1、O 2，两边相等），试管口略向下倾斜、向下排空气法收集、湿润红色石蕊试纸变蓝检验三点与课本一致；乙烯式 CH₃CH₂OH = CH₂=CH₂↑ + H₂O（浓硫酸、170 ℃）配平核对（C 2、H 6、O 1，两边相等），140 ℃ 主产物乙醚、170 ℃ 主产物乙烯，温度计水银球浸入液面下、排水法收集与课本一致。
- DNA（`bio-dna`）：每对转 36°（iOS `:4353` 注释“每对转 36°”，`ang = i·π/5`；Android `:3702` 同式）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；5 阶段文案与双螺旋结构一致。
- 光合作用（`bio-photosynthesis`）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→CO₂ 固定→C₃ 还原→产物输出），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质。
- 神经冲动（`bio-nerve`）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号。
- 有丝分裂（`bio-mitosis-3d`）：`mitosisReadouts` 两端同表（iOS `:543`、Android `:524`）——间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位（单形状场景，无 shape 分支，与 `pendulum`/`doubleslit` 同设计）。
- 细胞结构 / 有氧呼吸 / 减数分裂 / 种群增长（`bio-cell-structure`、`bio-respiration`、`bio-meiosis`、`bio-population`）：`bio3d` 下四分支两端均在位（builder iOS `:4456/:4500/:4510/:4595`、Android 同 `buildBio` 分支组；读数 iOS `:5266` 起、Android `:4733` 起）；细胞 = 细胞膜 + 细胞质 + 细胞核，动植物细胞共有与特有结构（叶绿体、液泡、细胞壁）表述无误；有氧呼吸 C₆H₁₂O₆ + 6O₂ = 6CO₂ + 6H₂O + 能量配平核对，三阶段场所（细胞质基质→线粒体基质→线粒体内膜）与第三阶段放能最多无误（ATP 数 38 标注“示意”，见 §7 观察项 5）；减数分裂 `meiosisCounts` 两端同表（iOS `:592`、Android `:566`）——间期 (46, 92)、减一末期 (23, 46)、减二后期 (46, 0)、末期 (23, 0)，2n=46 → 复制后 92 条染色单体 → n=23，复制一次、分裂两次；种群 J 形 Nₜ=N₀λᵗ、S 形趋近 K 值、K/2 时增长速率最大无误。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；全库 201 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，16 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-capacitor` 电容器 | C=100 μF、U=6 V | Q=600 μC、E=1.8 mJ | Q=CU、E=½CU²，两端同式 |
| `phys-series` 串联电路 | U=6、R₁=5、R₂=10 | I=0.40 A、U₁=2 V、U₂=4 V | I=U/(R₁+R₂)，两端同式 |
| `phys-parallel` 并联电路 | U=6、R₁=5、R₂=10 | I₁=1.20 A、I₂=0.60 A、I=1.80 A | I₁=U/R₁、I₂=U/R₂，两端同式 |
| `phys-lens` 凸透镜成像 | f=10、u=30 | v=15 cm、m=0.50（倒立缩小实像） | v=uf/(u−f)、m=v/u，两端同式 |
| `phys-friction` 摩擦力 | μ=0.4、m=2（g=9.8） | f=7.84 N；F=8 N > f，滑动 | f=μmg，两端同式 |
| `phys-pressure` 压强 | F=50、S=0.05 | p=1000 Pa | p=F/S，两端同式 |
| `phys-pv` 等温变化 | p=100、V=2 | pV=200 kPa·L | pV=常量，两端同式 |
| `phys-ideal-gas` 理想气体 | n=1、T=300、V=22.4 L | p≈111.3 kPa | p=nRT/V（R=8.314），两端同式 |
| `math-solid-cube-section` 正方体截面 | a=3、t=0.5 | 4 边形（t=0→3、t=1→6） | 边数 = 3 + Int(t·3.99)，两端同口径 |
| `math-solid-pyramid-quad` 正四棱锥 | a=3、h=4 | V=12 | V=a²h/3，两端同式 |
| `math-func-exp` 指数函数 | a=1、b=1、c=0 | y=eˣ，y(0)=1、y(1)≈2.718，渐近线 y=0 | y=a·exp(bx)+c，两端求值器同口径 |
| `math-func-power` 幂函数 | a=1、b=2、c=0 | y=x²，y(1)=1、y(2)=4 | y=a·x^b+c，两端求值器同口径 |
| `math-conic-parabola-up` 抛物线（向上） | p=2 | 焦点 (0,1)、准线 y=−1；点 (2,1) 到焦点与准线距离均为 2 | x²=2py，两端同式 |
| `math-conic-ellipse-focus` 椭圆焦点 | a=4、b=3 | c=√7≈2.65、e≈0.66、焦点 (±2.65, 0) | c=√(a²−b²)，两端同式 |
| `math-vector-dot` 向量数量积 | a=(3,0)、b=(2,2) | a·b=6、cosθ≈0.707、θ=45° | a·b=x₁x₂+y₁y₂，两端同式 |
| `math-chart-normal` 正态分布 | μ=0、σ=1 | 关于 x=0 对称，μ±σ 内约 68%，峰值 ≈0.399 | X~N(μ,σ²)，两端同式 |

化学/生物公式复算见 §1（氢键 104.49°、MgO ρ≈3.59、NaCl ρ≈2.17、CaO ρ≈3.35、氨气/乙烯/光合/呼吸配平、减数分裂各期染色体数、有丝分裂各期染色体数）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行除外，行号 1031/1220/1310/1674/1921/2086/2397/2453/2546/2728/2830/2986/3087/3137/3188/3231/3290/3349/3533/3617/3741/3879/3948/3978/4324）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处（iOS `:954`、`:1412` 的 `coords` 节点）= 27/27；Android `axesDraws(` 调用点 25 处（行号 994/1080/1140/1443/1621/1758/2051/2094/2153/2260/2367/2491/2577/2629/2665/2701/2751/2802/3002/3157/3247/3330/3370/3397/3674）+ 同两处手工 `coords`（`:938` 起的 field3d 坐标线、`:1219` 起的 groove3d 坐标线）= 27/27。与 v9.18 的行号清单完全一致，未变。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5101` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支（`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。本轮抽查的 `cao`/`caco3` 均在子分支内（`Ca²⁺、O²⁻` / `Ca²⁺、CO₃²⁻`）。
- `True3DReadout`（`True3DView.kt:5148` 起）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4342`、Android `True3DView.kt:3691` 均为 `case "dna", "dna-replication"`；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。本轮样本中 `cell`（iOS `:4456`）、`respiration`（iOS `:4500`）、`meiosis`（iOS `:4510`）、`population`（iOS `:4595`）四组均在抽查覆盖内。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3674`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

### 读数接线抽查（本轮新增核对）

- 读数函数全区间机械比对：iOS `True3DReadoutView`（`True3DViews.swift:4700` 起）、Android `true3DReadouts`（`True3DView.kt:3936` 起）各自覆盖全部 27 个真 3D 场景字符串，0 缺失、两端清单完全一致（v9.18 的“27/27”结论复核成立）。
- 抽查 32 个模型的 scene/shape 接线：32 个场景字符串两端均在位；builder 函数区间逐项核对（`buildCircuit/buildLens/buildTrack/buildVessel/buildPiston/buildSolid/buildCurve/buildBio/buildLattice/buildMol/buildReaction`），抽查 shape 字面量除 2 处设计如此的 0 命中外（`hbond` 的 `mol3d` 通用渲染，见 §1 与 §7；`chem-rxn-ammonia-3d`/`chem-rxn-ethylene-3d` 无 shape、按 `model.id` 分发，见 §1）全部两端在位。`conic-parabola-up`/`conic-ellipse-focus` 两端均以完整 shape 字符串分支（iOS `:4053`、`:4005`；Android `:3471`、`:3433`）。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v919_audit.py`、`/tmp/v919_audit2.py`，只读；与 v9.18 脚本同口径，仅换 worktree 路径与修正参数键名 `k`）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.18 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 分布：183 个 4 条、16 个 6 条（地理）、1 个 5 条、1 个 7 条（圆槽），均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.18 口径一致）。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：v9.18 口径采样范围内，14 个在全部采样点求值通过；5 个在部分采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.18 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4504`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.18 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
  - 补充说明（非新问题）：把采样范围放宽到 x∈[−5, 5] 时另有 5 个模型在 |x|≥3–4 处求值“失败”，全部是函数值本身超出 Android 采样上限 |y|<50 所致（`math-func-exp` 在 x=5 时 y≈148、`math-func-cubic`/`math-func-odd`/`math-func-quartic`/`math-func-exp-linear` 同理），数学上无误，属采样 cap，不是数据错误。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **494 行，全部已分类，live 残留 0**。与 v9.18 的 461 行差额 **+33 行，逐项可解释，无任何新增 live 残留**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 306 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916/V917/V918-REVIEW.md`（24/21/17/16/15/16/16）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 75 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 57 | 模拟卷 `index.json` 三镜像各 7 行（批次说明与版本日志中的“语文零新增”删除声明）+ 12 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 6 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 版本日志（历史） | 18 | `shared-data/mock-papers/README.md`：v9.5–v9.18 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖与测试 | 16 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV915Test.kt`、`PhotoSolveProtocolV916Test.kt` 各 1 行，`PhotoSolveProtocolV917Test.kt` 2 行、`PhotoSolveProtocolV918Test.kt` 3 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916/V917/V918Test.kt` 各 1 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md` 各 1 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |

差额 +33 行的构成（逐项核对）：`V918-REVIEW.md` 自身 +16 行（该报告写于 v9.18 测量之后，故未计入 461 行）+ 模拟卷数据 +12 行（`index.json` 每镜像 +1 行 v9.18 Lane C 日志、新增 3 套模拟卷数据文件每镜像 +1 行“语文零新增”声明；3×3 + 3×1×3 = 12）+ 模拟卷 README 版本日志 +2 行（v9.18 Lane A/Lane C 条目）+ `PhotoSolveProtocolV918Test.kt` +3 行（文件头注释 1 行与 `default_503ChineseServerMessageKept`、`classify_mixedChineseEnglishTimeoutMessageIsTimeout` 测试名 2 行）。合计 16+12+2+3 = 33，与 461 → 494 一致。

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 9 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V917/V918/V914-NO-CHINESE 各 1 行；v9.18 时为 8 行，本轮 +1 行即 `V918-REVIEW.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` 仅复核报告文件命中，live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 0 个数据文件（命中仅为 `V97/V99-NO-CHINESE-REVIEW.md` 与 `shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md` 三份复核报告文件本身，无语文数据文件） |

补充：`shared-data/papers-index.json` 495 条（paper 274 + answer 221），分科物理 291、化学 51、数学 46、地理 39、生物 39、英语 29，**语文科目条目 0**；其中 mock 条目 53 条（`examType: mock`），与模拟卷 `index.json` 的 `totals.searchIndexEntries: 53` 一致（v9.18 时 492 条 / mock 50 条，+3 条即 v9.18 Lane C 新增的 3 套模拟卷 paper 条目，answer 条目 221 未变）。`shared-data/papers-structured/index.json` 已结构化 107 套 / 2366 题，语文 0；`shared-data/mock-papers/index.json` 47 套，分科数学 9、物理 7、地理 8、生物 11、英语 4、化学 8，语文 0。Swift 源码中 `语文` 0 命中；Kotlin 命中 13 行均为上表 #6 的 OCR 依赖与测试注释/断言，无语文科目逻辑。

向量禁词复核（v9.18 遗留核销，见 §6）：全库数据 JSON（三镜像 `demo-packs`/`papers-structured`/`mock-papers`）与代码中 `叉乘`/`叉积`/`混合积`/`行列式` 0 命中；剩余 8 行命中全部位于历史复核报告与 `mock-papers/README.md` 的记述性文字中（提及禁词本身），非数据内容。`demo-true3d-batch6.json` 的两处“不用叉乘”steps 文案亦已不在（v9.18 fix lane 已改写）。

## 6. PENDING.md 一致性（对账结果：全部一致；本轮未改记账文件）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 107 条 = `index.json` 107 套 = 数据文件 107 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.18 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2366` = `count` 字段求和 2366 = 各数据文件 `questions` 数组长度求和 2366；分科题数：物理 903、数学 377、英语 729、化学 174、地理 91、生物 92（合计 2366） |
| 待结构化 | 226 − 107 = 119；“待结构化”节实为 119 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `papers-structured/index.json` md5 完全一致（`026a5f8fed5dc340aa6ee7c71bde767b`）；三份 `mock-papers/index.json` md5 亦完全一致（`4d39ca4446e608bfe4dd9ee2dc3a9e91`）；三份 `papers-index.json` md5 亦完全一致（`7a8b849479db1a28a64b1a91773b37f7`） |
| 模拟卷 | `mock-papers/index.json`：47 套 / 结构化 702 题（`totals.structuredPapers: 39` = 结构化数据文件 39 个；`perSubject` 分科结构化题数 103+92+96+148+176+87 = 702；距每科 5000 道目标合计差 29298 道）；`totals.searchIndexEntries: 53` 与 `papers-index.json` 的 mock 条目 53 一致 |

计数口径说明（与 v9.18 一致，未变）：直接对全文数 `- ` 行会得到 265——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“待结构化”节共 171 行 = 158 条 bullets（39 行标注“已结构化”的历史留痕 + 119 行未结构化）+ 13 行节内说明文字；39 行历史留痕中有 38 行标题与“已结构化”节逐字一致，另 1 行“2024 北京卷化学”与上节“2024 北京化学”为同一套卷标题异写；119 行未结构化与“已结构化”节 0 重叠。107 + 119 = 226，与目标总数一致。

记账检查：v9.18 Lane B 的 6 套新卷记账均已在位——滚动日志最新一条为 v9.18 Lane B（107 套 / 2366 题 / 剩余 119 套），“已结构化”节含 2024 新课标卷物理/生物、河北化学/物理/生物、浙江化学 6 条（各注 75 分钟、题数 13/11/18/15/23/21），节标题已为“107 套 / 2366 题”、“待结构化”节标题已为“119 套”。全文 “243” 出现处全部位于第 3 行历史滚动日志（v9.5/v9.6 当时的 243 套状态及随后 243→227→226 的两次扣减记录），是历史记录而非过期记账，不改。

### 分值求和审计（7 处“超分”全部可解释，与 v9.18 完全相同，非数据错误）

逐文件核对 `questions[].score` 求和 vs `paper.totalScore`：100 套一致；7 套求和高于总分，超额恰等于该卷选考（二选一）题的分值，且相关题目均已打 `elective: true` 标记，`answerNote` 均已明示二选一：

| 文件 | 求和 | 总分 | 超额 = 选考题分值 |
|---|---|---|---|
| `2022-jia-science-math.json` | 160 | 150 | 10（Q22/Q23 选做题二选一，各 10 分） |
| `2022-yi-science-math.json` | 160 | 150 | 10（同上） |
| `2023-jia-math-wen.json` | 160 | 150 | 10（同上） |
| `2023-jia-physics.json` | 125 | 110 | 15（Q13/Q14 选修 3-3/3-4 二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-biology.json` | 105 | 90 | 15（Q11/Q12 选考二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-chemistry.json` | 115 | 100 | 15（Q11/Q12 选修 3/选修 5 二选一，各 15 分） |
| `2024-jia-geography.json` | 110 | 100 | 10（Q14/Q15 选考二选一，各 10 分） |

v9.18 新增的 6 套（新课标卷物理/生物、河北化学/物理/生物、浙江化学）分值求和均与总分完全一致（13/11/18/15/23/21 题）。

### v9.18 遗留核销（本基线内已解决，不属本线）

- `shared-data/mock-papers/2025-haidian-math.json` 第 313 行禁词备注：已改写，全库数据 JSON 禁词 0 命中（见 §5）；v9.18 Lane A 同批修掉的 2026 新高考 II 卷数学法向量（n=(2,−√3,−√2)）与河北物理文件重写亦已在基线内。
- 武汉四区高一生物第 2 题：已入库。数据文件 `2026-wuhan4-bio-g1.json` 现为 12 题（题号 1、2、6、7、12、13、16、17、19、20、21、22），第 2 题官方答案 D 与题干推导一致（F₁ 为 AaTtdd，F₂ 可筛选出 aaT_ 个体），`answerNote` 已书面记录入库依据与未入库 10 题均为图依赖题。
- `papers-index.json` 中 2024 山东四科 paper 与 answer 共 8 条现均为 `duration: 90`，已逐条核对（物理/化学/生物/地理各 2 条）。

### 观察项 1（记账滞后 1 题，非数据错误，本线不改记账文件）

模拟卷结构化题数：`mock-papers/index.json` 的 `totals.structuredQuestions` = 702 = 各数据文件 `questions` 求和 702 = `perSubject` 分科求和 702（生物 148），三镜像一致；但 `index.json` 的 `batch` 版本日志尾段与 `mock-papers/README.md` 的 v9.18 Lane C 日志行仍写“累计 47 套、结构化 39 套 701 题（生物 147）”。差额 1 题即上条武汉生物第 2 题——fix lane 在 Lane C 日志写成之后才入库，未回补一行日志。数据本身三路一致，只待 fix lane 在 README 与 `index.json` 的 `batch` 日志中补一句“v9.18 fix：武汉四区高一生物第 2 题入库，结构化 701→702 题（生物 147→148）”；本线按任务“只写复核报告文件”不改记账文件。

## 7. 新增返工清单

**0 项。** 抽查 32/32 通过；程序化审计 0 真问题；O1–O3 回归全部通过；语文 live 残留 0；PENDING 对账一致（本轮未改记账文件，见 §6）。

观察项（非返工，不立项）：

1. `chem-hbond` 的 shape 字面量在代码中 0 命中：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（v9.16 已说明），非缺失；`chem-galvanic-ext` 同理（`electro3d` 的 `t` 驱动三电池共用分支）。
2. `phys-pendulum` / `phys-doubleslit` / `bio-mitosis-3d` 的 shape 字面量在代码中 0 命中：三者均为单形状场景，builder 不按 shape 分支（iOS `:932/:3228/:1307`、Android `:920/:2698/:1137`），是场景本身即该模型的设计，不是缺失。
3. `phys-efield` 本身无 shape，走 `buildEfield` 默认点电荷分支；姊妹模型 `phys-efield-lines` 两端均有分支。Android 读数区 `efield3d` 两分支的 `r` 缺省值写 1.0（iOS 写 0.5），但两模型数据均声明 `r` 默认 0.5，缺省值实际走不到，无 live 影响；是否统一由 fix lane 定夺（v9.18 观察项 3，未变）。
4. 绝热过程读数次行符号约定两端不同：iOS “ΔU = W”（W 为外界对气体做的功，高中物理 ΔU=Q+W 口径，与数据 steps 的“绝热时 ΔU=W”一致），Android “ΔU = −W（内能减少、温度降低）”（W 为气体对外做的功，ΔU=Q−W 口径）。两种约定下物理结论相同（膨胀时内能减少），主读数 p₂=37.9 kPa 两端同式；建议 fix lane 统一为高中物理口径，本线不立项（v9.18 观察项 4，未变）。
5. 有氧呼吸 ATP 数：`bio-respiration` steps 第 ④ 条写“38 ATP，示意”。38 为旧教材口径，现行教材多取 32；数据已注“示意”，且三阶段场所与放能排序无误。是否改为 32 或补一句口径说明，由 fix lane 定夺，本线不立项。
6. O2 的 10 个场景字母行内容为“无”（见 §3 O2），开关仍有可见变化；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已说明）。
7. `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外），真机上若显杂乱可再议。
8. 5 个 `func` 表达式的定义域/渐近线采样点由两端求值器按设计跳过（见 §4），非数据错误；另 5 个在 x∈[−5, 5] 大 |x| 处超出 Android |y|<50 采样上限，属采样 cap，非数据错误。
9. 未编译、未真机验证：O1–O3 的 v9.14 代码改动自合入后未在本线重新编译验证；坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机确认（默认关的坐标系不影响默认视图）。
10. 模拟卷记账滞后 1 题（701→702，见 §6 观察项 1），归 fix lane 补一行日志，不属本线。

## 8. 改动清单

- 新增 `shared-data/demo-packs/V919-REVIEW.md`（本文件）
- 未改：模型代码（`ios/…/True3DViews.swift`、`android/…/True3DView.kt` 等）、全部数据文件（`demo-*.json`、`papers-structured/*.json`、`papers-index.json`、`mock-papers/*`）、记账文件（`PENDING.md`、`mock-papers/README.md`、`mock-papers/index.json` 的 `batch` 日志）、`app/`（v8.3）、18 道三电荷题相关文件、地理 2D 模型
