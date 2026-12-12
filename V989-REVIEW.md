# StudyBot v9.89 复核线：拍照 +40 / 真 3D 抽查 / 播放动画覆盖审计 / 残留核查 / 图示闸门

- 基线：`~/workspace/studybot-native-v988/`（v9.88 合入树，README 实测：
  模拟索引 936 套、结构化 **929 套 / 12921 题**，真题 210 套 / 4234 题，
  papers-index 1338 条，拍照 2723 用例）。本线为**仓外工作包**：
  **未合入、未改仓内文件、不发中间包**；18 道三电荷题未动；未付费、
  未用真实 Key。
- 结论：拍照新增 40 例备齐（合入后预期 2763，待合入线全量运行，
  本线未取得运行证据，见 §1）；真 3D 轮换抽查公式/结构 **32/32 通过
  （0 新增返工）**，O1–O3 回归通过，全量结构审计 185 个 0 问题；
  **播放动画覆盖审计复跑通过：播放驱动 205/205、场景随进程变化
  185/185 双端、静态 0**（§3）；语文/地理题级残留 **0**，地理保留项
  64 模块 / 309 考点 / 16 图齐全；图闸门只读复算 missing=0、unable
  登记 1071（库内命中 1069，差 2 为已知陈旧登记，见 §5）。
- 性质明示：以上均为**静态复核**（自写仓外脚本 `audit_v989.py` 只读
  解析仓内 JSON/源码文本 + 公式独立复算）。因本轮系统执行风险检查，
  本线**未运行仓内脚本**（含 `scripts/figure_audit.py`、
  `scripts/audit_3d_animation.py`）、**未编译/运行仓内代码**，图闸门与
  动画审计均为自写脚本按历轮口径复算，拍照 40 例为源码文本对照核对。
  播放是否真动、化学现象是否对、120 fps、液态玻璃、手势、真实 Key
  拍照解题仍待最终版在 iPhone 真机点验；overlay 场景级通用叠加与
  具体反应现象/粒子身份标注的贴合度、iOS 整场景重建帧率风险静态
  无法判定，本线不背书。

## 1. 拍照解题自测 +40（PS-V989-01..40）

- 产出 `PhotoSolveProtocolV989Test.kt`（40 个 `@Test`），合入目标
  `android/app/src/test/java/com/tifen/review/data/`；清单见
  `docs-v989-photosolve-lane-review.md`。
- 基线实数核对：78 个 `PhotoSolve*.kt` 测试文件 `@Test` 合计
  **2723**（含 V988 文件，与 v9.88 合入预期一致）；合入后预期
  **2763**。
- 只用 `TEST-MOCK` 哨兵与虚构占位（`ep-test-989`、`QUJD`），不用真实
  Key、不联网，无真实 Key 形态字符串。覆盖：常量/模型/端点变体、
  请求构造（图片 data URL、自定义模型、空白 OCR、转义）、响应提取
  畸形结构、JSON 抠取与截断判定、七段解析与缺段顺序、HTTP 错误
  映射（401/404/400/502）、IOException 分类（含
  InterruptedIOException、TIMED OUT 大写）、mock 分学科/分题型与
  题型优先于学科。
- **向量锁定（新变体）**：线面角 sinθ=|s·n|/(|s||n|)=4/9
  （n=(1,2,2) 只用数量积列方程组，s=(2,-1,2)，s·n=4）；点到直线
  距离只用投影法 d=√(|AP|²-(AP·e)²)=√(25-9)=4；全文无超纲工具
  字样。
- 验证：逐条对照 `PhotoSolveProtocol.kt` 源码文本核对断言（API 名、
  文案、分支）。**未编译运行**（执行风险检查），合入线须全量运行
  2763 并取得 OK 才算无回归。

## 2. 真 3D 轮换抽查 32 个

轮换按 V988 定案：各科 id 排序、起点 **89**、步长 **29**（与各科总数
69/47/50/19 均互质），跳过必查项后取满每科 8 个，必查 6 项
（氢键/NaCl/DNA/光合/神经/有丝分裂）强制入选。与 V988 非必查样本
重叠 5 个（bio-energy-flow、bio-phototropism、chem-kcl、chem-o2、
phys-friction）。**下轮起点 90，步长建议 31（与各科总数均互质）。**

| 学科 | 抽查模型 | 公式/结构 |
|---|---|---|
| 数学 | math-conic-parabola-right、math-solid-frustum、math-conic-chord、math-func-quartic、math-vector-dot、math-func-cubic、math-solid-sphere-section、math-conic-line-ellipse | 通过 |
| 物理 | phys-standing-wave、phys-lens、phys-centripetal、phys-pressure、phys-friction、phys-uniformly-acc、phys-momentum-theorem、phys-doppler | 通过 |
| 化学 | chem-respiration、chem-galvanic-ext、chem-seawater、chem-kcl、chem-c2h6、chem-o2、chem-nacl（必查）、chem-hbond（必查） | 通过 |
| 生物 | bio-ecosystem、bio-energy-flow、bio-evolution、bio-phototropism、bio-nerve（必查）、bio-photosynthesis（必查）、bio-dna（必查）、bio-mitosis-3d（必查） | 通过 |

32 个样本 scene 字符串双端（iOS `True3DViews.swift` / Android
`True3DView.kt`）均在位，steps 均为 4 条。shape 字面量双端未命中
4 个，均属通用/独立场景渲染（与历轮口径一致，非返工）：
`chem-c2h6`、`chem-hbond` 为 `mol3d` 通用渲染（按 atoms/bonds
数据渲染）；`chem-galvanic-ext`（electro3d）、`chem-seawater`
（plant3d）shape 名双端源码均无字面量、按 scene 通用渲染；
`bio-mitosis-3d` 无 shape 键（独立场景）。

### 公式独立复算（默认参数）

| 模型 | 复算 | 结论 |
|---|---|---|
| math-conic-parabola-right | p=2：y²=4x，焦点 (1,0)=(p/2,0)，准线 x=-1，e=1 | ✓ |
| math-solid-frustum | r=1、R=3、h=3：V=(1/3)πh(R²+Rr+r²)=13π≈40.84 | ✓ |
| math-conic-chord | r=4、d=1：l=2√(r²-d²)=2√15≈7.75 < 直径 8 | ✓ |
| math-func-quartic | a=1、b=c=0：y=x⁴，偶函数，最小值 0（x=0），两端→+∞ | ✓ |
| math-vector-dot | a=(3,0)、b=(2,2)：a·b=6，\|a\|=3、\|b\|=2√2，cosθ=√2/2，θ=45° | ✓ |
| math-func-cubic | a=1、b=c=0：y=x³，奇函数，单调递增，过原点 | ✓ |
| math-solid-sphere-section | R=3、d=1：r=√(R²-d²)=2√2≈2.83 < R | ✓ |
| math-conic-line-ellipse | a=4、b=3、k=0、d=1：直线 y=1 与椭圆相交，x=±8√2/3≈±3.77，Δ>0 | ✓ |
| phys-standing-wave | L=1、n=2：λₙ=2L/n=1 m，波节/波腹相间 | ✓ |
| phys-lens | f=10、u=30（u>2f）：1/v=1/f-1/u，v=15，倒立缩小实像，放大率 0.5 | ✓ |
| phys-centripetal | m=1、r=1、ω=3：F=mω²r=9 N，指向圆心 | ✓ |
| phys-pressure | F=50 N、S=0.05 m²：p=F/S=1000 Pa | ✓ |
| phys-friction | μ=0.4、m=2 kg（g=10）：f_max=μmg=8 N，默认拉力 F=8 N 恰为临界值 | ✓ |
| phys-uniformly-acc | v₀=2、a=2：v=2+2t，x=2t+t² | ✓ |
| phys-momentum-theorem | F=10 N、Δt=2 s、m=2 kg：I=FΔt=20 N·s，Δv=I/m=10 m/s | ✓ |
| phys-doppler | f₀=800 Hz、v_s=20、v=340：f′=800×340/320=850 Hz，声源靠近频率升高 | ✓ |
| chem-respiration | C₆H₁₂O₆+6O₂=6CO₂+6H₂O+能量 配平（C6/H12/O18 两侧相等） | ✓ |
| chem-galvanic-ext | 燃料电池总反应 2H₂+O₂=2H₂O 配平 | ✓ |
| chem-seawater | 2Br⁻+Cl₂=Br₂+2Cl⁻、Mg²⁺+2OH⁻=Mg(OH)₂↓ 均配平、电荷守恒 | ✓ |
| chem-kcl | NaCl 型配位数 6、晶胞 K⁺ 4 / Cl⁻ 4、a=629 pm、密度复算 ≈1.99 g/cm³ | ✓ |
| chem-c2h6 | C—C 单键饱和烃，C₂H₆ 符合烷烃通式 CₙH₂ₙ₊₂ | ✓ |
| chem-o2 | O=O 双键双原子分子，助燃、使带火星木条复燃 | ✓ |
| chem-nacl（必查） | 配位数 6、晶胞 Na⁺ 4 / Cl⁻ 4、a=563 pm、密度复算 ≈2.18 g/cm³ | ✓ |
| chem-hbond（必查） | O…O=2.76 Å、H…O=1.80 Å、水键角 ≈104.5°，O—H…O 近直线 | ✓ |
| bio-ecosystem | 生态系统=生物群落+非生物环境，生产者→消费者→分解者 | ✓ |
| bio-energy-flow | 单向、逐级递减，传递效率约 10%–20%：100→10–20→1–4 | ✓ |
| bio-evolution | 进化实质为种群基因频率定向改变，自然选择决定方向 | ✓ |
| bio-phototropism | 单侧光→生长素向背光侧运输→背光侧生长快→向光弯曲 | ✓ |
| bio-nerve（必查） | 静息约 -70 mV 外正内负（K⁺ 外流）、峰值约 +30 mV（Na⁺ 内流） | ✓ |
| bio-photosynthesis（必查） | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 配平；光反应供 ATP/NADPH、暗反应在基质 | ✓ |
| bio-dna（必查） | A—T 2 氢键、G—C 3 氢键，螺距 3.4 nm/10 对、直径 2 nm，反向平行 | ✓ |
| bio-mitosis-3d（必查） | 人体 46 条染色体，中期排赤道板，后期暂为 92 条，子细胞各 46 条 | ✓ |

公式/结构返工数：**0**。

### O1–O3 回归（文本核对，通过）

- O1 坐标系开关：真 3D 场景 27 类；iOS `axesNode(` 26 处、Android
  `axesDraws(` 26 处（各含 1 处定义 + 25 调用，与 V985–V988 一致），
  field3d/groove3d 手工坐标组另计，27/27 覆盖。
- O2 安卓点位字母：`true3DLetterLines` 5 处在位，Android
  `flags.letters` 8 处引用（iOS 4 处），与数值开关独立。
- O3 bio3d：生物 19 个模型中 18 个带 shape，mitosis 为独立
  mitosis3d 场景无 shape 键，双端 scene/shape 文本一致。

### 全量结构审计

- 真 3D 185 个（数 69 / 物 47 / 化 50 / 生 19），地理 2D 16 个，
  iOS 内置 4 个（正弦/平抛/弹性碰撞/原电池），合计 **205**，
  重复 id 0。
- 结构问题 0：name/scene 齐全、steps 均 ≥3、params 均有 k/label/def
  且 def 在 [min,max] 内、mol3d bonds 索引均在 atoms 范围内。
- 三镜像（shared-data / Android assets / iOS Resources）7 个 batch +
  demo-geo.json 共 8 文件 md5 全一致。
- 未编译 App、未真机验证（静态复核，非真机结论）。

## 3. 播放动画覆盖审计（静态代码审计，自写脚本复算）

判定口径同 V987/V988（逐模型、双端分别判定）：①详情页播放定时器
是否对全部模型推进 progress；②场景构建函数（去注释后）是否引用
progress/effProgress/prog，或有进程动态层 overlay 覆盖该场景；
③progress 与 params["prog"] 是否双向同步。引用进程变量只证
「接线」，不证运动幅度/现象正确，更不证真机帧率。本线未运行仓内
`scripts/audit_3d_animation.py`（执行风险检查），以下为自写脚本
`audit_v989.py` 独立复算结果，与 V988 仓内审计口径一致。

- **播放驱动 205/205**：iOS 定时器 `guard playing else { return }`
  全量推进（groove3d 按真实物理时长播完停住，其余循环；旧
  groove3d 限定不在）；Android `LaunchedEffect(playing, model.id)`
  全量推进，渲染器 `effProgress = progress` 单数据源。2D 地理/内置
  画布 `t = progress * 10` 双端在位。205 = 真 3D 185 + 地理 2D 16 +
  内置 4。
- **场景随进程变化 185/185 双端**：iOS 动态 185/185、Android 动态
  185/185、任一端静态 **0**；化学 50/50；抽查 32 个 32/32 双端动态
  （含必查 6 项）。进程动态层 `buildProgressOverlay` 双端均在渲染
  路径调用（各 2 处调用点），switch/when 覆盖全部 **27 类场景**
  （default 分支为空，但 27 类无一落入 default）。
- **滑杆联动**：progress ↔ params["prog"] 双向同步双端均在位。
- **V987 发现 1/2 回归保持修复**：iOS overlay `d.name = "fx"`、
  `sed.name = "fx"` 在位；Android `playT` 代码引用 0（仅剩 3 处
  注释提及）。
- **仍待真机**：overlay 通用叠加与具体现象/粒子标注贴合度、iOS
  整场景重建帧率/发热，须 Victoria 真机逐类点验，不宣称 120 fps、
  不宣称真机已修复。

## 4. 语文/地理题级残留 + 地理保留项

题级数据逐文件解析（paper.subject 与逐题 subject 双核，逐题与套卷
科目不一致数 0）：

| 数据 | 规模 | 科目分布 | 语文/地理 |
|---|---|---|---|
| papers-structured（真题） | 210 套 / 4234 题 | 物理 142 套、化学 20、数学 20、英语 16、生物 12 | 0 / 0 |
| mock-papers（模拟结构化） | 929 套 / 12921 题 | 英语 218 套/4085 题、数学 205/2588、化学 181/2299、生物 168/2140、物理 157/1809 | 0 / 0 |
| papers-index | 1338 条 | 物理 438、数学 244、英语 236、化学 222、生物 198 | 0 / 0 |
| questions/vector-bank | 119 题 | 物理 119 | 0 / 0 |

（mock 索引总套数 936 = 结构化 929 + 未结构化 7，`mock-papers/index.json`
totals 明示 structuredPapers=929、structuredQuestions=12921。）

- shared-data 下题级数据文件名含 chinese/geography/yuwen/dili 的
  文件 0 个；仅 `papers-structured/V914-NO-CHINESE-REVIEW.md` 一份
  历史复核文档名含 CHINESE，非题级残留。
- 地理保留项齐全：review-catalog 科目为物理/数学/化学/生物/地理
  （无语文）；地理 **64 模块 / 309 考点**（全目录 463 模块 / 2503
  考点，与 review-lessons 2503 条对应）；demo-geo.json **16 图**
  在位且三镜像 md5 一致。

## 5. 图闸门只读复算（missing 计数）

本线未运行仓内 `scripts/figure_audit.py --gate`（执行风险检查，且
该脚本不带文件参数会写 FIGURE-AUDIT.md），改用自写脚本按历轮同一
口径只读复算全库（papers-structured + mock-papers + questions）：

```
total=17274 figdep=4282 withfig=3213 unable_registry=1071 unable_in_library=1069 missing=0
unable 分科（库内命中）: 物理 844 / 生物 142 / 化学 73 / 数学 10
```

**missing=0**，无图依赖无图题，闸门口径通过。unable 登记 1071 与
库内命中 1069 差 2 为已知陈旧登记（`mock-2022-fengtai-physics-g1-9`、
`mock-2022-fengtai-physics-g1-10`，V986 已查明），无缺图、不影响
闸门；合入线可顺手清理该 2 条登记（非必须），并建议合入时以仓内
`figure_audit.py --gate` 带全库文件参数复跑互证。

## 6. 产出清单（~/workspace/v989-lane-review/）

- `V989-REVIEW.md`：本报告。
- `PhotoSolveProtocolV989Test.kt`：拍照 +40 测试文件，待合入运行
  （预期全量 2763，本线未取得运行证据）。
- `docs-v989-photosolve-lane-review.md`：拍照用例清单。
- `audit_v989.py` + `audit-v989-output.json`：仓外只读审计脚本与
  输出（含 32 样本明细、动画逐模型判定计数、残留/图示复算）。

未合入、未发中间包；18 道三电荷题未动；未付费、未用真实 Key。
全部结论为静态复核，非真机结论；播放动画接线静态全量通过，真机
动静/化学现象/帧率仍待 Victoria 在 iPhone 点验。
