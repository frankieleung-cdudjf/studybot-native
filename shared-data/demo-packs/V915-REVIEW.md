# StudyBot v9.15 Lane E：真 3D 抽查复核 + 语文零残留 + PENDING 一致性报告

- 基线：`origin/main = 8c885b1`（v9.14 final）；分支 `v915-review`；worktree `app-native-v915-review`
- 范围：只读复核 + 报告文件 + `PENDING.md` 记账修正；模型代码与数据内容未改；18 道三电荷题、v8.3（`app/`）均未动；地理 16 个 2D 模型未动
- 结论：抽查 **32 个全部通过（0 新增返工）**；程序化审计覆盖全部 185 个真 3D + 16 个地理 2D，0 真问题；O1–O3 回归全部通过；语文 live 残留 **0**；PENDING 对账全部一致（91 = 91 = 91，2081 题，91 + 135 = 226）
- 未做：未编译（本地无 Xcode/Android SDK，本线也未尝试编译）；无真机，未做真机验证。本报告所有“通过”均为代码与数据静态核对结论，不是真机效果结论。

## 1. 抽查样本与结果（分层 32 个，0 返工）

按科 × 场景分层抽，每科 8 个，含此前返工过的氢键几何、光合作用、神经脉冲、离子晶格、DNA：

| 学科 | 抽查模型（8 个/科） | 结果 |
|---|---|---|
| 物理 | `phys-field-composite-3d`、`phys-groove-momentum-3d`、`phys-series`、`phys-lorentz`、`phys-bfield`、`phys-lens-concave`、`phys-refraction`、`phys-freefall` | 通过 |
| 数学 | `math-sphere-cuboid-3d`、`math-sphere-tetra-3d`、`math-sphere-frustum-3d`、`math-func-cos`、`math-conic-ellipse`、`math-vector-add`、`math-solid-tetra`、`math-func-quadratic` | 通过 |
| 化学 | `chem-hbond`、`chem-nacl`、`chem-crystal`、`chem-zn-cuso4`、`chem-benzene`、`chem-h2o`、`chem-electrolysis-water`、`chem-photosynthesis` | 通过 |
| 生物 | `bio-dna`、`bio-dna-replication`、`bio-photosynthesis`、`bio-nerve`、`bio-mitosis-3d`、`bio-meiosis`、`bio-gene-expression`、`chem-protein`（bio3d） | 通过 |

逐项核对点（抽查项均在代码与数据中核实）：

- 氢键几何（`chem-hbond`，本轮重点重算）：原子坐标自洽——O…O = 2.76 Å、H…O = 1.80 Å（与 `note` 一致）；O–H 键长 0.96 Å；两水分子键角均由坐标算得 104.5°（向量点积 cos = −0.250，与 `note` 的 104.5° 一致）；氢键以 `bonds` 第 5 条 `[1, 3, 0]`（type 0 = 虚线）表示，非化学键。`chem-h2o` 同口径：O–H 0.96 Å、键角 104.5°。苯（`chem-benzene`）：C 环半径 1.39，相邻 C–C 距 1.39（正六边形边长 = 半径），C–H 1.09，均与标准值一致。
- 离子晶格（`chem-nacl/kcl/cao/mgo/fe2o3/caco3/graphite/crystal`）：画的是晶格非单个分子；`latticeInfo` 两端同表核对：NaCl a=563 pm、配位 6、Na⁺ 4/Cl⁻ 4、ρ=2.16；KCl 629 pm；MgO 421 pm；CaO 481 pm；CsCl 412 pm/配位 8、金刚石 357 pm/配位 4；石墨层间距 335 pm。`chem-crystal` 的 `t` 参数切 CsCl/金刚石，读数走 `latticeInfo(shape:)` 表。
- DNA（`bio-dna` / `bio-dna-replication`）：每对转 36°（iOS `True3DViews.swift` 注释“每对转 36°”，`ang = i·π/5`）、螺距 3.4 nm / 10 对碱基、直径 2 nm；A—T 2 个氢键、G—C 3 个氢键；`nPairs = min(bp, turns·10)`，两端同式。复制分支有解旋/合成/子代 DNA 阶段文案。
- 光合作用（`bio-photosynthesis` 与 `chem-photosynthesis` 两模型并存，场景不同）：方程式 6CO₂ + 6H₂O = C₆H₁₂O₆ + 6O₂ 配平核对（C 6、H 12、O 18，两边相等）；光反应（类囊体，供 ATP 与 NADPH）与暗反应（叶绿体基质，CO₂ 固定与还原）分工与课本一致。
- 神经冲动（`bio-nerve`）：静息电位约 −70 mV（外正内负）、动作电位峰值约 +30 mV，两端读数阶段文案逐字一致（iOS `True3DViews.swift:5306`、Android `True3DView.kt:4790`）；Na⁺ 内流 / K⁺ 外流 / 突触化学信号三段齐全。
- 有丝分裂（`bio-mitosis-3d`）：`mitosisReadouts` 核对——phase 2（中期）46 条染色体、92 条染色单体、DNA 4C；phase 3（后期）92 条、0 染色单体；末期每子细胞 46 条、2C。人体 46 条与课本一致。
- 其余抽查项：参数键与调用一致、读数公式独立复算（见 §2）、步骤文案齐全（32 个样本 `steps` 均为 4 条；全库 201 个模型 `steps` 均非空，见 §4）。

## 2. 公式独立复算（默认参数，14 项全部通过）

| 模型 | 默认参数 | 独立复算 | 代码口径 |
|---|---|---|---|
| `phys-series` 串联 | U=6, R₁=5, R₂=10 | I=0.40 A、U₁=2.0 V、U₂=4.0 V | `seriesReadouts`: I=U/(R₁+R₂) |
| `phys-lorentz` 质子回旋 | v=2×10⁵ m/s, B=0.5 T | r=0.42 cm、T=131 ns | `protonRadiusCm` / `protonPeriodNs`（质子 m=1.67e-27、q=1.60e-19）；T=131 ns 与 v9.14 修正后的清单口径一致 |
| `phys-bfield` 通电导线 | I=5 A, r=5 cm | B=20.0 μT | B=μ₀I/(2πr) |
| `phys-lens-concave` 凹透镜 | f=10, u=20（f 取负） | v=−6.67 cm、m=0.33 | 1/f=1/u+1/v |
| `phys-refraction` 折射 | θ₁=30°, n=1.5 | θ₂=19.47°、C=41.81° | n=sinθ₁/sinθ₂、C=arcsin(1/n) |
| `phys-freefall` 自由落体 | h=20, g=9.8 | t=2.02 s、v=19.8 m/s | h=½gt²、v=gt |
| `phys-groove-momentum-3d` 圆槽 | v₀=8, m=1, M=3, Rg=1 | 共速 V₁=2.00 m/s、h_max=2.45 m ≥ Rg（小球离槽） | `grooveReadouts`: V₁=mv₀/(m+M)、h_max=v₀²/2g·M/(m+M) |
| `math-sphere-cuboid-3d` 长方体外接球 | a=3, b=2, c=4 | R=½√29=2.69 | R=½√(a²+b²+c²) |
| `math-sphere-tetra-3d` 正四面体 | a=2 | R=1.22、r=0.41、R:r=3:1 | R=a√6/4、r=a√6/12 |
| `math-sphere-frustum-3d` 圆台 | R=2, r=1, h=3 | 球心距下底 x=1.0、外接球 R=√5≈2.24 | x=(r²−R²+h²)/2h、R球=√(R²+x²) |
| `math-func-quadratic` 二次函数 | a=1, b=0, c=0 | y=x²、顶点 (0, 0) | y=a(x−b)²+c |
| `math-func-cos` 余弦 | a=1, b=1, c=0 | y=cos x、周期 2π、x=0 处 y=1 | y=a·cos(bx)+c |
| `math-conic-ellipse` 椭圆 | a=3, b=2 | c=√5≈2.24、e≈0.75 | x²/a²+y²/b²=1 |
| `math-vector-add` 向量加法 | a=(2,1), b=(1,2) | a+b=(3,3)、|a+b|≈4.24 | 向量坐标相加 |

## 3. O1–O3 回归（全部通过）

### O1：坐标系开关覆盖全部 27 类场景 → 通过

- 计数口径：真 3D 场景字符串共 27 个（全库 31 个场景 − 地理 4 个 `globe/atmosphere/mountain/water`）；两端各 27 个 builder（`buildContent/buildScene` 分发器除外）：`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`。
- iOS `axesNode(` 调用点 25 处（定义行除外）+ `field3d`/`groove3d` 手工 `coords` 组各 1 处 = 27/27；Android `axesDraws(` 调用点 25 处 + 同两处手工 `coords` = 27/27。逐 builder 机械核对（脚本按函数区间扫描）：除 `buildField`/`buildGroove`（手工坐标架）外，其余 25 个 builder 均含 `axesNode/axesDraws` 调用，两端一致。
- 接线：坐标架统一进 `coords` 组（iOS `name == "coords"`、Android `kind == "coords"`），由 `flags.coords` 过滤（iOS `applyDisplayFlags` 的 `case "coords": node.isHidden = !flags.coords`、Android `d.kind == "coords" -> flags.coords`），默认关。`mol3d` 的坐标架放进 `inner`（随分子旋转/缩放），与 `lattice3d` 同口径；`decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外，未变）。

### O2：安卓“点位字母”开关各场景有可见效果 → 通过

- `true3DLetterLines(model)`（Android `True3DView.kt:5101`）按场景 `when` 分支覆盖全部 27 个真 3D 场景（`field/sphere/reaction/mitosis/groove/circuit/magnet/lens/drop/efield/track/piston/wave/orbit/vessel/decay/pendulum/doubleslit/collision/solid/mol/lattice/beaker/electro/plant/curve/bio`），另有 `else` 兜底；`lattice3d` 再按 shape 分支给离子符号（Na⁺/Cl⁻、K⁺/Cl⁻、Ca²⁺/O²⁻、Mg²⁺/O²⁻、Fe³⁺/O²⁻、Ca²⁺/CO₃²⁻、C、Cs⁺/Cl⁻ 与金刚石 C）。
- `True3DReadout`（`True3DView.kt:5148`）按 `flags.letters` 切换：关时只留提示行“点位字母已关闭——打开「点位字母」查看点位标注。”，开时显示本场景字母行；与数值开关（`flags.numbers`）各自独立。iOS 不受影响（83 处 `labelNode(kind: .letter)` 由 `applyDisplayFlags` 按开关隐藏）。
- 观察项（非返工）：10 个场景的字母行内容如实写“无”（`reaction/mitosis/drop/piston/vessel/pendulum/doubleslit/collision/plant/beaker`，原因为这些场景确实没有点位字母，只有装置/试剂/时期等结构标注）。开关在这 10 个场景仍有可见变化（提示行 ↔ “点位字母：无…”行），只是内容本身为空；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已如实说明），本线不重复立项。

### O3：bio3d 坐标系覆盖全部 18 分支 → 通过

- `buildBio` 共 18 个 `case` 分支组（19 个 shape：`dna` 与 `dna-replication` 合并为一组；其余 `gene-expression/genetic-code/blood-type/mendel/evolution/cell/photosynthesis/respiration/meiosis/immunity/hormone/nerve/ecosystem/energy-flow/population/phototropism/protein` 各一组），两端分支清单逐项一致（iOS `True3DViews.swift:4342–4635`、Android `True3DView.kt:3691–3905`）。
- 坐标架改为 builder 顶部统一加一次：iOS `True3DViews.swift:4324`（`g.addChildNode(axesNode(len: 2.6))`）、Android `True3DView.kt:3674`（`out += axesDraws(2.6f)`），两处均在 `when (shape)` 之前；分支级 `axesNode/axesDraws` 调用在 `buildBio` 区间内为 0 处（无 `evolution`/`population` 双份坐标架残留）。

## 4. 程序化审计（全部 185 个真 3D + 16 个地理 2D，脚本 `/tmp/v915_audit.py`，只读）

- 模型总数：batch1–7 合计 185，id 唯一（0 重复）；另有地理 2D 16 个，合计 201 个 id，0 重复；学科：数 69、化 50、物 47、生 19、地 16；`engine=scenekit` 恰为 185 个。
- 元数据：必填字段（`id/kind/subject/grade/name/kw/desc/formula/point/q/params/data`）0 缺失/空值；`data.scene` 0 缺失；`data.steps` 0 缺失（全库 steps 均 ≥3 条）；`formula` 0 为空。
- 参数合法性：0 问题（无重复键、无 `def` 越界、无 `step ≤ 0`、无空 label、无 `min ≥ max`）。
- `mol3d` 17 个：`atoms`/`bonds` 均非空（原子数 2–12、键数 1–12，与 v9.14 口径一致）；`shape` 字符串仅为元数据，渲染由 `atoms/bonds` 驱动（`buildMol` 两端均直接读 `atoms`，不按 shape 分支），故 `chem-hbond`/`chem-h2o` 的 shape 字面量不在代码中出现属设计如此，非缺失。
- `func` 表达式求值（19 个 `curve3d` 模型，`data.expr`）：默认参数下 14 个求值通过；5 个在采样点上求值失败，全部是数学定义域/渐近线所致、两端求值器均按设计跳过，非数据错误：
  - `math-func-log-shift`（`a*ln(x-b)+c`）、`math-func-sqrt-shift`（`a*sqrt(x+b)+c`）：x 在定义域外时对数/平方根无实数值；
  - `math-func-hook`（`a*x+b/x`）、`math-func-reciprocal`（`a/(x-b)+c`）、`math-func-frac-linear`（`(a*x+b)/(x+c)`）：x=0（或 x=−c）处分母为零（渐近线）。
  - 处理核实：iOS `ExprEval.swift:114`（`guard let v, v.isFinite else { return nil }`，读数 `isNaN/isInfinite` 时显示“—”）；Android `True3DView.kt:4504`（`y.isFinite() && |y| < 50` 才入点）。表达式引用的参数（a/b/c/d）均已声明；除 `rot`/`prog` 外无未被表达式消费的已声明参数（与 v9.14 同口径：`prog` 由两端详情页读作初始进程，`c` 由表达式求值器整份传参消费）。
- 读数接线：iOS 读数 `switch` 覆盖全部 27 个真 3D 场景；Android `true3DReadouts` 同样覆盖 27 个场景（含 `reaction3d`，在函数后段 `True3DView.kt:4859`）。`curve3d` 的 `func/conic-ellipse/vector-add` 等 shape 在两端读数与 builder 中均有对应分支。

## 5. 语文零残留复核（全库 grep 实测）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。命中 **387 行，全部已分类，live 残留 0**。与 v9.14 的 312 行差额 **+75 行，逐项可解释，无任何新增 live 残留**：复核报告自身 +54（`V913-REVIEW.md` 21 行、`V914-NO-CHINESE-REVIEW.md` 32 行、`V914-TRUE3D-REVIEW.md` 1 行，均系 v9.14 合入 main 的新报告文件）+ 模拟卷版本日志 +4（`mock-papers/README.md` 第 41–44 行，v9.13 Lane D / v9.14 Lane C/D 日志）+ 索引批注 +9（`mock-papers/index.json` 6→15 行，三镜像各 +3，新增批次注记含“语文零新增”）+ 中文 OCR 测试 +2（`PhotoSolveProtocolV914Test.kt` 2 行）+ 英语卷正文 +6（2025 广州一模 / 2026 广州零模英语模拟卷各 1 条 × 三镜像，内容为 `Chinese youth` 等英文题干）：

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 243 | `V911/V913/V97/V99-NO-CHINESE-REVIEW.md`、`V912/V910/V914/V99-TRUE3D-REVIEW.md` 等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题/模拟卷内容 | 84 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”“Chinese husband”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 4 | 索引批注 | 15 | `shared-data/mock-papers/index.json`（三镜像各 5 行）：“语文零新增（已彻底删除，本线只做 6 科）”删除声明、“全科打包 zip（82K，含语文）”来源包构成说明、“同场语文卷”来源说明，均非科目条目 |
| 5 | 版本日志（历史） | 14 | `shared-data/mock-papers/README.md` 第 31–44 行：v9.5–v9.14 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖 | 9 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`）、测试名 `errorMessages_areUserFacingChinese`、`docs-v96/v910-photosolve-laneD.md`；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、第 287–289 行 v9.3 备注（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` / `"subject": "...chinese..."` live 文件 0 命中（仅复核报告引用该检查模式本身）；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 0 个（命中仅为复核报告文件本身的标题引用，无语文数据文件） |

补充：`shared-data/papers-index.json` 486 条（paper 265 + answer 221），分科物理 291、化学 51、数学 46、地理 36、生物 33、英语 29，**语文科目条目 0**；`shared-data/papers-structured/index.json` 已结构化 91 套 / 2081 题，语文 0；`shared-data/mock-papers/index.json` 语文 0。Swift/Kotlin 源码中 `语文` 0 命中（中文 OCR 相关文件除外，见 #6）。

## 6. PENDING.md 一致性（对账结果：全部一致；记账修正 3 处）

对账（以 `shared-data/papers-structured/index.json` 与数据文件为准）：

| 对账项 | 结果 |
|---|---|
| 已结构化清单条数 | `PENDING.md`“已结构化”节 91 条 = `index.json` 91 套 = 数据文件 91 个（`index.json` 的 `id` 与文件名一一对应，0 缺失、0 多余） |
| 题数 | `index.json` 的 `totalQuestions: 2081` = `count` 字段求和 2081 = 各数据文件 `questions` 数组长度求和 2081 = 客观题 + 主观题求和 2081；分科：物理 53、数学 18、英语 12、化学 5、地理 2、生物 1 |
| 待结构化 | 226 − 91 = 135；“待结构化”节实为 135 条未结构化（见下） |
| 三镜像 | `shared-data` / iOS / Android 三份 `index.json` md5 完全一致（`facdc67fccdb2d76531d07f57bc71542`） |

计数口径说明（避免后人重算踩坑）：直接对全文数 `- ` 行会得到 172——其中 4 行属于其后的 `## v9.3 Lane C 备注` 节（历史备注 bullets），不是待结构化条目。按节切分后，“待结构化”节共 168 行 = 33 行标注“已结构化”的历史留痕 + 135 行未结构化；33 行历史留痕中有 32 行标题与“已结构化”节逐字一致，另 1 行“2024 北京卷化学”与上节“2024 北京化学”为同一套卷标题异写；135 行未结构化与“已结构化”节 0 重叠。91 + 135 = 226，与目标总数一致。

记账修正（仅 `shared-data/papers-structured/PENDING.md`，未动任何数据与代码）：

1. 第 6 行注记“2023 全国甲卷理科数学不在 243 套索引内”——243 为语文删除前（v9.6）与 v9.10 去重前的过期总数，现目标为 226 套，改为“不在 226 套索引内”。
2. `### 批次 1（2022–2026 新高考 I/II）`——本批 7 行已全部标注“已结构化”，小标题过期，改为“### 批次 1（2022–2026 新高考 I/II）——本批 7 套已全部结构化（见上节）”。
3. “## 待结构化（135 套，按优先批次）”下补记账注：本节共 168 行，其中 33 行标注“已结构化”者为历史留痕（均已计入上节 91 套），未结构化实为 135 套；91 + 135 = 226，与目标总数一致。

## 7. 新增返工清单

**0 项。** 抽查 32/32 通过；程序化审计 0 真问题；O1–O3 回归全部通过；语文 live 残留 0；PENDING 对账一致（仅 3 处记账修正，见 §6）。

观察项（非返工，不立项）：

1. O2 的 10 个场景字母行内容为“无”（见 §3 O2），开关仍有可见变化；与 iOS 的 SCNText 钉住效果仍有平台差异（v9.14 已说明）。
2. `decay3d` 模型自带 N–t 曲线坐标轴与开关坐标架并存（v9.14 已注明的例外），真机上若显杂乱可再议。
3. 5 个 `func` 表达式的定义域/渐近线采样点由两端求值器按设计跳过（见 §4），非数据错误。
4. 未编译、未真机验证：O1–O3 的 v9.14 代码改动自合入后未在本线重新编译验证；坐标架在各场景的实际占比、字母行在小屏上的换行效果，需真机确认（默认关的坐标系不影响默认视图）。

## 8. 改动清单

- 新增 `shared-data/demo-packs/V915-REVIEW.md`（本文件）
- `shared-data/papers-structured/PENDING.md`：仅上述 3 处记账修正（第 6 行 243→226、批次 1 小标题、待结构化节下补记账注）
- 未改：模型代码（`ios/…/True3DViews.swift`、`android/…/True3DView.kt` 等）、全部数据文件（`demo-*.json`、`papers-structured/*.json`、`mock-papers/*`）、`app/`（v8.3）、18 道三电荷题相关文件、地理 2D 模型
