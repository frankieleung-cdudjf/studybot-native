# StudyBot v9.87 复核线：拍照 +40 / 真 3D 抽查 / 播放动画覆盖审计 / 残留核查 / 图示闸门

- 基线：v9.86 合入树（模拟索引 860 套、结构化 **853 套 / 11979 题**，
  真题 210 套 / 4234 题，拍照 2643 用例），只读导出快照至
  `repo-snapshot/` 复核。本线为**仓外工作包**：**未 push、未改仓内文件、
  不发中间包**；18 道三电荷题、v8.3 未动；未付费、未用真实 Key。
- 播放动画审计另对照未合入的 `../v987-3d-anim/` 修复树（只读文本审计），
  用以核实修复是否真正接线；修复树结论**不等于已合入、更不等于真机已修复**。
- 结论：拍照新增 40 例仓外对真实协议运行 **OK (40 tests)**（合入后预期
  2683，待合入线全量运行）；真 3D 轮换抽查公式/结构 **32/32 通过**，
  O1–O3 回归通过，全量结构审计 185 个 0 问题；**播放动画基线确认大面积
  未接线**（见 §3：iOS 播放只驱动 groove3d 1/185、场景任一端静态
  125/185、化学 27/50 任一端静态），修复树静态审计 185/185 双端动态、
  驱动全量，但留 3 项静态发现待合入时处理（§3.3）；语文/地理题级残留
  **0**，地理保留项 64 模块 / 309 考点 / 16 图齐全；figure_audit --gate
  全库只读复跑通过，missing=0、unable 登记 1071（库内命中 1069，差 2
  为已知陈旧登记，见 §5）。
- 性质明示：以上均为**静态复核**（自写仓外脚本只读解析 JSON/源码文本 +
  公式独立复算 + 仓内 figure_audit 闸门复跑 + 拍照协议 JVM 单测），
  **非真机效果结论**；播放是否真动、化学现象是否对、120 fps、液态玻璃、
  手势、真实 Key 拍照解题仍待最终版在 iPhone 真机点验。

## 1. 拍照解题自测 +40（PS-V987-01..40）

- 产出 `PhotoSolveProtocolV987Test.kt`（40 个 `@Test`），合入目标
  `android/app/src/test/java/com/tifen/review/data/`；清单见
  `docs-v987-photosolve-lane-review.md`。
- 基线实数核对：快照内 76 个 `PhotoSolve*.kt` 测试文件 `@Test` 合计
  **2643**，与 v9.86 合入记录一致；合入后预期 **2683**。
- 只用 `TEST-MOCK` 哨兵与虚构占位（`ep-test-987`、`QUJD`），不用真实 Key、
  不联网。覆盖：常量/端点、请求构造与 OCR 转义、图文顺序、响应提取
  畸形结构、JSON 抠取（围栏/嵌套）、截断判定、七段解析与缺段清单、
  HTTP 错误映射、IOException 分类、mock 学科/题型优先级。
- **二面角钝角锁定（新变体）**：法向量只用数量积列方程组
  （n·a=0、n·b=0），cosθ=-3/5、sinθ=4/5、**tanθ=-4/3**（θ≈126.87°
  钝角），断言负号保留、无补角 53.13；另加点面距离锁定
  d=|AP·n|/|n|=11/3，全文无超纲工具字样。
- 验证：仓外 kotlinc + JUnit 编译真实 `PhotoSolveProtocol.kt` + 新测试
  运行 **OK (40 tests)**。合入线仍须全量运行 2683 才算无回归。

## 2. 真 3D 轮换抽查 32 个

轮换按 V986 定案：各科 id 排序、起点 **87**、步长 **19**，跳过必查项后
取满每科 8 个，必查 6 项（氢键/NaCl/DNA/光合/神经/有丝分裂）强制入选。
**一处偏差明示**：生物总数恰为 19，与步长 19 不互质（下标恒定、轮换
失效），生物改步长 **7**，其余三科仍 87/19。与 V986 非必查样本重叠
3 个（bio-evolution、chem-protein、phys-efield-lines）。
**下轮起点 88，步长建议 23（生物总数 19 时仍须避开与各科总数不互质的步长）。**

| 学科 | 抽查模型 | 公式/结构 |
|---|---|---|
| 数学 | math-conic-parabola-focus、math-func-quadratic、math-solid-sphere-section、math-chart-regression、math-func-comp-cos、math-solid-cone-unfold、math-vector-angle、math-conic-hyperbola | 通过 |
| 物理 | phys-series、phys-efield、phys-parallel、phys-buoyancy、phys-interference、phys-sound、phys-efield-lines、phys-pendulum | 通过 |
| 化学 | chem-protein、chem-caco3、chem-hcl、chem-rxn-iron-3d、chem-crystal、chem-nh3、chem-nacl（必查）、chem-hbond（必查） | 通过 |
| 生物 | bio-meiosis、bio-respiration、bio-evolution、bio-cell-structure、bio-nerve（必查）、bio-photosynthesis（必查）、bio-dna（必查）、bio-mitosis-3d（必查） | 通过 |

32 个样本 scene 字符串双端（iOS `True3DViews.swift` / Android
`True3DView.kt`）均在位，steps 均为 4 条。shape 字面量除设计如此外
双端均在位：`chem-nh3`、`chem-hbond` 为 `mol3d` 通用渲染（按
atoms/bonds 数据渲染，不按 shape 分支）；`phys-efield`、
`chem-rxn-iron-3d`、`bio-mitosis-3d` 无 shape 键（独立场景/通用分支）。

### 公式独立复算（默认参数）

| 模型 | 复算 | 结论 |
|---|---|---|
| math-conic-parabola-focus | p=2：x²=4y，焦点 (0,1)=(0,p/2)，准线 y=-1=-p/2 | ✓ |
| math-func-quadratic | a=1、b=c=0：y=x²，顶点 (0,0)，对称轴 x=0，最小值 0 | ✓ |
| math-solid-sphere-section | R=3、d=1：r=√(9-1)=2√2≈2.83；d=0 时 r=R=3 大圆 | ✓ |
| math-chart-regression | b̂=0.8、â=0：ŷ=0.8x；b̂=Σ(x−x̄)(y−ȳ)/Σ(x−x̄)²，过 (x̄,ȳ) | ✓ |
| math-func-comp-cos | a=b=1、c=d=0：y=cos x，振幅 1，周期 2π，最大值 1、最小值 -1 | ✓ |
| math-solid-cone-unfold | r=2、h=3：l=√13≈3.61，S侧=πrl=2√13π≈22.65，扇形圆心角 2πr/l≈3.49 rad | ✓ |
| math-vector-angle | a=(3,1)、b=(1,3)：a·b=6，\|a\|=\|b\|=√10，cosθ=0.6，θ≈53.13° | ✓ |
| math-conic-hyperbola | a=2、b=1：c=√5≈2.24，焦点 (±√5,0)，渐近线 y=±x/2，距离差绝对值 2a=4 | ✓ |
| phys-series | U=6 V、R₁=5 Ω、R₂=10 Ω：I=6/15=0.4 A，U₁=2 V、U₂=4 V，U₁+U₂=U | ✓ |
| phys-efield | Q=2、r=0.5：E=kQ/r²=8k（k=9.0×10⁹ 时 7.2×10¹⁰ N/C），+Q 向外辐射 | ✓ |
| phys-parallel | U=6 V、R₁=5 Ω、R₂=10 Ω：R=10/3 Ω，I₁=1.2 A、I₂=0.6 A、干路 1.8 A | ✓ |
| phys-buoyancy | ρ=1.0 g/cm³、V排=500 cm³：F浮=ρgV排=1000×10×5×10⁻⁴=5 N（g=10） | ✓ |
| phys-interference | λ=1、d=5、L=30：Δx=Lλ/d=6；Δr=kλ 加强、(2k+1)λ/2 减弱 | ✓ |
| phys-sound | f=440 Hz、v≈340 m/s：λ=v/f≈0.77 m，纵波疏密相间 | ✓ |
| phys-efield-lines | Q=2、r=0.5：E=8k；+Q 向外辐射、−Q 向内收敛，沿电场线电势降低 | ✓ |
| phys-pendulum | L=1 m：T=2π√(L/g)≈1.99 s（g=10），与质量、摆角（小角）无关 | ✓ |
| chem-protein | 肽键 —CO—NH—；一级序列/二级 α-螺旋·β-折叠/三级空间结构，变性不破肽键 | ✓ |
| chem-caco3 | Ca²⁺:CO₃²⁻=1:1；CO₃²⁻ 平面正三角形，O—C—O 键角 120°，离子晶体含共价键原子团 | ✓ |
| chem-hcl | H—Cl 极性共价键，电子对偏向 Cl，极性分子，溶于水电离 H⁺/Cl⁻ | ✓ |
| chem-rxn-iron-3d | Fe₂O₃+3CO=2Fe+3CO₂ 配平（Fe 2、O 6、C 3）；C+O₂=CO₂、CO₂+C=2CO | ✓ |
| chem-crystal | CsCl 配位数 8（体心+顶点）；金刚石配位数 4、C—C 154 pm，共价晶体 | ✓ |
| chem-nh3 | 三角锥形，键角约 107°，N 一对孤电子对，极性分子、溶于水显碱性 | ✓ |
| chem-nacl（必查） | 配位数 6、晶胞 Na⁺ 4 / Cl⁻ 4、a=563 pm、密度复算 ≈2.18 g/cm³ | ✓ |
| chem-hbond（必查） | 坐标复算 O…O=2.76 Å、H…O=1.80 Å、左水键角 ≈104.5°（steps 记「约 105°」为约数），O—H…O 近直线 | ✓ |
| bio-meiosis | 2n=46 复制后 92 条染色单体，复制一次分裂两次，子细胞各 n=23 | ✓ |
| bio-respiration | C₆H₁₂O₆+6O₂=6CO₂+6H₂O+能量 配平；三阶段场所依次细胞质基质/线粒体基质/线粒体内膜 | ✓ |
| bio-evolution | 进化实质为种群基因频率定向改变，自然选择决定方向、选择越强变化越快 | ✓ |
| bio-cell-structure | 细胞膜+细胞质+细胞核；线粒体供能、核糖体合成蛋白质，植物特有叶绿体/液泡/细胞壁 | ✓ |
| bio-nerve（必查） | 静息约 -70 mV 外正内负（K⁺ 外流）、峰值约 +30 mV（Na⁺ 内流），电→化学→电信号 | ✓ |
| bio-photosynthesis（必查） | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 配平；光反应类囊体薄膜供 ATP/NADPH、暗反应叶绿体基质 | ✓ |
| bio-dna（必查） | A—T 2 氢键、G—C 3 氢键，螺距 3.4 nm/10 对、直径 2 nm，反向平行 | ✓ |
| bio-mitosis-3d（必查） | 人体 46 条染色体，中期着丝粒排赤道板，后期暂为 92 条，子细胞各 46 条、DNA 回 2C | ✓ |

公式/结构返工数：**0**。`chem-hbond`「约 105°」为约数（坐标 104.5°），
不构成返工（与 V984–V986 同口径）。播放动画接线问题单列 §3，不计入
本节公式返工，但**合入前必须处理**。

### O1–O3 回归（文本核对，通过）

- O1 坐标系开关：真 3D 场景 27 类；iOS `axesNode(` 26 处、Android
  `axesDraws(` 26 处（各含 1 处定义 + 25 调用，与 V985/V986 一致），
  field3d/groove3d 手工坐标组另计，27/27 覆盖。
- O2 安卓点位字母：`true3DLetterLines` 5 处在位，Android
  `flags.letters` 8 处引用（iOS 4 处），与数值开关独立（与 V986 一致）。
- O3 bio3d：生物 19 个模型中 18 个带 shape（dna 与 dna-replication
  分列），mitosis 为独立 mitosis3d 场景无 shape 键，双端 scene/shape
  文本一致。

### 全量结构审计

- 真 3D 185 个（数 69 / 物 47 / 化 50 / 生 19），地理 2D 16 个，重复 id 0。
- 结构问题 0：name/scene 齐全、steps 均 ≥3、params 均有 k/label/def 且
  def 在 [min,max] 内、mol3d bonds 索引均在 atoms 范围内。
- 三镜像（shared-data / Android assets / iOS Resources）7 个 batch +
  demo-geo.json 共 8 文件 md5 全一致。
- 未编译 App、未真机验证（静态复核，非真机结论）。

## 3. 播放动画覆盖审计（新增，静态代码审计）

判定口径（逐模型、双端分别判定，脚本 `audit_v987.py`）：①详情页播放
定时器是否推进 progress（而非仅 groove3d）；②场景构建函数（去注释后）
是否引用 progress/effProgress/prog，或有进程动态层 overlay 覆盖该场景；
③progress 与 params["prog"] 是否双向同步。构建函数引用进程变量只证
「接线」，不证运动幅度/现象正确，更不证真机帧率。

### 3.1 基线（v9.86 合入树）：Victoria 反馈属实，大面积未接线

- **iOS 播放驱动**：`DemoViews.swift` 定时器
  `guard playing, model.data.scene == "groove3d"` —— 只有圆槽 1/185
  点播放推进 progress，其余 **184/185 点播放进程纹丝不动**。
- **Android 播放驱动**：详情页 `LaunchedEffect` 同样只对 groove3d 推进
  progress；渲染器内部 `playT` 自行循环（effProgress=playT），引用
  effProgress 的场景画面会动但**进程滑杆/读数/步骤高亮不动**（脱节），
  引用 prog 参数的场景播放时静止。
- **场景随进程变化**：iOS 75/185、Android 60/185、双端都动态仅
  **60/185**，任一端静态 **125/185**，按场景：curve3d 51、bio3d 19、
  mol3d 17、solid3d 15（安卓端静态）、lattice3d 8、piston3d 5、
  sphere3d 4、efield3d 2、vessel3d 2、decay3d 1、doubleslit3d 1。
- **化学静止仪器属实**：化学 50 个中双端动态仅 23 个，**27 个任一端
  静态**：chem-co、chem-hcl、chem-h2s、chem-so2、chem-pcl3、chem-c2h4、
  chem-c2h2、chem-benzene、chem-h2o2、chem-nh3、chem-co2、chem-h2o、
  chem-o2、chem-n2、chem-ch4、chem-c2h6、chem-nacl、chem-kcl、chem-cao、
  chem-mgo、chem-fe2o3、chem-caco3、chem-graphite、chem-crystal、
  chem-rate-energy、chem-hbond、chem-protein（分子/晶格类全静态，
  beaker/reaction/electro 等仪器类靠 prog 参数、播放不驱动）。
- **滑杆联动**：progress 与 params["prog"] 仅参数→进程单向，拖进程
  滑杆时读 prog 的场景（工业反应器/有丝分裂/电路充电等）不动。
- **抽查 32 个的基线动画状态**：双端动态仅 7 个（phys-series、
  phys-parallel、phys-interference、phys-sound、phys-pendulum、
  chem-rxn-iron-3d、bio-mitosis-3d），solid 两例仅 iOS 动态，其余
  **23 个双端静态**，含必查的氢键/NaCl/DNA/光合/神经（bio3d/mol3d/
  lattice3d 全静态）。即必查 6 项中 5 项基线播放无场景变化。

### 3.2 修复树（v987-3d-anim，未合入）：静态审计接线全量

- 播放驱动：iOS `guard playing else` 全量推进（圆槽真实时长播完停住，
  其余 8 秒一轮循环）；Android `LaunchedEffect` 全量推进，渲染器
  effProgress=progress 单数据源。prog 双向同步双端均在位。
- 进程动态层 `buildProgressOverlay` 双端均在渲染路径调用（iOS
  `content.addChildNode(buildProgressOverlay())`，Android
  `base + buildProgressOverlay(m, effProgress)`），函数体内 switch/when
  覆盖全部 **27 类场景**（default 分支为空，但 27 类无一落入 default），
  每分支坐标均含 t=progress 项（气泡上升/沉淀增厚/动点描迹/粒子流动等）。
- 逐模型结果：iOS 动态 185/185、Android 动态 185/185、双端动态
  **185/185**、任一端静态 **0**；化学 50/50；抽查 32 个 32/32 双端动态。
  2D 地理/内置画布 t 改为 progress 驱动（`let t = progress * 10` /
  `val t = progress * 10f`），与滑杆单数据源。
- 与修复线自报审计（185/185、静态 0）**独立复算一致**。

### 3.3 修复树静态发现（合入时处理，非真机结论）

1. **iOS 纯模型开关漏隐藏动态层粒子**：overlay 的 `dot()` 球体与沉淀
   圆柱未设 `name = "fx"`（线条/截面平面设了），`applyDisplayFlags`
   只隐藏 lbl-/coords/fx 标记节点，故纯模型模式下气泡/粒子/沉淀层
   仍可见，与 overlay 注释「纯模型开关照常生效」不符。建议 dot 与
   沉淀节点补 `name = "fx"`。Android 端 dot 走 kind="fx"，无此问题。
2. **Android 死字段**：`playT` 声明残留（仅声明 + 注释引用，无读写），
   无害，建议顺手删除免误读。
3. **overlay 现象为场景级通用叠加**：beaker/reaction/electro/plant 一律
   气泡+沉淀增厚+气体逸出，mol/lattice 一律电子绕核+离子迁移，
   与具体反应现象（是否真有沉淀/气体、粒子身份）可能不符；Android
   GL 层无身份文字标注（代码注释已明示）。是否达到 Victoria 微观粒子
   身份/轨迹/标注标准，须真机逐类把关，静态审计不背书。
4. iOS `updateUIView` 每次 progress 变化整场景重建（播放 20 次/秒），
   帧率/发热风险静态无法判定，待真机点验，不宣称 120 fps。

## 4. 语文/地理题级残留 + 地理保留项

题级数据逐文件解析（paper.subject 与逐题 subject 双核，逐题与套卷科目
不一致数 0）：

| 数据 | 规模 | 科目分布 | 语文/地理 |
|---|---|---|---|
| papers-structured（真题） | 210 套 / 4234 题 | 物理 142 套、化学 20、数学 20、英语 16、生物 12 | 0 / 0 |
| mock-papers（模拟结构化） | 853 套 / 11979 题 | 英语 218 套/4085 题、数学 180/2277、化学 167/2077、生物 157/2039、物理 131/1501 | 0 / 0 |
| papers-index | 1262 条 | 物理 412、英语 236、数学 219、化学 208、生物 187 | 0 / 0 |
| questions/vector-bank | 119 题 | 物理 119 | 0 / 0 |

（mock 索引总套数 860 = 结构化 853 + 未结构化 7，`mock-papers/index.json`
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
total=16332 figdep=3995 withfig=2926 unable_registry=1071 unable_in_library=1069 missing=0
unable 分科（库内命中）: 物理 844 / 生物 142 / 化学 73 / 数学 10
```

与仓内 `shared-data/FIGURE-AUDIT.md`（v9.86 合入时生成）数字一致
（total 16332、figdep 3995、withfig 2926、unable 1069、missing 0）。

unable 登记 1071 与库内命中 1069 差 2 为已知陈旧登记
（`mock-2022-fengtai-physics-g1-9`、`mock-2022-fengtai-physics-g1-10`
题干已改写为图线文字描述，不再命中图依赖模式，V986 已查明），
无缺图、不影响闸门；合入线可顺手清理该 2 条登记（非必须）。

注：`figure_audit.py --gate` 不带文件参数时会落入 audit() 并写
FIGURE-AUDIT.md；本线按只读要求带全库文件参数运行 gate，未写仓内
任何文件（快照为仓外导出副本）。

## 6. 产出清单（~/workspace/v987-lane-review/）

- `V987-REVIEW.md`：本报告。
- `PhotoSolveProtocolV987Test.kt`：拍照 +40 测试文件，待合入运行
  （预期全量 2683）。
- `docs-v987-photosolve-lane-review.md`：拍照用例清单。
- `audit_v987.py` + `audit-v987-output.json`：仓外只读审计脚本与输出
  （含 32 样本明细、双树动画逐模型判定计数与静态清单）。
- `harness/out/`：新 40 例仓外编译产物（OK 40 tests 的运行证据）。
- `repo-snapshot/`：v9.86 合入树只读导出快照（复核依据）。

未 push、未发中间包；18 道三电荷题、v8.3 未动；未付费、未用真实 Key。
全部结论为静态复核，非真机结论；播放动画修复须合入 v987-3d-anim 后
在合入树上复跑本审计 + 双端编译，再由 Victoria 真机点验。
