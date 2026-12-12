# StudyBot v9.86 复核线：拍照 +40 / 真 3D 抽查 / 残留核查 / 图示闸门

- 基线：仓库 `frankieleung-cdudjf/studybot-native` origin/main 最新树
  `a830f86`（v9.85 合入：模拟结构化 815 套 / 11544 题、真题 210 套 /
  4234 题、拍照 2603 用例）。本线为**仓外工作包**：只读导出快照至
  `repo-snapshot/` 复核，**未 push main、未改仓内文件、不发中间包**；
  18 道三电荷题、v8.3 未动；未付费、未用真实 Key。
- 结论：拍照新增 40 例备齐且仓外对真实协议运行 **OK (40 tests)**
  （合入后预期 2643，待合入线全量运行）；真 3D 轮换抽查 **32/32 通过
  （0 新增返工）**，O1–O3 回归通过，全量结构审计 185 个 0 问题；
  语文/地理题级残留 **0**，地理保留项 64 模块 / 309 考点 / 16 图齐全；
  figure_audit --gate 全库只读复跑通过，missing=0、unable 登记 1071
  （库内命中 1069，差 2 已查明，见 §5）。
- 性质明示：以上均为**静态复核**（自写仓外脚本只读解析仓内 JSON/源码
  文本 + 公式独立复算 + 仓内 figure_audit 闸门复跑 + 拍照协议 JVM 单测），
  **非真机效果结论**；120 fps、液态玻璃、手势、真机渲染、真实 Key 拍照
  解题仍待最终版在 iPhone 真机点验。

## 1. 拍照解题自测 +40（PS-V986-01..40）

- 产出 `PhotoSolveProtocolV986Test.kt`（40 个 `@Test`），合入目标
  `android/app/src/test/java/com/tifen/review/data/`；清单见
  `docs-v986-photosolve-lane-review.md`。
- 基线实数核对：快照内 75 个 `PhotoSolve*.kt` 测试文件 `@Test` 合计
  **2603**，与 v9.85 合入记录一致；合入后预期 **2643**。
- 只用 `TEST-MOCK` 哨兵与虚构占位（`ep-test`、`QUJD`），不用真实 Key、
  不联网。覆盖：常量/模型与端点精确匹配、请求构造（DeepSeek 纯文本、
  豆包带图/空图退化、采样参数）、响应提取、JSON 抠取与截断判定、
  七段解析与缺段清单、HTTP 错误映射、IOException 分类（含
  SocketTimeoutException 子类）、mock 分学科/分题型结论数值。
- **二面角钝角锁定**（39/40 两例）：法向量只用数量积列方程组
  （n·a=0、n·b=0），cosθ=-√15/5、sinθ=√10/5、**tanθ=-√6/3**
  （≈-0.8165，θ≈140.77° 钝角），断言负号保留、无补角 39.23、
  全文无超纲工具字样。
- 验证：仓外 kotlinc + JUnit 编译真实 `PhotoSolveProtocol.kt` + 新测试
  运行 **OK (40 tests)**。合入线仍须全量运行 2643 才算无回归。

## 2. 真 3D 轮换抽查 32 个

轮换规则按 V985 定案顺延：各科 id 排序、起点 **86**（V985 为 85）、
步长 **17**（V985 为 13），跳过必查项后取满每科 8 个，必查 6 项强制
入选。算法已用 V985 样本（85/13）逐科复现验证一致。
**下轮起点 87，步长建议换 19。**

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 数学 | math-conic-parabola-down、math-func-odd、math-solid-prism-hex、math-vector-proj、math-conic-line-ellipse、math-func-log-shift、math-solid-octa、math-vector-dot | 通过 |
| 物理 | phys-satellite、phys-decay、phys-lorentz、phys-thermo1、phys-efield-lines、phys-ohm、phys-ac、phys-friction | 通过 |
| 化学 | chem-photosynthesis、chem-c2h2、chem-h2-burn、chem-protein、chem-c2h4、chem-h2o、chem-nacl（必查）、chem-hbond（必查） | 通过 |
| 生物 | bio-immunity、bio-genetic-code、bio-evolution、bio-ecosystem、bio-nerve（必查）、bio-photosynthesis（必查）、bio-dna（必查）、bio-mitosis-3d（必查） | 通过 |

32 个样本 scene 字符串双端（iOS `True3DViews.swift` / Android
`True3DView.kt`）均在位，steps 均为 4 条。shape 字面量除设计如此外
双端均在位：`chem-c2h2`、`chem-c2h4`、`chem-h2o`、`chem-hbond` 为
`mol3d` 通用渲染（按 atoms/bonds 数据渲染，不按 shape 分支，与
V984/V985 口径一致）；`bio-mitosis-3d` 为独立 mitosis3d 场景无
shape 键。

### 公式独立复算（默认参数）

| 模型 | 复算 | 结论 |
|---|---|---|
| math-conic-parabola-down | p=2：x²=-4y，焦点 (0,-1)=(0,-p/2)，准线 y=1=p/2，e=1 | ✓ |
| math-func-odd | a=1、b=0：y=x³，f(-x)=-f(x)，过原点、原点对称 | ✓ |
| math-solid-prism-hex | a=2、h=4：底面 6 个正三角形 S=6·(√3/4·4)=6√3，V=Sh=24√3≈41.57 | ✓ |
| math-vector-proj | a=(2,1)、b=(3,0)：a·b=6，投影数量 6/3=2，cosθ=6/(3√5)≈0.894 | ✓ |
| math-conic-line-ellipse | a=4、b=3、k=0、d=1：y=1 代入 x=±4√(8/9)≈±3.77，Δ>0 相交两点 | ✓ |
| math-func-log-shift | a=1、b=c=0：y=ln x，定义域 x>0，渐近线 x=0，零点 x=b+e^(-c/a)=1 | ✓ |
| math-solid-octa | a=3：V=√2/3·a³=9√2≈12.73；V-E+F=6-12+8=2 | ✓ |
| math-vector-dot | a=(3,0)、b=(2,2)：a·b=6，cosθ=6/(3·2√2)=√2/2，θ=45° | ✓ |
| phys-satellite | h=400 km：v=7.9·√(6371/6771)≈7.66 km/s < 第一宇宙速度 7.9，高度越高越慢 | ✓ |
| phys-decay | N₀=1000、T½=5：t=5 时 N=500，t=10 时 N=250 | ✓ |
| phys-lorentz | v=2、B=0.5：f=qvB 指向圆心，r=mv/(qB)∝v/B，T=2πm/(qB) 与 v 无关 | ✓ |
| phys-thermo1 | Q=200 J、W=-120 J（气体对外做功）：ΔU=Q+W=80 J | ✓ |
| phys-efield-lines | Q=2、r=0.5：E=kQ/r²=8k（k=9.0×10⁹ 时 7.2×10¹⁰ N/C），+Q 向外辐射 | ✓ |
| phys-ohm | U=6 V、R=10 Ω、Rh=5 Ω 串联：I=6/15=0.4 A，R 两端 4 V | ✓ |
| phys-ac | f=50 Hz、Em=220 V：e=Em·sinωt，中性面 e=0，有效值 Em/√2≈155.6 V | ✓ |
| phys-friction | μ=0.4、m=2 kg（g=10）：f_max=μmg=8 N，默认拉力 F=8 N 恰为临界值 | ✓ |
| chem-photosynthesis | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 配平；带火星木条复燃验 O₂ | ✓ |
| chem-c2h2 | 原子坐标直线排布，C≡C 距 1.20、C-H 距 1.06，键级 1/3/1 | ✓ |
| chem-h2-burn | 2H₂+O₂=2H₂O 配平；淡蓝色火焰、干冷烧杯水雾、验纯 | ✓ |
| chem-protein | 肽键 —CO—NH—；一级序列/二级 α-螺旋·β-折叠/三级空间结构，变性不破肽键 | ✓ |
| chem-c2h4 | C=C 距 1.34，6 原子共平面（z=0），∠HCH 由坐标复算 ≈117.0° | ✓ |
| chem-h2o | 折线形；坐标复算键角 ≈104.5°（desc/steps 记「约 105°」为约数），O 两对孤电子对 | ✓ |
| chem-nacl（必查） | 配位数 6、晶胞 Na⁺ 4 / Cl⁻ 4、a=563 pm、密度复算 ≈2.18（note 2.16，舍入差） | ✓ |
| chem-hbond（必查） | 坐标复算 O…O=2.76 Å、H…O=1.80 Å、左水键角 ≈104.5°，O—H…O 近直线 | ✓ |
| bio-immunity | 体液免疫浆细胞分泌抗体；细胞免疫效应 T 细胞裂解靶细胞；记忆细胞二次应答更快更强 | ✓ |
| bio-genetic-code | 64 种密码子、AUG 起始、UAA/UAG/UGA 终止，决定 20 种氨基酸 | ✓ |
| bio-evolution | 进化实质为种群基因频率定向改变，自然选择决定方向 | ✓ |
| bio-ecosystem | 生态系统=生物群落+非生物环境，生产者→消费者→分解者 | ✓ |
| bio-nerve（必查） | 静息约 -70 mV 外正内负（K⁺ 外流）、峰值约 +30 mV（Na⁺ 内流），电→化学→电信号 | ✓ |
| bio-photosynthesis（必查） | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 配平；光反应类囊体薄膜供 ATP/NADPH、暗反应叶绿体基质 | ✓ |
| bio-dna（必查） | A—T 2 氢键、G—C 3 氢键，螺距 3.4 nm/10 对、直径 2 nm，反向平行 | ✓ |
| bio-mitosis-3d（必查） | 人体 46 条染色体，后期着丝粒分裂暂为 92 条，子细胞各 46 条、DNA 回 2C | ✓ |

返工数：**0**。NaCl 密度 note 与复算差 0.02 g/cm³ 为常数/舍入差，
`chem-h2o`「约 105°」为约数（坐标 104.5°），均不构成返工
（与 V984/V985 同口径）。

### O1–O3 回归（文本核对，通过）

- O1 坐标系开关：真 3D 场景 27 类；iOS `axesNode(` 26 处、Android
  `axesDraws(` 26 处（各含 1 处定义 + 25 调用，与 V985 口径一致），
  field3d/groove3d 手工坐标组另计，27/27 覆盖。
- O2 安卓点位字母：`true3DLetterLines` 5 处在位，Android
  `flags.letters` 8 处引用（iOS 4 处），与数值开关独立（与 V985 一致）。
- O3 bio3d：生物 19 个模型中 18 个带 shape（dna 与 dna-replication
  分列），mitosis 为独立 mitosis3d 场景无 shape 键，双端 scene/shape
  文本一致。

### 全量审计

- 真 3D 185 个（数 69 / 物 47 / 化 50 / 生 19），地理 2D 16 个，重复 id 0。
- 结构问题 0：name/scene 齐全、steps 均 ≥3、params 均有 k/label/def 且
  def 在 [min,max] 内、mol3d bonds 索引均在 atoms 范围内。
- 三镜像（shared-data / Android assets / iOS Resources）7 个 batch +
  demo-geo.json 共 8 文件 md5 全一致。
- 未编译 App、未真机验证（静态复核，非真机结论）。

## 3. 语文/地理题级残留 + 地理保留项

题级数据逐文件解析（paper.subject 与逐题 subject 双核，逐题与套卷科目
不一致数 0）：

| 数据 | 规模 | 科目分布 | 语文/地理 |
|---|---|---|---|
| papers-structured（真题） | 210 套 / 4234 题 | 物理 142 套、化学 20、数学 20、英语 16、生物 12 | 0 / 0 |
| mock-papers（模拟） | 815 套 / 11544 题 | 英语 214 套/4028 题、数学 170/2164、化学 160/1987、生物 150/1969、物理 121/1396 | 0 / 0 |
| papers-index | 1224 条 | 物理 402、英语 232、数学 209、化学 201、生物 180 | 0 / 0 |
| questions/vector-bank | 119 题 | 物理 119 | 0 / 0 |

（papers-structured 与 mock-papers 目录各另含 1 个 index.json 索引文件，
非套卷，未计入套数。）

- shared-data 下题级数据文件名含 chinese/geography/yuwen/dili 的
  文件 0 个；仅 `papers-structured/V914-NO-CHINESE-REVIEW.md` 一份
  历史复核文档名含 CHINESE，非题级残留。
- 地理保留项齐全：review-catalog 科目为物理/数学/化学/生物/地理
  （无语文）；地理 **64 模块 / 309 考点**（全目录 463 模块 / 2503 考点，
  与 review-lessons 2503 条对应）；demo-geo.json **16 图**在位且三镜像
  md5 一致。

## 4. figure_audit --gate 只读复跑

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
total=15897 figdep=3863 withfig=2794 unable_registry=1071 unable_in_library=1069 missing=0
unable 分科（库内命中）: 物理 844 / 生物 142 / 化学 73 / 数学 10
```

与仓内 `shared-data/FIGURE-AUDIT.md`（v9.85 合入时生成）数字一致
（total 15897、figdep 3863、withfig 2794、unable 1069、missing 0）。

unable 登记 1071 与库内命中 1069 差 2 已查明：`mock-2022-fengtai-physics-g1-9`
与 `mock-2022-fengtai-physics-g1-10` 两题题干已改写为图线形状文字描述
（「图线形状：0~2s 由 10 升至 20…」），不再命中图依赖模式，故不计入
库内 unable；登记表留有旧条目，无缺图、不影响闸门。合入线可顺手
清理该 2 条登记（非必须）。

注：`figure_audit.py --gate` 不带文件参数时会落入 audit() 并写
FIGURE-AUDIT.md；本线按只读要求带全库文件参数运行 gate，未写仓内
任何文件（快照为仓外导出副本）。

## 5. 产出清单（~/workspace/v986-lane-review/）

- `V986-REVIEW.md`：本报告。
- `PhotoSolveProtocolV986Test.kt`：拍照 +40 测试文件，待合入运行
  （预期全量 2643）。
- `docs-v986-photosolve-lane-review.md`：拍照用例清单。
- `audit_v986.py` + `audit-v986-output.json`：仓外只读审计脚本与输出。
- `harness/out/`：新 40 例仓外编译产物（OK 40 tests 的运行证据）。
- `repo-snapshot/`：origin/main a830f86 只读导出快照（复核依据）。

未 push、未发中间包；18 道三电荷题、v8.3 未动；未付费、未用真实 Key。
全部结论为静态复核，非真机结论。
