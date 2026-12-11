# StudyBot v9.18 Lane E：真 3D 抽查复核 + 语文零残留 + PENDING 一致性报告

- 基线：`origin/main = 6377ba4`（v9.17 merge Lane E）；分支 `v918-review`；worktree `app-native-v918-review`
- 范围：只读复核 + 报告文件 + PENDING 记账修正（3 行）；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 461 行命中逐项分类，与 v9.17 的 430 行差额 +31 行全部可解释）；PENDING 对账全部一致（101 = 101 = 101，2265 题，101 + 125 = 226），**本轮记账修正 3 行**（山东三科条目过期备注，见 §6）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格（`chem-mgo`、`chem-graphite`、`chem-nacl`）、DNA（`bio-dna`）、光合作用（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。其余 24 个与 v9.17 样本零重叠（返工项本身除外），且与 v9.16/v9.15 样本亦无重叠（返工项本身除外）：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-efield`、`phys-doubleslit`、`phys-transformer`、`phys-satellite`、`phys-buoyancy`、`phys-adiabatic`、`phys-power`、`phys-doppler` | 通过 |
| 数学 | `math-solid-sphere`、`math-solid-cylinder`、`math-solid-frustum`、`math-func-cubic`、`math-func-log-shift`、`math-conic-hyperbola-asym`、`math-conic-parabola-focus`、`math-vector-angle` | 通过 |
| 化学 | `chem-hbond`、`chem-mgo`、`chem-graphite`、`chem-nacl`、`chem-kcl`、`chem-rxn-chloralkali-3d`、`chem-rxn-sulfuric-3d`、`chem-h2-burn` | 通过 |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-blood-type`、`bio-genetic-code`、`bio-hormone`、`bio-phototropism` | 通过 |

逐项核对点（抽查项均在代码与数据中核实）：

- 点电荷电场（`phys-efield`）：无 shape，`buildEfield` 默认点电荷分支（iOS `True3DViews.swift:2450`、Android `True3DView.kt:2091`）；`pointE` 两端同式（iOS `:152`、Android `:418`：9.0e9·Q·1e-6/r²/1000，单位 kV/m），默认 Q=2 μC、r=0.5 m 时 E=72 kV/m（独立复算见 §2）。等势面为同心圆、场强沿径向向外的表述两端一致。姊妹模型 `phys-efield-lines`（shape=`efield-lines`）两端均有分支，电场线向外/向内按电荷符号切换。
- 双缝干涉（`phys-doubleslit`）：单形状场景，`buildDoubleslit()` 不按 shape 分支（iOS `:3228`、Android `:2698`；与 `pendulum` 同设计，shape 字面量 0 命中属设计如此）；`doubleslitDx` 两端同式（iOS `:244`、Android `:473`：l·λ·1e-9/(d·1e-3)·1000），默认 l=0.8、λ=600、d=0.25 时 Δx=1.92 mm（见 §2）。读数两端同式（iOS `:4900`、Android `:4182`）。
- 变压器 / 电功率（`phys-transformer`、`phys-power`）：`circuit3d` 下 `transformer`/`power` 分支两端均在位（builder iOS `buildCircuit:1671`、Android `:1440`；读数 iOS `:4967/:4973`、Android `:4293/:4307`）；默认 U₁=110、n₁=200、n₂=400 时 U₂=220 V（升压）；默认 U=12、R=10 时 I=1.20 A、P=14.4 W（见 §2）。
- 卫星（`phys-satellite`）：`orbit3d`/`satellite` 分支两端均在位；`satelliteV` 两端同式（iOS `:208`、Android `:454`：√(3.986e14/((6371+h)·1000))/1000），默认 h=400 km 时 v≈7.67 km/s、T≈92.4 min（见 §2）；第一宇宙速度 7.9、第二宇宙速度 11.2 的对照文案两端一致。
- 浮力（`phys-buoyancy`）：`vessel3d`/`buoyancy` 分支两端均在位；`buoyancy` 两端同式（iOS `:212`、Android `:455`：ρ·V·g·1e-3），默认 ρ=1.0、V=500 时 F浮=4.9 N（见 §2）；阿基米德原理表述两端一致。
- 绝热过程（`phys-adiabatic`）：`piston3d`/`adiabatic` 分支两端均在位；读数主式两端同式（p₂=p₁(V₁/V₂)^γ，γ=1.4），默认 p=100、V=2 膨胀到 2V 时 p₂≈37.9 kPa（见 §2）。次行措辞两端符号约定不同（iOS “ΔU = W” / Android “ΔU = −W”），各自约定下均正确，见 §7 观察项 1。
- 多普勒效应（`phys-doppler`）：`wave3d`/`doppler` 分支两端均在位；`dopplerF` 两端同式（iOS `:193`、Android `:444`：f₀v/(v−v_s)，v=340），默认 f₀=800、v_s=20 时 f′=850 Hz（见 §2）。
- 球 / 圆柱 / 圆台（`math-solid-sphere`、`math-solid-cylinder`、`math-solid-frustum`）：`solid3d` 下三分支两端均在位（`solidVolume` iOS `:261`、Android `:485`，逐分支同式）；默认 r=3 时球 S=V=36π≈113.10；r=2、h=4 时圆柱 S侧=V=16π≈50.27；R=3、r=1、h=3 时圆台 V=13π≈40.84、母线 l=√13≈3.61（见 §2）。
- 三次函数 / 对数平移（`math-func-cubic`、`math-func-log-shift`）：`curve3d`/`func` 通用分支两端均在位（`expr` 求值器两端同口径）；默认 y=x³，零点/拐点 (0,0)，y(1)=1；默认 y=ln x，零点 x=1，y(e)=1，定义域 x>0、渐近线 x=0（见 §2；对数在 x≤0 处无实数值由两端求值器按设计跳过，见 §4）。
- 双曲线渐近线 / 抛物线焦点 / 向量夹角（`math-conic-hyperbola-asym`、`math-conic-parabola-focus`、`math-vector-angle`）：`curve3d` 下三分支两端均在位；默认 a=2、b=1 时渐近线斜率 ±0.5、c=√5≈2.24、e≈1.12；默认 p=2 时焦点 (0,1)、准线 y=−1，点 (2,1) 到焦点与准线距离均为 2（抛物线定义验证）；默认 a=(3,1)、b=(1,3) 时 cosθ=0.6、θ≈53.1°（见 §2；向量法只用数量积与坐标运算，无叉乘）。
- 氢键几何（`chem-hbond`，本轮重点重算）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；水分子键角由坐标向量点积算得 104.49°（与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`mol3d` 的 shape 字面量（`hbond`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染，不按 shape 分支（与 v9.16/v9.17 口径一致）。
- 离子晶格（`chem-mgo`、`chem-graphite`、`chem-nacl`、`chem-kcl`）：`latticeInfo` 两端同表核对（iOS `:555`、Android `:533`）——MgO a=421 pm、配位 6、Mg²⁺ 4/O²⁻ 4、ρ=3.58（独立复算 3.59，有效数字内相符）；NaCl a=563 pm、配位 6、Na⁺ 4/Cl⁻ 4、ρ=2.16（独立复算约 2.17，差值来自边长取整，标准值即 2.16）；KCl a=629 pm、配位 6、K⁺ 4/Cl⁻ 4、ρ=1.98（独立复算 1.99，有效数字内相符）；石墨层间距 335 pm、层内 C—C 142 pm、键角 120°、ρ=2.26；与数据 `note`/`formula` 逐字一致。`lattice3d` builder 分支两端均在位（iOS `buildLattice:3611`、Android `:3142`）。
- 氯碱工业 / 接触法制硫酸（`chem-rxn-chloralkali-3d`、`chem-rxn-sulfuric-3d`）：`reaction3d` 通用分支按 `model.id` 分发（builder iOS `:1217`、Android `:1077`；读数 iOS `:5350`、Android `:4859`）；氯碱式 2NaCl + 2H₂O = 2NaOH + H₂↑ + Cl₂↑ 配平核对（Na 2、Cl 2、H 4、O 2，两边相等），阳极 2Cl⁻ − 2e⁻ = Cl₂↑、阴极 2H⁺ + 2e⁻ = H₂↑（高中常用简写，实质为水电离出的 H⁺ 得电子）；硫酸 2SO₂ + O₂ ⇌ 2SO₃、SO₃ + H₂O = H₂SO₄ 配平均无误，450 ℃ 附近转化率最高（读数 `conv` 两端同式，默认 T=450、c=5 时 conv=1）。
- 氢气燃烧（`chem-h2-burn`）：`beaker3d`/`h2-burn` 分支两端均在位；2H₂ + O₂ = 2H₂O（点燃）配平核对，淡蓝色火焰、验纯、烧杯内壁水雾三点与课本一致。
- DNA（`bio-dna`）：每对转 36°（iOS `:4353` 注释“每对转 36°”，`ang = i·π/5`；Android `:3702` 同式）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；5 阶段文案与双螺旋结构一致。
- 光合作用（`bio-photosynthesis`）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→CO₂ 固定→C₃ 还原→产物输出），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质。
- 神经冲动（`bio-nerve`）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号。
- 有丝分裂（`bio-mitosis-3d`）：`mitosisReadouts` 两端同表（iOS `:543`、Android `:524`）——间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位（单形状场景，无 shape 分支，与 `pendulum`/`doubleslit` 同设计）。
- ABO 血型 / 遗传密码 / 血糖调节 / 向光性（`bio-blood-type`、`bio-genetic-code`、`bio-hormone`、`bio-phototropism`）：`bio3d` 下四分支两端均在位（builder iOS `buildBio:4321`、Android `:3671`；读数 iOS `:5266`、Android `:4733`）；`bloodTypeCross` 两端同式（iOS `:604`、Android `:572`），默认 IAi × ii → A 型 : O 型 = 1:1（独立复算，见 §2）；密码子 AUG=甲硫氨酸（起始）、UUU=苯丙氨酸、GCU=丙氨酸、UAA=终止，64 种密码子、20 种氨基酸；血糖正常 3.9–6.1 mmol/L、胰岛素是唯一降血糖激素、负反馈调节；向光性为生长素背光侧分布多、背光侧生长快（读数 `bend` 两端同式，默认 light=2、t=6 时 ≈30°，示意值）。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；全库 201 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，16 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-efield` 点电荷电场 | Q=2 μC、r=0.5 m | E=72 kV/m | `pointE`：9e9·Q·1e-6/r²/1000，两端同式 |
| `phys-doubleslit` 双缝干涉 | l=0.8、λ=600、d=0.25 | Δx=1.92 mm | `doubleslitDx`：lλ/d，两端同式 |
| `phys-transformer` 变压器 | U₁=110、n₁=200、n₂=400 | U₂=220 V（升压） | U₁/U₂=n₁/n₂，两端同式 |
| `phys-satellite` 卫星 | h=400 km | v≈7.67 km/s、T≈92.4 min | `satelliteV`：√(GM/(R+h))，两端同式 |
| `phys-buoyancy` 浮力 | ρ=1.0、V=500 | F浮=4.9 N | F=ρgV，两端同式 |
| `phys-adiabatic` 绝热过程 | p=100、V=2→4 | p₂≈37.9 kPa | p₂=p₁(V₁/V₂)^γ，γ=1.4，两端同式 |
| `phys-power` 电功率 | U=12、R=10 | I=1.20 A、P=14.4 W | P=U²/R、I=U/R，两端同式 |
| `phys-doppler` 多普勒效应 | f₀=800、v_s=20（v=340） | f′=850 Hz | f′=f₀v/(v−v_s)，两端同式 |
| `math-solid-sphere` 球 | r=3 | S=V=36π≈113.10 | S=4πr²、V=4/3πr³，两端同式 |
| `math-solid-cylinder` 圆柱 | r=2、h=4 | S侧=V=16π≈50.27 | S侧=2πrh、V=πr²h，两端同式 |
| `math-solid-frustum` 圆台 | R=3、r=1、h=3 | V=13π≈40.84、l=√13≈3.61 | V=⅓πh(R²+Rr+r²)、l=√((R−r)²+h²)，两端同式 |
| `math-func-cubic` 三次函数 | a=1、b=0、c=0 | y=x³，零点/拐点 (0,0)，y(1)=1 | y=ax³+bx+c，两端求值器同口径 |
| `math-func-log-shift` 对数平移 | a=1、b=0、c=0 | y=ln x，零点 x=1，y(e)=1，定义域 x>0 | y=a·ln(x−b)+c，两端求值器同口径 |
| `math-conic-hyperbola-asym` 双曲线渐近线 | a=2、b=1 | 斜率 ±0.5、c=√5≈2.24、e≈1.12 | y=±(b/a)x、c=√(a²+b²)，两端同式 |
| `math-conic-parabola-focus` 抛物线焦点 | p=2 | 焦点 (0,1)、准线 y=−1；点 (2,1) 到焦点与准线距离均为 2 | x²=2py，两端同式 |
| `math-vector-angle` 向量夹角 | a=(3,1)、b=(1,3) | cosθ=0.6、θ≈53.1° | cosθ=(a·b)/(\|a\|\|b\|)，两端同式 |

化学/生物公式复算见 §1（氢键 104.49°、MgO ρ≈3.59、NaCl ρ≈2.17、KCl ρ≈1.99、氯碱/硫酸/氢气燃烧配平、血型 1:1、遗传密码四例、血糖 3.9–6.1）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行除外，行号 1031/1220/1310/1674/1921/2086/2397/2453/2546/2728/2830/2986/3087/3137/3188/3231/3290/3349/3533/3617/3741/3879/3948/3978/4324）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处 = 27/27；Android `axesDraws(` 调用点 25 处（行号 994/1080/1140/1443/1621/1758/2051/2094/2153/2260/2367/2491/2577/2629/2665/2701/2751/2802/3002/3157/3247/3330/3370/3397/3674）+ 同两处手工 `coords` = 27/27。与 v9.17 的行号清单完全一致，未变。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5101` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支（`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。
- `True3DReadout`（`True3DView.kt:5148` 起）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4342`、Android `True3DView.kt:3691` 均为 `case "dna", "dna-replication"`；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。本轮样本中 `blood-type`（iOS `:4424`、Android `:3738`）、`genetic-code`（iOS `:4414`、Android `:3731`）、`hormone`（iOS `:4535`、Android `:3817`）、`phototropism`（iOS `:4609`、Android `:3888`）四组均在抽查覆盖内。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3674`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

### 读数接线抽查（本轮新增核对）

- 读数函数全区间机械比对：iOS `True3DReadoutView`（`True3DViews.swift:4700` 起）、Android `true3DReadouts`（`True3DView.kt:3936` 起）各自覆盖全部 27 个真 3D 场景字符串，0 缺失、两端清单完全一致（v9.17 的“27/27”结论复核成立）。
- 抽查 32 个模型的 scene/shape 接线：32 个场景字符串两端均在位；builder 函数区间逐项核对（`buildCircuit/buildOrbit/buildVessel/buildPiston/buildWave/buildSolid/buildCurve/buildBeaker/buildReaction/buildBio/buildLattice/buildEfield`），抽查 shape 字面量除 3 处设计如此的 0 命中外（`doubleslit` 单形状场景、`hbond` 的 `mol3d` 通用渲染，见 §1 与 §7；`phys-efield` 本身无 shape，走默认点电荷分支）全部两端在位。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v918_audit.py`，只读；与 v9.17 脚本同口径，仅换 worktree 路径）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.17 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 分布：183 个 4 条、16 个 6 条（地理）、1 个 5 条、1 个 7 条（圆槽），均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.17 口径一致）。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：默认参数下 14 个在全部采样点求值通过；5 个在部分采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.17 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4504`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.17 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **461 行，全部已分类，live 残留 0**。与 v9.17 的 430 行差额 **+31 行，逐项可解释，无任何新增 live 残留**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 290 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916/V917-REVIEW.md`（24/21/17/16/15/16）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 75 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 45 | 模拟卷 `index.json` 三镜像各 6 行（批次说明与版本日志中的“语文零新增”删除声明）+ 9 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 6 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 版本日志（历史） | 16 | `shared-data/mock-papers/README.md`：v9.5–v9.17 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖与测试 | 13 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV917Test.kt` 各 1 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916/V917Test.kt` 各 1–2 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md` 各 1 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |

差额 +31 行的构成（逐项核对）：`V917-REVIEW.md` 自身 +16 行（该报告写于 v9.17 测量之后，故未计入 430 行）+ v9.17 Lane C 模拟卷 3 套 × 三镜像 +12 行（2026 武汉四区高一生物、2026 佛山一中生物、2025 武汉高一地理：`index.json` 每镜像 +1 行 v9.17 Lane C 日志、数据文件每镜像 +1 行“语文零新增”声明；3×3 + 3×1×3 = 12）+ 模拟卷 README 版本日志 +1 行（v9.17 Lane C 条目）+ `PhotoSolveProtocolV917Test.kt` +2 行（文件头注释与 `classify_chineseTimeoutWordingIsNotTimeout` 测试名）。合计 16+12+1+2 = 31，与 430 → 461 一致。

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 8 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V917/V914-NO-CHINESE 各 1 行；v9.17 时为 7 行，本轮 +1 行即 `V917-REVIEW.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 0 个数据文件（命中仅为 `V97/V99-NO-CHINESE-REVIEW.md` 与 `shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md` 三份复核报告文件本身，无语文数据文件） |

补充：`shared-data/papers-index.json` 492 条（paper 271 + answer 221），分科物理 291、化学 51、数学 46、地理 38、生物 37、英语 29，**语文科目条目 0**；其中 mock 条目 50 条，与模拟卷 `index.json` 的 `totals.searchIndexEntries: 50` 一致（v9.17 时 489 条 / mock 47 条，+3 条即 v9.17 Lane C 新增的 3 套模拟卷 paper 条目，answer 条目 221 未变）。`shared-data/papers-structured/index.json` 已结构化 101 套 / 2265 题，语文 0；`shared-data/mock-papers/index.json` 44 套，分科数学 9、物理 7、地理 7、生物 9、英语 4、化学 8，语文 0。Swift 源码中 `语文` 0 命中；Kotlin 命中 5 行均为上表 #6 的测试注释/断言，无语文科目逻辑。

## 6. PENDING.md 一致性（对账结果：全部一致；本轮记账修正 3 行）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 101 条 = `index.json` 101 套 = 数据文件 101 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.17 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2265` = `count` 字段求和 2265 = 各数据文件 `questions` 数组长度求和 2265；分科题数：物理 875、数学 377、英语 729、化学 135、地理 91、生物 58（合计 2265） |
| 待结构化 | 226 − 101 = 125；“待结构化”节实为 125 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `papers-structured/index.json` md5 完全一致（`3118323a355e14b3b58f7ad63e306cce`）；三份 `mock-papers/index.json` md5 亦完全一致（`6417272177a3550d1cbec4bdf2bb74e9`）；三份 `papers-index.json` md5 亦完全一致（`0dd9f191acc5ac57791b6fcff96b5bf1`） |
| 模拟卷 | `mock-papers/index.json`：44 套 / 结构化 650 题（`totals.structuredPapers: 36` = 结构化数据文件 36 个；`perSubject` 分科结构化题数 103+92+85+107+176+87 = 650；距每科 5000 道目标合计差 29350 道） |

计数口径说明（与 v9.17 一致，未变）：直接对全文数 `- ` 行会得到 265——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“待结构化”节共 164 行 = 39 行标注“已结构化”的历史留痕 + 125 行未结构化；39 行历史留痕中有 38 行标题与“已结构化”节逐字一致，另 1 行“2024 北京卷化学”与上节“2024 北京化学”为同一套卷标题异写；125 行未结构化与“已结构化”节 0 重叠。101 + 125 = 226，与目标总数一致。

记账检查（本轮修正 3 行）：v9.17 Lane B 的 6 套新卷记账均已在位——滚动日志最新一条为 v9.17 Lane B（101 套 / 2265 题 / 剩余 125 套），“已结构化”节含 2024 广东地理/物理/生物、广西地理、新课标卷化学、江苏卷化学 6 条（各注 75 分钟、题数 19/15/21/19/11/17），节标题已为“101 套 / 2265 题”、“待结构化”节标题已为“125 套”。本轮修正的 3 行均为已结构化节内 2024 山东化学/生物/地理三条末尾的过期备注“papers-index 所标 75 分钟有误，实际 90 分钟”→“papers-index 已于 v9.17 Lane A 修正为 90 分钟”（`papers-index.json` 中 2024 山东四科 paper 与 answer 共 8 条现均为 `duration: 90`，已逐条核对；第 3 行滚动日志中 v9.16 Lane B 的同款历史表述是当时的真实记录，不改）。全文 “243” 出现处全部位于第 3 行历史滚动日志（v9.5/v9.6 当时的 243 套状态及随后 243→227→226 的两次扣减记录），是历史记录而非过期记账，不改。

### 分值求和审计（新增多路核对，7 处“超分”全部可解释，非数据错误）

逐文件核对 `questions[].score` 求和 vs `paper.totalScore`：94 套一致；7 套求和高于总分，超额恰等于该卷选考（二选一）题的分值，且相关题目均已打 `elective: true` 标记（v9.17 Lane A 已补标，见下），`answerNote` 均已明示二选一：

| 文件 | 求和 | 总分 | 超额 = 选考题分值 |
|---|---|---|---|
| `2022-jia-science-math.json` | 160 | 150 | 10（Q22/Q23 选做题二选一，各 10 分） |
| `2022-yi-science-math.json` | 160 | 150 | 10（同上） |
| `2023-jia-math-wen.json` | 160 | 150 | 10（同上） |
| `2023-jia-physics.json` | 125 | 110 | 15（Q13/Q14 选修 3-3/3-4 二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-biology.json` | 105 | 90 | 15（Q11/Q12 选考二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-chemistry.json` | 115 | 100 | 15（Q11/Q12 选修 3/选修 5 二选一，各 15 分） |
| `2024-jia-geography.json` | 110 | 100 | 10（Q14/Q15 选考二选一，各 10 分） |

其中 2024 全国甲卷生物/地理两套即 v9.17 遗留所称“分值”项：经核对不是分值错误，是理综/文综抽离卷的选考二选一结构（只计一题分）；本线不改数据，如需在 PENDING 或 `answerNote` 中补一句显式说明，由 fix lane 定夺。v9.17 新增的 6 套（广东地理/物理/生物、广西地理、新课标卷化学、江苏卷化学）分值求和均与总分 100 完全一致（19/15/21/19/11/17 题）。

### v9.17 遗留核销（本基线内已解决，不属本线）

- `papers-index.json` 中 2024 山东化学/生物/地理的 paper 与 answer 条目共 6 条时长标错：已于 v9.17 Lane A（commit `88b1897`）修为 90 分钟，本基线逐条核对 8 条山东 2024 条目（含物理 2 条）均为 90；v9.17 review 报告写于 Lane A 合入前，故仍记为遗留。2024 全国甲卷生物/地理的 `elective` 漏标亦已于同 commit 补标（本轮核对 Q11/Q12 均已打标）。

### v9.18 fix lane 待办项状态（不属本线，记录在案）

- `shared-data/mock-papers/2025-haidian-math.json` 第 313 行：analysis 末尾备注“（注：本题向量法仅用坐标运算与数量积求法向量，未用叉乘，符合高中课本工具范围。）”仍含“叉乘”字样（三镜像同在）。该题解法本身已核对无误（法向量 n=(0,1,1) 由 n·BC=0、n·BF=0 解出；sinθ=|DE·n|/(|DE|·|n|)=1/2，θ=π/6），只待备注改写，由 fix lane 执行。
- 武汉四区高一生物第 2 题：仍未入库。数据文件 `2026-wuhan4-bio-g1.json` 内题号为 1、6、7、12、13、16、17、19、20、21、22（共 11 题），无第 2 题；`answerNote` 已书面记录未入库原因（官方参考答案 D 与题干基因型分析无法自洽，B、C 两项均为错误表述）。复核该题需取 21cnjy 来源页原文，归 fix lane。
- 同类措辞另有两处：`demo-true3d-batch6.json` 两条 steps 文案含“不用叉乘”（“点到直线的距离只用投影法，不用叉乘”“只用点积，不用叉乘”，三镜像同在），是否一并改写由 fix lane 定夺（本线不改数据）。

## 7. 新增返工清单

**0 项。** 抽查 32/32 通过；程序化审计 0 真问题；O1–O3 回归全部通过；语文 live 残留 0；PENDING 对账一致（本轮记账修正 3 行，见 §6）。

观察项（非返工，不立项）：

1. `chem-hbond` / `chem-h2o` 的 shape 字面量在代码中 0 命中：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（v9.16 已说明），非缺失；`chem-galvanic-ext` 同理（`electro3d` 的 `t` 驱动三电池共用分支）。
2. `phys-pendulum` / `phys-doubleslit` / `bio-mitosis-3d` 的 shape 字面量在代码中 0 命中：三者均为单形状场景，builder 不按 shape 分支（iOS `:932/:3228/:1307`、Android `:920/:2698/:1137`），是场景本身即该模型的设计，不是缺失。
3. `phys-efield` 本身无 shape，走 `buildEfield` 默认点电荷分支；姊妹模型 `phys-efield-lines` 两端均有分支。Android 读数区 `efield3d` 两分支的 `r` 缺省值写 1.0（iOS 写 0.5），但两模型数据均声明 `r` 默认 0.5，缺省值实际走不到，无 live 影响；是否统一由 fix lane 定夺。
4. 绝热过程读数次行符号约定两端不同：iOS “ΔU = W”（W 为外界对气体做的功，高中物理 ΔU=Q+W 口径，与数据 steps 的“绝热时 ΔU=W”一致），Android “ΔU = −W（内能减少、温度降低）”（W 为气体对外做的功，ΔU=Q−W 口径）。两种约定下物理结论相同（膨胀时内能减少），主读数 p₂=37.9 kPa 两端同式；建议 fix lane 统一为高中物理口径，本线不立项。
5. O2 的 10 个场景字母行内容为“无”（见 §3 O2），开关仍有可见变化；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已说明）。
6. `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外），真机上若显杂乱可再议。
7. 5 个 `func` 表达式的定义域/渐近线采样点由两端求值器按设计跳过（见 §4），非数据错误。
8. 未编译、未真机验证：O1–O3 的 v9.14 代码改动自合入后未在本线重新编译验证；坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机确认（默认关的坐标系不影响默认视图）。
9. v9.18 fix lane 两项待办仍在（海淀数学禁词备注、武汉生物第 2 题复核，见 §6），归 fix lane，不属本线。

## 8. 改动清单

- 新增 `shared-data/demo-packs/V918-REVIEW.md`（本文件）
- 修正 `shared-data/papers-structured/PENDING.md` 3 行（山东化学/生物/地理条目过期备注，见 §6）
- 未改：模型代码（`ios/…/True3DViews.swift`、`android/…/True3DView.kt` 等）、全部数据文件（`demo-*.json`、`papers-structured/*.json`、`papers-index.json`、`mock-papers/*`）、`app/`（v8.3）、18 道三电荷题相关文件、地理 2D 模型
