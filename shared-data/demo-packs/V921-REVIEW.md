# StudyBot v9.21 Lane E：真 3D 抽查复核 + 语文零残留 + PENDING 一致性报告

- 基线：`origin/main = 466513e`（v9.20 final）。分支 `v921-review`；worktree `app-native-v921-review`
- 范围：只读复核 + 报告文件 + PENDING.md 一行过期注记修正（见 §6）；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 563 行命中逐项分类，与 v9.20 的 530 行差额 +33 行全部可解释）；PENDING 对账全部一致（121 = 121 = 121，2623 题，121 + 105 = 226），**本轮修正记账过期注记 1 行**（PENDING.md L138，见 §6）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格（`chem-mgo`、`chem-graphite`、`chem-nacl`）、DNA（`bio-dna`）、光合作用（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。物理、数学、化学的其余样本与 v9.17、v9.18、v9.19、v9.20 样本零重叠；**生物 8 个全部为复抽**（见下段说明）：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-ohm`、`phys-em-induction`、`phys-bfield`、`phys-lens-concave`、`phys-refraction`、`phys-freefall`、`phys-ac`、`phys-centripetal` | 通过 |
| 数学 | `math-sphere-cuboid-3d`、`math-solid-octa`、`math-solid-pyramid-tri`、`math-func-sincos-sum`、`math-func-sqrt-shift`、`math-conic-parabola-down`、`math-conic-chord`、`math-vector-coord` | 通过 |
| 化学 | `chem-hbond`、`chem-mgo`、`chem-graphite`、`chem-nacl`、`chem-co`、`chem-hcl`、`chem-caco3-hcl`、`chem-zn-cuso4` | 通过 |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-gene-expression`、`bio-mendel`、`bio-immunity`、`bio-ecosystem` | 通过（全部复抽） |

生物复抽说明：生物全库仅 19 个模型，v9.17–v9.20 四轮已抽遍全部 19 个（v9.17：8 个；v9.18：+4 个；v9.19：+4 个；v9.20：+3 个），本轮已无全新样本可选。故 8 个全部复抽：必查 4 项（每轮必查）+ 距今最久的 v9.17 非必查 4 项（`bio-gene-expression`、`bio-mendel`、`bio-immunity`、`bio-ecosystem`，均为 v9.17 首抽；其中 `bio-mendel` 在 v9.20 亦复抽过一次）。本轮生物 8 个均在此明示为复抽，不声称是新样本；下一轮若仍按“每科 8 个”抽，生物仍无全新样本，需协调人定抽查口径（见 §7 观察项 12）。

逐项核对点（抽查项均在代码与数据中核实）：

- 欧姆定律（`phys-ohm`）：`circuit3d`/`ohm` 分支两端均在位（builder iOS `True3DViews.swift:1709`、Android `True3DView.kt:1472`；读数 iOS `:4984`、Android `:4280`）；`ohmReadouts` 两端同式（iOS `:120`、Android `:382`：I=U/(R+Rh)、V=I·R），默认 U=6、R=10、Rh=5 时 I=0.40 A、V=4.00 V（见 §2）。注：数据 `formula` 写 I=U/R（定律本身），代码按实验电路 I=U/(R+Rh)（Rh 为滑动变阻器接入值，steps ② 明确“看 I 随 Rh 变化”），两者各司其职，非矛盾（见 §7 观察项 1）。
- 电磁感应（`phys-em-induction`）：`magnet3d`/`em-induction` 分支两端均在位（builder iOS `:1981`、Android `:1668`；读数 iOS `:4796`、Android `:4013`）；读数两端同文案（n=100、ΔB/Δt=0.5 T/s，楞次定律）。读数未给 E 的数值——E=n·S·ΔB/Δt 需线圈面积 S，数据未作 S 参数，故两端均只列 n 与 ΔB/Δt；steps ⑤ 楞次定律四步法与课本一致（见 §7 观察项 2）。
- 通电导线磁场（`phys-bfield`）：`magnet3d` 默认分支两端均在位（builder iOS `:2037` `default: // bfield`、Android `:1715` `else -> { // bfield`；读数 iOS `:4790` 起默认分支、Android `:4012` 起 `else` 分支）；`wireB` 两端同式（iOS `:126`、Android `:388`：B=μ₀I/(2πr)，单位 μT），默认 I=5 A、r=5 cm 时 B=20.0 μT（见 §2）。
- 凹透镜成像（`phys-lens-concave`）：`lens3d` 默认形状两端均在位（builder iOS `:2320`、Android `:1956`，`concaveImage` 调用；读数 iOS `:5014` `default: // concave`、Android `:4361`）；`concaveImage` 两端同式（iOS `:135`、Android `:398`：v=u(−f)/(u+f)、m=|v|/u），默认 f=10、u=20 时 v≈−6.67、m≈0.33，正立缩小虚像（见 §2）。
- 折射定律（`phys-refraction`）：`lens3d`/`refraction` 分支两端均在位（builder iOS `:2090`、Android `:1761`；读数 iOS `:5010`、Android `:4328`）；`refraction` 两端同式（iOS `:141`、Android `:405`：θ₂=asin(sinθ₁/n)、C=asin(1/n)），默认 θ₁=30°、n=1.5 时 θ₂≈19.47°、C≈41.81°（见 §2）。
- 自由落体（`phys-freefall`）：`drop3d` 单形状场景两端均在位（builder iOS `:2394` `buildDrop`、Android `:2048`；读数 iOS `:4803`、Android `:4022`）；`freefall` 两端同式（iOS `:147`、Android `:414`：t=√(2h/g)、v=√(2gh)），默认 h=20、g=9.8 时 t≈2.02 s、落地速度 ≈19.80 m/s（见 §2）。
- 交流电（`phys-ac`）：`circuit3d`/`ac` 分支两端均在位（builder iOS `:1806`、Android `:1545`；读数 iOS `:4970`、Android `:4301`）；`acEff` 两端同式（Em/√2），默认 Em=220、f=50 时有效值 ≈156 V、T=0.02 s、ω≈314 rad/s（见 §2）。
- 向心力（`phys-centripetal`）：`orbit3d` 默认分支两端均在位（builder iOS `:3046` `default: // centripetal`、Android `:2542` `else -> { // centripetal`；读数 iOS `:4875`、Android 读数组对应默认分支）；`centripetal` 两端同式（iOS `:202`、Android `:452`：F=mω²r、v=ωr），默认 m=1、w=3、r=1 时 F=9 N、v=3 m/s（见 §2）。
- 长方体外接球（`math-sphere-cuboid-3d`）：`sphere3d`/`cuboid` 分支两端均在位（builder iOS `:3437`、Android `:2817`；读数 iOS `:4741`、Android `:3960`）；`cuboidSphere` 两端同口径（R=½√(a²+b²+c²)，仅正方体有内切球），默认 a=3、b=2、c=4 时 R=½√29≈2.69，内切球：无（见 §2）。
- 正八面体 / 正三棱锥（`math-solid-octa`、`math-solid-pyramid-tri`）：`solid3d` 下两分支两端均在位（builder iOS `:3409`、`:3445`、Android `:2878`、`:2912`；读数 iOS `:4920`、`:4947`、Android `:4209`、`:4255`）；`solidVolume` 两分支两端同式（iOS `:265`、`:273`、Android `:488`、`:496`：V=√2/3·a³、V=√3/4·a²h/3），默认 a=3 时 V=9√2≈12.73；a=3、h=3 时 V=9√3/4≈3.90（见 §2）。
- 正弦余弦叠加 / 平方根平移（`math-func-sincos-sum`、`math-func-sqrt-shift`）：`curve3d`/`func` 通用分支两端均在位（builder iOS `:3991`、Android `:3403`；读数 iOS `:5120`、Android `:4496`；`expr` 求值器两端同口径）；默认 y=sin x+cos x，y(0)=1、y(π/4)=√2≈1.41、最大值 √2；y=√x，y(0)=0、y(4)=2，定义域 x≥0（见 §2）。
- 抛物线（开口向下）（`math-conic-parabola-down`）：`curve3d` 下该分支两端均在位（builder iOS `:4061`、Android `:3479`；读数 iOS `:5146`、Android `:4553`）；默认 p=2 时焦点 (0,−1)、准线 y=1，点 (2,−1) 到焦点与准线距离均为 2（抛物线定义验证，见 §2）。
- 圆的弦长（`math-conic-chord`）：`curve3d` 下该分支两端均在位（builder iOS `:4084`、Android `:3498`；读数 iOS `:5157`、Android `:4571`）；默认 r=4、d=1 时 l=2√(r²−d²)=2√15≈7.75（见 §2）。注意：读数函数兜底默认值 r=2 与数据默认 r=4 不一致（两端一致，live 值取自数据，无 live 影响；见 §7 观察项 3）。
- 平面向量坐标运算（`math-vector-coord`）：`curve3d` 向量分支组两端均在位（builder iOS `:4148`、`:4154`、Android `:3544`、`:3549`；读数 iOS `:5186`、Android `:4618`）；数据默认 x1=2、y1=1、x2=1、y2=2 时 a+b=(3,3)、|a|=|b|=√5≈2.24、|a+b|=3√2≈4.24（见 §2）。读数两端均已按 v9.7 Lane 4 口径读 x1/y1/x2/y2（注释在位）。
- 氢键几何（`chem-hbond`，必查返工项）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；水分子键角由坐标向量点积算得 104.49°（与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`mol3d` 的 shape 字面量（`hbond`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（iOS `:3524`、Android `:3000`），不按 shape 分支（与 v9.16/v9.17/v9.18/v9.19/v9.20 口径一致）。
- 离子晶格（`chem-mgo`、`chem-nacl`、`chem-graphite`，必查返工项）：`latticeInfo` 两端同表核对（iOS `:555`–`:563`、Android `:533`–`:540`）——MgO a=421 pm、配位 6、Mg²⁺ 4/O²⁻ 4、ρ=3.58（独立复算 3.59，有效数字内相符）；NaCl a=563 pm、配位 6、Na⁺ 4/Cl⁻ 4、ρ=2.16（独立复算约 2.18，差值来自边长取整，标准值即 2.16）；石墨层间距 335 pm、层内 C—C 142 pm、键角 120°、ρ=2.26；与数据 `note`/`formula` 逐字一致。`lattice3d` builder 分支两端均在位（iOS `:3613` 起、Android `:3145` 起）；Android `true3DLetterLines` 的 `mgo`/`nacl`/`graphite` 子分支在位（`Mg²⁺、O²⁻` / `Na⁺、Cl⁻` / `C（层内）`，`:5128`–`:5134`）。
- 一氧化碳 / 氯化氢分子（`chem-co`、`chem-hcl`，本轮新抽）：`mol3d` 通用渲染（同 `chem-hbond` 设计，shape 字面量 0 命中）；原子间距自洽——CO：C…O = 2×0.565 = 1.13 Å（标准键长 1.128 Å），三键 `bonds [0,1,3]`；HCl：H…Cl = 2×0.635 = 1.27 Å（标准键长 1.27 Å），单键 `[0,1,1]`；CPK 配色与 `formula`（C≡O 三键 / H—Cl 极性共价键）一致。
- 碳酸钙与盐酸 / 锌与硫酸铜（`chem-caco3-hcl`、`chem-zn-cuso4`，本轮新抽）：`beaker3d` 下两分支两端均在位（builder iOS `:3788`、`:3742`、Android `:3279`、`:3249`；读数 iOS `:5045`、对应 `zn-cuso4` 分支、Android `:4404`、`:4396`）；方程式配平核对——CaCO₃ + 2HCl = CaCl₂ + H₂O + CO₂↑（Ca 1、C 1、O 3、H 2、Cl 2，两边相等），离子方程式 CaCO₃ + 2H⁺ = Ca²⁺ + H₂O + CO₂↑；Zn + CuSO₄ = ZnSO₄ + Cu、Zn + Cu²⁺ = Zn²⁺ + Cu；“石灰水变浑浊检验 CO₂”“溶液蓝色变浅说明 Cu²⁺ 减少”与课本一致。
- DNA（`bio-dna`，必查返工项）：每对转 36°（iOS `:4342` 组合组，`ang = i·π/5`；Android `:3692` 同式）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；`bio3d`/`dna` 分支两端均在位（builder iOS `:4342`、Android `:3692`；读数 iOS `:5270`、Android `:4734`）。
- 光合作用（`bio-photosynthesis`，必查返工项）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→CO₂ 固定→C₃ 还原→产物输出），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质；`bio3d`/`photosynthesis` 分支两端均在位（builder iOS `:4474`、Android `:3769`；读数 iOS `:5309`、Android `:4798`）。
- 神经冲动（`bio-nerve`，必查返工项）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号；`bio3d`/`nerve` 分支两端均在位（builder iOS `:4548`、Android `:3828`；读数 iOS `:5305`、Android `:4789`）。
- 有丝分裂（`bio-mitosis-3d`，必查返工项）：`mitosisReadouts` 两端同表（iOS `:543`、Android `:524`）——间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位（iOS `:917`、Android `:905`；读数 iOS `:4786`、Android `:4000`），单形状场景，无 shape 分支（与 `pendulum`/`doubleslit` 同设计）。
- 基因表达 / 孟德尔 / 免疫 / 生态系统（`bio-gene-expression`、`bio-mendel`、`bio-immunity`、`bio-ecosystem`，全部复抽）：`bio3d` 下四分支两端均在位（builder iOS `:4387`、`:4436`、`:4521`、`:4570`、Android `:3717`、`:3744`、`:3801`、`:3852`；读数 iOS `:5319`、`:5290`、`:5322`、`:5328`、Android `:4816`、`:4766`、`:4820`、`:4830`）；转录在细胞核、翻译在核糖体、密码子共 64 种；孟德尔 F₂ 高 : 矮 = 3:1、基因型 DD:Dd:dd = 1:2:1；体液免疫主角抗体、细胞免疫主角效应 T 细胞、记忆细胞二次应答更快更强；生态系统 = 生物群落 + 非生物环境、生产者→消费者→分解者。均与课本一致。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；全库 201 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，16 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-ohm` 欧姆定律 | U=6、R=10、Rh=5 | I=0.40 A、V=4.00 V | I=U/(R+Rh)、V=I·R，两端同式 |
| `phys-em-induction` 电磁感应 | n=100、ΔB/Δt=0.5 T/s | E=n·S·ΔB/Δt，S 未作参数，读数无 E 数值（见 §1 与 §7 观察项 2） | 读数只列 n 与 ΔB/Δt，两端同文案 |
| `phys-bfield` 通电导线磁场 | I=5 A、r=5 cm | B=20.0 μT | B=μ₀I/(2πr)，两端同式 |
| `phys-lens-concave` 凹透镜成像 | f=10、u=20 | v≈−6.67、m≈0.33，正立缩小虚像 | v=u(−f)/(u+f)、m=\|v\|/u，两端同式 |
| `phys-refraction` 折射定律 | θ₁=30°、n=1.5 | θ₂≈19.47°、C≈41.81° | θ₂=asin(sinθ₁/n)、C=asin(1/n)，两端同式 |
| `phys-freefall` 自由落体 | h=20、g=9.8 | t≈2.02 s、v≈19.80 m/s | t=√(2h/g)、v=√(2gh)，两端同式 |
| `phys-ac` 交流电 | Em=220、f=50 | E≈156 V、T=0.02 s、ω≈314 rad/s | E=Em/√2，两端同式 |
| `phys-centripetal` 向心力 | m=1、w=3、r=1 | F=9 N、v=3 m/s | F=mω²r、v=ωr，两端同式 |
| `math-sphere-cuboid-3d` 长方体外接球 | a=3、b=2、c=4 | R=½√29≈2.69；内切球：无 | R=½√(a²+b²+c²)，两端同口径 |
| `math-solid-octa` 正八面体 | a=3 | V=9√2≈12.73 | V=√2/3·a³，两端同式 |
| `math-solid-pyramid-tri` 正三棱锥 | a=3、h=3 | V=9√3/4≈3.90 | V=√3/4·a²h/3，两端同式 |
| `math-func-sincos-sum` 正弦余弦叠加 | a=1、b=1 | y(0)=1、y(π/4)=√2≈1.41、最大值 √2 | y=a·sin x+b·cos x，两端求值器同口径 |
| `math-func-sqrt-shift` 平方根平移 | a=1、b=0、c=0 | y=√x，y(0)=0、y(4)=2，定义域 x≥0 | y=a·√(x+b)+c，两端求值器同口径 |
| `math-conic-parabola-down` 抛物线（向下） | p=2 | 焦点 (0,−1)、准线 y=1；点 (2,−1) 到焦点与准线距离均为 2 | x²=−2py，两端同式 |
| `math-conic-chord` 圆的弦长 | r=4、d=1 | l=2√15≈7.75 | l=2√(r²−d²)，两端同式（数据默认值口径） |
| `math-vector-coord` 向量坐标运算 | (2,1)+(1,2) | a+b=(3,3)、\|a\|=\|b\|=√5≈2.24、\|a+b\|=3√2≈4.24 | 坐标相加，两端同式 |

化学/生物公式复算见 §1（氢键 104.49°、MgO ρ≈3.59、NaCl ρ≈2.18、CO 键长 1.13 Å、HCl 键长 1.27 Å、碳酸钙/锌置换与光合配平、孟德尔 3:1/1:2:1）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行 `:3584` 除外；行号 1031/1220/1310/1674/1921/2086/2397/2453/2546/2728/2830/2986/3087/3137/3188/3231/3290/3349/3533/3617/3741/3879/3948/3978/4324）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处（iOS `:954`、`:1412` 的 `coords` 节点）= 27/27；Android `axesDraws(` 调用点 25 处（定义行 `:3109` 除外；行号 994/1080/1140/1443/1621/1758/2051/2094/2153/2260/2368/2492/2578/2630/2666/2702/2752/2803/3003/3158/3248/3331/3371/3398/3675）+ 同两处手工 `coords`（`:938` 起的 field3d 坐标线、`:1219` 起的 groove3d 坐标线）= 27/27。行号较 v9.20 有数行漂移（v9.20 fix 合入所致），计数与结构未变。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5102` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支（`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。本轮抽查的 `mgo`/`nacl`/`graphite` 均在子分支内（`:5128`–`:5134`）。
- `True3DReadout`（`True3DView.kt:5149` 起）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4342`、Android `True3DView.kt:3692` 均为 `case "dna", "dna-replication"`；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。本轮样本中 `dna`（组合组）、`gene-expression`（iOS `:4387`）、`mendel`（iOS `:4436`）、`photosynthesis`（iOS `:4474`）、`immunity`（iOS `:4521`）、`nerve`（iOS `:4548`）、`ecosystem`（iOS `:4570`）七组均在抽查覆盖内。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3675`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

### 读数接线抽查（本轮新增核对）

- 读数函数全区间机械比对：iOS `True3DReadoutView`（`True3DViews.swift:4700` 起）、Android `true3DReadouts`（`True3DView.kt:3936` 起）各自覆盖全部 27 个真 3D 场景字符串，0 缺失、两端清单完全一致（v9.20 的“27/27”结论复核成立）。
- 抽查 32 个模型的 scene/shape 接线：32 个场景字符串两端均在位；builder 函数区间逐项核对（`buildCircuit/buildMagnet/buildLens/buildDrop/buildOrbit/buildSphere/buildSolid/buildCurve/buildBio/buildLattice/buildMol/buildBeaker`），抽查 shape 字面量除 4 处设计如此的 0 命中外（`hbond`/`co`/`hcl` 的 `mol3d` 通用渲染，见 §1 与 §7；`phys-bfield`/`phys-lens-concave`/`phys-centripetal` 为默认分支，见 §1；`phys-freefall`/`bio-mitosis-3d` 为单形状场景，见 §1）全部两端在位。`conic-parabola-down` 两端均以完整 shape 字符串分支（iOS `:4061`；Android `:3479`）。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v921_audit.py`，只读；与 v9.20 脚本同口径）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.20 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 分布：183 个 4 条、16 个 6 条（地理）、1 个 5 条、1 个 7 条（圆槽），均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（以正确参数键名 `k` 计：无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.20 口径一致）。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：采样 x∈[−5, 5]，5 个在部分采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.20 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4504`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.20 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **563 行，全部已分类，live 残留 0**。与 v9.20 的 530 行差额 **+33 行，逐项可解释，无任何新增 live 残留**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 338 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916/V917/V918/V919/V920-REVIEW.md`（24/21/17/16/15/16/16/16/16）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 75 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 90 | 模拟卷 `index.json` 三镜像各 9 行（批次说明与版本日志中的“语文零新增”删除声明）+ 21 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 6 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 版本日志（历史） | 20 | `shared-data/mock-papers/README.md`：v9.5–v9.20 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖与测试 | 18 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV915Test.kt`、`PhotoSolveProtocolV916Test.kt`、`PhotoSolveProtocolV919Test.kt`、`PhotoSolveProtocolV920Test.kt` 各 1 行，`PhotoSolveProtocolV917Test.kt` 2 行、`PhotoSolveProtocolV918Test.kt` 3 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916/V917/V918Test.kt` 各 1 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md` 各 1 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |

差额 +33 行的构成（逐项核对）：`V920-REVIEW.md` 自身 +16 行（该报告写于 v9.20 测量之后，故未计入 530 行）+ 模拟卷数据 +12 行（v9.20 Lane C 新增 4 套模拟卷数据文件，每镜像 +1 行“语文零新增”声明；4×3 = 12）+ 模拟卷 `index.json` +3 行（每镜像 +1 行 v9.20 Lane C 日志）+ 模拟卷 README 版本日志 +1 行（v9.20 Lane C 条目）+ `PhotoSolveProtocolV920Test.kt` +1 行（v9.20 新增测试文件头注释）。合计 16+12+3+1+1 = 33，与 530 → 563 一致。

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 11 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V917/V918/V919/V920/V914-NO-CHINESE 各 1 行；v9.20 时为 10 行，本轮 +1 行即 `V920-REVIEW.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` 仅复核报告文件命中，live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 0 个数据文件（命中仅为 `V97/V99-NO-CHINESE-REVIEW.md` 与 `shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md` 三份复核报告文件本身，无语文数据文件） |

补充：`shared-data/papers-index.json` 504 条（paper 283 + answer 221），分科物理 291、化学 51、数学 47、地理 42、生物 44、英语 29，**语文科目条目 0**；其中 mock 条目 62 条（`examType: mock`），与模拟卷 `index.json` 的 `totals.searchIndexEntries: 62` 一致（v9.20 时 500 条 / mock 58 条，+4 条即 v9.20 Lane C 新增的 4 套模拟卷 paper 条目，answer 条目 221 未变）。`shared-data/papers-structured/index.json` 已结构化 121 套 / 2623 题，语文 0；`shared-data/mock-papers/index.json` 56 套，分科数学 10、物理 7、地理 11、生物 16、英语 4、化学 8，语文 0。Swift 源码中 `语文` 0 命中；Kotlin 命中均为上表 #6 的 OCR 依赖与测试注释/断言，无语文科目逻辑。

向量禁词复核：全库数据 JSON（三镜像 `demo-packs`/`papers-structured`/`mock-papers`）与代码（Swift/Kotlin）中 `叉乘`/`叉积`/`混合积`/`行列式` 0 命中；全部 13 行命中位于历史复核报告与 `mock-papers/README.md`、拍照解题文档的记述性文字中（提及禁词本身），非数据内容。

## 6. PENDING.md 一致性（对账结果：全部一致；本轮修正记账过期注记 1 行）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 121 条 = `index.json` 121 套 = 数据文件 121 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.20 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2623` = `count` 字段求和 2623 = 各数据文件 `questions` 数组长度求和 2623；分科题数：物理 949、数学 377、英语 729、化学 248、地理 185、生物 135（合计 2623；较 v9.20 的 933/377/729/211/128/114，增量 +16/0/0/+37/+57/+21 = +131，即 v9.20 Lane B 新增 7 套甘肃/福建/辽宁） |
| 待结构化 | 226 − 121 = 105；“待结构化”节实为 105 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `papers-structured/index.json` md5 完全一致（`4b106bb8f566` 起）；三份 `mock-papers/index.json` md5 亦完全一致（`825d58499e09` 起）；三份 `papers-index.json` md5 亦完全一致（`36e5156e6cf5` 起） |
| 模拟卷 | `mock-papers/index.json`：56 套 / 结构化 837 题（`totals.structuredPapers: 48` = 结构化数据文件 48 个；`perSubject` 分科结构化题数 124+92+118+240+176+87 = 837；距每科 5000 道目标合计差 29163 道）；`totals.searchIndexEntries: 62` 与 `papers-index.json` 的 mock 条目 62 一致 |

计数口径说明（与 v9.20 一致，未变）：直接对全文数 `- ` 行会得到 283——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“已结构化”节 121 行 + “待结构化”节 158 行 = 279 行 bullets；“待结构化”节共 158 行 bullets（53 行标注“已结构化”的历史留痕 + 105 行未结构化）+ 13 行节内说明文字；53 行历史留痕中有 45 行标题与“已结构化”节逐字一致，另 1 行“2024 北京卷化学”与上节“2024 北京化学”为同一套卷标题异写，其余 7 行为 v9.20 Lane B 新增 7 套（均注“见上节”）；105 行未结构化与“已结构化”节 0 重叠。121 + 105 = 226，与目标总数一致。

记账检查：v9.20 Lane B 的 7 套新卷记账均已在位——滚动日志最新一条为 v9.20 Lane B（121 套 / 2623 题 / 剩余 105 套），“已结构化”节含 2024 甘肃化学/地理/生物、福建地理/物理、辽宁化学/地理 7 条（各注 75 分钟、题数 18/19/21/19/16/19/19），节标题已为“121 套 / 2623 题”、“待结构化”节标题已为“105 套”。全文 “243” 出现处全部位于第 3 行历史滚动日志（v9.5/v9.6 当时的 243 套状态及随后 243→227→226 的两次扣减记录），是历史记录而非过期记账，不改。

### 本轮记账修正（1 行，PENDING.md L138）

“待结构化”节内注记（v9.20 Lane E 所写）已过期：原文写“46 行标注‘已结构化’，未标注 112 行即未结构化 112 套；114 + 112 = 226”，v9.20 Lane B 入库 7 套后实测已为 53 行标注、105 行未标注。已顺手修正为“注（v9.21 Lane E 记账核对）：本节共 158 行，其中 53 行标注‘已结构化’（含 v9.19 Lane B 新增 7 套湖北/湖南与 v9.20 Lane B 新增 7 套甘肃化学/地理/生物、福建地理/物理、辽宁化学/地理，见上节），未标注 105 行即未结构化 105 套；121 + 105 = 226，与目标总数一致。另：‘2024 北京卷化学’与上节‘2024 北京化学’为同一套卷标题异写；v9.18 新增 6 套（2024 新课标卷物理/生物、河北化学/物理/生物、浙江化学）与 v9.16 2024 山东物理/化学/生物/地理 4 套共 10 套已结构化但本节无对应行。”PENDING.md 仅 `shared-data` 一份，无三镜像副本，改动 1 行。

### 分值求和审计（7 处“超分”全部可解释，与 v9.20 完全相同，非数据错误）

逐文件核对 `questions[].score` 求和 vs `paper.totalScore`：114 套一致；7 套求和高于总分，超额恰等于该卷选考（二选一）题的分值，且相关题目均已打 `elective: true` 标记，`answerNote` 均已明示二选一：

| 文件 | 求和 | 总分 | 超额 = 选考题分值 |
|---|---|---|---|
| `2022-jia-science-math.json` | 160 | 150 | 10（Q22/Q23 选做题二选一，各 10 分） |
| `2022-yi-science-math.json` | 160 | 150 | 10（同上） |
| `2023-jia-math-wen.json` | 160 | 150 | 10（同上） |
| `2023-jia-physics.json` | 125 | 110 | 15（Q13/Q14 选修 3-3/3-4 二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-biology.json` | 105 | 90 | 15（Q11/Q12 选考二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-chemistry.json` | 115 | 100 | 15（Q11/Q12 选修 3/选修 5 二选一，各 15 分） |
| `2024-jia-geography.json` | 110 | 100 | 10（Q14/Q15 选考二选一，各 10 分） |

v9.20 新增的 7 套（甘肃化学/地理/生物、福建地理/物理、辽宁化学/地理）分值求和均与总分完全一致（18/19/21/19/16/19/19 题）。

### v9.20 遗留核销（本基线内已解决，不属本线）

- 热力学第一定律口径：已核销（v9.20 fix `12badfb`）。两端现均为高中口径 ΔU=Q+W（W 为外界对气体做的功），iOS `True3DViews.swift:4848`、Android `True3DView.kt:4094`；默认 Q=200、W=−120 时 ΔU=80 J；绝热次行两端均为“ΔU = W”（iOS `:4839`、Android `:4074`），与数据 steps 一致。
- 有氧呼吸 ATP 数：已核销（v9.20 fix `12badfb`）。`bio-respiration` steps 第 ④ 条现写“32 ATP；旧版教材曾作 38 ATP，现行取 32 ATP”（三镜像 `demo-true3d-batch7.json:379`）。
- Android efield 读数 `r` 缺省值：仍核销成立（v9.19 fix）。两分支现均为 `p("r", 0.5)`（Android `:4369`、`:4376`），与 iOS、数据默认 `r=0.5` 一致；默认 E = 9×10⁹×2×10⁻⁶/0.5²/1000 = 72 kV/m，两端同值。
- 读数兜底默认值与数据默认值不一致（v9.20 观察项 6）：仍存在，未变——向量组读数兜底 bx=1、by=2（iOS `:5191` 起、Android `:4625` 起）vs 数据默认 bx=3、by=0；`chart-arith-sum` 读数兜底 d=2（iOS `:5218`、Android `:4668`）vs 数据默认 d=1。本轮新增同类一处：`conic-chord` 读数兜底 r=2（iOS `:5157`、Android `:4571`）vs 数据默认 r=4（见 §7 观察项 3）。三处均为两端一致、live 值取自数据，无 live 影响；是否对齐由 fix lane 定夺，本线不立项。

## 7. 新增返工清单

**0 项。** 抽查 32/32 通过；程序化审计 0 真问题；O1–O3 回归全部通过；语文 live 残留 0；PENDING 对账一致（本轮修正记账过期注记 1 行，见 §6）。

观察项（非返工，不立项）：

1. `phys-ohm` 的 `formula` 写 I=U/R（定律本身），代码按实验电路算 I=U/(R+Rh)（Rh 为滑动变阻器接入值，steps ② 明确“看 I 随 Rh 变化”）。两者各司其职，非矛盾；若求 `formula` 与代码口径字面一致，可由 fix lane 在 `formula` 后补“（实验电路：I=U/(R+Rh)）”，本线不立项。
2. `phys-em-induction` 读数未给 E 的数值：E=n·S·ΔB/Δt 需线圈面积 S，数据未作 S 参数，两端均只列 n 与 ΔB/Δt。若要读数给出 E 数值，需补 S 参数并两端同改，由 fix lane 定夺，本线不立项。
3. `conic-chord` 读数兜底默认值 r=2 与数据默认 r=4 不一致（两端一致，live 值取自数据；按数据默认 l=2√15≈7.75，按兜底 l=2√3≈3.46）。与 v9.20 观察项 6 同类，是否对齐由 fix lane 定夺，本线不立项。
4. `chem-hbond`/`chem-co`/`chem-hcl` 的 shape 字面量在代码中 0 命中：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（v9.16 已说明），非缺失；`chem-galvanic-ext` 同理（`electro3d` 的 `t` 驱动三电池共用分支）。
5. `phys-bfield`/`phys-lens-concave`/`phys-centripetal` 为默认分支（shape 缺省值即该模型），`phys-freefall`/`bio-mitosis-3d` 为单形状场景（builder 不按 shape 分支），均是设计如此，不是缺失（与 v9.20 观察项 2、3 同类）。
6. 有氧呼吸 ATP 数已统一为 32（见 §6 核销项）；热力学第一定律口径已统一为 ΔU=Q+W（见 §6 核销项）。两项 v9.20 观察项均已闭环，不再挂起。
7. `standingWave` 波速默认 v=100 m/s（两端同式，Android 读数明示“v = 100 m/s”）：弦振动示意值，不是声速 340 m/s；`soundLambda` 另用 340 m/s，两处各司其职，无矛盾。
8. O2 的 10 个场景字母行内容为“无”（见 §3 O2），开关仍有可见变化；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已说明）。
9. `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外），真机上若显杂乱可再议。
10. 5 个 `func` 表达式的定义域/渐近线采样点由两端求值器按设计跳过（见 §4），非数据错误。
11. `papers-index.json` 的 kind 拆分已按 `kind` 字段实测：本轮 paper 283 + answer 221 = 504；v9.20 报告所写“paper 279 + answer 221 = 500”系 v9.19 基线值，+4 条全部为 v9.20 Lane C 新增 4 套模拟卷的 paper 条目（`mock-2025-shengzhou-bio-paper`、`mock-2026-fuzhou6-geo-paper`、`mock-2026-hunan-bio-paper`、`mock-2026-qingdao-bio-paper`，与 v9.19 基线逐 id 比对确认），answer 条目 221 未变，数据本身无问题；特此注明口径，免得下轮误判。
12. 生物抽查样本已枯竭：全库仅 19 个生物模型，v9.17–v9.20 已抽遍，本轮 8 个全部复抽（见 §1）。下一轮若仍按“每科 8 个、与前三轮零重叠”抽，生物将无全新样本可选，需协调人定抽查口径（放宽重叠轮次、缩减生物样本数，或改为按返工项+随机复抽）。
13. 未编译、未真机验证：O1–O3 的 v9.14 代码改动自合入后未在本线重新编译验证；坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机确认（默认关的坐标系不影响默认视图）。

## 8. 改动清单

- 新增 `shared-data/demo-packs/V921-REVIEW.md`（本文件）
- 修正 `shared-data/papers-structured/PENDING.md` L138 注记 1 行（46/112/114 → 53/105/121，见 §6；仅 `shared-data` 一份，无三镜像副本）
- 未改：模型代码（`ios/…/True3DViews.swift`、`android/…/True3DView.kt` 等）、全部数据文件（`demo-*.json`、`papers-structured/*.json`、`papers-index.json`、`mock-papers/*`）、其他记账文件（`mock-papers/README.md`、`mock-papers/index.json` 的 `batch` 日志）、`app/`（v8.3）、18 道三电荷题相关文件、地理 2D 模型
