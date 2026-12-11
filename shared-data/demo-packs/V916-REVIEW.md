# StudyBot v9.16 Lane E：真 3D 抽查复核 + 语文零残留 + PENDING 一致性报告

- 基线：`origin/main = 0895d78`（v9.15 final）；分支 `v916-review`；worktree `app-native-v916-review`
- 范围：只读复核 + 报告文件；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**（全库 404 行命中逐项分类，与 v9.15 的 387 行差额 +17 行全部可解释）；PENDING 对账全部一致（91 = 91 = 91，2081 题，91 + 135 = 226），**本轮无记账修正**（v9.15 的 3 处修正均已在位）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个。物理 8 个与 v9.15 零重叠；数学 8 个全部新抽；化学含必查返工项氢键几何与离子晶格，另有锌铜置换与原电池；生物含此前返工过的 DNA、光合作用、神经脉冲、有丝分裂，另补减数分裂、呼吸作用、细胞结构：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-parallel`、`phys-ohm`、`phys-em-induction`、`phys-capacitor`、`phys-centripetal`、`phys-photoelectric`、`phys-decay`、`phys-collision` | 通过 |
| 数学 | `math-sphere-cylinder-cone-3d`、`math-solid-octa`、`math-solid-pyramid-quad`、`math-func-exp`、`math-conic-hyperbola`、`math-conic-parabola-up`、`math-vector-dot`、`math-chart-normal` | 通过 |
| 化学 | `chem-hbond`、`chem-mgo`、`chem-graphite`、`chem-zn-cuso4`、`chem-nh3`、`chem-co2`、`chem-galvanic-ext`、`chem-esterification` | 通过 |
| 生物 | `bio-dna`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-meiosis`、`bio-respiration`、`bio-cell-structure`、`bio-dna-replication` | 通过 |

逐项核对点（抽查项均在代码与数据中核实）：

- 氢键几何（`chem-hbond`，本轮重点重算）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å、O–H = 0.96 Å（与 `note` 一致）；两水分子键角由坐标向量点积算得 104.49° / 104.47°（cos ≈ −0.250，与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`chem-nh3` 同口径独立重算：N–H = 1.01 Å、H–N–H = 106.99°（≈107°，与公式标注一致）；`chem-co2`：C=O = 1.16 Å、直线形 180°。`mol3d` 的 shape 字面量（`hbond`/`nh3`/`co2`）在两端代码中 0 命中属设计如此：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染，不按 shape 分支（与 v9.15 口径一致）。
- 离子晶格（`chem-mgo`、`chem-graphite`）：`latticeInfo` 两端同表核对——MgO a=421 pm、配位 6、Mg²⁺ 4/O²⁻ 4、ρ=3.58；石墨层间距 335 pm、层内 C—C 142 pm、键角 120°、ρ=2.26；与数据 `note`/`formula` 逐字一致。`chem-graphite` 的 `lattice3d` builder 分支两端均在位（iOS `True3DViews.swift:3686`、Android `True3DView.kt:3200`）。
- 原电池扩展（`chem-galvanic-ext`）：`electro3d` 读数与 builder 两端均为 `t` 参数驱动的三电池共用分支（t<0.5 铜锌、t<1.5 银锌、否则氢氧燃料电池），默认 t=0 显示铜锌；`note` 所列三式（Zn−2e⁻=Zn²⁺、Zn+Ag₂O+H₂O=Zn(OH)₂+2Ag、2H₂+O₂=2H₂O）与三分支逐式一致。shape 字面量本身在代码中 0 命中，是场景级共用分支的设计，不是缺失（见 §7 观察项 1）。锌铜置换（`chem-zn-cuso4`）与酯化（`chem-esterification`）的 `beaker3d` 分支两端均在位（`zn-cuso4` 命中 iOS 8 处 / Android 5 处；`esterification` 5 处 / 4 处）；离子方程式 Zn + Cu²⁺ = Zn²⁺ + Cu 与酯化可逆式配平均无误。
- DNA（`bio-dna` / `bio-dna-replication`）：每对转 36°（iOS `True3DViews.swift:4353` 注释“每对转 36°”，`ang = i·π/5`；Android `True3DView.kt:3702` 同式 `i * PI / 5`）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；复制分支 4 阶段（解旋→合成新链→两个子代 DNA→半保留复制完成）与半保留复制公式一致。
- 光合作用（`bio-photosynthesis`）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；4 阶段（光反应→CO₂ 固定→C₃ 还原→产物输出），光反应在类囊体供 ATP 与 NADPH、暗反应在叶绿体基质。呼吸作用（`bio-respiration`）对照：C₆H₁₂O₆ + 6O₂ = 6CO₂ + 6H₂O + 能量，三阶段场所（细胞质基质→线粒体基质→线粒体内膜）与课本一致。
- 神经冲动（`bio-nerve`）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV；4 阶段（静息→Na⁺ 内流→峰值→K⁺ 外流复极化）与课本一致。
- 有丝分裂（`bio-mitosis-3d`）与减数分裂（`bio-meiosis`）：`mitosisReadouts` 两端同表——phase 2（中期）46 条染色体、92 条染色单体、DNA 4C；phase 3（后期）92 条、0 染色单体；末期每子细胞 46 条、2C。减数分裂 8 阶段（间期复制→联会→同源染色体分离→2 个次级精母细胞→减二中期→染色单体分开→4 个精细胞→n=23），2n=46 → 复制后 92 条染色单体 → n=23，复制一次、分裂两次。
- 细胞结构（`bio-cell-structure`）：3 阶段（完整细胞→细胞膜打开→细胞器分离展示）；`note`“动物细胞无叶绿体、液泡、细胞壁；植物细胞有”与课本一致。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；`phys-em-induction` 为 5 条；全库 201 个模型 `steps` 均非空，见 §4）。

## 2. 公式独立复算（默认参数，16 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-parallel` 并联 | U=6, R₁=5, R₂=10 | I=1.80 A、I₁=1.20 A、I₂=0.60 A | `parallelReadouts`：I₁=U/R₁、I₂=U/R₂、I=I₁+I₂，两端同式 |
| `phys-ohm` 欧姆定律 | U=6, R=10, Rh=5 | I=0.40 A、U_R=4.0 V | `ohmReadouts`：I=U/(R+Rh)、V=I·R，两端同式 |
| `phys-em-induction` 电磁感应 | n=100, dB/dt=0.5 | 读数显示 n=100、ΔB/Δt=0.5 T/s（E=nΔΦ/Δt，面积参数未建模，读数只列 n 与 ΔB/Δt） | 两端读数文案逐字一致，楞次定律说明一致 |
| `phys-capacitor` 电容器 | C=100 μF, U=6 | Q=600 μC、E=1.8 mJ | `capacitor`：Q=CU、E=½CU²（mJ），两端同式 |
| `phys-centripetal` 向心力 | m=1, ω=3, r=1 | F=9.0 N、v=3.0 m/s | `centripetal`：F=mω²r、v=ωr，两端同式 |
| `phys-photoelectric` 光电效应 | ν=8×10¹⁴ Hz, W₀=2 eV | E_k=1.31 eV | `photoEk`：ν·1e14·4.136e-15−W₀，两端同式 |
| `phys-decay` 衰变 | N₀=1000, T½=5 | t=T½ 时 N=500（进度驱动：t=progress·3T） | `decayN`：N=N₀·(1/2)^(t/T½)，两端同式 |
| `phys-collision` 碰撞 | m₁=m₂=2, v₁=4, mode=0 | 弹性：v₁′=0、v₂′=4（等质量交换速度）；完全非弹性：共速 V=2.00、ΔE_k=8.0 J | `collision` 两端同式 |
| `math-sphere-cylinder-cone-3d` 圆柱/圆锥外接球 | shape=0（圆柱）, r=1, h=3 | R=√3.25≈1.80，内切球无（h≠2r）；shape=1（圆锥）时 R=1.67、内切 r≈0.49 | `cylConeSphere` 两端同式：圆柱 R=√(r²+(h/2)²)、圆锥 R=(r²+h²)/2h、r_in=rh/(r+√(r²+h²)) |
| `math-solid-octa` 正八面体 | a=3 | V=√2/3·27≈12.73 | `solidVolume` octa 分支两端同式 |
| `math-solid-pyramid-quad` 正四棱锥 | a=3, h=4 | V=12.0 | `solidVolume`：V=a²h/3，两端同式 |
| `math-func-exp` 指数函数 | a=1, b=1, c=0 | y=e^x，y(0)=1、y(1)≈2.72 | `expr` a·exp(b·x)+c，两端求值器同口径 |
| `math-conic-hyperbola` 双曲线 | a=2, b=1 | c=√5≈2.24、e≈1.12、渐近线 y=±0.5x | c=√(a²+b²)、e=c/a，两端同式 |
| `math-conic-parabola-up` 抛物线 | p=2 | 焦点 (0, 1)、准线 y=−1 | 焦点 (0, p/2)、准线 y=−p/2，两端同式 |
| `math-vector-dot` 数量积 | a=(3,0), b=(2,2) | a·b=6、θ=45° | a·b=x₁x₂+y₁y₂，两端同式；`vector-angle` 分支 cosθ=0.71→θ=45.0° 与之自洽 |
| `math-chart-normal` 正态分布 | μ=0, σ=1 | 峰值 f(μ)=1/√(2π)≈0.40；μ±σ 约 68% | `normalPDF` 两端同式 |

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder。
- iOS `axesNode(` 调用点 25 处（定义行除外，行号 1031/1220/1310/1674/1921/2086/2397/2453/2546/2728/2830/2986/3087/3137/3188/3231/3290/3349/3533/3617/3741/3879/3948/3978/4324）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处 = 27/27；Android `axesDraws(` 调用点 25 处（行号 994/1080/1140/1443/1621/1758/2051/2094/2153/2260/2367/2491/2577/2629/2665/2701/2751/2802/3002/3157/3247/3330/3370/3397/3674）+ 同两处手工 `coords` = 27/27。与 v9.15 的行号清单一致，未变。
- 接线：坐标架统一进 `coords` 组，由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords"`、Android `flags.coords`），默认关；详情页三开关独立（坐标系 / 点位字母 / 数值标注，另有“纯模型：一键全关”，iOS `True3DViews.swift:763–769`）。`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5101` 起）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `else` 兜底；`lattice3d` 再按 shape 分支给离子符号（Na⁺/Cl⁻、K⁺/Cl⁻、Ca²⁺/O²⁻、Mg²⁺/O²⁻、Fe³⁺/O²⁻、Ca²⁺/CO₃²⁻、C、Cs⁺/Cl⁻ 与金刚石 C）。
- `True3DReadout`（`True3DView.kt:5148`）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（`kind: .letter` 标注 83 处，由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组，iOS `True3DViews.swift:4342`、Android `True3DView.kt:3691` 均为 `case "dna", "dna-replication"`；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（逐 case 机械比对：iOS 18 组、Android 18 组，无仅一端有的分支）。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3674`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内各为 1 处（即顶部统一调用本身），无 `evolution`/`population` 双份坐标架残留。

### 演示空间标准抽查（本轮新增核对）

- 默认机位：iOS `defaultCamera` 默认 (5.4, 4.9, 7.2)→(0, 0.7, 0)，俯仰角 atan(4.2/9)=25.0°、方位角 36.9°；圆槽 (6.2, 5.9, 8.6)→(0.1, 1.0, 0)，俯仰角 24.8°；Android `True3DRenderer`（azimuth 0.6 rad=34.4°、elevation 0.44 rad=25.2°）——与“正常 3D 斜视角（25° 左右）、360° 自由旋转”标准一致。iOS 轨道相机（allowsCameraControl）自带旋转+缩放+平移，Android 双指拖动平移由渲染器 targetOff 实现（与 v9.15 口径一致）。
- 读数接线：iOS `True3DReadoutView` 读数 `switch` 覆盖全部 27 个真 3D 场景；Android `true3DReadouts` 同样覆盖 27 个场景（逐场景机械比对，两端清单完全一致）。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v916_audit.py`，只读；与 v9.15 脚本同口径，仅换 worktree 路径）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。全部数字与 v9.15 完全一致。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.14 口径一致）。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：默认参数下 14 个求值通过；5 个在采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误（与 v9.15 完全相同的 5 个）：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4504`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.14 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
- 场景：全库 31 个场景（地理 4 个 + 真 3D 27 个），与 O1 口径一致。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **404 行，全部已分类，live 残留 0**。与 v9.15 的 387 行差额 **+17 行，逐项可解释，无任何新增 live 残留**：复核报告自身 +16（`V915-REVIEW.md` 16 行，系 v9.15 合入 main 的新报告文件）+ 中文 OCR 测试 +1（`PhotoSolveProtocolV915Test.kt` 1 行，v9.15 新增测试文件）：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 259 | `V911/V913/V97/V99-NO-CHINESE-REVIEW.md`、`V912/V910/V914/V915/V99-TRUE3D-REVIEW.md` 等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题/模拟卷内容 | 84 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”“Chinese husband”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 4 | 索引批注 | 15 | `shared-data/mock-papers/index.json`（三镜像各 5 行）：“语文零新增（已彻底删除，本线只做 6 科）”删除声明、“全科打包 zip（82K，含语文）”来源包构成说明、“同场语文卷”来源说明，均非科目条目 |
| 5 | 版本日志（历史） | 14 | `shared-data/mock-papers/README.md` 第 31–44 行：v9.5–v9.14 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖 | 10 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV914Test.kt`、`PhotoSolveProtocolV915Test.kt` 各 1–2 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md` 各 1 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、第 287–289 行 v9.3 备注（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` 字面命中 6 行，全部位于复核报告正文（报告引用该检查模式本身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 0 个数据文件（命中仅为 `V97/V99-NO-CHINESE-REVIEW.md` 与 `V914-NO-CHINESE-REVIEW.md` 三份复核报告文件本身，无语文数据文件） |

补充：`shared-data/papers-index.json` 486 条（paper 265 + answer 221），分科物理 291、化学 51、数学 46、地理 36、生物 33、英语 29，**语文科目条目 0**；`shared-data/papers-structured/index.json` 已结构化 91 套 / 2081 题，语文 0；`shared-data/mock-papers/index.json` 38 套，分科数学 9、物理 7、地理 5、生物 5、英语 4、化学 8，语文 0。Swift/Kotlin 源码中 `语文` 0 命中（中文 OCR 相关文件除外，见 #6）。

## 6. PENDING.md 一致性（对账结果：全部一致；本轮无记账修正）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 91 条 = `index.json` 91 套 = 数据文件 91 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余；目录另有 `index-additions-math.json` 与 `index-additions-papers.json` 两个索引条目片段文件，非试卷数据文件，v9.15 同口径已排除） |
| 题数 | `index.json` 的 `totalQuestions: 2081` = `count` 字段求和 2081 = 各数据文件 `questions` 数组长度求和 2081 = 客观题 + 主观题求和 2081；分科题数：物理 842、数学 377、英语 729、化学 87、地理 34、生物 12（合计 2081） |
| 待结构化 | 226 − 91 = 135；“待结构化”节实为 135 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `index.json` md5 完全一致（`facdc67fccdb2d76531d07f57bc71542`，与 v9.15 相同）；三份 `mock-papers/index.json` md5 亦完全一致（`39e06d4d9ad2108ca544de64a2f455fa`） |
| 模拟卷 | `mock-papers/index.json`：38 套 / 结构化 583 题（`totals.structuredPapers: 30` = 结构化数据文件 30 个；`perSubject` 分科结构化题数 103+92+73+52+176+87 = 583，与 v9.15 一致） |

计数口径说明（与 v9.15 一致，未变）：直接对全文数 `- ` 行会得到 172——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“待结构化”节共 168 行 = 33 行标注“已结构化”的历史留痕 + 135 行未结构化；33 行历史留痕中有 32 行标题与“已结构化”节逐字一致，另 1 行“2024 北京卷化学”与上节“2024 北京化学”为同一套卷标题异写；135 行未结构化与“已结构化”节 0 重叠。91 + 135 = 226，与目标总数一致。

记账检查（本轮 0 处修正）：v9.15 的 3 处修正均已在位——第 6 行注记已为“不在 226 套索引内”、批次 1 小标题已标注“本批 7 套已全部结构化（见上节）”、待结构化节下已有 v9.15 记账注（第 108 行）；滚动日志最新一条仍为 v9.14 Lane B（91 套 / 2081 题 / 剩余 135 套），与当前状态一致；全文除第 3 行历史滚动日志外无任何 “243” 残留（该行日志如实记录 v9.5/v9.6 当时的 243 套状态及随后 243→227→226 的两次扣减，是历史记录而非过期记账，不改）。

## 7. 新增返工清单

**0 项。** 抽查 32/32 通过；程序化审计 0 真问题；O1–O3 回归全部通过；语文 live 残留 0；PENDING 对账一致（本轮无记账修正，见 §6）。

观察项（非返工，不立项）：

1. `chem-galvanic-ext` 的 shape 字面量在代码中 0 命中：三电池共用 `electro3d` 的 `t` 驱动分支（见 §1），两端实现逐字一致，是场景级共用分支的设计，不是缺失；默认 t=0 显示铜锌，与 `note` 首式一致。
2. `mol3d` 的 shape 字面量（`hbond`/`nh3`/`co2` 等）在代码中 0 命中：`buildMol` 两端均直接读 `atoms`/`bonds` 渲染（v9.15 已说明），非缺失。
3. O2 的 10 个场景字母行内容为“无”（见 §3 O2），开关仍有可见变化；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已说明）。
4. `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外），真机上若显杂乱可再议。
5. 5 个 `func` 表达式的定义域/渐近线采样点由两端求值器按设计跳过（见 §4），非数据错误。
6. 未编译、未真机验证：O1–O3 的 v9.14 代码改动自合入后未在本线重新编译验证；坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机确认（默认关的坐标系不影响默认视图）。

## 8. 改动清单

- 新增 `shared-data/demo-packs/V916-REVIEW.md`（本文件）
- 未改：模型代码（`ios/…/True3DViews.swift`、`android/…/True3DView.kt` 等）、全部数据文件（`demo-*.json`、`papers-structured/*.json`、`mock-papers/*`）、`PENDING.md`（本轮对账一致，无修正）、`app/`（v8.3）、18 道三电荷题相关文件、地理 2D 模型
