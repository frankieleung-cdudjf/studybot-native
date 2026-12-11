# StudyBot v9.17 Lane E：真 3D 抽查复核 + 语文零残留 + PENDING 一致性报告

- 基线：`origin/main = d5a2026`（v9.16 final）；分支 `v917-review`；worktree `app-native-v917-review`
- 范围：只读复核 + 报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 430 行命中逐项分类，与 v9.16 的 404 行差额 +26 行全部可解释）；PENDING 对账全部一致（95 = 95 = 95，2163 题，95 + 131 = 226），**本轮无记账修正**（v9.16 Lane B 的 4 套山东卷记账均已在位）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格（`chem-mgo`、`chem-graphite`、`chem-nacl`）、DNA（`bio-dna`）、光合作用（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。其余 25 个与 v9.16 样本零重叠（返工项本身除外）：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-field-composite-3d`、`phys-groove-momentum-3d`、`phys-lorentz`、`phys-kepler`、`phys-hooke`、`phys-harmonic`、`phys-newton2`、`phys-pendulum` | 通过 |
| 数学 | `math-sphere-tetra-3d`、`math-solid-cone`、`math-solid-tetra`、`math-func-quadratic`、`math-conic-ellipse`、`math-vector-add`、`math-chart-binomial`、`math-conic-circle-std` | 通过 |
| 化学 | `chem-hbond`、`chem-mgo`、`chem-graphite`、`chem-h2o`、`chem-benzene`、`chem-nacl`、`chem-electrolysis-water`、`chem-rxn-haber-3d` | 通过 |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-gene-expression`、`bio-mendel`、`bio-immunity`、`bio-ecosystem` | 通过 |

逐项核对点（抽查项均在代码与数据中核实）：

- 复合场（`phys-field-composite-3d`，本轮重点重算）：质子默认 v=4×10⁵ m/s、B=0.6 T 时 r = mv/qB ≈ 0.70 cm、T = 2πm/qB ≈ 109 ns，与数据 `readout` 逐字一致（独立复算见 §2）；E 沿 +x、B 沿 +z 时 E×B 漂移沿 −y，与 `phenomenon` 一致；轨迹按 Boris 算法数值积分，非预设动画。`field3d` 场景两端均在位（iOS `True3DViews.swift:914`、Android `True3DView.kt:931` 起的场景分发）。
- 圆槽动量（`phys-groove-momentum-3d`）：7 阶段（入弧→上升→最高点共速→飞出弧口→空中水平速度保持→落回→滑至弧底返回）；校验锚点独立复算——m:M=1:3、v₀=4 m/s 时最高点共速 1.00 m/s；v₀=8 m/s 时末态小球 −4.00 m/s、滑块 +4.00 m/s（动量 8 kg·m/s、能量 32 J 两边守恒）；最大高度公式 h_max = v₀²/2g · M/(m+M) 由能量守恒推导一致。`groove3d` 场景两端均在位。
- 洛伦兹力（`phys-lorentz`）：`magnet3d`/`lorentz` 分支两端均在位（iOS `:1924`、Android `:1624`）；读数两端同式（`lorentzRadiusCm` / `protonPeriodNs`，iOS `:4794`、Android `:4009`）；默认 v=2（×10⁵ m/s）、B=0.5 T 时 r ≈ 0.42 cm、T ≈ 131 ns（独立复算，见 §2）。B 向里、v 向右时 F 向上（左手定则），两端文案逐字一致。
- 开普勒（`phys-kepler`）：`orbit3d`/`kepler` 分支两端均在位；T²/a³=k，默认 a=2 时 T=√8≈2.83（相对单位）；太阳在焦点、近日点快远日点慢、扫掠面积相等，三定律表述无误。
- 胡克定律 / 简谐运动 / 牛顿第二定律 / 单摆：`track3d`/`hooke`（默认 k=100、x=0.2 → F=20 N）、`wave3d`/`harmonic`（A=0.3、T=2 → v_max=Aω≈0.94 m/s）、`track3d`/`newton`（默认形状，两端均以 `"newton"` 为默认 shape：iOS `:2547`、Android `:2154`；F=10、m=2 → a=5 m/s²）、`pendulum3d` 单形状场景（`buildPendulum()` 不按 shape 分支，iOS `:932`、Android `:920`；默认 L=1 → T=2π√(1/g)≈2.01 s，摆角 5° ≤ 10° 在小角近似内）。四项分支与读数两端均在位。
- 正四面体外接/内切球（`math-sphere-tetra-3d`）：默认 a=2 时 R=a√6/4≈1.22、r=a√6/12≈0.41、R:r=3:1；球心在底面中心上方 h/4 处（h=a√(2/3)，h/4=r），与 `phenomenon` 一致。`sphere3d`/`tetra` 分支两端均在位。
- 圆锥 / 正四面体体积（`math-solid-cone`、`math-solid-tetra`）：默认 r=2、h=4 时 V=16π/3≈16.76、母线 l=√20≈4.47；a=3 时 V=√2/12·27≈3.18、R=3√6/4≈1.84、r=R/3。`solid3d`/`cone`、`solid3d`/`tetra` 分支两端均在位；`solidVolume` octa/pyramid 等分支与 v9.16 口径一致（本轮未重抽）。
- 二次函数 / 椭圆 / 向量加法 / 二项分布 / 圆标准方程：`math-func-quadratic`（顶点式 y=a(x−b)²+c，默认顶点 (0,0)，对称轴 x=b）；`math-conic-ellipse`（a=3、b=2 → c=√5≈2.24，焦点在长轴上，到两焦点距离之和 2a）；`math-vector-add`（默认 a=(2,1)、b=(1,2) → a+b=(3,3)、|a+b|≈4.24）；`math-chart-binomial`（n=10、p=0.5 → E(X)=5、D(X)=2.5、P(X=5)=252/1024≈0.246）；`math-conic-circle-std`（圆心 (0,0)、r=3）。`curve3d` 下 `func`/`conic-ellipse`/`vector-add`/`chart-binomial`/`conic-circle-std` 分支两端均在位。
- 氢键几何（`chem-hbond`，本轮重点重算）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；水分子键角由坐标向量点积算得 104.49°（与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`chem-h2o` 同口径独立重算：O–H = 0.96 Å、键角 104.47°。`mol3d` 的 shape 字面量（`hbond`/`h2o`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染，不按 shape 分支（与 v9.16 口径一致）；`chem-benzene` 例外：`beaker3d` 中按 shape 特判（iOS `:3748/3762/3847`、Android `:3252/3265/3318`），C—C = 1.39 Å、C—H = 1.09 Å，六边形边长与半径一致。
- 离子晶格（`chem-mgo`、`chem-nacl`、`chem-graphite`）：`latticeInfo` 两端同表核对——MgO a=421 pm、配位 6、Mg²⁺ 4/O²⁻ 4、ρ=3.58（独立复算 3.59，有效数字内相符）；NaCl a=563 pm、配位 6、Na⁺ 4/Cl⁻ 4、ρ=2.16（独立复算约 2.17，差值来自边长取整，标准值即 2.16）；石墨层间距 335 pm、层内 C—C 142 pm、键角 120°、ρ=2.26；与数据 `note`/`formula` 逐字一致。`lattice3d` builder 分支两端均在位。
- 电解水（`chem-electrolysis-water`）：`electro3d`/`electrolysis-water` 分支两端均在位；2H₂O = 2H₂↑ + O₂↑（通电），阴极 2H⁺ + 2e⁻ = H₂↑、阳极 4OH⁻ − 4e⁻ = 2H₂O + O₂↑，H₂:O₂ 体积比 2:1，配平与电极判断均无误。
- 合成氨（`chem-rxn-haber-3d`）：`reaction3d` 通用分支（无 shape，特指合成塔装置与试剂）；N₂ + 3H₂ ⇌ 2NH₃（高温高压、铁触媒），放热反应升温左移、加压右移，勒夏特列表述无误。
- DNA（`bio-dna`）：每对转 36°（iOS `:4353` 注释“每对转 36°”，`ang = i·π/5`；Android `:3702` 同式）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；5 阶段文案与双螺旋结构一致。
- 光合作用（`bio-photosynthesis`）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→CO₂ 固定→C₃ 还原→产物输出），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质。
- 神经冲动（`bio-nerve`）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号。
- 有丝分裂（`bio-mitosis-3d`）：`mitosisReadouts` 两端同表——间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位。
- 基因表达 / 孟德尔 / 免疫 / 生态系统（`bio-gene-expression`、`bio-mendel`、`bio-immunity`、`bio-ecosystem`）：转录在细胞核、翻译在核糖体、密码子 64 种；F₂ 高:矮 = 3:1、基因型 DD:Dd:dd = 1:2:1；体液免疫主角抗体、细胞免疫主角效应 T 细胞、记忆细胞二次应答更快更强；生态系统 = 生物群落 + 非生物环境、生产者→消费者→分解者。四项 `bio3d` 分支两端均在位，文案与课本一致。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条，`phys-groove-momentum-3d` 为 7 条；全库 201 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，16 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-field-composite-3d` 复合场 | v=4×10⁵ m/s、B=0.6 T（质子） | r≈0.70 cm、T≈109 ns；E×B 沿 −y | r=mv/qB、T=2πm/qB，两端读数同式 |
| `phys-groove-momentum-3d` 圆槽 | m=1、M=3、v₀=4 / 8 | 共速 1.00 m/s；末态 −4.00 / +4.00 m/s（动量、能量守恒） | 弧面约束动力学数值积分（RK），锚点与数据 `readout` 一致 |
| `phys-lorentz` 洛伦兹力 | v=2（×10⁵ m/s）、B=0.5 T（质子） | r≈0.42 cm、T≈131 ns | `lorentzRadiusCm` / `protonPeriodNs`，两端同式 |
| `phys-kepler` 开普勒 | a=2 | T=√a³≈2.83（相对单位） | T²/a³=k，两端同式 |
| `phys-hooke` 胡克定律 | k=100、x=0.2 | F=20 N | F=kx，两端同式 |
| `phys-harmonic` 简谐运动 | A=0.3、T=2 | v_max=Aω≈0.94 m/s | x=A·sin(ωt)，两端同式 |
| `phys-newton2` 牛顿第二定律 | F=10、m=2 | a=5 m/s² | a=F/m，两端同式 |
| `phys-pendulum` 单摆 | L=1、θ=5° | T≈2.01 s | T=2π√(l/g)，两端同式 |
| `math-sphere-tetra-3d` 正四面体外接球 | a=2 | R≈1.22、r≈0.41、R:r=3:1 | R=a√6/4、r=a√6/12，两端同式 |
| `math-solid-cone` 圆锥 | r=2、h=4 | V≈16.76、l≈4.47 | V=⅓πr²h、l=√(r²+h²)，两端同式 |
| `math-solid-tetra` 正四面体 | a=3 | V≈3.18、R≈1.84 | V=√2/12·a³、R=√6/4·a，两端同式 |
| `math-func-quadratic` 二次函数 | a=1、b=0、c=0 | 顶点 (0,0)、对称轴 x=0 | y=a(x−b)²+c，两端求值器同口径 |
| `math-conic-ellipse` 椭圆 | a=3、b=2 | c=√5≈2.24、到两焦点距离之和 2a=6 | c=√(a²−b²)，两端同式 |
| `math-vector-add` 向量加法 | a=(2,1)、b=(1,2) | a+b=(3,3)、\|a+b\|≈4.24 | 分量相加，两端同式 |
| `math-chart-binomial` 二项分布 | n=10、p=0.5 | E=5、D=2.5、P(X=5)≈0.246 | P(X=k)=C(n,k)p^k(1−p)^(n−k)，两端同式 |
| `math-conic-circle-std` 圆标准方程 | r=3、a=0、b=0 | 圆心 (0,0)、半径 3 | (x−a)²+(y−b)²=r²，两端同式 |

化学/生物公式复算见 §1（氢键 104.49°、水 104.47°、苯 C—C 1.39 Å、MgO ρ≈3.59、NaCl ρ≈2.17、光合作用配平、孟德尔 3:1 / 1:2:1、二项分布已列入上表）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行除外，行号 1031/1220/1310/1674/1921/2086/2397/2453/2546/2728/2830/2986/3087/3137/3188/3231/3290/3349/3533/3617/3741/3879/3948/3978/4324）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处 = 27/27；Android `axesDraws(` 调用点 25 处（行号 994/1080/1140/1443/1621/1758/2051/2094/2153/2260/2367/2491/2577/2629/2665/2701/2751/2802/3002/3157/3247/3330/3370/3397/3674）+ 同两处手工 `coords` = 27/27。与 v9.16 的行号清单完全一致，未变。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注，iOS `True3DViews.swift:763–769`、Android `True3DView.kt:4940–4947`）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5101` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支（`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。
- `True3DReadout`（`True3DView.kt:5148` 起）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4342`、Android `True3DView.kt:3691` 均为 `case "dna", "dna-replication"`；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。注：本轮初查曾因正则只抓单值 case 而误数 iOS 为 17 组，已改按函数区间逐行核对纠正，`phototropism`（iOS `:4609`）、`protein`（iOS `:4635`）均在位。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3674`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

### 读数接线抽查（本轮新增核对）

- 读数函数全区间机械比对：iOS `True3DReadoutView`（`True3DViews.swift:4700` 起）、Android `true3DReadouts`（`True3DView.kt:3936` 起）各自覆盖全部 27 个真 3D 场景字符串，0 缺失、两端清单完全一致（此前 v9.16 的“27/27”结论复核成立；本轮初查因窗口截断曾误数，已改按函数全区间核对纠正）。
- 抽查 32 个模型的 scene/shape 接线：32 个场景字符串两端均在位；shape 字面量除 3 处设计如此的 0 命中外（`pendulum` 单形状场景、`hbond`/`h2o` 的 `mol3d` 通用渲染，见 §1 与 §7）全部两端在位。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v917_audit.py`，只读；与 v9.16 脚本同口径，仅换 worktree 路径）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.16 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.14 口径一致）。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：默认参数下 14 个求值通过；5 个在采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.16 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4504`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.14 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **430 行，全部已分类，live 残留 0**。与 v9.16 的 404 行差额 **+26 行，逐项可解释，无任何新增 live 残留**：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 274 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916-REVIEW.md`（24/21/17/16/15）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 75 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 33 | 模拟卷 `index.json` 三镜像各 5 行（批次说明中的“语文零新增”删除声明）+ 6 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 6 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 版本日志（历史） | 15 | `shared-data/mock-papers/README.md`：v9.5–v9.16 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖与测试 | 11 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt` 各 1 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916Test.kt` 各 1–2 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md` 各 1 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |

差额 +26 行的构成（逐项核对）：`V916-REVIEW.md` 自身 +15 行（该报告写于 v9.16 测量之后，故未计入 404 行）+ v9.16 Lane C 模拟卷 3 套 × 三镜像 +9 行（2026 哈三中四模生物、2026 榆林三模生物、2022 广东学考模拟地理，各 1 行“语文零新增”声明）+ `PhotoSolveProtocolV916Test.kt` +1 行 + 模拟卷 README 版本日志 +1 行（v9.16 Lane C 条目）。合计 15+9+1+1 = 26，与 404 → 430 一致。

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 7 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V914-NO-CHINESE 各 1 行；v9.16 时为 6 行，本轮 +1 行即 `V916-REVIEW.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 0 个数据文件（命中仅为 `V97/V99-NO-CHINESE-REVIEW.md` 与 `shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md` 三份复核报告文件本身，无语文数据文件） |

补充：`shared-data/papers-index.json` 489 条（paper 268 + answer 221），分科物理 291、化学 51、数学 46、地理 37、生物 35、英语 29，**语文科目条目 0**；其中 mock 条目 47 条，与模拟卷 `index.json` 的 `totals.searchIndexEntries: 47` 一致。`shared-data/papers-structured/index.json` 已结构化 95 套 / 2163 题，语文 0；`shared-data/mock-papers/index.json` 41 套，分科数学 9、物理 7、地理 6、生物 7、英语 4、化学 8，语文 0。Swift 源码中 `语文` 0 命中；Kotlin 命中 9 行均为上表 #6 的 OCR 依赖与测试注释/断言，无语文科目逻辑。

## 6. PENDING.md 一致性（对账结果：全部一致；本轮无记账修正）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 95 条 = `index.json` 95 套 = 数据文件 95 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.16 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2163` = `count` 字段求和 2163 = 各数据文件 `questions` 数组长度求和 2163 = 客观题 1683 + 主观题 480 = 2163；分科题数：物理 860、数学 377、英语 729、化学 107、地理 53、生物 37（合计 2163） |
| 待结构化 | 226 − 95 = 131；“待结构化”节实为 131 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `papers-structured/index.json` md5 完全一致（`08ff7b4eb8e18f235d3385be0f642672`）；三份 `mock-papers/index.json` md5 亦完全一致（`2f1951b5445a00e97b04e8ffacc84990`）；三份 `papers-index.json` md5 亦完全一致（`32dbbb2774f38e5898c0540b6a680cef`） |
| 模拟卷 | `mock-papers/index.json`：41 套 / 结构化 621 题（`totals.structuredPapers: 33` = 结构化数据文件 33 个；`perSubject` 分科结构化题数 103+176+92+87+84+79 = 621；距每科 5000 道目标合计差 29379 道） |

计数口径说明（与 v9.16 一致，未变）：直接对全文数 `- ` 行会得到 263——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“待结构化”节共 164 行 = 33 行标注“已结构化”的历史留痕 + 131 行未结构化；33 行历史留痕中有 32 行标题与“已结构化”节逐字一致，另 1 行“2024 北京卷化学”与上节“2024 北京化学”为同一套卷标题异写；131 行未结构化与“已结构化”节 0 重叠。95 + 131 = 226，与目标总数一致。

记账检查（本轮 0 处修正）：v9.16 Lane B 的 4 套山东卷记账均已在位——滚动日志最新一条为 v9.16 Lane B（95 套 / 2163 题 / 剩余 131 套），“已结构化”节含 2024 山东物理/化学/生物/地理 4 条（各注 90 分钟、题数 18/20/25/19），节标题已为“95 套 / 2163 题”、“待结构化”节标题已为“131 套”。全文 “243” 出现 18 次，全部位于第 3 行历史滚动日志（v9.5/v9.6 当时的 243 套状态及随后 243→227→226 的两次扣减记录），是历史记录而非过期记账，不改。

### 分值求和审计（新增多路核对，7 处“超分”全部可解释，非数据错误）

逐文件核对 `questions[].score` 求和 vs `paper.totalScore`：88 套一致；7 套求和高于总分，超额恰等于该卷选考（二选一）题的分值，`answerNote` 均已明示二选一：

| 文件 | 求和 | 总分 | 超额 = 选考题分值 |
|---|---|---|---|
| `2022-jia-science-math.json` | 160 | 150 | 10（Q22/Q23 选做题二选一，各 10 分） |
| `2022-yi-science-math.json` | 160 | 150 | 10（同上） |
| `2023-jia-math-wen.json` | 160 | 150 | 10（同上） |
| `2023-jia-physics.json` | 125 | 110 | 15（Q13/Q14 选修 3-3/3-4 二选一，各 15 分） |
| `2024-jia-biology.json` | 105 | 90 | 15（Q11/Q12 选考二选一，各 15 分） |
| `2024-jia-chemistry.json` | 115 | 100 | 15（Q11/Q12 选修 3/选修 5 二选一，各 15 分） |
| `2024-jia-geography.json` | 110 | 100 | 10（Q14/Q15 选考二选一，各 10 分） |

其中 2024 全国甲卷生物/地理两套即 v9.17 遗留所称“分值”项：经核对不是分值错误，是理综/文综抽离卷的选考二选一结构（只计一题分）；本线不改数据，如需在 PENDING 或 `answerNote` 中补一句显式说明，由 fix lane 定夺。

### 遗留未修项（不属本线，记录在案）

- `papers-index.json` 中 2024 山东化学/生物/地理的 paper 与 answer 条目共 6 条仍标 `duration: 75`，实际均为 90 分钟（山东物理 2 条已标 90，无出入；三镜像 md5 一致，故三端同错）。结构化 `index.json` 中四套山东卷 `duration` 均为 90 且 `answerNote` 已注明“待修正”。本线按任务只改报告与 PENDING 记账，未动 `papers-index.json`；修正归 v9.17 fix lane。

## 7. 新增返工清单

**0 项。** 抽查 32/32 通过；程序化审计 0 真问题；O1–O3 回归全部通过；语文 live 残留 0；PENDING 对账一致（本轮无记账修正，见 §6）。

观察项（非返工，不立项）：

1. `chem-hbond` / `chem-h2o` 的 shape 字面量在代码中 0 命中：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（v9.16 已说明），非缺失；`chem-galvanic-ext` 同理（`electro3d` 的 `t` 驱动三电池共用分支）。
2. `phys-pendulum` 的 shape 字面量在代码中 0 命中：`pendulum3d` 是单形状场景，`buildPendulum()` 不按 shape 分支（iOS `:932`、Android `:920`），是场景本身即摆的设计，不是缺失。
3. O2 的 10 个场景字母行内容为“无”（见 §3 O2），开关仍有可见变化；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已说明）。
4. `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外），真机上若显杂乱可再议。
5. 5 个 `func` 表达式的定义域/渐近线采样点由两端求值器按设计跳过（见 §4），非数据错误。
6. 未编译、未真机验证：O1–O3 的 v9.14 代码改动自合入后未在本线重新编译验证；坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机确认（默认关的坐标系不影响默认视图）。
7. `papers-index.json` 山东三科时长 75 分钟标错 6 条未修（见 §6），归 v9.17 fix lane。

## 8. 改动清单

- 新增 `shared-data/demo-packs/V917-REVIEW.md`（本文件）
- 未改：`PENDING.md`（本轮对账一致，无修正）、模型代码（`ios/…/True3DViews.swift`、`android/…/True3DView.kt` 等）、全部数据文件（`demo-*.json`、`papers-structured/*.json`、`papers-index.json`、`mock-papers/*`）、`app/`（v8.3）、18 道三电荷题相关文件、地理 2D 模型
