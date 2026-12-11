# StudyBot v9.20 Lane E：真 3D 抽查复核 + 语文零残留 + PENDING 一致性报告

- 基线：`origin/main = 2cc9540`（v9.19 final）。分支 `v920-review`；worktree `app-native-v920-review`
- 范围：只读复核 + 报告文件 + PENDING.md 一行过期注记修正（见 §6）；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 530 行命中逐项分类，与 v9.19 的 494 行差额 +36 行全部可解释）；PENDING 对账全部一致（114 = 114 = 114，2492 题，114 + 112 = 226），**本轮修正记账过期注记 1 行**（PENDING.md L131，见 §6）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格（`chem-mgo`、`chem-graphite`、`chem-nacl`）、DNA（`bio-dna`）、光合作用（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。其余样本与 v9.17、v9.18、v9.19 样本零重叠，**除生物第 8 个外**（见下段说明）：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-current`、`phys-uniformly-acc`、`phys-carnot`、`phys-thermo1`、`phys-sound`、`phys-total-reflection`、`phys-reflection`、`phys-standing-wave` | 通过 |
| 数学 | `math-solid-cuboid`、`math-solid-prism-tri`、`math-func-tan-shift`、`math-conic-parabola-right`、`math-vector-proj`、`math-vector-decomp`、`math-chart-arith-sum`、`math-chart-scatter` | 通过 |
| 化学 | `chem-hbond`、`chem-mgo`、`chem-graphite`、`chem-nacl`、`chem-fe2o3`、`chem-rxn-iron-3d`、`chem-neutralization`、`chem-protein` | 通过 |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-evolution`、`bio-energy-flow`、`bio-dna-replication`、`bio-mendel` | 通过 |

生物第 8 个说明：生物全库仅 19 个模型，必查 4 项 + v9.17–v9.19 已抽 12 个不重复项 = 16 个，仅剩 3 个未抽（`bio-evolution`、`bio-energy-flow`、`bio-dna-replication`，本轮已全部抽中）。第 8 个只能复抽，故取距今最久的 v9.17 样本 `bio-mendel`，并在此明示为本轮唯一复抽项；其余 31 个与 v9.17、v9.18、v9.19 样本零重叠。

逐项核对点（抽查项均在代码与数据中核实）：

- 电流（`phys-current`）：`circuit3d`/`current` 分支两端均在位（builder iOS `True3DViews.swift:1863`、Android `True3DView.kt:1584`；读数 iOS `:4977`、Android `:4314`）；读数两端同式 I=U/R，默认 U=6、R=10 时 I=0.60 A（见 §2）。
- 匀变速直线运动（`phys-uniformly-acc`）：`track3d`/`uacc` 分支两端均在位（builder iOS `:2578`、Android `:2162`；读数 iOS `:4810`、Android `:4030`）；`uacc` 纯函数两端同式（iOS `:161`、Android `:426`：v=v₀+at、x=v₀t+½at²），默认 v₀=2、a=2、progress=0.5（t=2 s，iOS `DemoViews.swift:113`、Android `:739` 均为 0.5）时 v=6 m/s、x=8 m，且 v²−v₀²=2ax（32=32）自洽（见 §2）。
- 卡诺循环（`phys-carnot`）：`piston3d`/`carnot` 分支两端均在位（builder iOS `:2761`、Android `:2305`；读数 iOS `:4840`、Android `:4076`）；`carnotEta` 两端同式（iOS `:177`、Android `:436`：η=1−T_C/T_H），默认 T_H=600、T_C=300 时 η=0.50（见 §2）。
- 热力学第一定律（`phys-thermo1`）：`piston3d`/`thermo1` 分支两端均在位（builder iOS `:2792`、Android `:2333`；读数 iOS `:4847`、Android `:4090`）；两端均为 ΔU=Q−W 口径（W 为气体对外做的功），默认 Q=200、W=120 时 ΔU=80 J（见 §2）。与高中物理口径 ΔU=Q+W 的统一仍待 v920-fix lane（见 §7 观察项 5）。
- 声波（`phys-sound`）：`wave3d` 默认分支两端均在位（builder iOS `:2946` `default: // sound`、Android `:2473` `else -> { // sound`；读数 iOS `:4870` 默认分支、Android `:4134` 默认分支）；`soundLambda` 两端同式（iOS `:183`、Android `:439`：λ=340/f），默认 f=440 时 λ≈0.773 m（见 §2）。
- 全反射 / 平面镜反射（`phys-total-reflection`、`phys-reflection`）：`lens3d` 下两分支两端均在位（builder iOS `:2225`、`:2193`、Android `:1884`、`:1863`；读数 iOS `:5002`、`:4999`、Android `:4345`、`:4341`）；`refraction` 两端同式（iOS `:141`、Android `:405`：临界角 C=arcsin(1/n)），默认 n=1.5 时 C≈41.81°，θ=50° ≥ C 发生全反射；反射角 = 入射角 = 45°（见 §2）。
- 驻波（`phys-standing-wave`）：`wave3d`/`standing` 分支两端均在位（builder iOS `:2835`、Android `:2370`；读数 iOS `:4856`、Android `:4105`）；`standingWave` 两端同式（iOS `:185`、Android `:441`：λ=2L/n、f=nv/(2L)，v 默认 100 m/s 示意），默认 L=1、n=2 时 λ=1 m、f=100 Hz，波节数 n+1=3（见 §2）。
- 长方体 / 正三棱柱（`math-solid-cuboid`、`math-solid-prism-tri`）：`solid3d` 下两分支两端均在位（builder iOS `:3437`、`:3440`、Android `:2816`、`:2886`；读数 iOS `:4911` 起（`solid3d` 分支组，`prism-tri` 在 `:4945`）、Android `:4198` 起（`prism-tri` 在 `:4250`））；`solidVolume` 两分支两端同式（iOS `:270`、`:271`、Android `:493`、`:494`：V=abc、V=√3/4·a²h），默认 a=3、b=3、h=2 时 V=18；a=3、h=4 时 V=9√3≈15.59（见 §2）。
- 正切函数平移（`math-func-tan-shift`）：`curve3d`/`func` 通用分支两端均在位（builder iOS `:3991`、Android `:3403`；读数 iOS `:5120`、Android `:4496`；`expr` 求值器两端同口径）；默认 y=tan x，y(0)=0、y(π/4)=1，渐近线 x=π/2（见 §2）。
- 抛物线（开口向右）（`math-conic-parabola-right`）：`curve3d` 下该分支两端均在位（builder iOS `:4037`、Android `:3457`；读数 iOS `:5138`、Android `:4537`）；默认 p=2 时焦点 (1,0)、准线 x=−1，点 (2, 2√2) 到焦点与准线距离均为 3（抛物线定义验证，见 §2）。
- 向量的投影 / 平面向量分解（`math-vector-proj`、`math-vector-decomp`）：`curve3d` 向量分支组两端均在位（builder iOS `:4176`、`:4192`、Android `:3562`、`:3569`；读数 iOS `:5191`、`:5207`、Android `:4625`、`:4650`）；数据默认 a=(2,1)、b=(3,0) 时 a·b=6、投影数量=2、cosθ≈0.894、θ≈26.57°，分解 a=2e₁+1e₂（见 §2）。注意：读数函数兜底默认值 bx=1、by=2 与数据默认 bx=3、by=0 不一致（两端一致，live 值取自数据，无 live 影响；见 §7 观察项 7）。
- 等差数列前 n 项和 / 散点图（`math-chart-arith-sum`、`math-chart-scatter`）：`curve3d` 下两分支两端均在位（builder iOS `:4213`、`:4299`、Android `:3584`、`:3653`；读数 iOS `:5218`、`:5257`、Android `:4668`、`:4723`）；`arithSum` 两端同式（iOS `:588`、Android `:564`：Sₙ=n(2a₁+(n−1)d)/2），数据默认 a₁=1、d=1、n=5 时 S₅=15（见 §2）；散点图默认 r=0.8 为正相关。注意：读数函数兜底默认值 d=2 与数据默认 d=1 不一致（两端一致，live 值取自数据；见 §7 观察项 7）。
- 氢键几何（`chem-hbond`，必查返工项）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；水分子键角由坐标向量点积算得 104.49°（与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`mol3d` 的 shape 字面量（`hbond`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染，不按 shape 分支（与 v9.16/v9.17/v9.18/v9.19 口径一致）。
- 离子晶格（`chem-mgo`、`chem-nacl`、`chem-graphite`，必查返工项；`chem-fe2o3` 本轮新抽）：`latticeInfo` 两端同表核对（iOS `:555`、Android `:533`）——MgO a=421 pm、配位 6、Mg²⁺ 4/O²⁻ 4、ρ=3.58（独立复算 3.59，有效数字内相符）；NaCl a=563 pm、配位 6、Na⁺ 4/Cl⁻ 4、ρ=2.16（独立复算约 2.17，差值来自边长取整，标准值即 2.16）；石墨层间距 335 pm、层内 C—C 142 pm、键角 120°、ρ=2.26；Fe₂O₃ 六方晶胞 a=503 pm、c=1375 pm、Fe³⁺:O²⁻ = 2:3、Fe³⁺ 配位 6、O²⁻ 配位 4、ρ=5.26（独立复算约 5.28，Z=6 六方晶胞，有效数字内相符）；与数据 `note`/`formula` 逐字一致。`lattice3d` builder 分支两端均在位；Android `true3DLetterLines` 的 `fe2o3` 子分支在位（`Fe³⁺、O²⁻`，`:5131`）。
- 高炉炼铁（`chem-rxn-iron-3d`）：`reaction3d` 通用分支按 `model.id` 分发（builder iOS `:1228/:1259`、Android `:1085/:1112`；读数 iOS `:5367`、Android `:4882`）；方程式 Fe₂O₃ + 3CO =高温= 2Fe + 3CO₂ 配平核对（Fe 2、O 6、C 3，两边相等）；焦炭燃烧 C + O₂ = CO₂、CO₂ + C = 2CO 两步与课本一致；铁水沉底、炉渣浮面分层与 steps 一致。
- 中和反应（`chem-neutralization`）：`beaker3d`/`neutralization` 分支两端均在位（builder iOS `:3793`、Android `:3281`；读数 iOS `:5057`、Android `:4418`；离子文案 iOS `:3862` `H⁺ + OH⁻ → H₂O`）；方程式 HCl + NaOH = NaCl + H₂O 配平核对；酚酞遇碱变红、滴定终点“最后一滴恰变浅红、30 s 不褪色”与课本一致；终点进程 `endProg = min(0.95, max(0.2, 0.95·0.5/max(c, 0.05)))` 两端同式（iOS `:3749`、Android `:3253`）。
- 蛋白质结构（`chem-protein`，`bio3d` 场景）：`bio3d`/`protein` 分支两端均在位（builder iOS `:4635`、Android `:3905`；读数 iOS `:5341`、Android `:4848`）；一/二/三级结构定义与 `note` 一致（肽键 —CO—NH—、α-螺旋/β-折叠靠氢键、三级靠疏水作用/氢键/盐桥），“变性破坏空间结构、不破坏肽键”表述无误。
- DNA（`bio-dna`，必查返工项）：每对转 36°（iOS `:4353` 注释“每对转 36°”，`ang = i·π/5`；Android `:3702` 同式）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；`bio3d`/`dna` 分支两端均在位（builder iOS `:4342`、Android `:3691`；读数 iOS `:5270`、Android `:4734`）。
- 光合作用（`bio-photosynthesis`，必查返工项）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→CO₂ 固定→C₃ 还原→产物输出），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质；`bio3d`/`photosynthesis` 分支两端均在位（builder iOS `:4474`、Android `:3768`；读数 iOS `:5309`、Android `:4797`）。
- 神经冲动（`bio-nerve`，必查返工项）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号；`bio3d`/`nerve` 分支两端均在位（builder iOS `:4548`、Android `:3827`；读数 iOS `:5305`、Android `:4788`）。
- 有丝分裂（`bio-mitosis-3d`，必查返工项）：`mitosisReadouts` 两端同表（iOS `:543`、Android `:524`）——间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位（iOS `:917`、Android `:905`；读数 iOS `:4786`、Android `:4000`），单形状场景，无 shape 分支（与 `pendulum`/`doubleslit` 同设计）。
- 生物进化 / 能量流动 / DNA 复制 / 孟德尔（`bio-evolution`、`bio-energy-flow`、`bio-dna-replication`、`bio-mendel`）：`bio3d` 下四分支两端均在位（builder iOS `:4445`、`:4584`、`:4342`（dna 组合组）、`:4436`、Android `:3751`、`:3866`、`:3691`、`:3743`；读数 iOS `:5335`、`:5293`、`:5273`、`:5290`、Android `:4839`、`:4769`、`:4738`、`:4765`）；进化读数频率公式两端同式（0.5/(1+exp(−s(t−5)))+0.1，默认 t=5、s=0.5 时 ≈0.35，示意曲线）；能量流动 100 → 10–20 → 1–4、传递效率 10%–20% 无误；DNA 复制半保留（一条旧链 + 一条新链）、边解旋边复制无误；孟德尔 F₂ 高 : 矮 = 3:1、基因型 DD:Dd:dd = 1:2:1 无误。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；全库 201 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，16 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-current` 电流 | U=6、R=10 | I=0.60 A | I=U/R，两端同式 |
| `phys-uniformly-acc` 匀变速 | v₀=2、a=2、t=2 s（progress 0.5×4） | v=6 m/s、x=8 m；v²−v₀²=2ax（32=32） | v=v₀+at、x=v₀t+½at²，两端同式 |
| `phys-carnot` 卡诺循环 | T_H=600、T_C=300 | η=0.50 | η=1−T_C/T_H，两端同式 |
| `phys-thermo1` 热力学第一定律 | Q=200、W=120 | ΔU=80 J | ΔU=Q−W（W 为对外做功），两端同式 |
| `phys-sound` 声波 | f=440 | λ≈0.773 m | λ=340/f，两端同式 |
| `phys-total-reflection` 全反射 | n=1.5、θ=50° | C≈41.81°，θ ≥ C，全反射 | C=arcsin(1/n)，两端同式 |
| `phys-reflection` 平面镜反射 | θ=45° | 反射角 = 45° | θ_r=θ_i，两端同式 |
| `phys-standing-wave` 驻波 | L=1、n=2 | λ=1 m、f=100 Hz（v=100 m/s 示意） | λ=2L/n、f=nv/(2L)，两端同式 |
| `math-solid-cuboid` 长方体 | a=3、b=3、h=2 | V=18 | V=abh，两端同式 |
| `math-solid-prism-tri` 正三棱柱 | a=3、h=4 | V=9√3≈15.59 | V=√3/4·a²h，两端同式 |
| `math-func-tan-shift` 正切平移 | a=1、b=1、c=0 | y=tan x，y(0)=0、y(π/4)=1，渐近线 x=π/2 | y=a·tan(bx)+c，两端求值器同口径 |
| `math-conic-parabola-right` 抛物线（向右） | p=2 | 焦点 (1,0)、准线 x=−1；点 (2,2√2) 到焦点与准线距离均为 3 | y²=2px，两端同式 |
| `math-vector-proj` 向量投影 | a=(2,1)、b=(3,0) | a·b=6、投影数量=2、cosθ≈0.894、θ≈26.57° | 投影=(a·b)/\|b\|，两端同式（数据默认值口径） |
| `math-vector-decomp` 向量分解 | x=2、y=1 | a=2e₁+1e₂ | a=xe₁+ye₂，两端同式 |
| `math-chart-arith-sum` 等差前 n 项和 | a₁=1、d=1、n=5 | S₅=15 | Sₙ=n(2a₁+(n−1)d)/2，两端同式（数据默认值口径） |
| `math-chart-scatter` 散点图 | r=0.8、n=20 | r>0，正相关 | r∈[−1,1]，两端同式 |

化学/生物公式复算见 §1（氢键 104.49°、MgO ρ≈3.59、NaCl ρ≈2.17、CaO ρ≈3.35、Fe₂O₃ ρ≈5.28、高炉炼铁/中和/光合配平、进化频率 0.35、减数/有丝分裂各期染色体数、孟德尔 3:1/1:2:1）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行除外，行号 1031/1220/1310/1674/1921/2086/2397/2453/2546/2728/2830/2986/3087/3137/3188/3231/3290/3349/3533/3617/3741/3879/3948/3978/4324）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处（iOS `:954`、`:1412` 的 `coords` 节点）= 27/27；Android `axesDraws(` 调用点 25 处（行号 994/1080/1140/1443/1621/1758/2051/2094/2153/2260/2367/2491/2577/2629/2665/2701/2751/2802/3002/3157/3247/3330/3370/3397/3674）+ 同两处手工 `coords`（`:938` 起的 field3d 坐标线、`:1219` 起的 groove3d 坐标线）= 27/27。与 v9.19 的行号清单完全一致，未变。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5101` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支（`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。本轮抽查的 `fe2o3` 在子分支内（`Fe³⁺、O²⁻`）。
- `True3DReadout`（`True3DView.kt:5148` 起）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4342`、Android `True3DView.kt:3691` 均为 `case "dna", "dna-replication"`；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。本轮样本中 `evolution`（iOS `:4445`）、`energy-flow`（iOS `:4584`）、`dna-replication`（iOS `:4342` 组合组）、`mendel`（iOS `:4436`）、`protein`（iOS `:4635`）五组均在抽查覆盖内。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3674`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

### 读数接线抽查（本轮新增核对）

- 读数函数全区间机械比对：iOS `True3DReadoutView`（`True3DViews.swift:4700` 起）、Android `true3DReadouts`（`True3DView.kt:3936` 起）各自覆盖全部 27 个真 3D 场景字符串，0 缺失、两端清单完全一致（v9.19 的“27/27”结论复核成立）。
- 抽查 32 个模型的 scene/shape 接线：32 个场景字符串两端均在位；builder 函数区间逐项核对（`buildCircuit/buildLens/buildTrack/buildVessel/buildPiston/buildSolid/buildCurve/buildBio/buildLattice/buildMol/buildReaction`），抽查 shape 字面量除 3 处设计如此的 0 命中外（`hbond` 的 `mol3d` 通用渲染，见 §1 与 §7；`chem-rxn-iron-3d` 无 shape、按 `model.id` 分发，见 §1；`phys-sound` 为 `wave3d` 默认分支，见 §1）全部两端在位。`conic-parabola-right` 两端均以完整 shape 字符串分支（iOS `:4037`；Android `:3457`）。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v920_audit.py`、`/tmp/v920_audit2.py`，只读；与 v9.19 脚本同口径，仅换 worktree 路径与修正求值器 `exp`/`abs` 映射）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.19 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 分布：183 个 4 条、16 个 6 条（地理）、1 个 5 条、1 个 7 条（圆槽），均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（以正确参数键名 `k` 计：无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。注：v9.19 脚本 `audit.py` 沿用旧键名 `key` 会误报全库“dup param None”，属脚本键名错误，非数据问题；`audit2.py`（键名 `k`）实测 0 问题。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.19 口径一致）。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：采样 x∈[−5, 5]，5 个在部分采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.19 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4504`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.19 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
  - 脚本修正说明：本轮初跑得 9 个“失败”，其中 4 个是求值器脚本缺陷（`exp` 未映射、`abs` 未进 builtins），与 v9.19 脚本同款问题；补映射后回归为 5 个，与 v9.19 结论一致。另：x∈[−5, 5] 大 |x| 处 5 个模型函数值超出 Android |y|<50 采样上限（`math-func-exp` 在 x=5 时 y≈148 等），数学上无误，属采样 cap，不是数据错误（与 v9.19 补充说明一致）。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **530 行，全部已分类，live 残留 0**。与 v9.19 的 494 行差额 **+36 行，逐项可解释，无任何新增 live 残留**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 322 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916/V917/V918/V919-REVIEW.md`（24/21/17/16/15/16/16/16）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 75 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 75 | 模拟卷 `index.json` 三镜像各 8 行（批次说明与版本日志中的“语文零新增”删除声明）+ 17 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 6 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 版本日志（历史） | 19 | `shared-data/mock-papers/README.md`：v9.5–v9.19 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖与测试 | 17 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV915Test.kt`、`PhotoSolveProtocolV916Test.kt`、`PhotoSolveProtocolV919Test.kt` 各 1 行，`PhotoSolveProtocolV917Test.kt` 2 行、`PhotoSolveProtocolV918Test.kt` 3 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916/V917/V918Test.kt` 各 1 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md` 各 1 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |

差额 +36 行的构成（逐项核对）：`V919-REVIEW.md` 自身 +16 行（该报告写于 v9.19 测量之后，故未计入 494 行）+ 模拟卷数据 +18 行（`index.json` 每镜像 +1 行 v9.19 Lane C 日志、新增 5 套模拟卷数据文件每镜像 +1 行“语文零新增”声明；3×1 + 5×3 = 18）+ 模拟卷 README 版本日志 +1 行（v9.19 Lane C 条目，含 701→702 实测注）+ `PhotoSolveProtocolV919Test.kt` +1 行（v9.19 新增测试文件头注释）。合计 16+18+1+1 = 36，与 494 → 530 一致。

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 10 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V917/V918/V919/V914-NO-CHINESE 各 1 行；v9.19 时为 9 行，本轮 +1 行即 `V919-REVIEW.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` 仅复核报告文件命中，live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 0 个数据文件（命中仅为 `V97/V99-NO-CHINESE-REVIEW.md` 与 `shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md` 三份复核报告文件本身，无语文数据文件） |

补充：`shared-data/papers-index.json` 500 条（paper 279 + answer 221），分科物理 291、化学 51、数学 47、地理 41、生物 41、英语 29，**语文科目条目 0**；其中 mock 条目 58 条（`examType: mock`），与模拟卷 `index.json` 的 `totals.searchIndexEntries: 58` 一致（v9.19 时 495 条 / mock 53 条，+5 条即 v9.19 Lane C 新增的 5 套模拟卷 paper 条目，answer 条目 221 未变）。`shared-data/papers-structured/index.json` 已结构化 114 套 / 2492 题，语文 0；`shared-data/mock-papers/index.json` 52 套，分科数学 9、物理 7、地理 8、生物 11、英语 4、化学 8，语文 0。Swift 源码中 `语文` 0 命中；Kotlin 命中均为上表 #6 的 OCR 依赖与测试注释/断言，无语文科目逻辑。

向量禁词复核：全库数据 JSON（三镜像 `demo-packs`/`papers-structured`/`mock-papers`）与代码（Swift/Kotlin）中 `叉乘`/`叉积`/`混合积`/`行列式` 0 命中；剩余命中全部位于历史复核报告与 `mock-papers/README.md` 的记述性文字中（提及禁词本身），非数据内容。

## 6. PENDING.md 一致性（对账结果：全部一致；本轮修正记账过期注记 1 行）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 114 条 = `index.json` 114 套 = 数据文件 114 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.19 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2492` = `count` 字段求和 2492 = 各数据文件 `questions` 数组长度求和 2492；分科题数：物理 933、数学 377、英语 729、化学 211、地理 128、生物 114（合计 2492；较 v9.19 的 903/377/729/174/91/92，增量 +30/0/0/+37/+37/+22 = +126，即 v9.19 Lane B 新增 7 套湖北/湖南） |
| 待结构化 | 226 − 114 = 112；“待结构化”节实为 112 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `papers-structured/index.json` md5 完全一致（`2136ba2675de927aaa5d84512d051b34`）；三份 `mock-papers/index.json` md5 亦完全一致（`49a95fe27bc0e4f19535ef7e3f17a61b`）；三份 `papers-index.json` md5 亦完全一致（`a20b9d2ec68309cf2451740b19e7b163`） |
| 模拟卷 | `mock-papers/index.json`：52 套 / 结构化 771 题（`totals.structuredPapers: 44` = 结构化数据文件 44 个；`perSubject` 分科结构化题数 124+176+92+87+185+107 = 771；距每科 5000 道目标合计差 29229 道）；`totals.searchIndexEntries: 58` 与 `papers-index.json` 的 mock 条目 58 一致 |

计数口径说明（与 v9.19 一致，未变）：直接对全文数 `- ` 行会得到 276——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“已结构化”节 114 行 + “待结构化”节 158 行 = 272 行 bullets；“待结构化”节共 158 行 bullets（46 行标注“已结构化”的历史留痕 + 112 行未结构化）+ 13 行节内说明文字；46 行历史留痕中有 38 行标题与“已结构化”节逐字一致，另 1 行“2024 北京卷化学”与上节“2024 北京化学”为同一套卷标题异写，其余 7 行为 v9.19 Lane B 新增湖北/湖南 7 套（均注“见上节”）；112 行未结构化与“已结构化”节 0 重叠。114 + 112 = 226，与目标总数一致。

记账检查：v9.19 Lane B 的 7 套新卷记账均已在位——滚动日志最新一条为 v9.19 Lane B（114 套 / 2492 题 / 剩余 112 套），“已结构化”节含 2024 湖北化学/地理/物理/生物、湖南化学/地理/物理 7 条（各注 75 分钟、题数 19/18/15/22/18/19/15），节标题已为“114 套 / 2492 题”、“待结构化”节标题已为“112 套”。全文 “243” 出现处全部位于第 3 行历史滚动日志（v9.5/v9.6 当时的 243 套状态及随后 243→227→226 的两次扣减记录），是历史记录而非过期记账，不改。

### 本轮记账修正（1 行，PENDING.md L131）

“待结构化”节内注记（v9.19 fix lane `84727de` 所写）已过期：原文写“39 行标注‘已结构化’，未标注 119 行即未结构化 119 套；107 + 119 = 226”，v9.19 Lane B 入库 7 套后实测已为 46 行标注、112 行未标注。已顺手修正为“注（v9.20 Lane E 记账核对）：本节共 158 行，其中 46 行标注‘已结构化’（含 v9.19 Lane B 新增 7 套湖北/湖南，见上节），未标注 112 行即未结构化 112 套；114 + 112 = 226，与目标总数一致。另：‘2024 北京卷化学’与上节‘2024 北京化学’为同一套卷标题异写；v9.18 新增 6 套（2024 新课标卷物理/生物、河北化学/物理/生物、浙江化学）与 v9.16 2024 山东物理/化学/生物/地理 4 套共 10 套已结构化但本节无对应行。”PENDING.md 仅 `shared-data` 一份，无三镜像副本，改动 1 行。

### 分值求和审计（7 处“超分”全部可解释，与 v9.19 完全相同，非数据错误）

逐文件核对 `questions[].score` 求和 vs `paper.totalScore`：107 套一致；7 套求和高于总分，超额恰等于该卷选考（二选一）题的分值，且相关题目均已打 `elective: true` 标记，`answerNote` 均已明示二选一：

| 文件 | 求和 | 总分 | 超额 = 选考题分值 |
|---|---|---|---|
| `2022-jia-science-math.json` | 160 | 150 | 10（Q22/Q23 选做题二选一，各 10 分） |
| `2022-yi-science-math.json` | 160 | 150 | 10（同上） |
| `2023-jia-math-wen.json` | 160 | 150 | 10（同上） |
| `2023-jia-physics.json` | 125 | 110 | 15（Q13/Q14 选修 3-3/3-4 二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-biology.json` | 105 | 90 | 15（Q11/Q12 选考二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-chemistry.json` | 115 | 100 | 15（Q11/Q12 选修 3/选修 5 二选一，各 15 分） |
| `2024-jia-geography.json` | 110 | 100 | 10（Q14/Q15 选考二选一，各 10 分） |

v9.19 新增的 7 套（湖北化学/地理/物理/生物、湖南化学/地理/物理）分值求和均与总分完全一致（19/18/15/22/18/19/15 题）。

### v9.19 遗留核销（本基线内已解决，不属本线）

- 模拟卷 701→702 记账滞后：已核销。`mock-papers/README.md` v9.18 Lane C 条目现写“累计 47 套、结构化 39 套 702 题（生物 148）”，v9.19 Lane C 条目附注“v9.18 批注所称‘701 题/生物 147 题’与 index.json 实测 totals（702 题/生物 148 题）差 1，以实测为准”；`mock-papers/index.json` 的 `batch` 日志 v9.18 段亦写 702 题，全库 `701` 字面命中仅剩该注记引用的旧数本身。数据三路一致（771 题，见上表）。
- Android efield 读数 `r` 缺省值：已核销（v9.19 fix `84727de`）。两分支现均为 `p("r", 0.5)`（Android `:4367`、`:4374`），与 iOS（`:5021`、`:5025`）、`buildEfield` 场景（Android `:2117`）及数据默认 `r=0.5` 一致；默认 E = 9×10⁹×2×10⁻⁶/0.5²/1000 = 72 kV/m，两端同值。
- 绝热读数符号：已核销（v9.19 fix `84727de`）。Android 绝热次行现为“ΔU = W（内能减少、温度降低）”（`:4073`），与 iOS“ΔU = W”（`:4839`）一致，均为高中物理口径（W 为外界对气体做的功，Q=0）；数据 steps 的“绝热时 ΔU=W”三镜像一致。
- 武汉四区高一生物第 2 题：已入库（v9.19 基线内），数据文件 `2026-wuhan4-bio-g1.json` 现为 12 题，第 2 题官方答案 D 与题干推导一致，`answerNote` 已书面记录入库依据与未入库 10 题均为图依赖题（见 §5 类别 3 的该文件命中行内容）。
- `papers-index.json` 中 2024 山东四科 paper 与 answer 共 8 条均为 `duration: 90`（v9.19 已核销，本轮未复查）。

## 7. 新增返工清单

**0 项。** 抽查 32/32 通过；程序化审计 0 真问题；O1–O3 回归全部通过；语文 live 残留 0；PENDING 对账一致（本轮修正记账过期注记 1 行，见 §6）。

观察项（非返工，不立项）：

1. `chem-hbond` 的 shape 字面量在代码中 0 命中：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（v9.16 已说明），非缺失；`chem-galvanic-ext` 同理（`electro3d` 的 `t` 驱动三电池共用分支）。
2. `phys-pendulum` / `phys-doubleslit` / `bio-mitosis-3d` 的 shape 字面量在代码中 0 命中：三者均为单形状场景，builder 不按 shape 分支（builder 函数 iOS `buildPendulum :3185` / `buildDoubleslit :3228` / `buildMitosis :1307`、Android `:2662` / `:2698` / `:1137`），是场景本身即该模型的设计，不是缺失。
3. `phys-sound` 为 `wave3d` 默认分支（iOS `:2946`、Android `:2473`），无独立 shape 分支，是 `wave3d` 的默认形状设计，不是缺失；`chem-rxn-iron-3d` 无 shape、按 `model.id` 分发（与氨气/乙烯同设计）。
4. 热力学第一定律口径：`phys-thermo1` 两端现均为 ΔU=Q−W（W 为气体对外做的功），与数据 `formula`/`steps` 一致，两端无分歧；与高中物理口径 ΔU=Q+W 的统一（W 改为外界对气体做的功）仍待 v920-fix lane，本线不立项。绝热次行已统一为 ΔU=W（见 §6 核销项）。
5. 有氧呼吸 ATP 数：`bio-respiration` steps 第 ④ 条写“38 ATP，示意”（三镜像 `demo-true3d-batch7.json:379`）。38 为旧教材口径，现行教材多取 32；数据已注“示意”，且三阶段场所与放能排序无误。是否改为 32 或补一句口径说明，由 fix lane 定夺，本线不立项。
6. 读数函数兜底默认值与数据默认值不一致（两处，两端一致，live 值取自数据，无 live 影响；是否对齐由 fix lane 定夺，本线不立项）：① 向量组读数（`vector-proj`/`vector-dot`/`vector-angle`）兜底 bx=1、by=2（iOS `:5191` 起、Android `:4625` 起），数据默认 bx=3、by=0；按数据默认算投影数量=2.00、a·b=6，按兜底算为 1.79、4。② `chart-arith-sum` 读数兜底 d=2（iOS `:5218`、Android `:4668`），数据默认 d=1；按数据默认 S₅=15，按兜底 S₅=25。
7. `standingWave` 波速默认 v=100 m/s（两端同式，Android 读数明示“v = 100 m/s”）：弦振动示意值，不是声速 340 m/s；`soundLambda` 另用 340 m/s，两处各司其职，无矛盾。
8. O2 的 10 个场景字母行内容为“无”（见 §3 O2），开关仍有可见变化；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已说明）。
9. `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外），真机上若显杂乱可再议。
10. 5 个 `func` 表达式的定义域/渐近线采样点由两端求值器按设计跳过（见 §4），非数据错误；另 5 个在 x∈[−5, 5] 大 |x| 处超出 Android |y|<50 采样上限，属采样 cap，非数据错误。
11. 未编译、未真机验证：O1–O3 的 v9.14 代码改动自合入后未在本线重新编译验证；坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机确认（默认关的坐标系不影响默认视图）。
12. 生物抽查复抽说明：全库仅 19 个生物模型，必查 4 项 + v9.17–v9.19 已抽 12 个不重复项之后仅剩 3 个未抽，本轮第 8 个取 v9.17 的 `bio-mendel` 复抽（见 §1）；下一轮若仍按“每科 8 个、与前三轮零重叠”抽，生物将无全新样本可选，需协调人定抽查口径（放宽重叠轮次或缩减生物样本数）。

## 8. 改动清单

- 新增 `shared-data/demo-packs/V920-REVIEW.md`（本文件）
- 修正 `shared-data/papers-structured/PENDING.md` L131 注记 1 行（39/119/107 → 46/112/114，见 §6；仅 `shared-data` 一份，无三镜像副本）
- 未改：模型代码（`ios/…/True3DViews.swift`、`android/…/True3DView.kt` 等）、全部数据文件（`demo-*.json`、`papers-structured/*.json`、`papers-index.json`、`mock-papers/*`）、其他记账文件（`mock-papers/README.md`、`mock-papers/index.json` 的 `batch` 日志）、`app/`（v8.3）、18 道三电荷题相关文件、地理 2D 模型
