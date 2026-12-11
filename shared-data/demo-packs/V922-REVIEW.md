# StudyBot v9.22 Lane E：真 3D 抽查复核 + 语文零残留 + PENDING 一致性报告

- 基线：`origin/main = 3b30116`（v9.21 final）。分支 `v922-review`；worktree `app-native-v922-review`
- 范围：只读复核 + 报告文件 + PENDING.md 一行过期注记修正（见 §6）；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 596 行命中逐项分类，与 v9.21 的 563 行差额 +33 行全部可解释）；PENDING 对账全部一致（128 = 128 = 128，2739 题，128 + 98 = 226），**本轮修正记账过期注记 1 行**（PENDING.md L145，见 §6）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格（`chem-mgo`、`chem-graphite`、`chem-nacl`）、DNA（`bio-dna`）、光合作用（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。物理、数学、化学的其余样本与 v9.17、v9.18、v9.19、v9.20、v9.21 样本表零重叠（按五轮样本表逐项比对），惟一例外见物理说明；**生物 8 个全部为复抽**（见下段说明）：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-efield-lines`、`phys-photoelectric`、`phys-mech-energy`、`phys-interference`、`phys-decay`、`phys-momentum-theorem`、`phys-collision`、`phys-lorentz`（复抽，见说明） | 通过 |
| 数学 | `math-sphere-cylinder-cone-3d`、`math-solid-prism-hex`、`math-func-comp-cos`、`math-conic-parabola-left`、`math-conic-line-circle`、`math-chart-freq`、`math-func-abs`、`math-vector-collinear` | 通过 |
| 化学 | `chem-hbond`、`chem-mgo`、`chem-graphite`、`chem-nacl`、`chem-h2s`、`chem-co2`、`chem-al-hcl`、`chem-galvanic-ext` | 通过 |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-blood-type`、`bio-genetic-code`、`bio-hormone`、`bio-phototropism` | 通过（全部复抽） |

物理说明：物理全库 47 个模型，v9.17–v9.21 五轮样本表已覆盖 40 个，未抽过的仅剩 7 个（`efield-lines`、`photoelectric`、`mech-energy`、`interference`、`decay`、`momentum-theorem`、`collision`），本轮 7 个全部抽完；第 8 个名额无全新样本可选，故复抽距今最久的 v9.17 样本 `phys-lorentz`（五轮前首抽），报告中明示为复抽。下一轮物理亦无全新样本，需协调人定抽查口径（见 §7 观察项 11）。

生物复抽说明：生物全库仅 19 个模型，v9.17–v9.21 五轮已抽遍全部 19 个，本轮已无全新样本可选。故 8 个全部复抽：必查 4 项（每轮必查）+ 距今最久的 v9.18 非必查 4 项（`bio-blood-type`、`bio-genetic-code`、`bio-hormone`、`bio-phototropism`，均为 v9.18 首抽，此后未再抽过）。本轮生物 8 个均在此明示为复抽，不声称是新样本。

逐项核对点（抽查项均在代码与数据中核实）：

- 电场线（`phys-efield-lines`）：`efield3d`/`efield-lines` 分支两端均在位（builder iOS `True3DViews.swift:2455`、Android `True3DView.kt:2096`；读数 iOS `:5020`、Android `:4368`）；`pointE` 两端同式（iOS `:152`、Android `:418`：E=9×10⁹·Q×10⁻⁶/r²/1000，单位 kV/m），默认 Q=2 μC、r=0.5 m 时 E=72 kV/m（见 §2）。读数两端均按 Q 符号分正负（+Q 向外辐射、−Q 向内收敛），与数据 `note` 一致。
- 光电效应（`phys-photoelectric`）：`lens3d`/`photoelectric` 分支两端均在位（builder iOS `:2278`、Android `:1926`；读数 iOS `:5006`、Android `:4353`）；`photoEk` 两端同式（iOS `:236`、Android `:469`：Ek=ν×10¹⁴×4.136×10⁻¹⁵−W₀），默认 ν=8、W₀=2 时 hν≈3.31 eV、Ek≈1.31 eV（见 §2）。Android 读数对 Ek 取 max(0, ·) 后再判有无光电子，iOS 直接判 ek>0；默认参数下两端结论一致（有光电流）。
- 机械能守恒（`phys-mech-energy`）：`track3d`/`energy` 分支两端均在位（builder iOS `:2669`、Android `:2222`；读数 iOS `:4825`、Android `:4056`）；`mechEnergy` 两端同式（iOS `:173`、Android `:434`：v=√(2gh)、E=mgh），默认 m=2、h=5 时 v≈9.90 m/s、mgh=98 J（见 §2）。
- 波的干涉（`phys-interference`）：`wave3d`/`interference` 分支两端均在位（builder iOS `:2862`、Android `:2399`；读数 iOS `:4860`、Android `:4113`）；`interferenceDx` 两端同式（iOS `:189`、Android `:443`：Δx=Lλ/d），默认 L=30、λ=1、d=5 时 Δx=6.0 cm（见 §2 与 §7 观察项 1）。
- 放射性衰变（`phys-decay`）：`decay3d` 单形状场景两端均在位（builder iOS `:3134` `buildDecay`、分发 `:931`；Android `:2627`、分发 `:919`；读数 iOS `:4894`、Android `:4175`）；`decayN` 两端同式（iOS `:238`、Android `:470`：N=N₀·(1/2)^(t/T½)），默认 N₀=1000、T½=5 时 t=T½ → N=500、t=3T½（满进程）→ N=125（见 §2）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。
- 动量定理（`phys-momentum-theorem`，shape `impulse`）：`track3d`/`impulse` 分支两端均在位（builder iOS `:2627`、Android `:2191`；读数 iOS `:4818`、Android `:4045`）；`impulse` 两端同式（iOS `:167`、Android `:430`：I=FΔt、Δv=I/m），默认 F=10、Δt=2、m=2 时 I=20 N·s、Δv=10 m/s（见 §2）。
- 碰撞（`phys-collision`）：`collision3d` 单形状场景两端均在位（builder iOS `:3287` `buildCollision`、分发 `:934`；Android `:2749`、分发 `:922`；读数 iOS `:4903`、Android `:4187`）；`collision` 两端同式（iOS `:249`、Android `:476`），默认 m₁=m₂=2、v₁=4 时弹性碰撞 v₁′=0、v₂′=4（等质量交换速度），完全非弹性共速 V=2 m/s、动能损失 ΔEk=8 J（见 §2）。
- 洛伦兹力（`phys-lorentz`，复抽）：`magnet3d`/`lorentz` 分支两端均在位（builder iOS `:1924`、Android `:1624`；读数 iOS `:4792`、Android `:4009`）；`lorentzRadiusCm`/`protonPeriodNs` 两端同式（iOS `:132`/`:28`、Android `:394`/`:82`，质子常数 q=1.602×10⁻¹⁹ C、m=1.673×10⁻²⁷ kg 两端一致），默认 v=2（×10⁵ m/s）、B=0.5 T 时回旋半径 r≈0.42 cm（示意比例）、周期 T≈131 ns（见 §2）。左手定则方向描述两端同文案（B 向里、v 向右时 F 向上）。
- 圆柱/圆锥外接球（`math-sphere-cylinder-cone-3d`，shape `cylcone`）：`sphere3d`/`cylcone` 分支两端均在位（builder iOS `:1048`、Android `:1025`；读数 iOS `:4750`、Android `:3974`）；`cylConeSphere` 两端同式（iOS `:86`、Android `:137`：圆柱 R=√(r²+(h/2)²)，h=2r 时有内切球；圆锥 R=(r²+h²)/2h，内切 r=rh/(r+√(r²+h²))），默认 shape=0（圆柱）、r=1、h=3 时 R=√3.25≈1.80，内切球：无（h≠2r）（见 §2）。
- 正六棱柱（`math-solid-prism-hex`）：`solid3d` 下该分支两端均在位（builder iOS `:3502` 默认分支、Android `:2895`；读数 iOS `:4945` 与 `prism-tri` 合组、Android `:4251` 同组）；`solidVolume` 两端同式（iOS `:272`、Android `:495`：V=3√3/2·a²h），默认 a=2、h=4 时 V≈41.57（见 §2）。
- 余弦复合函数 / 绝对值函数（`math-func-comp-cos`、`math-func-abs`）：`curve3d`/`func` 通用分支两端均在位（builder iOS `:3991`、Android `:3404`；读数 iOS `:5118`、Android `:4497`；`expr` 求值器两端同口径）；默认 y=cos x，y(0)=1、y(π)=−1、最大值 1、周期 2π；y=|x|，y(0)=0、y(2)=2、尖点 (0,0)（见 §2；两式在 §4 求值审计中全采样点通过）。
- 抛物线（开口向左）（`math-conic-parabola-left`）：`curve3d` 下该分支两端均在位（builder iOS `:4045`、Android `:3465`；读数 iOS `:5138` 与 `conic-parabola-right` 合组、Android `:4538` 同组）；默认 p=2 时焦点 (−1,0)、准线 x=1，点 (−1,2) 到焦点与准线距离均为 2（抛物线定义验证，见 §2）。
- 直线与圆位置关系（`math-conic-line-circle`）：`curve3d` 下该分支两端均在位（builder iOS `:4076`、Android `:3492`；读数 iOS `:5153`、Android `:4564`）；默认 r=3、d=1 时 d<r：相交（见 §2）。注意：读数函数兜底 r=2、d=1 与数据默认 r=3、d=1 不一致（两端一致，live 值取自数据，无 live 影响；与 `conic-chord` 同类，见 §7 观察项 3）。
- 频率分布直方图（`math-chart-freq`）：`curve3d` 下该分支两端均在位（builder iOS `:4251` 与 `chart-freq-line`/`chart-median` 合组、Android `:3615` 同组；读数 iOS `:5235`、Android `:4695`）；默认组距 w=5 时组数 =25/5=5（两端同式，均 clamp 在 3–10 内），频率之和 =1（见 §2）。
- 向量共线（`math-vector-collinear`）：`curve3d` 向量分支组两端均在位（builder iOS `:4148` 组分支、`:4205` 单分支、Android `:3544` 组分支、`:3579` 单分支；读数 iOS `:5213`、Android `:4658`）；数据默认 a=(2,1)、λ=2 时 b=λa=(4,2)（见 §2）。
- 氢键几何（`chem-hbond`，必查返工项）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；水分子键角由坐标向量点积算得 104.49°（与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`mol3d` 的 shape 字面量（`hbond`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（iOS `:3524`、Android `:3000`），不按 shape 分支（与 v9.16–v9.21 口径一致）。
- 离子晶格（`chem-mgo`、`chem-nacl`、`chem-graphite`，必查返工项）：`latticeInfo` 两端同表核对（iOS `:555`–`:563`、Android `:533`–`:540`）——MgO a=421 pm、配位 6、Mg²⁺ 4/O²⁻ 4、ρ=3.58（独立复算 3.59，有效数字内相符）；NaCl a=563 pm、配位 6、Na⁺ 4/Cl⁻ 4、ρ=2.16（独立复算约 2.18，差值来自边长取整，标准值即 2.16）；石墨层间距 335 pm、层内 C—C 142 pm、键角 120°、ρ=2.26；与数据 `note`/`formula` 逐字一致。`lattice3d` builder 分支两端均在位（iOS `:3613` 起、Android `:3145` 起）；Android `true3DLetterLines` 的 `mgo`/`nacl`/`graphite` 子分支在位（`:5135` 起的 `mgo` 分支在内）。
- 硫化氢 / 二氧化碳分子（`chem-h2s`、`chem-co2`，本轮新抽）：`mol3d` 通用渲染（同 `chem-hbond` 设计，shape 字面量 0 命中）；原子间距自洽——H₂S：S–H = √(0.971²+0.938²) ≈ 1.35 Å（标准键长 1.35 Å），键角由坐标点积算得 ≈91.98°（与 `formula` 的约 92° 一致）；CO₂：C=O = 1.16 Å（标准键长 1.16 Å），O—C—O 共线 180°，双键 `bonds [0,1,2]`/`[1,2,2]`；与 `formula`（折线形/直线形、非极性分子）一致。
- 铝与盐酸（`chem-al-hcl`，本轮新抽）：`beaker3d` 下该分支两端均在位（builder iOS `:3788` 与 `caco3-hcl`/`mg-hcl` 合组、Android `:3279` 同组；读数 iOS `:5049`、Android `:4409`）；方程式配平核对——2Al + 6HCl = 2AlCl₃ + 3H₂↑（Al 2、H 6、Cl 6，两边相等），离子方程式 2Al + 6H⁺ = 2Al³⁺ + 3H₂↑（电荷：左 +6、右 +6）；“Mg 比 Al 活泼，反应更剧烈”与金属活动性顺序一致。
- 原电池扩展（`chem-galvanic-ext`，本轮新抽）：`electro3d` 下 `t` 驱动的三电池共用分支两端均在位（builder iOS `:3876` 起 `buildElectro`、Android `:3328` 起；读数 iOS `:5091` 起、Android `:4461` 起 `else` 分支）；三式配平核对——铜锌：Zn−2e⁻=Zn²⁺、Cu²⁺+2e⁻=Cu；银锌：Zn + Ag₂O + H₂O = Zn(OH)₂ + 2Ag（Zn 1、Ag 2、O 2、H 2，两边相等）；氢氧：2H₂ + O₂ = 2H₂O。shape 字面量 `galvanic-ext` 在代码中 0 命中属设计如此（`buildElectro` 按 `t` 切三电池，与 `chem-hbond` 的通用渲染同理，v9.20 已注明 `chem-galvanic-ext` 同理）。
- DNA（`bio-dna`，必查返工项）：每对转 36°（iOS `:4342` 组合组，`ang = i·π/5`；Android `:3692` 同式）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；`bio3d`/`dna` 分支两端均在位（builder iOS `:4342`、Android `:3692`；读数 iOS `:5271` 起、Android `:4739`）。
- 光合作用（`bio-photosynthesis`，必查返工项）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→暗反应→产物积累→全过程），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质；`bio3d`/`photosynthesis` 分支两端均在位（builder iOS `:4474`、Android `:3769`；读数 iOS `:5313`、Android `:4802`）。
- 神经冲动（`bio-nerve`，必查返工项）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号；`bio3d`/`nerve` 分支两端均在位（builder iOS `:4548`、Android `:3828`；读数 iOS `:5309`、Android `:4793`）。
- 有丝分裂（`bio-mitosis-3d`，必查返工项）：`mitosisReadouts` 两端同表（iOS `:543`、Android `:524`）——间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位（iOS `:917` 分发、`:1307` `buildMitosis`；Android `:905` 分发、`:1137` `buildMitosis`；读数 iOS `:4786`、Android `:4001`），单形状场景，无 shape 分支（与 `pendulum`/`doubleslit` 同设计）。
- 血型 / 遗传密码 / 激素调节 / 向光性（`bio-blood-type`、`bio-genetic-code`、`bio-hormone`、`bio-phototropism`，全部复抽）：`bio3d` 下四分支两端均在位（builder iOS `:4424`、`:4414`、`:4535`、`:4609`、Android `:3739`、`:3732`、`:3818`、`:3889`；读数 iOS `:5291`、`:5300`、`:5287`、`:5305`、Android `:4766`、`:4778`、`:4759`、`:4786`）；`bloodTypeCross` 两端同表（iOS `:604`、Android `:572`），默认 father=1（IAi）、mother=4（ii）→ 子代 A 型 : O 型 = 1:1，与 `formula` 一致；密码子共 64 种、决定 20 种氨基酸，起始 AUG、终止 UAA/UAG/UGA；血糖 5.5 mmol/L 在正常范围 3.9–6.1 内，胰岛素为唯一降血糖激素；向光弯曲角 = min(光强 2 × 时间 6 × 2.5, 40) = 30°（示意）。均与课本一致。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；全库 201 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，16 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-efield-lines` 电场线 | Q=2 μC、r=0.5 m | E=72 kV/m | E=kQ/r²，两端同式 |
| `phys-photoelectric` 光电效应 | ν=8×10¹⁴ Hz、W₀=2 eV | hν≈3.31 eV、Ek≈1.31 eV | Ek=hν−W₀，两端同式 |
| `phys-mech-energy` 机械能守恒 | m=2、h=5 | v≈9.90 m/s、mgh=98 J | v=√(2gh)、E=mgh，两端同式 |
| `phys-interference` 波的干涉 | L=30、λ=1、d=5 | Δx=6.0 cm | Δx=Lλ/d，两端同式 |
| `phys-decay` 放射性衰变 | N₀=1000、T½=5 | t=T½ → N=500；满进程 t=3T½ → N=125 | N=N₀·(1/2)^(t/T½)，两端同式 |
| `phys-momentum-theorem` 动量定理 | F=10、Δt=2、m=2 | I=20 N·s、Δv=10 m/s | I=FΔt、Δv=I/m，两端同式 |
| `phys-collision` 碰撞 | m₁=m₂=2、v₁=4 | 弹性：v₁′=0、v₂′=4；完全非弹性：V=2 m/s、ΔEk=8 J | 动量守恒 + 弹性另守恒动能，两端同式 |
| `phys-lorentz` 洛伦兹力 | v=2×10⁵ m/s、B=0.5 T | r≈0.42 cm（示意比例）、T≈131 ns | r=mv/qB、T=2πm/qB，两端同式 |
| `math-sphere-cylinder-cone-3d` 圆柱外接球 | shape=0（圆柱）、r=1、h=3 | R=√3.25≈1.80；内切球：无（h≠2r） | R=√(r²+(h/2)²)，两端同式 |
| `math-solid-prism-hex` 正六棱柱 | a=2、h=4 | V≈41.57 | V=3√3/2·a²h，两端同式 |
| `math-func-comp-cos` 余弦复合函数 | a=1、b=1、c=0、d=0 | y=cos x，y(0)=1、y(π)=−1、最大值 1、周期 2π | y=a·cos(bx+c)+d，两端求值器同口径 |
| `math-conic-parabola-left` 抛物线（向左） | p=2 | 焦点 (−1,0)、准线 x=1；点 (−1,2) 到焦点与准线距离均为 2 | y²=−2px，两端同式 |
| `math-conic-line-circle` 直线与圆 | r=3、d=1 | d<r：相交 | 位置关系只看 d 与 r，两端同式 |
| `math-chart-freq` 频率直方图 | w=5 | 组数 5、频率之和 =1 | 组数 =25/w（clamp 3–10），两端同式 |
| `math-func-abs` 绝对值函数 | a=1、b=0、c=0 | y=\|x\|，y(0)=0、y(2)=2、尖点 (0,0) | y=a·\|x−b\|+c，两端求值器同口径 |
| `math-vector-collinear` 向量共线 | a=(2,1)、λ=2 | b=λa=(4,2) | b=λa，两端同式 |

化学/生物公式复算见 §1（氢键 104.49°、MgO ρ≈3.59、NaCl ρ≈2.18、H₂S 键长 1.35 Å/键角 ≈92°、CO₂ 键长 1.16 Å、铝与盐酸/三电池配平、血型 1:1、向光弯曲 30°）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行 `:3584` 除外；行号与 v9.21 完全一致：1031/1220/1310/1674/1921/2086/2397/2453/2546/2728/2830/2986/3087/3137/3188/3231/3290/3349/3533/3617/3741/3879/3948/3978/4324）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处（iOS `:954`、`:1412` 的 `coords` 节点）= 27/27；Android `axesDraws(` 调用点 25 处（定义行 `:3109` 除外；行号与 v9.21 完全一致：994/1080/1140/1443/1621/1758/2051/2094/2153/2260/2368/2492/2578/2630/2666/2702/2752/2803/3003/3158/3248/3331/3371/3398/3675）+ 同两处手工 `coords`（`:938` 起的 field3d 坐标线、`:1219` 起的 groove3d 坐标线）= 27/27。行号较 v9.21 零漂移（本基线内无代码改动）。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5106` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支（`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。本轮抽查的 `mgo`/`nacl`/`graphite` 均在子分支内（`mgo` 分支 `:5135`）。
- `True3DReadout`（`True3DView.kt:5171` 起）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4342`、Android `True3DView.kt:3692` 均为 `case "dna", "dna-replication"`；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。本轮样本中 `dna`（组合组）、`genetic-code`（iOS `:4414`）、`blood-type`（iOS `:4424`）、`photosynthesis`（iOS `:4474`）、`hormone`（iOS `:4535`）、`nerve`（iOS `:4548`）、`phototropism`（iOS `:4609`）七组均在抽查覆盖内。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3675`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

### 读数接线抽查（本轮新增核对）

- 读数函数全区间机械比对：iOS `True3DReadoutView`（`True3DViews.swift:4700` 起）、Android `true3DReadouts`（`True3DView.kt:3936` 起）各自覆盖全部 27 个真 3D 场景字符串，0 缺失、两端清单完全一致（v9.21 的“27/27”结论复核成立）。
- 抽查 32 个模型的 scene/shape 接线：32 个场景字符串两端均在位；builder 函数区间逐项核对（`buildEfield/buildLens/buildTrack/buildWave/buildDecay/buildCollision/buildMagnet/buildSphere/buildSolid/buildCurve/buildBio/buildLattice/buildMol/buildBeaker/buildElectro`），抽查 shape 字面量除 4 处设计如此的 0 命中外（`hbond`/`h2s`/`co2` 的 `mol3d` 通用渲染与 `galvanic-ext` 的 `electro3d` 的 `t` 驱动三电池共用分支，见 §1 与 §7；`phys-collision`/`phys-decay`/`bio-mitosis-3d` 为单形状场景，见 §1）全部两端在位。`conic-parabola-left` 两端均以完整 shape 字符串分支（iOS `:4045`；Android `:3465`）。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v922_audit.py`，只读；与 v9.21 脚本同口径）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.21 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 分布：183 个 4 条、16 个 6 条（地理）、1 个 5 条、1 个 7 条（圆槽），均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（以正确参数键名 `k` 计：无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.21 口径一致），键端点全部在原子下标范围内。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：采样 x∈[−5, 5]，5 个在部分采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.21 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4505`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.21 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **596 行，全部已分类，live 残留 0**。与 v9.21 的 563 行差额 **+33 行，逐项可解释，无任何新增 live 残留**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 354 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916/V917/V918/V919/V920/V921-REVIEW.md`（24/21/17/16/15/16/16/16/16/16）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 75 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 102 | 模拟卷 `index.json` 三镜像各 10 行（批次说明与版本日志中的“语文零新增”删除声明）+ 24 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 6 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 版本日志（历史） | 21 | `shared-data/mock-papers/README.md`：v9.5–v9.21 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖与测试 | 22 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV915Test.kt`、`PhotoSolveProtocolV916Test.kt`、`PhotoSolveProtocolV919Test.kt`、`PhotoSolveProtocolV920Test.kt`、`PhotoSolveProtocolV921Test.kt` 各 1 行，`PhotoSolveProtocolV917Test.kt` 2 行、`PhotoSolveProtocolV918Test.kt` 3 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916/V917/V918Test.kt` 各 1 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md`、`docs-v921-fix-laneA.md`（3 行）各 1–3 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |

差额 +33 行的构成（逐项核对）：`V921-REVIEW.md` 自身 +16 行（该报告写于 v9.21 测量之后，故未计入 563 行）+ 模拟卷数据 +9 行（v9.21 Lane C 新增 3 套模拟卷数据文件，每镜像 +1 行“语文零新增”声明；3×3 = 9）+ 模拟卷 `index.json` +3 行（每镜像 +1 行 v9.21 Lane C 日志）+ 模拟卷 README 版本日志 +1 行（v9.21 Lane C 条目）+ `docs-v921-fix-laneA.md` +3 行（v9.21 新增文档）+ `PhotoSolveProtocolV921Test.kt` +1 行（v9.21 新增测试文件头注释）。合计 16+9+3+1+3+1 = 33，与 563 → 596 一致。

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 12 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V917/V918/V919/V920/V921/V914-NO-CHINESE 各 1 行；v9.21 时为 11 行，本轮 +1 行即 `V921-REVIEW.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` 仅复核报告文件命中，live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 0 个数据文件（命中仅为 `V97/V99-NO-CHINESE-REVIEW.md` 与 `shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md` 三份复核报告文件本身，无语文数据文件） |

补充：`shared-data/papers-index.json` 507 条（paper 286 + answer 221），分科物理 291、化学 51、数学 49、地理 43、生物 44、英语 29，**语文科目条目 0**；其中 mock 条目 65 条（`examType: mock`），与模拟卷 `index.json` 的 `totals.searchIndexEntries: 65` 一致（v9.21 时 504 条 / mock 62 条，+3 条即 v9.21 Lane C 新增的 3 套模拟卷 paper 条目，answer 条目 221 未变）。`shared-data/papers-structured/index.json` 已结构化 128 套 / 2739 题，语文 0；`shared-data/mock-papers/index.json` 59 套，分科数学 10、物理 7、地理 11、生物 16、英语 4、化学 8，语文 0（与 v9.21 的分科套数一致，新增 3 套为数学 2、地理 1）。Swift 源码中 `语文` 0 命中；Kotlin 命中均为上表 #6 的 OCR 依赖与测试注释/断言，无语文科目逻辑。

向量禁词复核：全库数据 JSON（三镜像 `demo-packs`/`papers-structured`/`mock-papers`）与代码（Swift/Kotlin）中 `叉乘`/`叉积`/`混合积`/`行列式` 0 命中；全部 14 行命中位于历史复核报告与 `mock-papers/README.md`、拍照解题文档的记述性文字中（提及禁词本身），非数据内容。

## 6. PENDING.md 一致性（对账结果：全部一致；本轮修正记账过期注记 1 行）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 128 条 = `index.json` 128 套 = 数据文件 128 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.21 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2739` = `count` 字段求和 2739 = 各数据文件 `questions` 数组长度求和 2739；分科题数：物理 1013、数学 377、英语 729、化学 260、地理 200、生物 160（合计 2739；较 v9.21 的 949/377/729/248/185/135，增量 +64/0/0/+12/+15/+25 = +116，即 v9.21 Lane B 新增 7 套辽宁物理 15/辽宁生物 25/重庆物理 15/2023 上海物理 20/全国乙卷物理 14/全国甲卷化学 12/全国甲卷地理 15）；分科套数：物理 64、数学 18、化学 15、英语 12、地理 11、生物 8（合计 128） |
| 待结构化 | 226 − 128 = 98；“待结构化”节实为 98 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `papers-structured/index.json` md5 完全一致（`632ed4bdb93c` 起）；三份 `mock-papers/index.json` md5 亦完全一致（`45b2dd9f2a7f` 起）；三份 `papers-index.json` md5 亦完全一致（`d6f2fab61d9a` 起）；三份 `question-manifest.json` md5 亦完全一致（`3dee35582f4b5` 起，见 §7 遗留复核） |
| 模拟卷 | `mock-papers/index.json`：59 套 / 结构化 890 题（`totals.structuredPapers: 51` = 结构化数据文件 51 个；`totals.searchIndexEntries: 65` 与 `papers-index.json` 的 mock 条目 65 一致；较 v9.21 的 56 套 / 48 结构化 / 837 题，增量即 v9.21 Lane C 新增 3 套 / 53 题）；距每科 5000 道目标合计差 29110 道（v9.21 时差 29163 道） |

计数口径说明（与 v9.21 一致，未变）：直接对全文数 `- ` 行会得到 286——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“已结构化”节 128 行 + “待结构化”节 158 行 = 286 行 bullets；“待结构化”节共 158 行 bullets（60 行标注“已结构化”的历史留痕 + 98 行未结构化）+ 13 行节内说明文字；60 行历史留痕中有 59 行标题与“已结构化”节逐字一致，另 1 行“2024 北京卷化学”与上节“2024 北京化学”为同一套卷标题异写（v9.21 已注明）；98 行未结构化与“已结构化”节 0 重叠。128 + 98 = 226，与目标总数一致。

记账检查：v9.21 Lane B 的 7 套新卷记账均已在位——滚动日志最新一条为 v9.21 Lane B（128 套 / 2739 题 / 剩余 98 套），“已结构化”节含 2024 辽宁物理/生物、重庆物理、2023 上海物理、全国乙卷物理、全国甲卷化学/地理 7 条（各注 75 分钟、题数 15/25/15/20/14/12/15；其中 2023 上海物理为 60 分钟），节标题已为“128 套 / 2739 题”、“待结构化”节标题已为“98 套”。全文 “243” 出现处全部位于第 3 行历史滚动日志（v9.5/v9.6 当时的 243 套状态及随后 243→227→226 的两次扣减记录），是历史记录而非过期记账，不改。

### 本轮记账修正（1 行，PENDING.md L145）

“待结构化”节内注记（v9.21 Lane E 所写）已过期：原文写“53 行标注‘已结构化’，未标注 105 行即未结构化 105 套；121 + 105 = 226”，v9.21 Lane B 入库 7 套后实测已为 60 行标注、98 行未标注。已顺手修正为“注（v9.22 Lane E 记账核对）：本节共 158 行，其中 60 行标注‘已结构化’（含 v9.19 Lane B 新增 7 套湖北/湖南、v9.20 Lane B 新增 7 套甘肃化学/地理/生物、福建地理/物理、辽宁化学/地理与 v9.21 Lane B 新增 7 套辽宁物理/生物、重庆物理、2023 上海物理、全国乙卷物理、全国甲卷化学/地理，见上节），未标注 98 行即未结构化 98 套；128 + 98 = 226，与目标总数一致。另：‘2024 北京卷化学’与上节‘2024 北京化学’为同一套卷标题异写；v9.18 新增 6 套（2024 新课标卷物理/生物、河北化学/物理/生物、浙江化学）与 v9.16 2024 山东物理/化学/生物/地理 4 套共 10 套已结构化但本节无对应行。”PENDING.md 仅 `shared-data` 一份，无三镜像副本，改动 1 行。

### 分值求和审计（10 处“超分”全部可解释；较 v9.21 的 7 处新增 3 处，均为 v9.21 Lane B 新卷的选考二选一）

逐文件核对 `questions[].score` 求和 vs `index.json` 的 `totalScore`：118 套一致；10 套求和高于总分，超额恰等于该卷选考（二选一）题的分值，且相关题目均已打 `elective: true` 标记：

| 文件 | 求和 | 总分 | 超额 = 选考题分值 |
|---|---|---|---|
| `2022-jia-science-math.json` | 160 | 150 | 10（Q22/Q23 选做题二选一，各 10 分） |
| `2022-yi-science-math.json` | 160 | 150 | 10（同上） |
| `2023-jia-math-wen.json` | 160 | 150 | 10（同上） |
| `2023-jia-physics.json` | 125 | 110 | 15（Q13/Q14 选修 3-3/3-4 二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-biology.json` | 105 | 90 | 15（Q11/Q12 选考二选一，各 15 分；已打 `elective: true`） |
| `2024-jia-chemistry.json` | 115 | 100 | 15（Q11/Q12 选修 3/选修 5 二选一，各 15 分） |
| `2024-jia-geography.json` | 110 | 100 | 10（Q14/Q15 选考二选一，各 10 分） |
| `2023-yi-physics.json`（v9.21 新增） | 125 | 110 | 15（Q13/Q14 选考二选一，各 15 分；已打 `elective: true`） |
| `2023-jia-chemistry.json`（v9.21 新增） | 115 | 100 | 15（Q11/Q12 选考二选一，各 15 分；已打 `elective: true`） |
| `2023-jia-geography.json`（v9.21 新增） | 110 | 100 | 10（Q14/Q15 选考二选一，各 10 分；已打 `elective: true`） |

v9.21 新增的其余 4 套（辽宁物理、辽宁生物、重庆物理、2023 上海物理）分值求和均与总分完全一致（15/25/15/20 题，各 100 分）。

### v9.21 遗留复核（本基线内状态，见 §7）

- 热力学第一定律口径：仍核销成立（v9.20 fix）。两端现均为高中口径 ΔU=Q+W，iOS `True3DViews.swift:4848`、Android `True3DView.kt:4091`（`thermo1` 分支；行号与 v9.21 一致，未变）；默认 Q=200、W=−120 时 ΔU=80 J。
- 有氧呼吸 ATP 数：仍核销成立（v9.20 fix）。`bio-respiration` steps 第 ④ 条现写“32 ATP；旧版教材曾作 38 ATP，现行取 32 ATP”（三镜像 `demo-true3d-batch7.json:379`）。
- Android efield 读数 `r` 缺省值：仍核销成立（v9.19 fix）。两分支现均为 `p("r", 0.5)`（Android `:4369`、`:4376`），与 iOS、数据默认 `r=0.5` 一致；默认 E = 9×10⁹×2×10⁻⁶/0.5²/1000 = 72 kV/m，两端同值（本轮 `phys-efield-lines` 抽查再次复算确认）。
- 向量组读数兜底默认值：v9.21 fix 已对齐两处——`vector-dot`/`vector-angle` 读数兜底现均为 bx=3、by=0（iOS `:5199`/`:5203`、Android `:4637`/`:4643`，注释“v9.21：兜底 bx/by 与向量组数据默认一致（b=(3,0)）；旧版 (1,2)”）；`chart-arith-sum` 读数兜底 d=1（iOS `:5218`、Android `:4668`）与数据默认 d=1 一致。但兜底值 (3,0) 实际只与 `math-vector-proj` 的数据默认 b=(3,0) 一致，与 `math-vector-dot` 自身数据默认 b=(2,2)、`math-vector-angle` 自身数据默认 b=(1,3) 仍不一致；且 builder 侧向量组兜底仍为旧值 bx=1、by=2（iOS `:4158`、Android `:3551`–`:3552`，与 `math-vector-add` 的数据默认一致）。三处均为两端一致、live 值取自数据，无 live 影响；是否按模型各自对齐由 fix lane 定夺（v9.21 遗留，见 §7 观察项 4）。
- `conic-chord` 读数兜底 r=2 与数据默认 r=4 不一致（iOS `:5157`、Android `:4571`，两端一致，live 值取自数据；按数据默认 l=2√15≈7.75，按兜底 l=2√3≈3.46）。与 v9.21 观察项 3 同类；是否对齐由 fix lane 定夺（v9.21 遗留，见 §7 观察项 3）。

## 7. 新增返工清单

**0 项。** 抽查 32/32 通过；程序化审计 0 真问题；O1–O3 回归全部通过；语文 live 残留 0；PENDING 对账一致（本轮修正记账过期注记 1 行，见 §6）。

观察项（非返工，不立项）：

1. `phys-interference` 的 Δx=Lλ/d 按代码口径为示意值：数据参数 L=30（读数标 cm）、λ=1、d=5（读数标 mm），若按量纲换算 Δx 应为 30 cm × 1 / 5 mm = 60 mm = 6 cm，数值恰与代码结果 6.0 cm 一致；但 λ 未标单位，公式本身是双缝干涉 Δx=Lλ/d 的示意化用法。两端同式同文案，非矛盾；若求量纲严格，可由 fix lane 在数据 `note` 中补 λ 单位，本线不立项。
2. `phys-efield-lines` 的读数在 Q<0 时取 |Q| 算 E 的大小、文案写“向内收敛”，与默认分支（+Q）的“向外辐射”对称；与数据 `note` 一致，非问题。
3. `conic-line-circle` 读数兜底 r=2、d=1 与数据默认 r=3、d=1 不一致（两端一致，live 值取自数据；按数据默认 d<r：相交，按兜底 d<r：相交，结论相同）。与 `conic-chord`（r=2 vs 数据 4）同类，是否对齐由 fix lane 定夺，本线不立项。
4. 向量组兜底值分层不一致（见 §6 遗留复核）：读数兜底 (3,0) 只与 `vector-proj` 的数据默认一致，builder 兜底 (1,2) 只与 `vector-add` 的数据默认一致，`vector-dot`（b=(2,2)）与 `vector-angle`（b=(1,3)）各自的数据默认在两端均无兜底与之对应。均为两端一致、live 值取自数据，无 live 影响；v9.21 遗留待 fix lane 定夺，本线不重复立项。
5. `chem-hbond`/`chem-h2s`/`chem-co2` 的 shape 字面量在代码中 0 命中：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（v9.16 已说明），非缺失；`chem-galvanic-ext` 同理（`electro3d` 的 `t` 驱动三电池共用分支）。
6. `phys-collision`/`phys-decay`/`bio-mitosis-3d` 为单形状场景（builder 不按 shape 分支），均是设计如此，不是缺失（与 v9.21 观察项 5 同类）。
7. `standingWave` 波速默认 v=100 m/s（两端同式，Android 读数明示“v = 100 m/s”）：弦振动示意值，不是声速 340 m/s；`soundLambda` 另用 340 m/s，两处各司其职，无矛盾。
8. O2 的 10 个场景字母行内容为“无”（见 §3 O2），开关仍有可见变化；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已说明）。
9. `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外），真机上若显杂乱可再议。
10. 5 个 `func` 表达式的定义域/渐近线采样点由两端求值器按设计跳过（见 §4），非数据错误。
11. 抽查样本池枯竭：物理未抽过的模型仅剩 0 个（本轮 7 个全新 + 1 个复抽已抽完，全库 47 个在 v9.17–v9.22 六轮样本表中已全部覆盖）；生物全库 19 个亦早已抽遍。下一轮若仍按“每科 8 个、与前五轮零重叠”抽，物理与生物均无全新样本可选，需协调人定抽查口径（放宽重叠轮次、缩减样本数，或改为按返工项+随机复抽）。
12. `question-manifest.json` 三份内容不同（v9.21 遗留“待定夺”）：本轮实测三份 md5 完全一致（`3dee35582f4b5` 起），该遗留已闭环——三份文件内容相同，无需再定夺。文件本身为题库清单（`builtin` 向量题库 119 道 + `downloadable` 各科练习包），与语文无关。
13. 未编译、未真机验证：O1–O3 的 v9.14 代码改动自合入后未在本线重新编译验证；坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机确认（默认关的坐标系不影响默认视图）。

## 8. 改动清单

- 新增 `shared-data/demo-packs/V922-REVIEW.md`（本文件）
- 修正 `shared-data/papers-structured/PENDING.md` L145 注记 1 行（53/105/121 → 60/98/128，见 §6；仅 `shared-data` 一份，无三镜像副本）
- 未改：模型代码（`ios/…/True3DViews.swift`、`android/…/True3DView.kt` 等）、全部数据文件（`demo-*.json`、`papers-structured/*.json`、`papers-index.json`、`mock-papers/*`）、其他记账文件（`mock-papers/README.md`、`mock-papers/index.json` 的 `batch` 日志）、`app/`（v8.3）、18 道三电荷题相关文件、地理 2D 模型
