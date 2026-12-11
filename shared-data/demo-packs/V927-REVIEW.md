# StudyBot v9.27 Lane E：观察项 8 项修复 + 真 3D 抽查复核 + 语文/地理零残留复核 + PENDING 对账报告

基线：`origin/main = 1f1bf84`（v9.26 合并）；工作分支 `v927-review`；本轮只改 2 个文件（`ios/StudyBot/True3DViews.swift`、`android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt`），`git diff --stat`：+63/−26。未发 IPA/APK，未动 `app/`（v8.3）与 18 道三电荷题，无编译、无真机验证——以下全部“通过”均为静态代码/数据核对。

## 1. 观察项 8 项修复（来源：V926-REVIEW.md §10，基线 be825eb）

数据默认值核对在先：等比求和 q=2、n=10；回归 b=0.8、a=0；圆切线 r=3、k=1；烧杯 c 按形状（1 / 0.5 / 2）；浮力 rho=1.0、V=500（无 `m`）；圆锥截面 θ=60、α=30；进化 t=5、s=0.5；有丝分裂 phase=2、prog=50。以下行号均为本分支当前行号。

### O1a 等比求和 q/n（两端 builder + 读数）
- 改前：兜底 `q=0.5`、`n=5`；改后：等比分支 `q=2`、`n=10`。注意共享分支陷阱：等差求和数据默认 n=5——builder 用形状相关兜底，不可一刀切改 10。
- iOS `True3DViews.swift`：builder `:4227`（`p("n", isGeo ? 10 : 5)`）、`:4232`（项 `p("q", 2)`）、`:4241`（和 `p("q", 2)`）；读数 `:5243`（`q = p("q", 2), n = max(1, Int(p("n", 10)))`）。
- Android `True3DView.kt`：builder `:3602`（`p("n", if (isGeo) 10.0 else 5.0)`）、`:3608`（项 `p("q", 2.0)`）；读数 `:4697`（`q = p("q", 2.0); n = maxOf(1, p("n", 10.0).toInt())`）。
- 复算：S₁₀ = 1·(2¹⁰−1)/(2−1) = 1023（旧兜底 q=0.5、n=5 给 1.9375）；等差分支 S₅ = 15 不变。`p("q", 0.5)` 两文件 0 命中。

### O1b 回归 b（两端 builder + 读数）
- 改前 `b=0.7`；改后 `b=0.8`（a=0 不变）。
- iOS builder `:4324`、读数 `:5291`；Android builder `:3681`、读数 `:4765`。`p("b", 0.7)` 两文件 0 命中。
- 复算：ŷ = 0.8x，ŷ(2) = 1.6。

### O1c 圆切线 r（两端 builder + 读数）
- 改前 `r=2`；改后 `r=3`（k=1 不变）。
- iOS builder `:4096`、读数 `:5186`；Android builder `:3511`、读数 `:4609`。
- 复算：切点 (r/√2, −r/√2) = (2.12, −2.12)。

### O1d 烧杯 c（两端读数；builder 不动）
- 改前：读数全形状统一 `c=1`；改后：形状相关兜底——c=2（h2-burn / photosynthesis / respiration / esterification）、c=0.5（fe-cuso4 / neutralization / salt-hydrolysis）、其余 c=1。
- iOS 读数 `:5055–5056`；Android 读数 `:4420–4421`；Android zn/fe 两处内联 `p("c", 1.0)` 改为共享 `c` 变量。
- Builder `cRate` 未动：其 zn/fe 默认分支只走气体/火焰路径，对这两个形状不可达，改动无意义。
- 复算：fe-cuso4（c=0.5）在 prog=0.5 时剩余 0.25（旧兜底给 0.50）；neutralization（c=0.5）endProg = 0.95。

### O2 安卓浮力 builder 读未声明参数 m（仅 Android）
- 改前：builder 读 `p("m", 1.0)`（数据无 `m` 声明）；改后：删除该读数，块高改用已算出但未用的 `ratio = V/200`（钳制 0.1–0.9）；一并删除该分支内未用的 `Fb`、`rho` 读取（rho 仍在读数中读取）。
- Android `True3DView.kt :2605–2607`（含注释“默认 V=500 时 y 由 0.20 变为 0.68，F 浮读数不变（4.9 N）”）。
- 复算：F浮 = ρgV = 1.0×9.8×0.5 = 4.9 N 不变；块高默认 y 0.20 → 0.68。`p("m"` 在浮力分支仅剩说明性注释 1 处。

### O3 安卓圆锥截面 builder 不画类型文案（仅 Android）
- 原因：Android GL 层按设计无 3D 钉住文字（`True3DView.kt` 约 :3940 注释：“数字读数一律放下方读数面板”），不可在 GL 内画字。
- 改法：`true3DLetterLines(model, params)` 接入实时参数（无参数时回退模型默认），新增圆锥截面专用字母行，类型判定与读数同口径（θ>89° 圆；θ>α+0.01 椭圆；|θ−α|<5° 抛物线；其余双曲线）；调用点已更新；builder 加注释（`:3529`）。
- 复算：默认 θ=60°、α=30° → “截面：椭圆 θ=60° α=30°”；θ=90° → 圆；θ=α=30° → 抛物线；θ=20°、α=30° → 双曲线。

### O4 安卓进化 builder 不读 t（仅 Android）
- 改前：builder 不读 `t`；改后：读 `t`（默认 5.0），在曲线上画红色标记点 `(t*0.4−2, freq(t)*3−0.5)`，频率公式与读数一致；`t` 文字仍在下方读数面板（GL 无文字）。
- Android `True3DView.kt :3779`、`:3783`。
- 复算：默认 t=5 → 标记点 (0.0, 0.55)，freq = 0.35。

### O5 地理分册计数口径差——核实并统一（无代码改动）
- `chapter` 字段计数：18 / 13 / 18 / 9 / 6，合计 64（id 801–864），与 `chapterGroup` 交叉核对一致。
- v9.25 所写 19 / 14 / 16 仅见于历史文件 `V925-REVIEW.md:150`，非当前数据问题。口径定为 `chapter` 字段计数；未因此恢复任何地理题库。

### O6 README 过期表述——main 已修好（无改动）
- v9.26-fix（提交 `9b5e8c1`）已改：根 `README.md:12` 写 papers-index 477 条；iOS/Android README 写地理 16。本轮复核确认在位，未再改动。
- 注：本轮实测 papers-index 为 480 条（见 §8）：+3 条为 v9.26 模拟卷新套的 paper 条目，非 README 错误；README 将在下次涉及其改动时同步为 480。

### O7 六轮 vs 全历史抽样池口径——定为全历史（无代码改动）
- 本轮按全历史口径抽样（见 §2）。conic-line-ellipse 兜底已由 v9.26-fix 统一为数据默认，本轮复核确认。

### O8 有丝分裂末期“染色单体 46 条”——main 已修好（无改动）
- 两端读数均已带后缀“（末期：每条染色体 1 条染色单体）”：iOS `:4808`、Android `:4031`（`phase >= 4` 时追加）。
- `:4529`（iOS）的“染色单体”标签属减数分裂分支，非有丝分裂，未动。

括号/花括号自检：Swift 与 HEAD 完全相同；Kotlin +4 `{}` / +15 `()` / +1 `[]`，成对平衡，与 HEAD 相同的既存 off-by-one 一致（脚本计数口径所致，非新增失衡）。

## 2. 抽查样本与结果（分层 32 个，0 返工）

抽样口径：全历史。六轮池（V917–V922 + V925 + V926）复现 v9.26 完全一致：数学 5 未深抽、化学 14、物理 0、生物 0。全历史核查：`math-solid-cylinder-unfold` 是唯一从未深抽的模型（不在 V910 的 126 模型 verdict 清单 §5，也不在任何一轮抽查表；其余 4 个六轮新数学模型在 V910-126 或 V914/V915 轮次中出现过）。化学 so2 为最后一个全历史新化学模型，已于 v9.26 深抽。

| 科 | 样本 | 性质 | 结果 |
|---|---|---|---|
| 物理 | phys-friction、phys-ideal-gas、phys-lens、phys-parallel、phys-pressure、phys-pv、phys-series | 复抽（末次 V919） | 通过 |
| 物理 | phys-carnot | 复抽（末次 V920，V920 队列字母首位） | 通过 |
| 数学 | math-solid-cylinder-unfold | 全历史唯一未深抽，优先 | 通过 |
| 数学 | math-func-frac-linear、math-func-quartic、math-solid-cone-unfold、math-sphere-frustum-3d | 六轮新（非全历史新） | 通过 |
| 数学 | math-chart-binomial、math-conic-circle-std、math-conic-ellipse | 复抽（末次 V917） | 通过 |
| 化学 | chem-benzene-nitration、chem-c2h6、chem-crystal、chem-esterification、chem-h2o2、chem-photosynthesis、chem-respiration、chem-salt-hydrolysis | 全部六轮新（其中 5 个为 O1d 烧杯形状 + 3 个字母顺序在前） | 通过 |
| 生物 | bio-dna、bio-photosynthesis、bio-nerve、bio-mitosis-3d | 强制复抽 | 通过 |
| 生物 | bio-gene-expression、bio-immunity、bio-mendel | 复抽（末次 V921） | 通过 |
| 生物 | bio-blood-type | 复抽（末次 V922，字母首位） | 通过 |

逐样本接线核对（脚本 `/tmp/v927_samples.py`）：32 个场景两端均有 dispatch + 读数；全部形状两端均有（设计例外除外）：mol3d 通用渲染（c2h6、h2o2：0 形状命中，与 v9.26 的 hbond/c2h2/so2 相同）；有丝分裂单形状场景（无形状分支）；series、pv、crystal 两端均为 default/else 分支（晶格默认分支 iOS :3705 / Android :3219，“t=0 CsCl，t=1 金刚石”）；sphere-frustum 为 buildSphere 默认分支。全部声明参数两端均有字面 `p("k", …)` 读取。8 个生物样本 builder + 读数分支两端均确认。

关键逐样本事实：`frustumSphere` 两端完全一致（x=(r²−R²+h²)/2h，Rs=√(R²+x²)，|slant−(R+r)|<0.05 时有内切球）；sphere-frustum 默认 R=2、r=1、h=3 → x=1.0、Rs≈2.24、无内切球（斜高 √10≈3.16 vs 3，差 0.16>0.05）。buildSolid 的 frustum R=3 兜底属 `math-solid-frustum`（数据 R=3），非不匹配。纯函数两端一致：摩擦 f=μmg、理想气体 p=nRT/V（8.314）、凸透镜成像 v=uf/(u−f)、卡诺效率、串/并联读数、血型交叉（基因表逻辑完全一致）。

分子坐标复算：H₂O₂ 的 O–O 1.45 Å、O–H 0.96 Å、O–O–H 94.8°；C₂H₆ 的 C–C 1.54 Å、C–H 1.09 Å、H–C–C 109.5°。

化学剩余 6 个未新抽：n2、nitric-acid、o2、pcl3、rate-energy、seawater。强制化学项（hbond、kcl、cao、fe2o3）本轮未重抽（v9.26 已验，本轮 diff 未触及）。

## 3. 公式独立复算（默认参数，16 项全部通过）

| # | 项 | 复算结果 |
|---|---|---|
| P1 | 摩擦 | f=7.84 N，F=8>f → 滑动 |
| P2 | 理想气体 | p≈111.35 kPa |
| P3 | 凸透镜 | v=15.0 cm，\|m\|=0.50（带符号 −0.50，见 N1） |
| P4 | 并联 | R=3.33 Ω，I=1.80 A，I1=1.20，I2=0.60 |
| M1 | 圆柱展开 | S侧=37.70，展开长 12.57 |
| M2 | 圆锥展开 | l≈3.61，S侧=22.65，扇形角 199.7° |
| M3 | 球缺/圆台 | x=1.0，R球≈2.24，无内切球 |
| M4 | 二项分布 | P(X=5)=0.246，E=5，D=2.5 |
| C1 | 苯硝化 | 配平（C6/H7/N1/O3）+ layerF=1.0 |
| C2 | 酯化 | 配平（C4/H10/O3）+ layerF=1.0 |
| C3 | 盐水解 | pH≈9.22 |
| C4 | 晶胞 | CsCl ρ≈4.00（标注 3.99），金刚石 ρ≈3.51，C–C≈154.6 pm |
| B1 | DNA | 36°/碱基对，螺距 3.4 nm/10 对 |
| B2 | 有丝分裂 | phase=2（中期）→（46，92，4C） |
| B3 | 血型 | IAi×ii → “A型 2/4、O型 2/4” |
| B4 | 孟德尔 | F₂ 3:1，DD:Dd:dd=1:2:1 |

其他样本值亦已算：串联 R=15、I=0.4、U1=2、U2=4；压强 1000 Pa；pv=200 kPa·L；分式线性 y(1)=2、y(2)=1.5、y(−1)=0、渐近线 x=0；四次函数 y(2)=16；圆标准方程圆心 (0,0)、r=3；椭圆 c≈2.24、e≈0.745。

## 4. O1–O3 回归

- **O1 坐标系开关**：26 处出现 × 两端 + 2 处手动坐标 = 27/27（iOS buildBio 定义 :4337、顶层调用 :4340；Android 定义 :3690、顶层调用 :3693——行号较 v9.26 报告 +6/+9，系本轮编辑所致）。通过。
- **O2 点位字母开关**：`true3DLetterLines` 在位；本轮新增圆锥截面字母行（见 O3）。通过。
- **O3 bio3d 坐标系 18 分支**：本轮未重跑（该分支代码未动），沿用 v9.26 结论。

## 5. 程序化审计（全部 201 个模型，185 真 3D + 16 地理 2D）

脚本 `/tmp/v927_audit.py`（v9.26 脚本同口径改编；其镜像路径逻辑对 demo-packs 有误，三镜像 md5 已另行正确核对）：id 唯一；分科 math 69 / chem 50 / phys 47 / bio 19 / geo 16；engine=scenekit 185；metadata 0 缺失；steps 分布 183×4、1×5、1×7、16×6；formula 0 空；参数问题 0；mol3d 17、0 问题；func-expr 求值失败 = 与 v9.26 相同的 5 个定义域/渐近线模型（log-shift、sqrt-shift、hook、reciprocal、frac-linear）；场景 31（27 真 3D + 4 地理）；向量禁词（叉乘/叉积/混合积/行列式）在全部数据 JSON 与两端代码文件均为 0。

三镜像 md5：15/15 一致，与 v9.26 前缀相同（batch1 8aa22eac、batch2 ec2aad0f、batch3 fcf47f66、batch4 e73906d1、batch5 2b226bb1、batch6 db595405、batch7 d252fe7a、demo-geo d5e0d32a、papers-index 3389cab4、papers-structured/index 11a87bd0、mock index e852dd73、question-manifest b12f7e09、review-catalog ad588f1c、review-lessons 3de2aef7、formulas 96a2c7d0）。demo-bio/chem/math/physics.json 在三镜像中均不存在（空集一致，与 v9.26 相同）。

## 6. 语文零残留复核（全库 grep 实测，755 行，v9.26：716，+39）

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；文件名搜索 `*chinese*` / `*语文*` → 4 个文件，均为复核报告自身（`V97/V99-NO-CHINESE-REVIEW.md`、`docs-v923-no-chinese-review.md`、`shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`）。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 复核报告自身引用 | 443 | 各轮 REVIEW / NO-CHINESE-REVIEW / FIX-REVIEW 正文（v9.26：424） |
| 2 英语真题内容 | 81 | 英语卷解析中文释义中的“语文”一词（如“语文课”语境），非语文题 |
| 3 模拟卷数据 | 150 | index.json 16×3=48（v9.26 Lane C 批日志）+ 数据文件 34×3=102（answerNote “语文零新增”） |
| 4 历史报告 | 18 | PAPERS-MOCK-REPORT.md |
| 5 模拟卷 README | 26 | 历史日志 |
| 6 PENDING 历史 | 4 | 历史日志 |
| 7 OCR 依赖与测试 | 33 | ML Kit 中文 OCR 引用 + 测试注释（见下） |
| **合计** | **755** | |

+39 逐项归因（按文件计数差，闭合）：V926-REVIEW.md +17、V926-MOCK-REPORT.md +2、docs-v926-photosolve-laneD.md +6、模拟卷新 3 套数据文件 +9（石景山物理、朝阳化学 g2、门头沟化学，各 ×3 镜像）、模拟卷 index.json +3（v9.26 Lane C 批日志 ×3）、模拟卷 README.md +1、PhotoSolveProtocolV926Test.kt +1。合计 17+2+6+9+3+1+1 = 39。

**live 残留 0**：Swift 源码 0 处；Kotlin 主源码 2 处均为 `PhotoSolveService.kt` 的 ML Kit 中文 OCR 识别器引用（`:19` import `ChineseTextRecognizerOptions`、`:139` 构造），属 OCR 依赖、非语文题目数据；`"subject": "语文"` 全库 18 处命中全部位于 .md 报告正文（15 处在各轮 REVIEW，2 处在 docs-v926-photosolve-laneD.md，1 处在 docs-v923-no-chinese-review.md）；无语文数据文件。

## 7. 地理核验（485 行，v9.26：451，+34）

### 7a. 保留项逐项核验——全部在位（本 worktree 实测）
- 地理模块 64 个：`review-catalog.json` 中 id 801–864，`chapter` 字段 18/13/18/9/6（见 O5）。
- 地理考点 309 条：`review-lessons.json` 中 801–864 前缀键 309 条，五段式核心四件（conclusion / steps / example / pitfall）309/309 齐全，figureSvg 309/309 齐全。
- 地理 2D 图 16 个：`demo-geo.json` 16 条，subject 全为 geo（geo-atmos-circulation、geo-water-cycle、geo-monsoon、geo-plate、geo-rock-cycle、geo-ocean-current、geo-pressure-wind、geo-front-cyclone、geo-river-landform、geo-seawater、geo-soil、geo-population、geo-rotation、geo-revolution、geo-daylength、geo-climate）。
- “温带季风”拍照解题清理仍在：Swift/Kotlin 源码与测试中 0 命中，仅存于合法地理数据（demo-geo 2D 图 3 处、review-lessons 考点 1 处）与报告正文。

### 7b. 地理题库 live 残留 0——逐项 grep 核对并分类
命令：`grep -rnI --exclude-dir=.git -e '地理' -e 'geography' -e 'Geography' .`。

| 类别 | 行数 | 说明 |
|---|---|---|
| 1 模拟卷 index 历史日志 | 156 | 52×3 镜像（v9.26：53×3=159，−3 见下） |
| 2 复核报告自身引用 | 256 | 各轮 REVIEW / GEO-DELETE 报告 / photosolve 文档（v9.26：219） |
| 3 模拟卷 README 历史日志 | 24 | 不变 |
| 4 其他科目卷题干/解析用词 | 27 | 甘肃生物 12、辽宁生物 6、河北生物 3、福建物理 3、广州英语模拟卷 3（均为“地理”一词出现在他科题干/解析中） |
| 5 地理保留内容 | 6 | review-catalog 1×3 + review-lessons 1×3（科目字段，合法保留） |
| 6 代码内科目名与注释 | 9 | Stores/HomeViews/True3DViews/DemoScreen/HomeScreen/Repository 科目映射与注释 |
| 7 README 历史表述 | 4 | iOS/Android README 各 2 |
| 8 PENDING 历史日志 | 3 | 不变 |
| **合计** | **485** | |

+34 逐项归因（按文件计数差，闭合）：V926-REVIEW.md +28、docs-v926-photosolve-laneD.md +8、V926-MOCK-REPORT.md +1、模拟卷 index.json −3。合计 28+8+1−3 = 34。index −3 的原因：`batch` 字段为单条滚动最新注记，v9.26 Lane C 覆盖了 v9.25 Lane C 文本（该文本含 1 处“地理”未入库提及）；其余 52 行 gaps/excluded 历史全部保留，各批注记原文另存于 V9xx-MOCK-REPORT.md，非删除。

**live 残留 0**：`"subject": "地理"` / `"subject": "geography"` 全库 3 处命中全部位于 .md 报告正文（V925-REVIEW、V926-REVIEW、docs-v926-photosolve-laneD 各 1 处，均为检查模式的文字描述本身）；`papers-index.json` 分科条目地理 0；模拟卷 index.json 的 papers / perSubject / totals 中地理 0（perSubject 已无“地理”键）；逐题 subject 字段扫描地理题 0。

## 8. PENDING 对账（全部一致；本轮无记账修正）

### 真题（PENDING.md 最新行：v9.26 Lane B）
- PENDING 正文：已结构化条目 145 条；标题含题数者 124 条求和 2526，另 21 条早期条目标题未标题数（以数据文件为准）。
- `shared-data/papers-structured/index.json`：145 套 / totalQuestions 3108；与 PENDING 145/3108 一致。
- 数据文件：145 个套卷文件求和 3108 题；分科——物理 84 套/1335 题、数学 20 套/423 题、英语 15 套/885 题、化学 17 套/293 题、生物 9 套/172 题（与 v9.25 基数 + v9.26 新增 161 题逐科一致：数学 400+23、英语 833+52、物理 1270+65、化学 272+21、生物 172）。
- 145 + 66（剩余）= 211 ✓。
- 磁盘另有 2 个 `index-additions` 文件（math 11 题 + papers 2 题 = 13 题），未进索引——v9.26 遗留，本轮未动，仍待定夺。
- `papers-index.json` 477 → 480 条：+3 条均为 v9.26 模拟卷新套的 paper 条目（2024 石景山期末物理、2022 朝阳化学 g2、2022 门头沟化学），与 v9.26 Lane C 一致；README 的 477 将在下次涉及其改动时同步为 480（见 O6 注）。

### 模拟卷
- `shared-data/mock-papers/index.json`：totals papers 63 / structuredPapers 56 / structuredQuestions 1002 / searchIndexEntries 68 / directPdfUrls 34；perSubject 结构化题数：数学 235、物理 139、生物 308、英语 176、化学 144，合计 1002。
- 数据文件：56 个结构化文件求和 1002 题（分科与 index perSubject 逐科一致）；index papers 条目 63 条；63 − 56 = 7 套仅索引（化学 2、生物 2、数学 2、物理 1）；index 各条目 questionCount 求和 1002。
- 本轮无记账修正；PENDING.md 无需更新。

## 9. 返工清单

0 项。本轮 32 样本、16 公式、程序化审计全部通过；8 观察项中 6 项已修（O1a–O1d、O2、O3、O4），2 项（O6、O8）在 main 中已由 v9.26-fix 修好，O5、O7 为口径核实、无代码改动。

## 10. 新观察项（非返工，供协调人定夺）

- **N1 凸透镜放大率符号口径不一致**：凸透镜用 m=v/u=+0.50（像倒立，带符号约定应为 −0.50）；凹透镜用 m=|v|/u=+0.33（正立，符号正确）。两端互相一致，未在本轮改动——改哪一端口径需定夺（建议统一为带符号约定 m=v/u，凸透镜 −0.50）。

## 11. 未抽查的剩余数与已知局限

- 数学：六轮池已抽空；全历史口径下全部模型均已深抽过至少一次，下轮起数学只能复抽。
- 化学：可新抽剩 6 个（n2、nitric-acid、o2、pcl3、rate-energy、seawater）。
- 物理/生物：池已枯竭，本轮全部为复抽（已在 §2 明示）。
- 已知局限：无编译（本机无 kotlinc/swiftc），无真机验证；括号计数仅为静态自检。抽查结论限于代码与数据静态一致性。
- 本报告自身将计入下轮自引：预计语文 +17 行、地理 +28 行量级（与 V926-REVIEW 本轮贡献相同）。
