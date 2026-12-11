# StudyBot v9.12 Lane E：真 3D 抽查复核 + 语文零残留复核报告

- 基线：`origin/main = 568704a`（v9.11 Lane B）
- 分支：`v912-review`（独立 worktree `~/workspace/goals/xinjiang-gaokao-physics-tutoring/app-native-v912-review`，新建，不复用他人检出）
- 日期：2026-12-11
- 性质：**只读复核，不改模型代码与数据内容**（本报告文件除外）。未做真机验证，未发任何安装包。
- 红线遵守：18 道三电荷题未碰；v8.3 文件（`app/`）未碰；`artifacts/` 未碰；无付费、无账单操作。

## 1. 真 3D 抽查复核

### 1.1 程序化审计（全部 185 个模型，全量跑过，非抽查）

审计脚本：`~/tmp-scratch/v912-audit.py`（复用 v9.10 审计脚本，仅改 ROOT 指向本 worktree；结果 `~/tmp-scratch/v912-audit.json` / `v912-audit.log`，均未入仓）。

- 模型总数 **185**，id 唯一、0 重复；分科物理 47、数学 69、化学 50、生物 19；场景 **27** 个；地理 2D 16 个不在真 3D 计数内。
- 元数据（id/name/desc/formula/point/q/kw + `（真 3D）` 标记）、参数 min/max/def、步骤（≥2 步）**0 缺失、0 越界**。
- 19 个 `func` 表达式：默认值 + 逐参数极值组合下采样，**全部能出有限点，0 求值失败**。
- 17 个 mol 模型：键长全部落在 [0.5, 3.2] Å，键角复算与 v9.9/v9.10 结论一致（CO₂ 180°/1.16 Å、H₂O 104.5°/0.96 Å、CH₄ 109.5°/1.09 Å、苯 120°/1.39 Å 等），**0 几何错误**。
- 审计原始输出 68 条，**全部是扫描器伪影，逐项人工核实后 0 真问题**（见 1.2）：
  - 62 条 `COVER-DEFAULT`：形状由 `default:`/`else` 分支或通用渲染承载（mol3d 按 atoms 通用渲染、buildSolid/buildSphere 默认分支、buildPlant/buildElectro 的 `if/else` 分支等），不是缺失。
  - 6 条硬 `COVER`：`phys-decay`（iOS buildDecay）、`phys-buoyancy`（iOS buildVessel）、`phys-pendulum`（双端 buildPendulum）、`phys-doubleslit`（iOS buildDoubleslit）、`chem-seawater`（iOS buildPlant）——5 个 builder 均为**单形状函数，根本没有 shape switch**：decay 直接画 N–t 曲线、buoyancy 是 buildVessel 的 fall-through 主体（`shape ?? "buoyancy"`，仅 pressure 走 if 分支）、pendulum/doubleslit 各只渲染本形状；seawater 走 buildPlant 的 else 分支（`t<0.5` 提溴 / `t≥0.5` 提镁）。双端逐行核对，渲染逻辑均在。
  - 9 个死参数候选，**全部证实为误报**：每个参数都在正确形状的 `default:` 分支内被 `p()` 读取（见 1.2 表）。
- 与 v9.10 审计（`/tmp/v910-audit.json`）逐项比对：**68 条输出完全相同**（62 COVER-DEFAULT + 6 COVER，死参数同为 9 项），基线 568704a 相对 v9.10 审计基线无新增审计问题。

### 1.2 死参数候选逐项核实（9 项，全部误报）

| 模型 | 参数 | 核实位置（场景内读取） |
|---|---|---|
| `phys-series` | R1、R2 | 双端 buildCircuit `default: // series` 分支：`let R1 = p("R1", 5), R2 = p("R2", 10)`，接 `seriesReadouts`；读数区亦读 |
| `phys-bfield` | I、r | 双端 buildMagnet `default: // bfield`：`let I = p("I", 5), rCm = p("r", 5)`，接 `wireB` |
| `phys-centripetal` | r、w | 双端 buildOrbit `default: // centripetal`：`let m, r, w`，接 `centripetal` |
| `phys-newton2` | F | 双端 buildTrack `default: // newton`（iOS 2678 / 安卓 2224 `else ->`）：接 `newtonAcc(F:m:)`；读数区亦读 |
| `phys-sound` | f | 双端 buildWave `default: // sound`：`let f = p("f", 440)`，接 `soundLambda` |
| `chem-crystal` | t | 双端 buildLattice `default: // crystal`：`if p("t", 0) < 0.5` 切 CsCl / 金刚石 |

扫描器只认显式 `case "shape":` 标签，漏掉了 `default:` 分支——这是扫描器局限，不是模型缺陷。

### 1.3 演示空间标准核对（两端实现层面）

- 默认机位两端一致：iOS `True3DViews.swift:815 defaultCamera` (5.4, 4.9, 7.2)→(0, 0.7, 0)，俯仰角 25.0°、方位角 36.9°，圆槽 (6.2, 5.9, 8.6)；安卓 `True3DView.kt:746` azimuth 0.6 rad（≈34.4°）、elevation 0.44 rad（≈25.2°）。均为 25° 左右斜视角，非俯视；iOS `allowsCameraControl`、安卓拖动/双指手势支持 360° 旋转 + 缩放 + 平移；详情页“重置视角”恢复默认机位。
- 显示开关两端齐全且同口径：`coords`（坐标系，默认关）、`letters`（字母，默认开）、`numbers`（数值，默认开）、`pure`（纯模型，一键全关），iOS `True3DViews.swift:740-743` / 安卓 `True3DView.kt:4867-4914`。已知平台差异（非缺陷，v9.9/v9.10 已记录）：安卓 GL 层无 3D 钉住文字，字母/数值标注放在下方读数面板；iOS SceneKit 有 SCNText 可钉住。
- 步骤文案同步高亮两端同公式：iOS `DemoViews.swift:210`（`idx == min(Int(progress * Double(steps.count)), steps.count - 1)`）与安卓 `DemoScreen.kt:393`（同口径 `coerceIn`）一致，随播放头/进程滑杆同步。
- 微观粒子身份/轨迹/标注：原电池系列（`chem-galvanic-ext`，buildElectro else 分支）双端均有电子 e⁻ 沿导线负极→正极、盐桥 K⁺/NO₃⁻ 标注、t=0/1/2 切铜锌/银锌/氢氧燃料电池；电解水 H⁺/OH⁻ 离子移动箭头双端均在。

### 1.4 上轮返工回归（F1–F5 与 R1–R4，全部通过）

v9.10 Lane E（`42df04a`，已合入本基线）与 v9.9 Lane D 的返工全部在 main 中，逐项复核：

| 编号 | 模型 | 核查方式 | 结果 |
|---|---|---|---|
| F1 | `chem-hbond` 氢键几何 | 从 batch 原子坐标独立重算 | 通过：O…O 2.76 Å、H…O 1.80 Å、供体角 180.0°、两 H—O—H 104.5°/104.5°、4 条 O—H 均为 0.96 Å |
| F2 | `bio-photosynthesis` 光合作用 | 双端 grep：场景 + 读数分支 | 通过：iOS buildBio `phase` 分阶段高亮（0 光反应/1 暗反应/2 产物/3 全部）、`light` 驱动 O₂ 气泡数（`light×2` 个）；安卓 buildBio/读数分支均在（`True3DView.kt:3723/4384`）；烧杯版 `chem-photosynthesis` 气泡数经 `cRate` 驱动亦在 |
| F3 | `bio-nerve` 神经脉冲 | 双端 grep：场景 + 读数分支 | 通过：iOS `True3DViews.swift:4503`（`t` 驱动脉冲点，`phase` 标当前阶段）/ 安卓 `True3DView.kt:3782`；读数区 nerve 分支双端均在（iOS 5261 / 安卓 4744） |
| F4 | `math-chart-freq` / `freq-line` / `median` 直方图组距 | 双端 grep：`w` 接线 + 哨兵修复 | 通过：双端场景与读数均读 `w`（iOS 4211/5188/5193，安卓 3575）；组数 = clamp(round(25/w), 3, 10)：w=1/2/5/10 → 10/10/5/3 组；`medianFound`/`found` 哨兵修复双端均在（iOS 4232/5202，安卓 3590） |
| F5 | solid3d/sphere3d `rot` 滑杆（8 模型） | 双端 grep | 通过：iOS `buildSolid/buildSphere` 末尾 `g.eulerAngles = (0, rot, 0)`（`True3DViews.swift:1081/3483`）；安卓 `rotMatrix(ry)` 包裹全部 Draw（`True3DView.kt:1071-1072`） |
| R1 | 烧杯 `c` 死滑杆（10 模型） | 双端 grep `cRate` | 通过：iOS `True3DViews.swift:3706` / 安卓 `True3DView.kt:3211`；气泡数 `nB = min(24, max(1, Int(prog*8*cRate)))`、滴定终点、火焰高度、酯化/苯分层、盐水解 OH⁻ 点数双端同口径 |
| R2 | bio3d 读数回显（ecosystem/evolution/protein） | 双端 grep 读数分支 | 通过：iOS 读数区 5284/5291/5297、安卓 4785/4795/4804；场景分支双端亦在 |
| R3 | iOS mol3d 读数对齐（17 分子） | iOS 读数分支 | 通过：iOS `True3DViews.swift:4909 case "mol3d"`（分子式 + 原子数 + 化学键数），与安卓同口径 |
| R4 | 数据文案 4 处 | batch JSON 原文 | 通过：hook 步骤②“极值点在 x=±√(b/a)”、haber 步骤①“反应后气体从塔顶出，冷却分离出液氨”、cone-unfold 步骤②“看扇形：展开图是扇形，半径 l、弧长 2πr；拖 r、h 看扇形跟着变”、pendulum 步骤②“摆角很小（≤10°）时近似做简谐运动”（代码内标签与读数亦同步，iOS buildPendulum 注释/标签已为 ≤10°） |

注：v9.11 报告 §1.3 称 R1–R4“在 main 中不存在、属待合入”，是因其基线为 9da4c11；本基线 568704a 已包含 v9.10 Lane E 合入（`42df04a`），R1–R4 现已全部在 main 中并通过回归。

### 1.5 深抽样本（35 个：物理 10、数学 9、化学 9、生物 7）

逐项核对数据（params/steps/formula）、场景与读数双端接线、公式独立复算。**35/35 通过，新增返工 0 项。**

- 物理 10：`phys-field-composite-3d`（r=mv/qB：默认值得 r=0.70 cm、T=109 ns，与读数文案一致；x0/y0/θ 坐标输入接线在 951 行）、`phys-series`（I=0.40 A、V₁=2 V、V₂=4 V）、`phys-bfield`（B=20.0 μT）、`phys-centripetal`（F=9 N、v=3 m/s）、`phys-newton2`（a=5.0 m/s²）、`phys-sound`（λ=0.773 m）、`phys-decay`（N(5s)=500、N(10s)=250）、`phys-buoyancy`（F浮=4.9 N）、`phys-pendulum`（T=2.01 s）、`phys-doubleslit`（Δx=1.92 mm）。代码公式逐项比对：`seriesReadouts`、`wireB`、`soundLambda`、`centripetal`、`buoyancy`、`decayN`、`pendulumT`、`doubleslitDx` 均与复算一致。
- 数学 9：`math-chart-freq` / `freq-line` / `median`（见 F4）、`math-sphere-tetra-3d`（a=2，tetra 分支在 buildSphere；v9.9 复算 V=3.18、R=1.84、r=0.61 仍有效，数据未变）、`math-solid-sphere`（r=3 时 S=V=113.10）、`math-vector-coord`（x1/y1/x2/y2 双端接线在 4111/5144 与安卓 3504-3507）、`math-conic-ellipse`（a=3、b=2 → c=2.24）、`math-func-hook`（极值点 ±√(b/a)，文案见 R4）、`math-solid-cone-unfold`（r=2、h=3，扇形半径 l、弧长 2πr，文案见 R4）。
- 化学 9：晶格 5 个（`chem-nacl` / `kcl` / `cao` / `mgo` / `crystal`）——晶胞密度独立复算：NaCl 2.18（标 2.16）、KCl 1.99（标 1.98）、CaO 3.35（标 3.34）、MgO 3.59（标 3.58）、CsCl 4.00（标 3.99）、金刚石 3.51（标 3.51），均在舍入误差内；`chem-caco3`（Ca²⁺ + 平面三角形 CO₃²⁻）、`chem-graphite`（2 层六边形 C、层间距 335 pm）；`chem-hbond` 见 F1；`chem-co2`（直线 180°、C—O 1.16 Å，mol 通用渲染）；`chem-galvanic-ext`（t=0/1/2 三电池、电子流、盐桥，见 1.3）；`chem-seawater`（plant3d else 分支，t 切提溴/提镁）。
- 生物 7：`bio-dna` / `bio-dna-replication`（turns/bp 滑杆齐全，36°/对、10 对/圈，骨架 rails 在）、`bio-gene-expression`（phase 分阶段高亮，`speed` 死参数已删）、`bio-photosynthesis` / `bio-nerve`（见 F2/F3）、`bio-mitosis-3d`（phase/prog 参数、4 步骤）、`bio-ecosystem`（level 参数、读数分支在，见 R2）。

未深抽剩余：**150 个**（185 − 35），仅程序化审计覆盖，结构与表达式层面 0 问题；深抽未覆盖不等于已验证。

### 1.6 两端捆绑包同步核对

- 12 个 JSON（batch1–7 + demo-bio/chem/geo/math/physics）在 `shared-data/demo-packs/`、`ios/StudyBot/Resources/demo-packs/`、`android/app/src/main/assets/demo-packs/` 三处 md5 **12/12 一致**（每文件三镜像 distinct-md5 = 1）。
- 本线未改任何数据与代码，无需同步。

### 1.7 结论与返工清单

- **抽查通过 35/35；新增返工清单：0 项。** 未发现不合格模型；F1–F5 与 R1–R4 回归全部通过；程序化审计 68 条输出全部证实为扫描器伪影。
- 局限：本线只做抽查与静态核查，未重做全量深抽（v9.10 已深抽 126 个，本线样本与其尽量不重叠、另加回归）；无真机验证（无云端模拟、无 IPA/APK），双端渲染效果以静态校验为准；演示空间 HTML 不在 `app-native` 仓库内，本线未核查演示空间渲染，只核查了 App 端同口径实现（默认机位/开关/步骤高亮/场景分支）。

## 2. 语文零残留复核（基线 568704a，全库 grep 实测）

实测命令（排除 `.git`，文本文件）：

```
grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .
find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print
```

### 2.1 结果：共 268 行，全部已分类，live 残留 0

| # | 分类 | 行数 | 文件 / 位置 | 判定 |
|---|---|---|---|---|
| 1 | 复核报告自身 | 143 | `V97-NO-CHINESE-REVIEW.md` 121 行 + `V99-NO-CHINESE-REVIEW.md` 22 行 | 非残留：复核报告正文，元数据 |
| 2 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md` | 非残留：v9.3 Lane C 历史报告，已有明确作废声明（语文删除令），其余为当时已删除的语文套卷记录与旧文件名 |
| 3 | 英语卷正文 | 78（26 条 × 三镜像） | 英语真题/模拟卷 JSON（2024 全国甲卷英语 10、2024/2025 新高考II卷英语各 4、2024 浙江1月英语 3、2026 新高考I卷英语 1、2025 新高考I卷英语 1、2023 新高考I/II卷英语各 1、模拟卷 2023-hd2-english 1） | 非残留：全部位于 `stem` / `analysis` / `answer` 试题正文（如 "having Chinese lessons" 释义、"Chinese opera"），无一行为 `subject` / `paperId` / 索引字段 |
| 4 | 版本日志（历史） | 7 | `shared-data/mock-papers/README.md` 第 31–37 行 | 非残留：v9.5–v9.10 版本日志，含语文删除记录与“语文零新增” attestation；第 37 行为 v9.10 Lane C 新增日志 |
| 5 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、第 267–269 行 v9.3 批次旧注 | 非残留：历史记录与删除审计信息；待结构化清单内无任何语文条目 |
| 6 | 索引批注 | 6（2 条 × 三镜像） | `shared-data/mock-papers/index.json`：`batch` 字段“语文零新增（已彻底删除，本线只做 6 科）”；`gaps` 一条“全科打包 zip（82K，含语文），无生物单科直链” | 非残留：删除声明与来源包构成说明，不是科目条目、不是数据、不是计数，故保留 |
| 7 | 中文 OCR 依赖 | 7 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt:19,135`（`ChineseTextRecognizerOptions`）、`PhotoSolveProtocolTest.kt:147`（测试名 `errorMessages_areUserFacingChinese`）、`docs-v96-photosolve-lane5.md:1`、`docs-v910-photosolve-laneD.md:110`、`PhotoSolveProtocolV910Test.kt:241`（测试名 `errorMessages_networkEmptyDetailStillChinese`） | 非残留：各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 8 | 真 3D 复核报告 | 5 | `shared-data/demo-packs/V99-TRUE3D-REVIEW.md` 3 行 + `V910-TRUE3D-REVIEW.md` 2 行 | 非残留：复核报告正文（“不动语文”“语文检查”“0 语文残留”），元数据 |
| 9 | 科目字段命中 | 0 | 全库 `"subject": "语文"` / `"subject": "...chinese..."` / `yuwen` / `语文学科` / `语文题库` / `语文科目` / `七科`（已排除两份复核报告自身引用） | live 文件 0 命中 |
| 10 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 | 唯一命中为两份复核报告文件本身；无语文数据文件 |

行数合计：143 + 18 + 78 + 7 + 4 + 6 + 7 + 5 = 268，与实测总数一致。

### 2.2 与 v9.11 实测（263 行，基线 9da4c11）的差额对账

+5 行 = mock-papers/README.md 新增 1 行（v9.10 Lane C 版本日志，第 37 行“语文零新增”）+ 中文 OCR 相关新增 2 行（`docs-v910-photosolve-laneD.md:110`、`PhotoSolveProtocolV910Test.kt:241`，均为 v9.10 拍照解题测试文件）+ `V910-TRUE3D-REVIEW.md` 新增 2 行（v9.10 真 3D 复核报告自身）。**无任何新增 live 残留。**

### 2.3 索引 / 计数实测（568704a）

- `shared-data/papers-index.json`：**472 条**（v9.11 实测 468 条，+4 条：化学 48→50、数学 40→41、生物 31→32），分科物理 287、化学 50、数学 41、地理 34、生物 32、英语 28；**语文科目条目 0**。
- `shared-data/papers-structured/index.json`：已结构化 **73 套 / 1794 题**（v9.11 实测 61 套 / 1609 题，+12 套 / 185 题 = v9.10 Lane B 合入），分科物理 40、数学 18、英语 12、化学 3；语文 0。注：生物/地理结构化文件在本基线为 0（既有状态，非本线范围）。
- `shared-data/mock-papers/index.json`：`totals` 为 25 套、结构化 19 套 / 350 题；语文 0。
- PENDING.md 待结构化剩余 **153 套**（目标 226 套 − 已结构化 73 套，吻合）。
- 科目口径：复习系统 `subjectOrder = ["physics", "math", "chem", "bio", "geo"]`（5 科），英语仅试卷库，合计 6 科；全库无 `七科/7科` 计数残留。
- Models 注释已是最新（v9.11 Lane B 已修）：`Models.swift:65` 与 `Models.kt:66` 为“472 条：226 套试卷 + 246 份答案”，`Models.swift:198` 与 `Models.kt:158` 为“73 套 / 1794 题”，与本线实测一致，无过期注释遗留。

## 3. 交合入线的事项（本线未改，只记录）

- 本线新增返工 0 项，无待合入的修复。
- v911-review 分支（`origin/v911-review`）未合入 main——其报告文件不在本基线中；v9.11 复核结论（263 行、live 0）由本线在新基线重测并对账（268 行、live 0），结论一致。
- `/tmp` tmpfs 仍接近满（512M，95%+）：各 lane worktree 占满。本线工作区改用 workspace 内路径，未用 /tmp 新建 worktree；后续 lane 仍建议清理已废弃的 /tmp 旧检出（本线未擅自删他人检出）。
