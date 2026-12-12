# StudyBot v9.83 Lane D：真 3D 轮换抽查复核

- 基线：v9.82 `317399b`（742 套 / 10998 模拟题）。只读复核，未改 repo 内任何文件，
  未 push；18 道三电荷题、v8.3 未动。
- 结论：抽查 **32/32 通过（0 新增返工）**；全量结构审计 185 个 0 问题；
  O1–O3 文本回归通过。均为代码/数据静态核对，非真机效果结论。
- 审计脚本（仓外，自写）：`true3d_residue_audit_v983.py`，输出
  `true3d-audit-output.txt`。只读 JSON 与源码文本，未运行仓库内代码。

## 1. 样本（每科 8 个，确定性轮换：id 排序、步长 7、起点 83）

必查 6 项全在内：氢键 `chem-hbond`、NaCl 晶格 `chem-nacl`、DNA `bio-dna`、
光合作用 `bio-photosynthesis`、神经调节 `bio-nerve`、有丝分裂 `bio-mitosis-3d`。

| 学科 | 抽查模型 | 结果 |
|---|---|---|
| 数学 | math-conic-hyperbola-asym、math-conic-parabola-up、math-func-exp、math-func-poly-quad、math-func-tan-shift、math-solid-frustum、math-solid-sphere-section、math-vector-angle | 通过 |
| 物理 | phys-pv、phys-thermo1、phys-buoyancy、phys-doppler、phys-friction、phys-lens、phys-parallel、phys-refraction | 通过 |
| 化学 | chem-hbond（必查）、chem-nacl（必查）、chem-protein、chem-rxn-iron-3d、chem-benzene、chem-cao、chem-esterification、chem-h2o2 | 通过 |
| 生物 | bio-dna（必查）、bio-mitosis-3d（必查）、bio-nerve（必查）、bio-photosynthesis（必查）、bio-hormone、bio-blood-type、bio-genetic-code、bio-respiration | 通过 |

32 个样本 scene 字符串双端（iOS `True3DViews.swift` / Android `True3DView.kt`）
均在位；shape 字面量除 2 处设计如此外双端均在位：`chem-hbond`、`chem-h2o2`
为 `mol3d` 通用渲染（读 atoms/bonds，不按 shape 分支）；`chem-rxn-iron-3d`、
`bio-mitosis-3d` 为单形状场景无 shape 键。32 个 steps 均为 4 条。

## 2. 公式独立复算（默认参数）

| 模型 | 复算 | 结论 |
|---|---|---|
| math-solid-frustum | R=3、r=1、h=3：V=⅓πh(R²+Rr+r²)=13π≈40.84 | ✓ |
| math-solid-sphere-section | R=3、d=1：r=√(9−1)=2.83 | ✓ |
| math-vector-angle | a=(3,1)、b=(1,3)：cosθ=6/10=0.6，θ≈53.13°（只用数量积） | ✓ |
| math-conic-parabola-up | p=2：x²=4y，焦点 (0,1) | ✓ |
| math-conic-hyperbola-asym | a=2、b=1：渐近线斜率 ±b/a=±0.5 | ✓ |
| math-func-exp / poly-quad / tan-shift | 默认 y=eˣ / y=x² / y=tan x，周期/对称性与 steps 一致 | ✓ |
| phys-parallel | R₁=5、R₂=10：R=10/3≈3.33 Ω，U=6 V 时 I=1.8 A | ✓ |
| phys-lens | f=10、u=30：1/v=1/10−1/30，v=15（同单位） | ✓ |
| phys-refraction | θ₁=30°、n=1.5：sinθ₂=1/3，θ₂≈19.47° | ✓ |
| phys-doppler | f₀=800、v_s=20、v=340：f′=800×340/320=850 Hz | ✓ |
| phys-friction | μ=0.4、m=2：f_max=μmg=8 N（g=10），与默认 F=8 N 临界一致 | ✓ |
| phys-buoyancy | ρ=1.0 g/cm³、V排=500 cm³：F浮=5 N（g=10） | ✓ |
| phys-thermo1 | Q=200、W=−120：ΔU=Q+W=80 J | ✓ |
| phys-pv | p=100、V=2：pV=200（等温常量） | ✓ |
| chem-hbond（必查） | O—H…O 近直线，O…O≈2.76 Å、H…O≈1.8 Å，水键角 104.5° | ✓ |
| chem-nacl（必查） | 配位数 6、晶胞 Na⁺ 4 / Cl⁻ 4、a=563 pm、密度 2.16 g/cm³ | ✓ |
| chem-cao | NaCl 型，配位数 6、晶胞 4/4、a=481 pm | ✓ |
| chem-benzene / h2o2 | C₆H₆ 平面正六边形大 π 键；H₂O₂ 含过氧键 H—O—O—H | ✓ |
| chem-rxn-iron-3d | Fe₂O₃+3CO=高温=2Fe+3CO₂ 配平（Fe 2、O 3、C 3） | ✓ |
| chem-esterification | CH₃COOH+C₂H₅OH⇌CH₃COOC₂H₅+H₂O，浓硫酸催化+吸水、可逆 | ✓ |
| chem-protein | 肽键 —CO—NH—，一/二/三级结构表述正确 | ✓ |
| bio-dna（必查） | A—T 2 氢键、G—C 3 氢键，螺距 3.4 nm/10 对、直径 2 nm | ✓ |
| bio-photosynthesis（必查） | 6CO₂+6H₂O=C₆H₁₂O₆+6O₂ 配平；光反应类囊体、暗反应基质 | ✓ |
| bio-nerve（必查） | 静息约 −70 mV 外正内负、峰值约 +30 mV，电→化学→电信号 | ✓ |
| bio-mitosis-3d（必查） | 人体 46 条染色体，间→前→中→后→末期序正确 | ✓ |
| bio-hormone | 血糖 3.9–6.1 mmol/L，胰岛素唯一降血糖，负反馈 | ✓ |
| bio-blood-type | IAi×ii → A:O=1:1，IAIB 为 AB 型 | ✓ |
| bio-genetic-code | 64 种密码子、AUG 起始、UAA/UAG/UGA 终止 | ✓ |
| bio-respiration | C₆H₁₂O₆+6O₂=6CO₂+6H₂O+能量，三阶段场所序正确 | ✓ |

## 3. O1–O3 回归（文本核对，通过）

- O1 坐标系开关：真 3D 场景 27 类；iOS `axesNode(` 26 处、Android
  `axesDraws(` 26 处（各含 1 处定义 + 25 调用，与 v9.23 口径一致），
  field3d/groove3d 手工 coords 组另计，27/27 覆盖。
- O2 安卓点位字母：`true3DLetterLines` 在位，`flags.letters` 引用 8 处，
  与数值开关独立（与 v9.23 一致；10 个场景字母行内容为“无”的观察项不变）。
- O3 bio3d：生物 shape 18 个（dna 与 dna-replication 合并一组，
  mitosis 为独立 mitosis3d 场景），双端分支清单文本一致。

## 4. 全量审计

- 真 3D 185 个（数 69 / 物 47 / 化 50 / 生 19），地理 2D 16 个，重复 id 0。
- 结构问题 0：name/scene 齐全、steps 均 ≥3、params 均有 k/label/def 且
  def 在 [min,max] 内、mol3d bonds 索引均在 atoms 范围内。
- 三镜像（shared-data / Android assets / iOS Resources）7 个 batch +
  demo-geo.json 共 8 文件 md5 全一致。
- 未编译、未真机验证：120 fps、液态玻璃、手势等仍待最终版真机点验。
