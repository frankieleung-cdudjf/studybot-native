# StudyBot v9.88 复核线：拍照 +40 / 真 3D 抽查 / 播放动画覆盖审计 / 残留核查 / 图示闸门

- 基线：仓库 `frankieleung-cdudjf/studybot-native` origin/main 最新树
  `16f9fc6`（v9.87 合入：模拟索引 902 套、结构化 **895 套 / 12481 题**，
  真题 210 套 / 4234 题，拍照 2683 用例，overlay fx/playT 修复已合入）。
  本线只读克隆至 `repo-snapshot/` 复核，为**仓外工作包**：**未 push、
  未改仓内文件、不发中间包**；18 道三电荷题、v8.3 未动；未付费、
  未用真实 Key。克隆触发系统执行风险检查，按 Victoria 2026-12-12
  长期同意及本任务 blanket 授权引用放行。
- 结论：拍照新增 40 例备齐且仓外对真实协议运行 **OK (40 tests)**
  （合入后预期 2723，待合入线全量运行）；真 3D 轮换抽查公式/结构
  **32/32 通过（0 新增返工）**，O1–O3 回归通过，全量结构审计 185 个
  0 问题；**播放动画覆盖审计在合入树上复跑通过：播放驱动 205/205、
  场景随进程变化 185/185 双端、静态 0**（§3，含 V987 发现 1/2 回归
  已修复确认）；语文/地理题级残留 **0**，地理保留项 64 模块 / 309
  考点 / 16 图齐全；figure_audit --gate 全库只读复跑通过，missing=0、
  unable 登记 1071（库内命中 1069，差 2 为已知陈旧登记，见 §5）。
- 性质明示：以上均为**静态复核**（自写仓外脚本只读解析仓内 JSON/源码
  文本 + 公式独立复算 + 仓内 audit_3d_animation / figure_audit 复跑 +
  拍照协议 JVM 单测），**非真机效果结论**；播放是否真动、化学现象
  是否对、120 fps、液态玻璃、手势、真实 Key 拍照解题仍待最终版在
  iPhone 真机点验。V987 §3.3 发现 3（overlay 场景级通用叠加与具体
  反应现象/粒子身份标注的贴合度）与发现 4（iOS 整场景重建帧率风险）
  静态审计无法判定，仍待真机逐类把关，本线不背书。

## 1. 拍照解题自测 +40（PS-V988-01..40）

- 产出 `PhotoSolveProtocolV988Test.kt`（40 个 `@Test`），合入目标
  `android/app/src/test/java/com/tifen/review/data/`；清单见
  `docs-v988-photosolve-lane-review.md`。
- 基线实数核对：快照内 77 个 `PhotoSolve*.kt` 测试文件 `@Test` 合计
  **2683**，与 v9.87 合入记录一致；合入后预期 **2723**。
- 只用 `TEST-MOCK` 哨兵与虚构占位（`ep-test-988`、`QUJD`），不用真实
  Key、不联网。覆盖：常量/模型/端点精确字符串、请求构造（采样参数、
  豆包空图退化、DeepSeek 忽略图片、OCR 转义）、响应提取畸形结构、
  JSON 抠取与截断判定、七段解析与缺段清单、HTTP 错误映射（402/429
  分离、404 双端文案）、IOException 分类（含 SocketTimeoutException
  子类）、mock 分学科/分题型结论数值。
- **二面角钝角锁定（新变体）**：法向量只用数量积列方程组
  （n·a=0、n·b=0），cosθ=-5/13、sinθ=12/13、**tanθ=-12/5**
  （θ≈112.62° 钝角），断言负号保留、无补角 67.38；另加点面距离锁定
  d=|AP·n|/|n|=16/3，全文无超纲工具字样。
- 验证：仓外 kotlinc + JUnit 编译真实 `PhotoSolveProtocol.kt` + 新测试
  运行 **OK (40 tests)**。合入线仍须全量运行 2723 才算无回归。

## 2. 真 3D 轮换抽查 32 个

轮换按 V987 定案：各科 id 排序、起点 **88**、步长 **23**（与各科总数
69/47/50/19 均互质，生物本轮无需改步长），跳过必查项后取满每科 8 个，
必查 6 项（氢键/NaCl/DNA/光合/神经/有丝分裂）强制入选。与 V987
非必查样本重叠 3 个（bio-cell-structure、phys-series、phys-sound）。
**下轮起点 89，步长建议 29（仍须避开与各科总数不互质的步长）。**

| 学科 | 抽查模型 | 公式/结构 |
|---|---|---|
| 数学 | math-conic-parabola-left、math-func-cos、math-func-log-shift、math-func-sincos-sum、math-solid-cylinder、math-solid-pyramid-tri、math-sphere-tetra-3d、math-vector-proj | 通过 |
| 物理 | phys-sound、phys-friction、phys-series、phys-freefall、phys-satellite、phys-field-composite-3d、phys-refraction、phys-em-induction | 通过 |
| 化学 | chem-rate-energy、chem-co2、chem-o2、chem-caco3-hcl、chem-c2h2、chem-kcl、chem-nacl（必查）、chem-hbond（必查） | 通过 |
| 生物 | bio-mendel、bio-phototropism、bio-cell-structure、bio-energy-flow、bio-nerve（必查）、bio-photosynthesis（必查）、bio-dna（必查）、bio-mitosis-3d（必查） | 通过 |

32 个样本 scene 字符串双端（iOS `True3DViews.swift` / Android
`True3DView.kt`）均在位，steps 除 phys-em-induction 为 5 条外均为
4 条。shape 字面量除设计如此外双端均在位：`chem-co2`、`chem-c2h2`、
`chem-hbond` 为 `mol3d` 通用渲染（按 atoms/bonds 数据渲染，不按
shape 分支，与历轮口径一致）；`phys-freefall`、`phys-field-composite-3d`、
`bio-mitosis-3d` 无 shape 键（独立场景）。

### 公式独立复算（默认参数）

| 模型 | 复算 | 结论 |
|---|---|---|
| math-conic-parabola-left | p=2：y²=-4x，焦点 (-1,0)=(-p/2,0)，准线 x=1=p/2，e=1 | ✓ |
| math-func-cos | a=b=1、c=0：y=cos x，偶函数，周期 2π，最大值 1、最小值 -1 | ✓ |
| math-func-log-shift | a=1、b=c=0：y=ln x，定义域 x>0，渐近线 x=0，零点 x=1 | ✓ |
| math-func-sincos-sum | a=b=1：y=sin x+cos x=√2·sin(x+π/4)，R=√2≈1.41，最大值 √2 | ✓ |
| math-solid-cylinder | r=2、h=4：S侧=2πrh=16π≈50.27，V=πr²h=16π≈50.27 | ✓ |
| math-solid-pyramid-tri | a=3、h=3：底面 S=(√3/4)·9=9√3/4，V=Sh/3=9√3/4≈3.90 | ✓ |
| math-sphere-tetra-3d | a=2：R=a√6/4=√6/2≈1.22，r=a√6/12=√6/6≈0.41，R:r=3:1，高 h=2√(2/3)≈1.63 | ✓ |
| math-vector-proj | a=(2,1)、b=(3,0)：a·b=6，投影数量 6/3=2，cosθ=6/(3√5)≈0.894 | ✓ |
| phys-sound | f=440 Hz、v≈340 m/s：λ=v/f≈0.77 m，纵波疏密相间 | ✓ |
| phys-friction | μ=0.4、m=2 kg（g=10）：f_max=μmg=8 N，默认拉力 F=8 N 恰为临界值 | ✓ |
| phys-series | U=6 V、R₁=5 Ω、R₂=10 Ω：I=6/15=0.4 A，U₁=2 V、U₂=4 V，U₁+U₂=U | ✓ |
| phys-freefall | h=20 m、g=9.8：t=√(2h/g)≈2.02 s，落地 v=gt=√(2gh)≈19.8 m/s | ✓ |
| phys-satellite | h=400 km：v=7.9·√(6371/6771)≈7.66 km/s < 第一宇宙速度 7.9，高度越高越慢 | ✓ |
| phys-field-composite-3d | 默认 E=0 退化纯磁场：r=mv/(qB)、T=2πm/(qB) 与 v 无关，洛伦兹力始终⊥v 不做功 | ✓ |
| phys-refraction | θ₁=30°、n=1.5：sinθ₂=sin30°/1.5=1/3，θ₂≈19.5°<θ₁（空气→介质偏向法线） | ✓ |
| phys-em-induction | n=100、dB/dt=0.5（S=1 m² 口径）：E=n·ΔΦ/Δt=100×0.5=50 V，楞次定律定方向 | ✓ |
| chem-rate-energy | 催化剂降低活化能 Ea、加快反应速率，不改变反应热 ΔH 与平衡位置 | ✓ |
| chem-co2 | 直线形 O=C=O，键角 180°，极性键、非极性分子 | ✓ |
| chem-o2 | O=O 双键双原子分子，助燃、使带火星木条复燃 | ✓ |
| chem-caco3-hcl | CaCO₃+2HCl=CaCl₂+H₂O+CO₂↑ 配平；离子方程式 CaCO₃+2H⁺=Ca²⁺+H₂O+CO₂↑；石灰水变浑浊验 CO₂ | ✓ |
| chem-c2h2 | 原子坐标直线排布，C≡C 距 1.20、C-H 距 1.06，键级 1/3/1，可加成 | ✓ |
| chem-kcl | NaCl 型配位数 6、晶胞 K⁺ 4 / Cl⁻ 4、a=629 pm、密度复算 ≈1.99 g/cm³ | ✓ |
| chem-nacl（必查） | 配位数 6、晶胞 Na⁺ 4 / Cl⁻ 4、a=563 pm、密度复算 ≈2.18 g/cm³ | ✓ |
| chem-hbond（必查） | 坐标复算 O…O=2.76 Å、H…O=1.80 Å、左水键角 ≈104.5°，O—H…O 近直线 | ✓ |
| bio-mendel | DD×dd→F₁ 全 Dd 高茎；F₁ 自交 F₂ 基因型 1:2:1、表现型高:矮=3:1 | ✓ |
| bio-phototropism | 单侧光→生长素向背光侧运输→背光侧生长快→向光弯曲（感光在尖端） | ✓ |
| bio-cell-structure | 细胞膜+细胞质+细胞核；线粒体供能、核糖体合成蛋白质，植物特有叶绿体/液泡/细胞壁 | ✓ |
| bio-energy-flow | 单向、逐级递减，传递效率约 10%–20%：100→10–20→1–4，营养级越高能量越少 | ✓ |
| bio-nerve（必查） | 静息约 -70 mV 外正内负（K⁺ 外流）、峰值约 +30 mV（Na⁺ 内流），电→化学→电信号 | ✓ |
| bio-photosynthesis（必查） | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 配平；光反应类囊体薄膜供 ATP/NADPH、暗反应叶绿体基质 | ✓ |
| bio-dna（必查） | A—T 2 氢键、G—C 3 氢键，螺距 3.4 nm/10 对、直径 2 nm，反向平行 | ✓ |
| bio-mitosis-3d（必查） | 人体 46 条染色体，中期着丝粒排赤道板，后期暂为 92 条，子细胞各 46 条、DNA 回 2C | ✓ |

公式/结构返工数：**0**。

### O1–O3 回归（文本核对，通过）

- O1 坐标系开关：真 3D 场景 27 类；iOS `axesNode(` 26 处、Android
  `axesDraws(` 26 处（各含 1 处定义 + 25 调用，与 V985–V987 一致），
  field3d/groove3d 手工坐标组另计，27/27 覆盖。
- O2 安卓点位字母：`true3DLetterLines` 5 处在位，Android
  `flags.letters` 8 处引用（iOS 4 处），与数值开关独立（与 V987 一致）。
- O3 bio3d：生物 19 个模型中 18 个带 shape（dna 与 dna-replication
  分列），mitosis 为独立 mitosis3d 场景无 shape 键，双端 scene/shape
  文本一致。

### 全量结构审计

- 真 3D 185 个（数 69 / 物 47 / 化 50 / 生 19），地理 2D 16 个，
  内置 4 个（正弦/平抛/弹性碰撞/原电池），合计 **205**，重复 id 0。
- 结构问题 0：name/scene 齐全、steps 均 ≥3、params 均有 k/label/def 且
  def 在 [min,max] 内、mol3d bonds 索引均在 atoms 范围内。
- 三镜像（shared-data / Android assets / iOS Resources）7 个 batch +
  demo-geo.json 共 8 文件 md5 全一致。
- 未编译 App、未真机验证（静态复核，非真机结论）。

## 3. 播放动画覆盖审计（合入树复跑，静态代码审计）

判定口径同 V987（逐模型、双端分别判定，脚本 `audit_v988.py` 独立
复算 + 仓内 `scripts/audit_3d_animation.py` 复跑互证）：①详情页播放
定时器是否对全部模型推进 progress；②场景构建函数（去注释后）是否
引用 progress/effProgress/prog，或有进程动态层 overlay 覆盖该场景；
③progress 与 params["prog"] 是否双向同步。引用进程变量只证「接线」，
不证运动幅度/现象正确，更不证真机帧率。

- **播放驱动 205/205**：iOS `DemoViews.swift` 定时器
  `guard playing else { return }` 全量推进（groove3d 按真实物理时长
  播完停住，其余 8 秒一轮循环；旧 `guard playing, scene == "groove3d"`
  限定已不在）；Android `LaunchedEffect(playing, model.id)` 全量推进，
  渲染器 `effProgress = progress` 单数据源。2D 地理/内置画布
  `t = progress * 10` 双端在位，与滑杆单数据源。205 = 真 3D 185 +
  地理 2D 16 + 内置 4。
- **场景随进程变化 185/185 双端**：iOS 动态 185/185、Android 动态
  185/185、任一端静态 **0**；化学 50/50；抽查 32 个 32/32 双端动态
  （含必查氢键/NaCl/DNA/光合/神经/有丝分裂，V987 基线时必查 6 项中
  5 项播放无场景变化，现已全量接线）。进程动态层
  `buildProgressOverlay` 双端均在渲染路径调用，switch/when 覆盖全部
  **27 类场景**（default 分支为空，但 27 类无一落入 default）。
- **滑杆联动**：progress ↔ params["prog"] 双向同步双端均在位。
- **仓内审计互证**：`python3 scripts/audit_3d_animation.py` 输出
  `AUDIT PASS 205/205 播放驱动+场景动态+滑杆联动`，EXIT=0，与本线
  独立复算一致。
- **V987 发现 1/2 回归已修复**：①iOS overlay 的 `dot()` 球体已设
  `d.name = "fx"`、沉淀层 `sed.name = "fx"`，纯模型开关可隐藏动态层
  粒子/沉淀；②Android `playT` 代码引用 0（仅剩 3 处注释提及，
  True3DView.kt 2 处、DemoScreen.kt 1 处），死字段已删。
- **仍待真机**：V987 发现 3（overlay 为场景级通用叠加，气泡/沉淀/
  电子离子迁移与具体反应现象、粒子身份标注的贴合度）与发现 4
  （iOS updateUIView 每次 progress 变化整场景重建的帧率/发热）静态
  无法判定，须 Victoria 真机逐类点验，不宣称 120 fps、不宣称真机已修复。

## 4. 语文/地理题级残留 + 地理保留项

题级数据逐文件解析（paper.subject 与逐题 subject 双核，逐题与套卷科目
不一致数 0）：

| 数据 | 规模 | 科目分布 | 语文/地理 |
|---|---|---|---|
| papers-structured（真题） | 210 套 / 4234 题 | 物理 142 套、化学 20、数学 20、英语 16、生物 12 | 0 / 0 |
| mock-papers（模拟结构化） | 895 套 / 12481 题 | 英语 218 套/4085 题、数学 194/2457、化学 175/2187、生物 163/2093、物理 145/1659 | 0 / 0 |
| papers-index | 1304 条 | 物理 426、英语 236、数学 233、化学 216、生物 193 | 0 / 0 |
| questions/vector-bank | 119 题 | 物理 119 | 0 / 0 |

（mock 索引总套数 902 = 结构化 895 + 未结构化 7，`mock-papers/index.json`
totals 明示；papers-structured 与 mock-papers 目录各另含 1 个 index.json
索引文件，非套卷，未计入结构化套数。）

- shared-data 下题级数据文件名含 chinese/geography/yuwen/dili 的
  文件 0 个；仅 `papers-structured/V914-NO-CHINESE-REVIEW.md` 一份
  历史复核文档名含 CHINESE，非题级残留。
- 地理保留项齐全：review-catalog 科目为物理/数学/化学/生物/地理
  （无语文）；地理 **64 模块 / 309 考点**（全目录 463 模块 / 2503 考点，
  与 review-lessons 2503 条对应）；demo-geo.json **16 图**在位且三镜像
  md5 一致。

## 5. figure_audit --gate 只读复跑

```
$ python3 scripts/figure_audit.py --gate \
    shared-data/papers-structured/*.json \
    shared-data/mock-papers/*.json \
    shared-data/questions/*.json
入库闸门通过: 无图依赖无图题
EXIT=0
```

自写脚本按同一口径只读复算：

```
total=16834 figdep=4183 withfig=3114 unable_registry=1071 unable_in_library=1069 missing=0
unable 分科（库内命中）: 物理 844 / 生物 142 / 化学 73 / 数学 10
```

unable 登记 1071 与库内命中 1069 差 2 为已知陈旧登记
（`mock-2022-fengtai-physics-g1-9`、`mock-2022-fengtai-physics-g1-10`
题干已改写为图线文字描述，不再命中图依赖模式，V986 已查明），
无缺图、不影响闸门；合入线可顺手清理该 2 条登记（非必须）。

注：`figure_audit.py --gate` 不带文件参数时会落入 audit() 并写
FIGURE-AUDIT.md；本线按只读要求带全库文件参数运行 gate，未写仓内
任何文件（快照为仓外只读克隆）。

## 6. 产出清单（~/workspace/v988-lane-review/）

- `V988-REVIEW.md`：本报告。
- `PhotoSolveProtocolV988Test.kt`：拍照 +40 测试文件，待合入运行
  （预期全量 2723）。
- `docs-v988-photosolve-lane-review.md`：拍照用例清单。
- `audit_v988.py` + `audit-v988-output.json`：仓外只读审计脚本与输出
  （含 32 样本明细、动画逐模型判定计数、残留/图示复算）。
- `harness/out/`：新 40 例仓外编译产物（OK 40 tests 的运行证据）。
- `repo-snapshot/`：origin/main 16f9fc6 只读克隆快照（复核依据）。

未 push、未发中间包；18 道三电荷题、v8.3 未动；未付费、未用真实 Key。
全部结论为静态复核，非真机结论；播放动画接线已在合入树静态全量通过，
真机动静/化学现象/帧率仍待 Victoria 在 iPhone 点验。
