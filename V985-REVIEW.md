# StudyBot v9.85 Lane E：真 3D 抽查 + 残留核查（重派）

- 基线：`~/workspace/v985-lane-e/repo` HEAD `2882f3e`（v9.84 合入，804 套 /
  结构化模拟 797 套 11451 题）。只备报告，未 push、未改仓内文件（figure_audit
  复跑后 `git status` 干净）；18 道三电荷题、v8.3 未动；未付费。
- 结论：真 3D 抽查 **32/32 通过（0 新增返工）**；O1–O3 回归通过；全量结构
  审计 185 个 0 问题；语文/地理题级残留 **0**，地理保留项 64 模块 / 309 考点 /
  16 图齐全；figure_audit --gate 复跑 missing=0。
- 性质明示：以上均为**静态复核**（自写仓外脚本只读解析仓内 JSON/源码文本 +
  公式独立复算 + 仓内 figure_audit 闸门复跑），**非真机效果结论**；120 fps、
  液态玻璃、手势、真机渲染仍待最终版在 iPhone 真机点验。

## 1. 样本（每科 8 个，确定性轮换）

轮换规则与 V984 一致并已复现验证：各科 id 排序、起点顺延 **85**（V984 为 84）、
步长换为 **13**（V984 为 11），跳过必查项后取满，必查 6 项强制入选：
`chem-hbond`、`chem-nacl`、`bio-dna`、`bio-photosynthesis`、`bio-nerve`、
`bio-mitosis-3d`。**下轮起点 86，步长建议换 17。**

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 数学 | math-conic-line-ellipse、math-func-exp-decay、math-func-tan-shift、math-solid-sphere、math-vector-proj、math-conic-ellipse-focus、math-func-comp-cos、math-func-quartic | 通过 |
| 物理 | phys-refraction、phys-capacitor、phys-friction、phys-ohm、phys-thermo1、phys-decay、phys-interference、phys-pressure | 通过 |
| 化学 | chem-pcl3、chem-so2、chem-co2、chem-protein、chem-al-hcl、chem-crystal、chem-nacl（必查）、chem-hbond（必查） | 通过 |
| 生物 | bio-hormone、bio-dna-replication、bio-phototropism、bio-immunity、bio-nerve（必查）、bio-photosynthesis（必查）、bio-dna（必查）、bio-mitosis-3d（必查） | 通过 |

32 个样本 scene 字符串双端（iOS `True3DViews.swift` / Android
`True3DView.kt`）均在位，steps 均为 4 条。shape 字面量除设计如此外双端均在位：
`chem-pcl3`、`chem-so2`、`chem-co2`、`chem-hbond` 为 `mol3d` 通用渲染
（不按 shape 分支，与 V984 口径一致）；`bio-mitosis-3d` 为独立 mitosis3d
场景无 shape 键。

## 2. 公式独立复算（默认参数）

| 模型 | 复算 | 结论 |
|---|---|---|
| math-conic-line-ellipse | a=4、b=3、k=0、d=1：y=1 代入得 x=±4√(8/9)≈±3.77，Δ>0 相交两点 | ✓ |
| math-func-exp-decay | a=2、b=0.5、c=0：y(0)=2，半衰 x=ln2/0.5≈1.39，y(2)=2/e≈0.74，趋近 y=0 | ✓ |
| math-func-tan-shift | a=b=1、c=0：y=tan x，周期 π，渐近线 x=π/2+kπ（与 desc 的 kπ/(2b) 在奇数 k 时一致） | ✓ |
| math-solid-sphere | r=3：S=4πr²=36π≈113.10，V=4πr³/3=36π≈113.10 | ✓ |
| math-vector-proj | a=(2,1)、b=(3,0)：a·b=6，投影数量 6/3=2，cosθ=6/(3√5)≈0.894 | ✓ |
| math-conic-ellipse-focus | a=4、b=3：c=√7≈2.65，焦点 (±√7,0)，e=c/a≈0.66 | ✓ |
| math-func-comp-cos | a=b=1、c=d=0：y=cos x，振幅 1、周期 2π、值域 [−1,1] | ✓ |
| math-func-quartic | a=1、b=c=0：y=x⁴，偶函数、最小值 0 在 x=0 | ✓ |
| phys-refraction | θ₁=30°、n=1.5：sinθ₂=0.5/1.5=1/3，θ₂≈19.5°<θ₁（光密介质偏向法线） | ✓ |
| phys-capacitor | C=100 μF、U=6 V：Q=CU=600 μC，E=½CU²=1.8 mJ | ✓ |
| phys-friction | μ=0.4、m=2 kg（g=10）：f_max=μmg=8 N，默认拉力 F=8 N 恰为临界值，公式 f=μN 无误 | ✓ |
| phys-ohm | U=6 V、R=10 Ω、Rh=5 Ω 串联：I=6/15=0.4 A，R 两端电压 4 V | ✓ |
| phys-thermo1 | Q=200 J、W=−120 J（气体对外做功）：ΔU=Q+W=80 J，内能增加 | ✓ |
| phys-decay | N₀=1000、T½=5：t=5 时 N=500，t=10 时 N=250 | ✓ |
| phys-interference | λ=1、d=5：加强 Δr=kλ、减弱 Δr=(2k+1)λ/2，k 上限 d/λ=5 | ✓ |
| phys-pressure | F=50 N、S=0.05 m²：p=F/S=1000 Pa | ✓ |
| chem-pcl3 | 三角锥形，P 有一对孤电子对，键角约 100°<109.5° | ✓ |
| chem-so2 | 折线形（V 形），S 有孤电子对，酸性氧化物 | ✓ |
| chem-co2 | 直线形 O=C=O，非极性分子 | ✓ |
| chem-protein | 肽键 —CO—NH—；一级序列/二级 α-螺旋·β-折叠/三级空间结构层次无误 | ✓ |
| chem-al-hcl | 2Al+6HCl=2AlCl₃+3H₂↑，离子方程式 2Al+6H⁺=2Al³⁺+3H₂↑，配平与电荷守恒 ✓ | ✓ |
| chem-crystal | CsCl 配位数 8、a=412 pm 密度复算 ≈4.00（note 3.99，舍入差）；金刚石配位数 4、a=357 pm、C—C=√3a/4≈154.6 pm、密度复算 ≈3.51 | ✓ |
| chem-nacl（必查） | 配位数 6、晶胞 Na⁺ 4 / Cl⁻ 4、a=563 pm、密度复算 ≈2.18（note 2.16，舍入差） | ✓ |
| chem-hbond（必查） | O—H…O 近直线，O…O≈2.76 Å、H…O≈1.8 Å，水键角 104.5° | ✓ |
| bio-hormone | 血糖 3.9–6.1 mmol/L；胰岛素（B 细胞）唯一降血糖，胰高血糖素（A 细胞）升血糖，负反馈 | ✓ |
| bio-dna-replication | 半保留复制，子代 DNA=母链+新链；需模板/原料/能量/酶 | ✓ |
| bio-phototropism | 单侧光→生长素背光侧多→背光侧生长快→向光弯曲 | ✓ |
| bio-immunity | 体液免疫：浆细胞分泌抗体；细胞免疫：效应 T 细胞裂解靶细胞；记忆细胞二次应答更快更强 | ✓ |
| bio-nerve（必查） | 静息约 −70 mV 外正内负（K⁺ 外流）、峰值约 +30 mV（Na⁺ 内流），电→化学→电信号 | ✓ |
| bio-photosynthesis（必查） | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 配平；光反应类囊体薄膜供 ATP/NADPH、暗反应叶绿体基质 | ✓ |
| bio-dna（必查） | A—T 2 氢键、G—C 3 氢键，螺距 3.4 nm/10 对、直径 2 nm，反向平行 | ✓ |
| bio-mitosis-3d（必查） | 人体 46 条染色体，间→前→中→后→末期序正确 | ✓ |

返工数：**0**。两处密度 note 与复算差 0.01–0.02 g/cm³ 为常数/舍入差，
不构成返工（与 V984 同口径）。

## 3. O1–O3 回归（文本核对，通过）

- O1 坐标系开关：真 3D 场景 27 类；iOS `axesNode(` 26 处、Android
  `axesDraws(` 26 处（各含 1 处定义 + 25 调用，与 V984 口径一致），
  field3d/groove3d 手工坐标组另计，27/27 覆盖。
- O2 安卓点位字母：`true3DLetterLines` 5 处在位，Android `flags.letters`
  8 处引用（iOS 4 处），与数值开关独立（与 V984 一致）。
- O3 bio3d：生物 19 个模型中 18 个带 shape（dna 与 dna-replication 分列），
  mitosis 为独立 mitosis3d 场景无 shape 键，双端 scene/shape 文本一致。

## 4. 全量审计

- 真 3D 185 个（数 69 / 物 47 / 化 50 / 生 19），地理 2D 16 个，重复 id 0。
- 结构问题 0：name/scene 齐全、steps 均 ≥3、params 均有 k/label/def 且
  def 在 [min,max] 内、mol3d bonds 索引均在 atoms 范围内。
- 三镜像（shared-data / Android assets / iOS Resources）7 个 batch +
  demo-geo.json 共 8 文件 md5 全一致。
- 未编译、未真机验证（静态复核，非真机结论）。

## 5. 语文/地理题级残留 + 地理保留项

题级数据逐文件解析（paper.subject 与逐题 subject 双核，逐题与套卷科目
不一致数 0）：

| 数据 | 规模 | 科目分布 | 语文/地理 |
|---|---|---|---|
| papers-structured（真题） | 210 套 / 4234 题 | 物理 142 套、化学 20、数学 20、英语 16、生物 12 | 0 / 0 |
| mock-papers（模拟） | 797 套 / 11451 题 | 英语 208 套/4012 题、数学 167/2138、化学 157/1966、生物 147/1954、物理 118/1381 | 0 / 0 |
| papers-index | 1206 条 | 物理 399、英语 226、数学 206、化学 198、生物 177 | 0 / 0 |
| questions/vector-bank | 119 题 | 物理 119 | 0 / 0 |

- shared-data 下文件名含 chinese/geography/yuwen/dili 的文件 0 个。
- 地理保留项齐全：review-catalog 科目为物理/数学/化学/生物/地理（无语文）；
  地理 **64 模块 / 309 考点**（全目录 463 模块 / 2503 考点，与
  review-lessons 2503 条对应）；demo-geo.json **16 图**在位且三镜像 md5 一致。

## 6. figure_audit --gate 复跑

```
$ python3 scripts/figure_audit.py --gate
total=15804 figdep=3862 withfig=2793 unable=1071 missing=0
EXIT=0
```

与 V984 合入线数字一致（unable 1071 为已登记无法忠实重绘数，missing=0
闸门通过）；复跑后 `git status` 干净，仓内无文件变更。未 push。
