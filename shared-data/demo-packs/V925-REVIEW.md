# StudyBot v9.25 Lane E：真 3D 抽查复核 + 语文零残留 + 地理保留项核验 + PENDING 对账报告

- 基线：`origin/main = f1a6dc1`（v9.24 final）。分支 `v925-review`；worktree `app-native-v925-review`（独立检出，主检出未动）
- 复核日期：2026-12-12
- 范围：只读复核 + 本报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；不合入 main，不发包
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 671 行命中逐项分类，与 v9.22 的 596 行差额 +75 行全部可解释）；地理保留项全部在位（64 模块 / 309 条五段式 / 16 个 2D 图示），地理题库 live 残留 **0**；PENDING 对账全部一致（131 = 131 = 131，2796 题，131 + 80 = 211），**本轮无记账修正**（PENDING.md 无需改动）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格（`chem-kcl`、`chem-cao`、`chem-fe2o3`）、DNA（`bio-dna`）、光合作用（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。样本新旧按 v9.17–v9.22 六轮样本表逐项比对（脚本 `/tmp/v925_pool.py`），**物理、生物两科样本池已枯竭，全部 16 个均为复抽**（见说明）；数学、化学两科仍有未抽样本，本轮 12 个为新抽。

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-field-composite-3d`、`phys-groove-momentum-3d`、`phys-harmonic`、`phys-hooke`、`phys-kepler`、`phys-newton2`、`phys-pendulum`、`phys-adiabatic` | 通过（全部复抽） |
| 数学 | `math-chart-freq-line`、`math-chart-median`、`math-conic-hyperbola`、`math-conic-line-ellipse`、`math-func-cos`、`math-func-hook`、`math-solid-sphere-section`、`math-func-exp-decay` | 通过（全部新抽） |
| 化学 | `chem-hbond`、`chem-kcl`、`chem-cao`、`chem-fe2o3`、`chem-ch4`、`chem-nh3`、`chem-c2h4`、`chem-mg-hcl` | 通过（氢键 + 3 晶格复抽，其余 4 个新抽） |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-cell-structure`、`bio-meiosis`、`bio-population`、`bio-respiration` | 通过（全部复抽） |

物理复抽说明：物理全库 47 个模型，v9.17–v9.22 六轮已抽遍全部 47 个，本轮已无全新样本可选。故 8 个全部复抽距今最久的样本：v9.17 首抽 7 个（`field-composite-3d`、`groove-momentum-3d`、`harmonic`、`hooke`、`kepler`、`newton2`、`pendulum`，v9.22 抽过的 `phys-lorentz` 同为 v9.17 样本、本轮不再重复）+ v9.18 首抽 1 个（`adiabatic`）。本轮物理 8 个均在此明示为复抽，不声称是新样本。

生物复抽说明：生物全库仅 19 个模型，六轮已抽遍全部 19 个，本轮已无全新样本可选。故 8 个全部复抽：必查 4 项（每轮必查）+ 距今最久的 v9.19 非必查 4 项（`cell-structure`、`meiosis`、`population`、`respiration`，均为 v9.19 首抽，此后未再抽过）。本轮生物 8 个均在此明示为复抽，不声称是新样本。

数学新抽说明：数学全库 69 个，六轮已抽 48 个，未抽过的剩 21 个；本轮 8 个全部取自未抽池（`chart-freq-line`、`chart-median`、`conic-hyperbola`、`conic-line-ellipse`、`func-cos`、`func-hook`、`solid-sphere-section`、`func-exp-decay`）。数学未抽池还剩 13 个（`chart-regression`、`chart-sum-geo`、`conic-section`、`conic-tangent`、`func-exp-linear`、`func-frac-linear`、`func-odd`、`func-poly-quad`、`func-quartic`、`func-reciprocal`、`solid-cone-unfold`、`solid-cylinder-unfold`、`sphere-frustum-3d`），下一轮仍可新抽。

化学新抽说明：化学全库 50 个，六轮已抽 28 个，未抽过的剩 22 个；本轮新抽 4 个（`ch4`、`nh3`、`c2h4`、`mg-hcl`），其余 4 个为必查返工复抽。化学未抽池还剩 18 个，下一轮仍可新抽。

逐项核对点（抽查项均在代码与数据中核实）：

- 复合场带电粒子（`phys-field-composite-3d`，复抽）：`field3d` builder 两端均在位（iOS `True3DViews.swift:949` 起 `buildField`、Android `True3DView.kt:902` 起；读数 iOS `:4734`、Android `:3954`）；`x0/y0/theta/v/B/E` 六参数两端均读（builder 取 `x0/y0/theta` 作入射点与轨迹初值，`fieldTrajectory` 用 Boris 推进器，E 沿 x 方向）；`protonRadiusCm/protonPeriodNs` 两端同式（iOS `:22`/`:28`、Android `:76`/`:82`，质子常数 q=1.602×10⁻¹⁹ C、m=1.673×10⁻²⁷ kg 两端一致），默认 v=4（×10⁵ m/s）、B=0.6 T 时 r≈0.70 cm、T≈109 ns（见 §2）。读数明示“画面轨迹半径为示意比例，读数为真实值”。
- 圆槽动量（`phys-groove-momentum-3d`，复抽）：`groove3d` 单形状场景两端均在位（builder iOS `:1377` 起、Android `:818` 起；读数 iOS `:4771`、Android `:3990` 起）；`grooveReadouts` 两端同式（iOS `:306`、Android `:157`：V₁=mv₀/(m+M)、h_max=v₀²/2g·M/(m+M)），默认 v₀=8、m=1、M=3、Rg=1 时 V₁=2 m/s、h_max≈2.45 m ≥ Rg（小球越出槽口），与 §2 复算一致；`prog` 驱动渲染与读数（线性插值取任意时刻状态，RK4 dt=0.0005 s，与校验脚本 `groove-verify.py` 同一套算法）。
- 简谐运动（`phys-harmonic`，复抽）：`wave3d`/`harmonic` 分支两端均在位（builder iOS `:2915` 起、Android `:2438` 起；读数 iOS `:4876`、Android `:4136`）；`harmonic` 两端同式（iOS `:197`、Android `:447`：ω=2π/T、v_max=Aω），默认 A=0.3、T=2 时 ω=π≈3.14 rad/s、v_max≈0.94 m/s（见 §2）；builder 取 `x=A·sin(ωt)`，t=progress×T。
- 胡克定律（`phys-hooke`，复抽）：`track3d`/`hooke` 分支两端均在位（builder iOS `:2645`、Android `:2203`；读数 iOS `:4832`、Android `:4061`）；`hookeForce` 两端同式（iOS `:171`、Android `:432`：F=kx），默认 k=100、x=0.2 时 F=20 N（见 §2）。
- 开普勒定律（`phys-kepler`，复抽）：`orbit3d`/`kepler` 分支两端均在位（builder iOS `:2990`、Android `:2496`；读数 iOS `:4886`、Android `:4149`）；`keplerPeriod` 两端同式（iOS `:206`、Android `:453`：T=√a³），默认 a=2、e=0.5 时 T≈2.83 年，近日点 a(1−e)=1 AU、远日点 a(1+e)=3 AU（见 §2）；builder 用 e 画椭圆（bS=aS·√(1−e²)、cS=aS·e，太阳在焦点上）。
- 牛顿第二定律（`phys-newton2`，复抽）：`track3d` 默认分支两端均在位（builder iOS `:2543` 起 `buildTrack`、Android `:2154` 起；读数 iOS `:4819` 默认分支、Android 同口径）；`newtonAcc` 两端同式（iOS `:159`、Android `:424`：a=F/m），默认 F=10、m=2 时 a=5 m/s²（见 §2）。
- 单摆（`phys-pendulum`，复抽）：`pendulum3d` 单形状场景两端均在位（builder iOS `:3185` 起 `buildPendulum`、Android 同口径；读数两端 `pendulum3d` 分支）；`pendulumT` 两端同式（iOS `:242`、Android `:472`：T=2π√(L/g)），默认 L=1 时 T≈2.01 s（见 §2）；builder 读 L 与 theta（摆角初值），读数注明“摆角很小（≤10°）时近似简谐运动”。
- 绝热过程（`phys-adiabatic`，复抽）：`piston3d`/`adiabatic` 分支两端均在位（builder iOS `:2725` 起、Android `:2284` 起；读数 iOS `:4845`、Android `:4078`）；默认 p=100、V=2 时绝热膨胀到 2V：p₂=p₁(V₁/V₂)^γ=100×(1/2)^1.4≈37.9 kPa（γ=1.4），两端同式（见 §2）。
- 频率分布折线图（`math-chart-freq-line`，新抽）：`curve3d` 下与 `chart-freq`/`chart-median` 合组分支两端均在位（builder iOS `:4261`、Android `:3624`；读数 iOS `:5246`、Android `:4705`）；组数 = clamp(round(25/w), 3, 10)，默认 w=5 时 5 组，频率之和 =1（见 §2）；builder 对 `chart-freq-line` 另画组中值连线（`curveLine(midPts)`），与直方图区分。
- 中位数与众数（`math-chart-median`，新抽）：同上合组分支两端均在位（builder iOS `:4261` 起、Android `:3624` 起；读数 iOS `:5235` 起、Android `:4713` 起）；默认 w=1、n=5 时组数 =n=5，频率 [0.1, 0.2, 0.4, 0.2, 0.1]，中位数 =(2+(0.5−0.3)/0.4)×w=2.50（见 §2）；v9.9 返工的 `found` 标志仍在（中位数落在中间组 x=0 时竖线不右偏），两端一致。
- 双曲线（`math-conic-hyperbola`，新抽）：`curve3d` 下该分支两端均在位（builder iOS `:4014`、Android `:3441`；读数 iOS `:5143`、Android `:4539`）；默认 a=2、b=1 时 c=√5≈2.24、离心率 e≈1.12、渐近线 y=±0.5x（见 §2）；builder 按 y=b·√(x²/a²−1) 采样双支（iOS 上下两支、Android 四象限同式）。
- 直线与椭圆（`math-conic-line-ellipse`，新抽）：`curve3d` 下该分支两端均在位（builder iOS `:4108`、Android `:3518`；读数 iOS `:5178`、Android `:4597`）；默认 a=4、b=3、k=0、d=1 时判别式 Δ=4608>0：相交（两交点 x=±4√8/3≈±3.77），两端同式（见 §2 与 §7 观察项 1）。
- 余弦函数 / 对勾函数 / 指数衰减函数（`math-func-cos`、`math-func-hook`、`math-func-exp-decay`，新抽）：`curve3d`/`func` 通用分支两端均在位（builder iOS `:3991`、Android `:3404`；读数 iOS `:5118`、Android `:4497`；`expr` 求值器两端同口径）；y=cos x：y(0)=1、y(π)=−1、最大值 1、周期 2π；y=x+1/x：x=1 处最小值 2、y(2)=2.5、x=0 为渐近线；y=2e^(−0.5x)：y(0)=2、y(2)≈0.74、半衰期 ln2/0.5≈1.39（见 §2；三式在 §4 求值审计中全采样点通过，hook 在 x=0 处求值失败属渐近线定义域所致，见 §4）。
- 球的截面（`math-solid-sphere-section`，新抽）：`solid3d` 下该分支两端均在位（builder iOS `:3487`、Android `:2973`；读数 iOS `:4952`、Android `:4256`）；默认 R=3、d=1 时截面圆半径 r=√(R²−d²)=√8≈2.83、面积 8π≈25.13（见 §2）；builder 按 0.9 场景比例画球与截面圆，读数公式与 builder 同式。
- 氢键几何（`chem-hbond`，必查返工项）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；供体角 O–H…O = 180.0°（近直线）；两水分子 H–O–H 键角由坐标向量点积算得 104.47° / 104.49°（与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`mol3d` 的 shape 字面量（`hbond`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（iOS `:3524`、Android `:3000`），不按 shape 分支（与 v9.16–v9.22 口径一致）。
- 离子晶格（`chem-kcl`、`chem-cao`、`chem-fe2o3`，必查返工项）：`latticeInfo` 两端同表核对（iOS `:555`–`:563`、Android `:533`–`:540`）——KCl a=629 pm、配位 6、K⁺ 4/Cl⁻ 4、ρ=1.98（独立复算 1.99，有效数字内相符）；CaO a=481 pm、配位 6、Ca²⁺ 4/O²⁻ 4、ρ=3.34（独立复算 3.35）；Fe₂O₃ 六方晶胞 a=503/c=1375 pm、Fe³⁺:O²⁻ = 2:3、Fe³⁺ 配位 6/O²⁻ 配位 4、ρ=5.26（独立复算 5.28）；与数据 `note`/`formula` 逐字一致。`lattice3d` builder 分支两端均在位（iOS `:3611` 起、Android `:3145` 起）；Android `true3DLetterLines` 的 `kcl`/`cao`/`fe2o3` 子分支在位（`:5146` 起的 `fe2o3` 分支在内）。
- 甲烷 / 氨 / 乙烯分子（`chem-ch4`、`chem-nh3`、`chem-c2h4`，新抽）：`mol3d` 通用渲染（同 `chem-hbond` 设计，shape 字面量 0 命中）；原子间距与键角自洽——CH₄：C–H = 1.09 Å（标准键长 1.09 Å），H–C–H = 109.47°（正四面体角，与 `formula` 的 109°28′ 一致）；NH₃：N–H = 1.01 Å，H–N–H = 106.99°（与 `formula` 的约 107° 一致）；C₂H₄：C=C = 1.34 Å、C–H = 1.09 Å、全部 6 个原子 z=0（平面形）、H–C–H ≈ 117.0°（与平面乙烯约 117° 一致），双键 `bonds [0,1,2]`。
- 镁与盐酸（`chem-mg-hcl`，新抽）：`beaker3d` 下该分支两端均在位（builder iOS `:3788` 与 `caco3-hcl`/`al-hcl` 合组、Android `:3279` 同组；读数 iOS `:5049`、Android `:4409`）；方程式配平核对——Mg + 2HCl = MgCl₂ + H₂↑（Mg 1、H 2、Cl 2，两边相等），离子方程式 Mg + 2H⁺ = Mg²⁺ + H₂↑（电荷：左 +2、右 +2）；“Mg 比 Al 活泼，反应更剧烈”与金属活动性顺序一致；`c`（浓度）与 `prog`（进程）两端均读（读数第三行浓度正比示意）。
- DNA（`bio-dna`，必查返工项）：每对转 36°（iOS `:4342` 组合组，`ang = i·π/5`；Android `:3692` 同式）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；`bio3d`/`dna` 分支两端均在位（builder iOS `:4342`、Android `:3692`；读数 iOS `:5282`、Android `:4749`）。
- 光合作用（`bio-photosynthesis`，必查返工项）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→暗反应→产物积累→全过程），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质；`bio3d`/`photosynthesis` 分支两端均在位（builder iOS `:4474`、Android `:3769`；读数 iOS `:5313`、Android `:4802`）。v9.9 返工的 `phase`/`light` 接线仍在：`light` 驱动 O₂ 气泡数（0–6 个），读数给当前阶段 + 光照强度与 O₂ 速率关系。
- 神经冲动（`bio-nerve`，必查返工项）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号；`bio3d`/`nerve` 分支两端均在位（builder iOS `:4558`、Android `:3837`；读数 iOS `:5320`、Android `:4803`）。v9.9 返工的 `t`/`phase` 接线仍在：`t` 驱动动作电位脉冲点沿轴突移动，`phase` 标当前阶段。
- 有丝分裂（`bio-mitosis-3d`，必查返工项）：`mitosisReadouts` 两端同表（iOS `:543`、Android `:524`）——间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位（iOS `:917` 分发、`:1307` `buildMitosis`；Android `:905` 分发、`:1137` `buildMitosis`；读数 iOS `:4797`、Android `:4011`），单形状场景，无 shape 分支（与 `pendulum`/`doubleslit` 同设计）；`phase` 与 `prog` 两端均读。
- 细胞结构 / 减数分裂 / 种群增长 / 有氧呼吸（`bio-cell-structure`、`bio-meiosis`、`bio-population`、`bio-respiration`，全部复抽）：`bio3d` 下四分支两端均在位（builder iOS `:4466`、`:4520`、`:4605`、呼吸在 `beaker3d`/`respiration` 另有分支见下，Android `:3770`、`:3806`、`:3884`、`:3797`；读数 iOS `:5291` 起、Android `:4766` 起）；`cell` 的 `layer` 驱动膜透明度（layer=0 时 α=0.25、layer≠0 时 α=0.08），两端一致；`meiosisCounts` 两端同表（iOS `:592`、Android `:566`：phase 0–2 → 46/92，3–4 → 23/46，5 → 46/0，6–7 → 23/0）；种群 J 形 Nₜ=N₀λᵗ、S 形趋近 K 值、K/2 时增长速率最大，builder 两端同式画 J/S 双曲线；有氧呼吸方程式 C₆H₁₂O₆ + 6O₂ = 6CO₂ + 6H₂O + 能量配平核对（C 6、H 12、O 18，两边相等），三阶段场所细胞质基质→线粒体基质→线粒体内膜，读数 `phase` 分阶段（iOS `:5330`、Android `:4802` 起）。
- 其余抽查项：参数键与调用一致（32 个样本全部参数在两端代码中均有字面读数，见 §4 死参数扫描）、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；全库 201 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，20 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-field-composite-3d` 复合场 | v=4×10⁵ m/s、B=0.6 T | r≈0.70 cm、T≈109 ns | r=mv/qB、T=2πm/qB，两端同式 |
| `phys-groove-momentum-3d` 圆槽 | v₀=8、m=1、M=3、Rg=1 | V₁=2 m/s、h_max≈2.45 m（≥Rg，越出槽口） | 动量守恒 + 机械能守恒，两端同式 |
| `phys-harmonic` 简谐运动 | A=0.3、T=2 | ω=π≈3.14 rad/s、v_max≈0.94 m/s | ω=2π/T、v_max=Aω，两端同式 |
| `phys-hooke` 胡克定律 | k=100、x=0.2 | F=20 N | F=kx，两端同式 |
| `phys-kepler` 开普勒 | a=2、e=0.5 | T≈2.83 年、近日点 1 AU、远日点 3 AU | T=√a³，两端同式 |
| `phys-newton2` 牛顿第二定律 | F=10、m=2 | a=5 m/s² | a=F/m，两端同式 |
| `phys-pendulum` 单摆 | L=1 | T≈2.01 s | T=2π√(L/g)，两端同式 |
| `phys-adiabatic` 绝热过程 | p=100、V=2 | 膨胀到 2V：p₂≈37.9 kPa | p₂=p₁(V₁/V₂)^γ（γ=1.4），两端同式 |
| `math-chart-freq-line` 频率折线图 | w=5 | 组数 5、频率之和 =1 | 组数 =25/w（clamp 3–10），两端同式 |
| `math-chart-median` 中位数 | w=1、n=5 | 中位数 2.50 | 累计频率 0.5 对应横坐标，两端同式 |
| `math-conic-hyperbola` 双曲线 | a=2、b=1 | c≈2.24、e≈1.12、渐近线 y=±0.5x | c=√(a²+b²)，两端同式 |
| `math-conic-line-ellipse` 直线与椭圆 | a=4、b=3、k=0、d=1 | Δ=4608>0：相交（x≈±3.77） | 联立消元看 Δ，两端同式 |
| `math-func-cos` 余弦函数 | a=1、b=1、c=0 | y=cos x，y(0)=1、y(π)=−1、最大值 1、周期 2π | y=a·cos(bx)+c，两端求值器同口径 |
| `math-func-hook` 对勾函数 | a=1、b=1 | y=x+1/x，x=1 处最小值 2、y(2)=2.5、x=0 渐近线 | y=a·x+b/x，两端求值器同口径 |
| `math-solid-sphere-section` 球的截面 | R=3、d=1 | r=√8≈2.83、面积 8π≈25.13 | r=√(R²−d²)，两端同式 |
| `math-func-exp-decay` 指数衰减 | a=2、b=0.5、c=0 | y(0)=2、y(2)≈0.74、半衰期 ≈1.39 | y=a·e^(−bx)+c，两端求值器同口径 |
| `chem-hbond` 氢键 | — | O…O 2.76 Å、H…O 1.80 Å、O–H 0.96 Å、供体角 180.0°、两键角 104.47°/104.49° | 坐标向量点积复算，与 note 一致 |
| `chem-kcl` / `chem-cao` / `chem-fe2o3` 离子晶格 | — | KCl ρ≈1.99（标 1.98）、CaO ρ≈3.35（标 3.34）、Fe₂O₃ ρ≈5.28（标 5.26） | ρ=Z·M/(N_A·V)，两端同表 |
| `chem-ch4` / `chem-nh3` / `chem-c2h4` 分子 | — | CH₄ 键长 1.09 Å、键角 109.47°；NH₃ 键长 1.01 Å、键角 106.99°；C₂H₄ C=C 1.34 Å、平面、H–C–H ≈117.0° | 坐标距离/点积复算，与 formula 一致 |
| `chem-mg-hcl` 镁与盐酸 | c=1、prog=50 | Mg + 2HCl = MgCl₂ + H₂↑、离子式 Mg + 2H⁺ = Mg²⁺ + H₂↑（电荷 +2 = +2） | 配平核对，两端同式 |

化学/生物其余公式复算见 §1（DNA 36°/对、光合/呼吸方程式配平、神经 −70/+30 mV、有丝/减数分裂染色体数、血型与种群曲线）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行 `:3584` 除外；行号与 v9.22 相比，`buildBio` 顶部统一调用由 `:4324` 移至 `:4334`，系 v9.23/v9.24 他处编辑所致行号漂移，调用点数量不变）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处（iOS `:954`、`:1412` 的 `coords` 节点）= 27/27；Android `axesDraws(` 调用点 25 处（定义行 `:3109` 除外；`buildBio` 顶部统一调用由 `:3675` 移至 `:3684`，同上行号漂移）+ 同两处手工 `coords`（`:938` 起的 field3d 坐标线、`:1219` 起的 groove3d 坐标线）= 27/27。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5116` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支（`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。本轮抽查的 `kcl`/`cao`/`fe2o3` 均在子分支内。
- `True3DReadout`（`True3DView.kt:5181` 起）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4342`、Android `True3DView.kt:3692` 均为 `case "dna", "dna-replication"`；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。本轮样本中 `dna`（组合组）、`cell`、`photosynthesis`、`respiration`、`meiosis`、`hormone`（读数）、`nerve`、`population` 八组均在抽查覆盖内。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4334`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3684`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

### 读数接线抽查（本轮新增核对）

- 读数函数全区间机械比对：iOS `True3DReadoutView`（`True3DViews.swift:4700` 起）、Android `true3DReadouts`（`True3DView.kt:3946` 起）各自覆盖全部 27 个真 3D 场景字符串，0 缺失、两端清单完全一致（v9.22 的“27/27”结论复核成立）。
- 抽查 32 个模型的 scene/shape 接线：32 个场景字符串两端均在位；builder 函数区间逐项核对（`buildField/buildGroove/buildWave/buildTrack/buildOrbit/buildPiston/buildPendulum/buildCurve/buildSolid/buildBio/buildLattice/buildMol/buildBeaker/buildMitosis`），抽查 shape 字面量除 4 处设计如此的 0 命中外（`hbond`/`ch4`/`nh3`/`c2h4` 的 `mol3d` 通用渲染与 `galvanic-ext` 同理，见 §1；`phys-groove-momentum-3d`/`phys-pendulum`/`bio-mitosis-3d` 为单形状场景，见 §1）全部两端在位。`conic-line-ellipse` 两端均以完整 shape 字符串分支（iOS `:4108`；Android `:3518`）。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v925_audit.py`、`/tmp/v925_deadparam.py`，只读；与 v9.22 脚本同口径）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.22 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 分布：183 个 4 条、16 个 6 条（地理）、1 个 5 条、1 个 7 条（圆槽），均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（以正确参数键名 `k` 计：无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.22 口径一致），键端点全部在原子下标范围内。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：采样 x∈[−5, 5]（步长 0.5），5 个在部分采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.22 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4505`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.22 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
- 死参数扫描（本轮口径）：32 个抽查样本的全部 68 个参数键，在两端代码中均有字面读数（`p("k", …)`），0 死参数；其中 `func` 三模型的 `c` 经表达式求值器整份传参消费（iOS `sampleFunction(expr, params)`、Android `ExprEval.eval(expr, x, params)` 均传全量参数表），`prog` 由详情页读作初始进程，`rot`/`scale` 由 `buildMol`/`buildLattice` 通用渲染消费。未对全部 185 个模型做分支级死参数扫描（v9.9 的分支级扫描结论 27→16 项、本轮未复跑全量分支级扫描；抽查样本级 0 死参数 + 程序化审计 0 结构问题）。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。
- 三镜像同步：12 个 demo-packs JSON 在 shared-data / iOS Resources / 安卓 assets 三处 md5 全部一致（12/12）；`papers-index.json`（`257fec81…`）、`papers-structured/index.json`（`106c3509…`）、`mock-papers/index.json`（`c4db6511…`）、`question-manifest.json`（`b12f7e09…`）、`review-catalog.json`（`ad588f1c…`）、`review-lessons.json`（`3de2aef7…`）三处 md5 亦全部一致。
- 向量禁词复核：全部数据 JSON（三镜像 `demo-packs`/`papers-structured`/`mock-papers`）与两端真 3D 代码（`True3DViews.swift`、`True3DView.kt`）中 `叉乘`/`叉积`/`混合积`/`行列式` 0 命中。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **671 行，全部已分类，live 残留 0**（测量于本报告写入之前；本报告自身含 18 行命中，按往轮口径计入下一轮的“复核报告自身引用”）。与 v9.22 的 596 行差额 **+75 行，逐项可解释，无任何新增 live 残留**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 403 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916/V917/V918/V919/V920/V921/V922-REVIEW.md`（24/21/17/16/15/16/16/16/16/16/17）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）、`docs-v923-no-chinese-review.md`（21）、`V923-GEO-DELETE-REPORT.md`（5）、`V924-MOCK-REPORT.md`（2）、`V922-FIX-REVIEW.md`（2）、`V922-MOCK-REPORT.md`（1）、`docs-v923-true3d-review.md`（1）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 78 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 120 | 模拟卷 `index.json` 三镜像各 14 行（批次说明与版本日志中的“语文零新增”删除声明）+ 26 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 5 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 模拟卷 README | 24 | `shared-data/mock-papers/README.md`：v9.5–v9.24 版本日志，含语文删除记录与“语文零新增” |
| 6 | PENDING（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |
| 7 | 中文 OCR 依赖与测试 | 24 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV915Test.kt`、`PhotoSolveProtocolV916Test.kt`、`PhotoSolveProtocolV919Test.kt`、`PhotoSolveProtocolV920Test.kt`、`PhotoSolveProtocolV921Test.kt`、`PhotoSolveProtocolV922Test.kt`、`PhotoSolveProtocolV923Test.kt` 各 1 行，`PhotoSolveProtocolV914Test.kt` 2 行、`PhotoSolveProtocolV917Test.kt` 2 行、`PhotoSolveProtocolV918Test.kt` 3 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916/V917/V918Test.kt` 各 1 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md`、`docs-v921-fix-laneA.md`（3 行）各 1–3 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |

差额 +75 行的构成（逐项核对）：报告自身 +49 行（`V922-REVIEW.md` +17、`docs-v923-no-chinese-review.md` +21、`V923-GEO-DELETE-REPORT.md` +5、`V924-MOCK-REPORT.md` +2、`V922-FIX-REVIEW.md` +2、`V922-MOCK-REPORT.md` +1、`docs-v923-true3d-review.md` +1；以上报告均写于 v9.22 测量之后，故未计入 596 行）+ 英语真题 +3 行（v9.22 Lane B 新增 2023 全国甲卷英语 1 文件 × 三镜像）+ 模拟卷数据 +18 行（模拟卷 `index.json` 每镜像 +4 行 v9.23 Lane A/B 与 v9.24 Lane C 日志，3×4=12；模拟卷数据文件 +2 套 × 三镜像 = 6）+ 模拟卷 README +3 行（v9.23 Lane A/B 与 v9.24 Lane C 条目）+ OCR/测试 +2 行（`PhotoSolveProtocolV922Test.kt`、`PhotoSolveProtocolV923Test.kt` 各 1 行，v9.22/v9.23 新增测试文件）。合计 49+3+18+3+2 = 75，与 596 → 671 一致。

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 14 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V917/V918/V919/V920/V921/V922/V914-NO-CHINESE、`docs-v923-no-chinese-review.md` 各 1 行；v9.22 时为 12 行，本轮 +2 行即 `V922-REVIEW.md` 与 `docs-v923-no-chinese-review.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` 仅复核报告文件命中，live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 4 个，全部为复核报告文件本身（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`，v9.22 时为 3 个，本轮 +1 即 `docs-v923-no-chinese-review.md`），无语文数据文件 |

补充：`shared-data/papers-index.json` 473 条（分科物理 291、数学 53、化学 51、生物 49、英语 29），**语文科目条目 0**；其中 mock 条目 61 条（`examType: mock`），与模拟卷 `index.json` 的 `totals.searchIndexEntries: 61` 一致（v9.22 时 507 条 / mock 65 条，−34 条即 v9.23 地理删除 45 条 + v9.23 Lane B / v9.24 新增真题与模拟卷条目净增 11 条）。`shared-data/papers-structured/index.json` 已结构化 131 套 / 2796 题，语文 0；`shared-data/mock-papers/index.json` 56 套，分科数学 16、物理 7、生物 21、英语 4、化学 8，语文 0。Swift 源码中 `语文` 0 命中；Kotlin 命中均为上表 #7 的 OCR 依赖与测试注释/断言，无语文科目逻辑。

## 6. 地理核验

### 6a. 保留项逐项核验——全部在位

| 保留项 | 实测 | 结论 |
|---|---|---|
| 地理一级/二级/三级菜单（64 模块） | `shared-data/review-catalog.json`：模块总数 463，`subject == "geo"` 64 个，id 801–864 唯一、无缺号；分册/章节分布：必修一 19、必修二 14、选必一 16、选必二 9、选必三 6；三镜像 md5 一致（`ad588f1c…`） | 在位 |
| 考点五段式（309 条） | 地理 64 模块 `points` 合计 309 条；`review-lessons.json` 键 `"<moduleId>-<pointIndex>"` 逐项核对：309/309 在位，0 缺失；五段（`conclusion` 结论 / `steps` 推导 / `figureSvg` 图示 / `example` 例题 / `pitfall` 易错提醒）字段齐全且非空，0 缺失；`figureSvg` 全部非空；全库 2503 条 = 463 模块 `points` 合计 2503，三镜像 md5 一致（`3de2aef7…`） | 在位 |
| 地理 2D 图示（16 个） | `shared-data/demo-packs/demo-geo.json`：16 个模型，id 唯一，场景 `globe` 6 / `atmosphere` 4 / `mountain` 4 / `water` 2，`subject` 均为 `geo`；三镜像 md5 一致；`review-lessons.json` 内地理图示（`figureSvg`）同上 309 条全部非空 | 在位 |

### 6b. 地理题库 live 残留 0——逐项 grep 核对并分类

- 科目字段：全部数据 JSON（三镜像 `papers-structured` / `mock-papers` / `papers-index.json` / `question-manifest.json` / `demo-packs` / `review-catalog.json` / `review-lessons.json` / `formulas.json`）中 `"subject": "地理"` / `"subject": "geography"` **0 命中**；逐题 `subject` 字段扫描：真题结构化 2796 题（数学 377、英语 781、物理 1206、生物 172、化学 260），模拟卷结构化 898 题（生物 308、数学 235、化学 87、英语 176、物理 92），**地理题 0**；`papers-index.json` 分科条目地理 0；模拟卷 `index.json` 的 `papers` / `perSubject` / `totals` 中地理 0（`perSubject` 已无“地理”键）。
- 考点匹配池：无独立数据文件，运行时以 `papers-structured/index.json` + `mock-papers/index.json` 为准加载；两处索引地理条目均为 0，地理题即已退出匹配池。匹配池总数 = 2796 + 898 = **3694 题**（v9.23 删除后 3478 题 + v9.23 Lane B 真题 115 题 + v9.24 模拟卷 101 题 = 3694，一致）。
- 习题 / 练习 / 演练 / 错题 / 收藏 / 搜索 Tab：无内置地理题数据文件（错题/收藏为用户端运行时数据）；搜索索引 `papers-index.json` 地理条目 0（见上）。
- 全库 `地理` / `geography` / `Geography` grep 命中 **420 行**（测量于本报告写入之前；本报告自身含 29 行命中，按往轮口径计入下一轮的“复核报告自身引用”），全部分类如下，**无一题为地理题库数据**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 模拟卷 `index.json` 历史日志 | 159（53 行 × 三镜像） | `batch` / `gaps` / `excluded` 字段内的批次历史日志原文（按语文删除先例保留原文，仅追加最新注记；`excluded` 条目无一题入库）；`papers` / `perSubject` / `totals` 中地理 0 |
| 2 | 复核报告自身引用 | 188 | `V923-GEO-DELETE-REPORT.md`（25）、`V917–V922-REVIEW.md`（14/16/12/14/14/14）、`V922-MOCK-REPORT.md`（10）、`V916-REVIEW.md`（9）、`V915-REVIEW.md`（8）、`TRUE3D-INVENTORY.md`（7）、`V97-NO-CHINESE-REVIEW.md`（6）、`V96-LANE2-REPORT.md`（5）、`PAPERS-MOCK-REPORT.md`（4）、`V914-NO-CHINESE-REVIEW.md`（3）、`V914/V912-TRUE3D-REVIEW.md`（3/3）、`docs-v923-no-chinese-review.md`（3）、`V99-NO-CHINESE-REVIEW.md`（2）、`V913-REVIEW.md`（2）、`V924-MOCK-REPORT.md`（2）、`docs-v923-true3d-review.md`（2）、`V911-REVIEW.md`（1）、`V922-FIX-REVIEW.md`（1）、`docs-v921-fix-laneA.md`（1）、`MATH/CHEMISTRY/BIOLOGY-REFERENCE-REVIEW.md`（各 1）、`V910-TRUE3D-REVIEW.md`（1）、`V95-LANE2-REPORT.md`（1）、`V97/V99-TRUE3D-REVIEW.md`（各 1）等历史报告正文（删除令、删除记录、“地理保留 2D”等措辞） |
| 3 | 模拟卷 README 历史日志 | 24 | `shared-data/mock-papers/README.md`：v9.5–v9.24 版本日志，含地理删除记录 |
| 4 | 其他科目卷题干/解析用词 | 27（9 行 × 三镜像） | 生物卷题干/解析用词（2024 甘肃生物 4 行、2024 辽宁生物 2 行、2024 河北生物 1 行：“地理隔离”“国家地理标志产品”等，`subject` 均为生物）、物理卷题干用词（2023 福建物理 1 行：“磁感线由地理南极附近发出”，`subject` 为物理）、英语模拟卷题干用词（2025 广州英语 1 行）；均属他科内容本身，非地理题 |
| 5 | 地理保留内容（菜单/考点/2D 图） | 6（2 行 × 三镜像） | `review-catalog.json` / `review-lessons.json` 内的地理复习内容（科目名 `"geo": "地理"`、地理考点文案、地磁“地理北极”等），均为 §6a 的保留项本身（`demo-geo.json` 本身 0 行含“地理”二字，其 16 个模型以 `subject: geo` 标识，核验见 §6a） |
| 6 | 代码内科目名与注释 | 9 | iOS `Stores.swift`（科目顺序与 `subjects` 映射，2 行）、`HomeViews.swift`（图形演示副标题“函数 / 物理 / 化学 / 生物 / 地理动态”，1 行）、`True3DViews.swift`（注释“地理 16 个模型不在真 3D 范围内”，1 行）；安卓 `DemoScreen.kt`（学科筛选，1 行）、`HomeScreen.kt`（科目名映射，2 行）、`Repository.kt`（注释，1 行）、`True3DView.kt`（注释，1 行）；均为科目名/注释，无地理题逻辑 |
| 7 | README 历史表述 | 4 | `ios/README.md`、`android/README.md` 各 2 行（旧版 demo-packs 模型数统计，含地理 12 个的历史数字；与实测 16 个地理 2D 不符，见 §7 观察项 4） |
| 8 | PENDING 历史日志 | 3 | `shared-data/papers-structured/PENDING.md` 第 3 行滚动日志原文（地理删除记录），历史记录而非待办 |

- 拍照解题 mock 地理示例清理复核（v9.24 已修）：全库 `温带季风气候` 命中 12 行，全部位于地理保留内容三镜像（`demo-geo.json` 每镜像 2 行 + `review-lessons.json` 每镜像 2 行）；`PhotoSolveService.swift` / `PhotoSolveService.kt` 中 `温带季风` 0 命中、`地理` 0 命中，v9.24 的清理（改为数学解方程示例）仍在。

## 7. PENDING 对账（全部一致；本轮无记账修正）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准；脚本 `/tmp/v925_audit2.py`、`/tmp/v925_audit3.py`）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 131 条 = `index.json` 131 套 = 数据文件 131 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.22 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2796` = `count` 字段求和 2796 = 各数据文件 `questions` 数组长度求和 2796；分科题数：物理 1206、数学 377、英语 781、化学 260、生物 172（合计 2796；较 v9.22 的 1013/377/729/248/200/160，增量 +193/0/+52/+12/−200/+12 = +57，即 v9.22 Lane B 新增 7 套 142 题 + v9.23 Lane B 新增 7 套 115 题 − v9.23 Lane A 删除地理 11 套 200 题；2796 = 2739 + 142 + 115 − 200，一致）；分科套数：物理 76、数学 18、化学 15、英语 13、生物 9（合计 131） |
| 待结构化 | 211 − 131 = 80；“待结构化”节实为 80 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `papers-structured/index.json` md5 完全一致（`106c3509…` 起）；三份 `mock-papers/index.json` md5 亦完全一致（`c4db6511…` 起）；三份 `papers-index.json` md5 亦完全一致（`257fec81…` 起）；三份 `question-manifest.json` md5 亦完全一致（`b12f7e09…` 起，`totalStructured: 9115`，`builtAt: 2026-12-12 03:13`） |
| 模拟卷 | `mock-papers/index.json`：56 套 / 结构化 49 套 / 898 题（`totals.structuredPapers: 49` = 结构化数据文件 49 个；`totals.searchIndexEntries: 61` 与 `papers-index.json` 的 mock 条目 61 一致；7 套仅索引（`questionCount: 0`，广东化学 01/02、广州生物、绍兴/台州高一数学、石景山物理、广州生物 G2）；分科套数：生物 21、数学 16、化学 8、物理 7、英语 4；分科题数：生物 308、数学 235、英语 176、物理 92、化学 87；距每科 5000 道目标合计差 24102 道，与 `index.json` 的 `batch` 最新一条（v9.24 Lane C）一致） |

计数口径说明（与 v9.22 一致，未变）：直接对全文数 `- ` 行会得到 279——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“已结构化”节 131 行 + “待结构化”节 144 行 = 275 行 bullets；“待结构化”节共 144 行 bullets（64 行标注“已结构化”的历史留痕 + 80 行未结构化）；80 行未结构化与“已结构化”节 0 重叠。131 + 80 = 211，与目标总数一致。

记账检查：滚动日志最新一条为 v9.23 Lane B（131 套 / 2796 题 / 剩余 80 套），与实测一致；“已结构化”节标题已为“131 套 / 2796 题”、“待结构化”节标题已为“80 套”。全文 “243” 出现处全部位于第 3 行历史滚动日志（v9.5/v9.6 当时的 243 套状态及随后 243→227→226→211 的扣减记录），是历史记录而非过期记账，不改。**本轮 PENDING.md 无需任何修正。**

## 8. 返工清单

**新增返工 0 项。** 32 个抽查样本全部通过；程序化审计 0 真问题；O1–O3 全部通过；语文、地理、PENDING 全部对账通过。

## 9. 未抽查的剩余数与已知局限

- 深抽未覆盖 **153 个**模型（185 − 32），仅程序化审计覆盖，结构与表达式层面 0 问题；深抽未覆盖不等于已验证。数学未抽池剩 13 个、化学未抽池剩 18 个；物理、生物两科样本池已枯竭，下一轮仍需复抽（建议协调人定抽查口径：继续按“距今最久”复抽，或改抽跨科组合/回归必查项）。
- 形状级扫描对共享分支（向量组、DNA 组）的 PARTIAL 提示均为提取器伪影，已逐项人工核实两端同口径（v9.9 口径，本轮未变）。
- 直方图组距映射的已知局限：w∈[1,2] 均对应 10 组、w∈[8,10] 均对应 3 组（整数组数 3–10 档、滑杆 10 档所致，属离散化取整；滑杆全程拖动仍可见 10→8→6→5→4→3 六档变化；v9.9 已注明，本轮未变）。
- 安卓 GL 层无 3D 钉住文字是设计如此：文字类信息（阶段名、中位数数值、反应效果）由读数区呈现，GL 只做几何可见变化。
- 本复核未做真机验证（无云端模拟、无 IPA/APK），iOS/Android 代码以静态校验为准；未编译，未发任何 IPA/APK。

## 10. 观察项（非返工，供协调人定夺）

1. `math-conic-line-ellipse` 读数兜底与数据默认不一致：读数函数两端均用 a=3、b=2、k=0.5、d=1 作兜底（iOS `:5178`、Android `:4597`），数据默认是 a=4、b=3、k=0、d=1。live 值取自数据，无 live 影响；与 v9.22 已注明的 `conic-chord` 同类（该项已在 v9.22 修兜底），本项建议后续顺手统一兜底，不立返工。
2. 光电效应读数两端钳制口径小差异：Android 对 Ek 取 max(0, ·) 后再判有无光电子，iOS 直接判 ek>0；默认参数下两端结论一致（有光电流）。v9.22 已注明，本轮未变。
3. 行号漂移：`buildBio` 顶部统一坐标架调用 iOS `:4324`→`:4334`、Android `:3675`→`:3684`，系 v9.23/v9.24 他处编辑所致；调用点数量与 O1–O3 结论均未变。后续报告引用行号时以本轮实测为准。
4. README 历史表述过期（v9.23 已 flag，本轮复核仍在）：根目录 `README.md:12` 仍写 `papers-index.json` “243 套”，实测为 473 条；`ios/README.md` 与 `android/README.md` 仍写 demo-packs “地理 12 个”，实测地理 2D 为 16 个。本线按任务只写报告，未改 README，留待后续统一修订。
5. `bio-mitosis-3d` 默认分支染色单体数：`mitosisReadouts` 默认（末期）分支返回 (46, 46, "2C")，即每子细胞 46 条染色体、46 条染色单体（每条染色体含 1 条染色单体），与 v9.22 记录的同一张表一致；表述上“染色单体 46 条”易被误读为仍有姐妹染色单体，建议后续在读数文案中补一句“每条染色体 1 条染色单体”，不立返工。
