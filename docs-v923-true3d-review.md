# StudyBot v9.23 Lane B：真 3D 抽查复核报告

- 基线：`origin/main = 99ecf9a7`（v9.22 已合入）。分支 `v923-intake`；worktree `app-native-v923-intake`
- 范围：只读复核 + 报告文件 + 审计脚本（`v923-papers-work/v923_3d_audit.py`）；模型代码与数据内容未改；
  18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D，0 真问题；
  O1–O3 回归全部通过；语文零残留见 Lane B 主报告（本文件不重复）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。
  本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。必查返工项全部在内：氢键（`chem-hbond`）、离子晶格
（`chem-mgo`、`chem-graphite`、`chem-nacl`）、DNA（`bio-dna`）、光合作用
（`bio-photosynthesis`）、神经脉冲（`bio-nerve`）、有丝分裂（`bio-mitosis-3d`）。
**数学、化学 16 个为全新样本**（此前 v9.17–v9.22 六轮均未抽过）；
**物理、生物 16 个全部为复抽**（见下段说明）：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 数学（全新） | `math-sphere-frustum-3d`、`math-solid-cylinder-unfold`、`math-solid-cone-unfold`、`math-solid-sphere-section`、`math-conic-tangent`、`math-chart-sum-geo`、`math-chart-freq-line`、`math-func-cos` | 通过 |
| 化学（全新） | `chem-so2`、`chem-pcl3`、`chem-c2h4`、`chem-c2h2`、`chem-h2o2`、`chem-nh3`、`chem-o2`、`chem-n2` | 通过 |
| 物理（复抽） | `phys-field-composite-3d`、`phys-groove-momentum-3d`、`phys-lorentz`、`phys-kepler`、`phys-hooke`、`phys-harmonic`、`phys-newton2`、`phys-pendulum` | 通过（全部复抽） |
| 生物（复抽） | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-gene-expression`、`bio-mendel`、`bio-immunity`、`bio-ecosystem` | 通过（全部复抽） |

物理复抽说明：物理全库 47 个模型，v9.17–v9.22 六轮已抽遍全部 47 个，本轮已无全新样本可选。
故 8 个全部复抽 v9.17 最老样本（六轮前首抽），其中 `phys-lorentz` 在 v9.22 已复抽过一次，
本轮再次复抽（距今最久的 v9.17 样本中唯一在 v9.22 被复抽过的，余 7 个为 v9.17 后首次复抽）。

生物复抽说明：生物全库仅 19 个模型，v9.17–v9.22 六轮已抽遍全部 19 个，本轮已无全新样本可选。
故 8 个全部复抽：必查 4 项（每轮必查）+ v9.17 非必查 4 项
（`bio-gene-expression`、`bio-mendel`、`bio-immunity`、`bio-ecosystem`，均为 v9.17 首抽，
v9.22 复抽的是 v9.18 的 4 项）。本轮生物 8 个均在此明示为复抽，不声称是新样本。

**样本池总账（v9.17–v9.23 七轮累计）**：物理 47/47、生物 19/19 已抽完；数学 63/69（剩 6 个未抽）；
化学 36/50（剩 14 个未抽）；未抽清单见 §7 观察项 1。下一轮数学、化学仍有全新样本；
物理、生物继续复抽最老样本，需协调人定抽查口径（见 §7 观察项 2）。

逐项核对点（抽查项均在代码与数据中核实）：

- 圆台/正四棱台外接球（`math-sphere-frustum-3d`，shape `frustum`）：`sphere3d`/`frustum` 分支两端均在位；
  默认 R=2、r=1、h=3 时球心距下底 x=(1−4+9)/6=1.0、外接球半径 R=√(4+1)=√5≈2.24（见 §2）；
  内切球条件“母线 l=R+r 时 r球=h/2”与课本一致（默认 l=√((2−1)²+3²)=√10≈3.16≠3，故默认无内切球）。
- 圆柱/圆锥侧面展开（`math-solid-cylinder-unfold`、`math-solid-cone-unfold`）：`solid3d` 下两分支两端均在位；
  默认 r=2、h=3 时圆柱展开矩形长 2πr、宽 h，S侧=2πrh≈37.70；圆锥母线 l=√(r²+h²)≈3.61、
  S侧=πrl≈22.65、扇形圆心角 θ=2πr/l≈200°（见 §2）。
- 球的截面（`math-solid-sphere-section`）：`solid3d` 下该分支两端均在位；默认 R=3、d=1 时
  截面圆半径 r=√(R²−d²)=√8≈2.83；d=0 时为大圆（半径 R），与 `desc` 一致（见 §2）。
- 圆的切线（`math-conic-tangent`）：`curve3d` 下该分支两端均在位；“切线 ⊥ 过切点的半径”
  为切线定义性质，`desc`/`steps` 表述无误；默认 r=3、k=1 时切线 y=x±3√2（切点 (±3/√2, ∓3/√2)，
  数据未写具体切点，无可证伪项）。
- 等比数列前 n 项和（`math-chart-sum-geo`）：`curve3d` 下该分支两端均在位；默认 a1=1、q=2、n=10 时
  Sn=1·(1−2¹⁰)/(1−2)=1023；`|q|<1 收敛到 a1/(1−q)`、`|q|>1 发散`的 `steps` 表述无误（见 §2）。
- 频率分布折线图（`math-chart-freq-line`）：`curve3d` 下该分支两端均在位；默认组距 w=5 时组数=25/5=5
  （与 `math-chart-freq` 同口径，clamp 3–10 内）；“组中值与频率连线、折线是直方图顶点连线”与课本一致。
- 余弦函数（`math-func-cos`）：`curve3d`/`func` 通用分支两端均在位（`expr` 求值器两端同口径）；
  默认 y=cos x，y(0)=1、y(π)=−1、最大值 1、周期 2π；“余弦曲线是正弦曲线左移 π/2”与课本一致（见 §2）。
- 二氧化硫 / 三氯化磷 / 乙烯 / 乙炔 / 过氧化氢 / 氨 / 氧气 / 氮气（`chem-so2` 等 8 个，本轮新抽）：
  `mol3d` 通用渲染（同 `chem-hbond` 设计，shape 字面量 0 命中属设计如此：`buildMol` 两端均直接读
  `atoms`/`bonds` 渲染，不按 shape 分支，与 v9.17–v9.22 口径一致）；原子间距/键角自洽——
  SO₂：S=O=1.43 Å（标准 1.43 Å）、O—S—O=119.0°（标准 119.3°）、双键 `bonds` type 2；
  PCl₃：P—Cl=2.04 Å（标准 2.04 Å）、Cl—P—Cl=100.0°（标准约 100°）、三角锥形；
  C₂H₄：C=C=1.34 Å（标准 1.34 Å）、C—H=1.09 Å、H—C—H=117.0°（标准约 117°）、平面形；
  C₂H₂：C≡C=1.20 Å（标准 1.20 Å）、C—H=1.06 Å、H—C—C=180°（直线形）、三键 type 3；
  H₂O₂：O—O=1.45 Å（标准 1.48 Å，取整内相符）、O—H=0.96 Å、H—O—O=94.8°（气相标准 94.8°），
  二面角 H—O—O—H=90°（见 §7 观察项 3，非返工）；
  NH₃：N—H=1.01 Å（标准 1.01 Å）、H—N—H=107.0°（标准约 107°）、三角锥形；
  O₂：O=O=1.21 Å（标准 1.21 Å）、双键 type 2；N₂：N≡N=1.10 Å（标准 1.10 Å）、三键 type 3。
  均与 `formula`（折线形/三角锥形/平面形/直线形）一致。
- 复合场（`phys-field-composite-3d`，复抽）：质子默认 v=4×10⁵ m/s、B=0.6 T 时 r=mv/qB≈0.70 cm、
  T=2πm/qB≈109 ns，与数据 `readout` 逐字一致（独立复算见 §2）；E 沿 +x、B 沿 +z 时 E×B 漂移沿 −y，
  与 `phenomenon` 一致；轨迹按 Boris 算法数值积分，非预设动画。`field3d` 场景两端均在位
  （iOS `True3DViews.swift:914`、Android `True3DView.kt:931` 起的场景分发），单形状场景无 shape 键属设计如此。
- 圆槽动量（`phys-groove-momentum-3d`，复抽）：7 阶段（入弧→上升→最高点共速→飞出弧口→空中水平速度保持→
  落回→滑至弧底返回）；校验锚点独立复算——m:M=1:3、v₀=4 m/s 时最高点共速 1.00 m/s；
  v₀=8 m/s 时末态小球 −4.00 m/s、滑块 +4.00 m/s（动量 8 kg·m/s、能量 32 J 两边守恒）；
  最大高度公式 h_max=v₀²/2g·M/(m+M) 由能量守恒推导一致。`groove3d` 场景两端均在位，单形状场景无 shape 键属设计如此。
- 洛伦兹力（`phys-lorentz`，复抽）：`magnet3d`/`lorentz` 分支两端均在位（iOS `:1924`、Android `:1624`）；
  读数两端同式（`lorentzRadiusCm` / `protonPeriodNs`，iOS `:4794`、Android `:4009`）；默认 v=2（×10⁵ m/s）、
  B=0.5 T 时 r≈0.42 cm、T≈131 ns（独立复算，见 §2）。B 向里、v 向右时 F 向上（左手定则），两端文案逐字一致。
- 开普勒（`phys-kepler`，复抽）：`orbit3d`/`kepler` 分支两端均在位；T²/a³=k，默认 a=2 时 T=√8≈2.83（相对单位）；
  太阳在焦点、近日点快远日点慢、扫掠面积相等，三定律表述无误。
- 胡克定律 / 简谐运动 / 牛顿第二定律 / 单摆（`phys-hooke`、`phys-harmonic`、`phys-newton2`、`phys-pendulum`，复抽）：
  默认 k=100、x=0.2 时 F=20 N；A=0.3、T=2 时 v_max=Aω≈0.94 m/s；F=10、m=2 时 a=5 m/s²；
  L=1 时 T=2π√(l/g)≈2.01 s（见 §2）。`phys-pendulum` 的 shape 字面量在代码中 0 命中：
  `pendulum3d` 是单形状场景，`buildPendulum()` 不按 shape 分支（iOS `:932`、Android `:920`），
  是场景本身即摆的设计，不是缺失（v9.17 已说明）。
- DNA（`bio-dna`，必查返工项，复抽）：每对转 36°（iOS `:4342` 组合组，`ang = i·π/5`；Android `:3692` 同式）、
  螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；`bio3d`/`dna` 分支两端均在位
  （builder iOS `:4342`、Android `:3692`；读数 iOS `:5271` 起、Android `:4739`）。
- 光合作用（`bio-photosynthesis`，必查返工项，复抽）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对
  （C 6、H 12、O 18，两边相等）；4 阶段（光反应→暗反应→产物积累→全过程），光反应在类囊体供 ATP 与 NADPH、
  暗反应在叶绿体基质；`bio3d`/`photosynthesis` 分支两端均在位（builder iOS `:4474`、Android `:3769`；
  读数 iOS `:5313`、Android `:4802`）。
- 神经冲动（`bio-nerve`，必查返工项，复抽）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；
  4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致；突触处电信号→化学信号→电信号；
  `bio3d`/`nerve` 分支两端均在位（builder iOS `:4548`、Android `:3828`；读数 iOS `:5309`、Android `:4793`）。
- 有丝分裂（`bio-mitosis-3d`，必查返工项，复抽）：`mitosisReadouts` 两端同表（iOS `:543`、Android `:524`）——
  间期 46 条染色体、92 条染色单体、DNA 2C→4C；中期 46 条着丝粒排赤道板；后期着丝粒分裂、染色体数暂时加倍为 92 条；
  末期每子细胞 46 条、2C。`mitosis3d` 场景两端均在位（iOS `:917` 分发、`:1307` `buildMitosis`；
  Android `:905` 分发、`:1137` `buildMitosis`；读数 iOS `:4786`、Android `:4001`），单形状场景，无 shape 键属设计如此。
- 基因表达 / 孟德尔 / 免疫 / 生态系统（`bio-gene-expression`、`bio-mendel`、`bio-immunity`、`bio-ecosystem`，复抽）：
  转录在细胞核、翻译在核糖体、密码子 64 种；F₂ 高:矮 = 3:1、基因型 DD:Dd:dd = 1:2:1；
  体液免疫主角抗体、细胞免疫主角效应 T 细胞、记忆细胞二次应答更快更强；
  生态系统 = 生物群落 + 非生物环境、生产者→消费者→分解者。四项 `bio3d` 分支两端均在位，文案与课本一致。
  `bloodTypeCross` 两端同表（iOS `:604`、Android `:572`），默认 father=1（IAi）、mother=4（ii）→ 子代 A 型 : O 型 = 1:1，
  与 `formula` 一致（本轮未抽 `bio-blood-type`，仅核对读数表仍在位）。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条，
  `phys-groove-momentum-3d` 为 7 条；全库 185 个模型 `steps` 均 ≥3 条，见 §4）。

## 2. 公式独立复算（默认参数，16 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `math-sphere-frustum-3d` 圆台外接球 | R=2、r=1、h=3 | x=1.00、R球=√5≈2.24 | x=(r²−R²+h²)/2h、R=√(R²+x²)，两端同式 |
| `math-solid-cylinder-unfold` 圆柱展开 | r=2、h=3 | S侧=2πrh≈37.70 | S侧=2πrh，两端同式 |
| `math-solid-cone-unfold` 圆锥展开 | r=2、h=3 | l≈3.61、S侧=πrl≈22.65 | l=√(r²+h²)、S侧=πrl，两端同式 |
| `math-solid-sphere-section` 球截面 | R=3、d=1 | r=√8≈2.83 | r=√(R²−d²)，两端同式 |
| `math-chart-sum-geo` 等比求和 | a1=1、q=2、n=10 | Sn=1023 | Sn=a1(1−qⁿ)/(1−q)，两端同式 |
| `math-chart-freq-line` 频率折线 | w=5 | 组数 5、频率之和 =1 | 组数 =25/w（clamp 3–10），两端同式 |
| `math-func-cos` 余弦函数 | a=1、b=1、c=0 | y(0)=1、y(π)=−1、最大值 1、周期 2π | y=a·cos(bx)+c，两端求值器同口径 |
| `phys-field-composite-3d` 复合场 | v=4×10⁵ m/s、B=0.6 T（质子） | r≈0.70 cm、T≈109 ns | r=mv/qB、T=2πm/qB，两端读数同式 |
| `phys-lorentz` 洛伦兹力 | v=2×10⁵ m/s、B=0.5 T | r≈0.42 cm、T≈131 ns | r=mv/qB、T=2πm/qB，两端同式 |
| `phys-kepler` 开普勒 | a=2 | T=√a³≈2.83（相对单位） | T²/a³=k，两端同式 |
| `phys-hooke` 胡克定律 | k=100、x=0.2 | F=20 N | F=kx，两端同式 |
| `phys-harmonic` 简谐运动 | A=0.3、T=2 | v_max=Aω≈0.94 m/s | x=A·sin(ωt)，两端同式 |
| `phys-newton2` 牛顿第二定律 | F=10、m=2 | a=5 m/s² | a=F/m，两端同式 |
| `phys-pendulum` 单摆 | L=1、θ=5° | T≈2.01 s | T=2π√(l/g)，两端同式 |

化学分子键长/键角复算见 §1（SO₂ 1.43 Å/119.0°、PCl₃ 2.04 Å/100.0°、C₂H₄ 1.34 Å/117.0°、
C₂H₂ 1.20 Å/180°、H₂O₂ 1.45 Å/94.8°、NH₃ 1.01 Å/107.0°、O₂ 1.21 Å、N₂ 1.10 Å）。
生物公式复算见 §1（血型 1:1、有丝分裂 46/92/2C→4C、光合配平、静息 −70 mV/峰值 +30 mV）。

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行除外；总 26 行含定义）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处
  （iOS `:954`、`:1412` 的 `coords` 节点）= 27/27；Android `axesDraws(` 调用点 25 处（总 26 行含定义）
  + 同两处手工 `coords` = 27/27。行号与 v9.22 完全一致（本基线内无代码改动，本分支亦未动 3D 代码）。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、
  Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注）。
  `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5116` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景
  （`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `lattice3d` 下 8 个晶格 shape 子分支
  （`nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）与 `else` 兜底。本轮抽查的 `mol3d`（元素符号钉在原子球旁）
  与 `lattice3d` 子分支均在覆盖内。
- `True3DReadout`（`True3DView.kt:5171` 起）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，
  开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，
  原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化
  （提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，
  iOS `True3DViews.swift:4331` 起、Android `True3DView.kt:3681` 起均为 `case "dna", "dna-replication"`；
  其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），
  两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支；
  Android 另有 1 处 `m.data.shape ?: "dna"` 兜底默认值，不计入分支）。
  本轮样本中 `dna`（组合组）、`gene-expression`（iOS `:4397`）、`photosynthesis`（iOS `:4485`）、
  `nerve`（iOS `:4578`）、`mendel`、`immunity`、`ecosystem` 七组均在抽查覆盖内。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、
  Android `True3DView.kt:3675`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用
  在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

## 4. 程序化审计（全部 185 个真 3D，脚本 `v923-papers-work/v923_3d_audit.py`，只读；与 v9.22 脚本同口径）

- 模型总数 185（物理 47、数学 69、化学 50、生物 19），batch 文件 7 个（13+10+35+31+28+50+18），无重复 id。
- 结构审计 0 错误：全部 185 个 `name`/`data.scene` 在位；`data.steps` 均 ≥3 条；
  全部 `params` 均有 k/label/def；`mol3d` 的 `bonds` 索引全部在 `atoms` 范围内。
- 11 个模型无 `data.shape`，全部为单形状场景（设计如此，非缺失）：
  `field3d`×1（`phys-field-composite-3d`）、`reaction3d`×6（`chem-rxn-*`）、
  `mitosis3d`×1（`bio-mitosis-3d`）、`groove3d`×1（`phys-groove-momentum-3d`）、
  `drop3d`×1（`phys-freefall`）、`efield3d`×1（`phys-efield`）——场景本身即模型，不按 shape 分支。
- 抽查 32 个模型的 scene 字符串两端均在位；shape 字面量除 9 处设计如此的 0 命中外全部两端在位：
  8 个 `mol3d`（`buildMol` 直接读 `atoms`/`bonds` 渲染）与 `phys-pendulum`（单形状场景）。
- 读数接线：`git diff origin/main -- shared-data/demo-packs ios/StudyBot/True3DViews.swift android/.../True3DView.kt`
  为空（本分支未动 3D 代码与数据），v9.22 的“读数函数覆盖全部 27 个场景、两端清单完全一致”结论复核成立，
  未重复逐行比对。
- 默认机位口径未变：iOS `True3DSceneView.defaultCamera`（默认 (5.4, 4.9, 7.2)→(0, 0.7, 0)，
  圆槽 (6.2, 5.9, 8.6)→(0.1, 1.0, 0)）、Android `True3DRenderer`（azimuth 0.6 rad、elevation 0.44 rad、
  distance 11 / 圆槽 12.5），与 v9.22 记录一致。

## 5. 本轮新增锁定的行为（无代码改动，均为复核确认）

1. 化学 8 个全新分子模型的键长/键角与标准值逐项相符（§1），`mol3d` 通用渲染口径再次确认。
2. 数学 8 个全新模型的公式与默认参数独立复算全部通过（§2），其中 `math-sphere-frustum-3d` 的
   内切球条件（l=R+r 时 r球=h/2）与 `math-solid-cone-unfold` 的扇形圆心角（θ=2πr/l）首次复核。
3. 物理/生物 16 个复抽模型与 v9.17–v9.22 的复算结果逐项一致，无漂移。

## 6. 未验证 / 仍需真机验证的事项

1. 未编译（本地无 Xcode/Android SDK）；未做真机验证；所有“通过”均为代码与数据静态核对结论。
2. 120 fps、液态玻璃质感、触摸手势、Dynamic Type 溢出等 iOS 27 HIG 体验项不在本线核查范围，需她在真机上验。
3. 演示空间（zhen-3dmo-xing-xiao-guo-yan-shi）的渲染把关流程未变：她点头之前不许往 App 里塞新模型；
   本轮 16 个全新样本（数学 8 + 化学 8）的数据与代码早已在 App 内（v9.22 基线已含），本轮只做复核，未新增模型。

## 7. 观察项（非返工，供协调人定夺）

1. **未抽样本余量**（以本轮审计脚本对 V917–V922 六轮样本表的比对为准）：
   数学剩 6 个未抽（`math-func-exp-decay`、`math-func-poly-quad`、`math-conic-line-ellipse`、
   `math-chart-regression`、`math-chart-median`、`math-conic-section`）；
   化学剩 14 个未抽（`chem-ch4`、`chem-c2h6`、`chem-crystal`、`chem-fe-cuso4`、`chem-mg-hcl`、
   `chem-photosynthesis`、`chem-respiration`、`chem-salt-hydrolysis`、`chem-esterification`、
   `chem-benzene-nitration`、`chem-corrosion`、`chem-nitric-acid`、`chem-seawater`、`chem-rate-energy`）。
   下一轮数学、化学仍有全新样本可选。
2. **物理、生物样本池已抽完**：下一轮物理、生物继续复抽最老样本（v9.18 样本为下一批最老），
   或协调人定新口径（如按场景类型轮换、或改抽读数默认值与数据默认值不一致的已知观察项回归）。
3. **H₂O₂ 二面角 90°**：`chem-h2o2` 的 H—O—O—H 二面角为 90°，气相平衡值约为 111.5°；
   键长（O—O 1.45 Å、O—H 0.96 Å）与键角（H—O—O 94.8°）均与标准值相符，90° 为示意性简化
   （常见课本画法亦取 90° 左右的扭曲构象），不立返工，仅记录。
4. **v9.22 遗留观察项未变**（本线无关，未动）：读数兜底默认值与数据默认值不一致
   （`conic-line-circle` r=2/d=1 vs 数据 r=3/d=1、`conic-chord` 同类）；`decay3d` 自带 N–t 曲线坐标轴
   与开关坐标架并存；10 个场景字母行内容为“无”；两处 iOS/Android 拍照解题分歧见拍照解题文档。
5. 本分支未合入 main，合入由协调人统一做。
