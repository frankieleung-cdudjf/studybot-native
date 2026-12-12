# StudyBot v9.84 Lane D：真 3D 轮换抽查复核

- 基线：origin/main 最新树 `ce2088b`（v9.83 合入，780 套 / 结构化模拟 773 套
  11306 题 / 真题 4234 题 / 拍照 2523 用例）。只读复核，未改 repo 内任何文件，
  未 push、不发中间包；18 道三电荷题、v8.3 未动。
- 结论：抽查 **32/32 通过（0 新增返工）**；全量结构审计 185 个 0 问题；
  O1–O3 文本回归通过。均为代码/数据静态核对，非真机效果结论。
- 执行风险说明：定位仓库的 exec 结果触发系统执行风险提示，本线只做纯文本/
  JSON 读取与自写脚本分析，未运行/编译仓库内代码、未再运行 Git 命令。

## 1. 样本（每科 8 个，确定性轮换：id 排序、步长 11、起点 84，必查强制入选）

必查 6 项全在内：氢键 `chem-hbond`、NaCl 晶格 `chem-nacl`、DNA `bio-dna`、
光合作用 `bio-photosynthesis`、神经调节 `bio-nerve`、有丝分裂 `bio-mitosis-3d`。

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 数学 | math-conic-line-circle、math-func-cos、math-func-quadratic、math-solid-cylinder-unfold、math-sphere-cylinder-cone-3d、math-chart-binomial、math-conic-ellipse-focus、math-conic-tangent | 通过 |
| 物理 | phys-reflection、phys-adiabatic、phys-efield、phys-kepler、phys-power、phys-transformer、phys-decay、phys-hooke | 通过 |
| 化学 | chem-o2、chem-rxn-sulfuric-3d、chem-caco3、chem-fe2o3、chem-mgo、chem-respiration、chem-nacl（必查）、chem-hbond（必查） | 通过 |
| 生物 | bio-genetic-code、bio-blood-type、bio-meiosis、bio-dna-replication、bio-nerve（必查）、bio-photosynthesis（必查）、bio-dna（必查）、bio-mitosis-3d（必查） | 通过 |

32 个样本 scene 字符串双端（iOS `True3DViews.swift` / Android `True3DView.kt`）
均在位；shape 字面量除设计如此外双端均在位：`chem-hbond` 为 `mol3d` 通用渲染
（不按 shape 分支）；`phys-efield`、`chem-rxn-sulfuric-3d`、`bio-mitosis-3d`
为单形状场景无 shape 键。32 个 steps 均为 4 条。

## 2. 公式独立复算（默认参数）

| 模型 | 复算 | 结论 |
|---|---|---|
| math-conic-line-circle | r=3、d=1：d<r 相交，弦长 2√(9−1)=4√2≈5.66 | ✓ |
| math-func-cos | a=b=1、c=0：y=cos x，周期 2π、值域 [−1,1]、偶函数 | ✓ |
| math-func-quadratic | a=1、b=c=0：y=x²，顶点 (0,0)、开口向上 | ✓ |
| math-solid-cylinder-unfold | r=2、h=3：S侧=2πrh=12π≈37.70，展开矩形宽 4π | ✓ |
| math-sphere-cylinder-cone-3d | r=1、h=3：圆柱外接 R=√(1+2.25)≈1.80；圆锥外接 R=(1+9)/6≈1.67，内切 r=3/(1+√10)≈0.72 | ✓ |
| math-chart-binomial | n=10、p=0.5：均值 5、方差 2.5，P(X=5)=252/1024≈0.246 | ✓ |
| math-conic-ellipse-focus | a=4、b=3：c=√7≈2.65，离心率 e=c/a≈0.66 | ✓ |
| math-conic-tangent | r=3、k=1：切线与过切点半径垂直（斜率乘积 −1） | ✓ |
| phys-reflection | θ=45°：反射角=入射角=45° | ✓ |
| phys-adiabatic | Q=0：ΔU=W，绝热压缩 W>0 内能增、膨胀内能减 | ✓ |
| phys-efield | E=kQ/r²，k=9.0×10⁹，场强与 r² 成反比、方向沿径向 | ✓ |
| phys-kepler | a=2、e=0.5：近日点 a(1−e)=1、远日点 a(1+e)=3，T²∝a³=8 | ✓ |
| phys-power | U=12 V、R=10 Ω：I=1.2 A，P=UI=U²/R=14.4 W | ✓ |
| phys-transformer | n₁=200、n₂=400、U₁=110 V：U₂=110×400/200=220 V（升压） | ✓ |
| phys-decay | N₀=1000、T½=5：t=T½ 时 N=500，t=2T½ 时 N=250 | ✓ |
| phys-hooke | k=100 N/m、x=0.2 m：F=kx=20 N | ✓ |
| chem-o2 | O=O 双键、直线形双原子分子 | ✓ |
| chem-rxn-sulfuric-3d | 2SO₂+O₂⇌2SO₃（V₂O₅ 催化）、SO₃+H₂O=H₂SO₄，配平 ✓ | ✓ |
| chem-caco3 | Ca²⁺:CO₃²⁻=1:1，CO₃²⁻ 平面三角形键角 120° | ✓ |
| chem-fe2o3 | Fe³⁺:O²⁻=2:3，Fe³⁺ 配位数 6、O²⁻ 配位数 4 | ✓ |
| chem-mgo | NaCl 型配位数 6、晶胞 4/4、a=421 pm，密度复算 ≈3.59 g/cm³ | ✓ |
| chem-respiration | C₆H₁₂O₆+6O₂=6CO₂+6H₂O+能量，C 6 / H 12 / O 18 配平 | ✓ |
| chem-nacl（必查） | 配位数 6、晶胞 Na⁺ 4 / Cl⁻ 4、a=563 pm、密度复算 ≈2.18 g/cm³ | ✓ |
| chem-hbond（必查） | O—H…O 近直线，O…O≈2.76 Å、H…O≈1.8 Å，水键角 104.5° | ✓ |
| bio-genetic-code | 64 种密码子、AUG 起始、UAA/UAG/UGA 终止 | ✓ |
| bio-blood-type | IAi×ii → A:O=1:1，IAIB 为 AB 型 | ✓ |
| bio-meiosis | 2n=46 复制后 92 条染色单体，减数分裂后 n=23，复制一次分裂两次 | ✓ |
| bio-dna-replication（必查外） | 半保留复制，子代 DNA=母链+新链 | ✓ |
| bio-nerve（必查） | 静息约 −70 mV 外正内负、峰值约 +30 mV，电→化学→电信号 | ✓ |
| bio-photosynthesis（必查） | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 配平；光反应类囊体、暗反应基质 | ✓ |
| bio-dna（必查） | A—T 2 氢键、G—C 3 氢键，螺距 3.4 nm/10 对、直径 2 nm | ✓ |
| bio-mitosis-3d（必查） | 人体 46 条染色体，间→前→中→后→末期序正确 | ✓ |

## 3. O1–O3 回归（文本核对，通过）

- O1 坐标系开关：真 3D 场景 27 类；iOS `axesNode(` 26 处、Android
  `axesDraws(` 26 处（各含 1 处定义 + 25 调用，与 v9.83 口径一致），
  field3d/groove3d 手工坐标组另计，27/27 覆盖。
- O2 安卓点位字母：`true3DLetterLines` 5 处在位，`flags.letters` 8 处引用，
  与数值开关独立（与 v9.83 一致）。
- O3 bio3d：生物 19 个模型中 18 个带 shape（dna 与 dna-replication 分列），
  mitosis 为独立 mitosis3d 场景无 shape 键，双端 scene/shape 文本一致。

## 4. 全量审计

- 真 3D 185 个（数 69 / 物 47 / 化 50 / 生 19），地理 2D 16 个，重复 id 0。
- 结构问题 0：name/scene 齐全、steps 均 ≥3、params 均有 k/label/def 且
  def 在 [min,max] 内、mol3d bonds 索引均在 atoms 范围内。
- 三镜像（shared-data / Android assets / iOS Resources）7 个 batch +
  demo-geo.json 共 8 文件 md5 全一致。
- 未编译、未真机验证：120 fps、液态玻璃、手势等仍待最终版真机点验。

## 合入线 addendum（2026-12-12）

- 基线推进至 8a082a9（抖音第4批后 785 套索引 / 结构化 778 套 11385 题）；
  v9.84 合入 19 套 / 66 题（英14 化15 生13 数12 物12），终查重剔除 0，
  累计 804 套 / 结构化 797 套 11451 题。
- 英语细标签 --apply 实测 515 题 +577 标签（dry-run 514/+576，差额为
  抖音第4批与本批新英语题），均值 8.1798→8.2964，复跑幂等 0。
- 拍照 +40 落仓全量运行 OK (2563 tests)。
- 图示审计 total=15804 figdep=3862 withfig=2793 unable=1071 missing=0
  （unable 1071 与本报告 1069 差 2 为抖音第4批新增登记；合入时变压器
  第2题图依赖无图已按题干拓扑重绘 SVG 补齐，missing 归零）。
- 三镜像 md5 一致；语文/地理题库残留 0（地理菜单/考点/2D 图保留）。
