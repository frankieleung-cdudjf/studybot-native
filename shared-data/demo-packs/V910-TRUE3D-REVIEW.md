# StudyBot v9.10 Lane E — 真 3D 剩余模型深抽复核报告

- 基线：`origin/main = 0b60502`（v9.8 完成态）
- 分支：`v910-true3d`（推送为 `v910-true3d-review`）
- 日期：2026-12-11
- 校验性质：**全部为静态校验**（代码 + 数据 + 程序化审计 + 独立数值验算）。**未做真机验证**，未发安装包。

## 0. 结论总览

- 深抽复核：**126 个模型**（数学 53、物理 35、化学 29、生物 9），逐模型检查场景结构、参数与滑杆、读数公式（独立验算）、步骤文案、标注开关、默认视角。
- 通过：**104 个**（无须改动）。
- 返工：**22 个**（本 lane 新增修复，见 §4；另有 12 个集外模型被同一批代码修复顺带覆盖，见 §1）。
- v9.9 返工回归：5 项（F1–F5）全部确认已修好（见 §3）。
- 程序化审计：全部 185 个真 3D 模型，**0 元数据缺失、0 参数越界、0 表达式求值失败、0 分子几何错误、0 步骤缺失**；死参数 10 个已清零（见 §6）。
- 三镜像 md5：12/12 一致。

## 1. 范围与计数口径（重要：127 与 126 的对账）

- 真 3D 总数 185（物理 47、数学 69、化学 50、生物 19），id 唯一；App 模型总数 201（185 + 地理 2D 16 个）。27 个场景。
- v9.9 报告 §2 称已深抽 58、剩余 127，但其 §5 实际点名了 **59 个**不同模型（物理 12 + 数学 16 含 4 个 sphere3d + 化学 21 + 生物 10）。
- 本 lane 取 v9.9 §5 点名清单为准：复核集 = 185 − 59 = **126 个**。与任务书的 127 相差 1，原因是 v9.9 报告 headline（58）与点名清单（59）本身差 1；本 lane 按可核查的点名清单执行，未漏审任何一个模型。
- 10 个模型同时出现在 v9.7 报告中，本 lane 做了二次复核：`bio-blood-type`、6 个 `chem-rxn-*-3d` Batch 1 模型、`math-vector-coord`、`math-vector-decomp`、`math-vector-collinear`。
- 返工修复的覆盖面大于 126 集：R1（烧杯 c）与 R3（mol3d 读数）是按场景分支修的，同一分支覆盖了 12 个集外模型（2 个烧杯：`chem-caco3-hcl`、`chem-neutralization`；10 个分子：`chem-benzene`、`chem-c2h4`、`chem-ch4`、`chem-co`、`chem-co2`、`chem-h2o`、`chem-hbond`、`chem-hcl`、`chem-nh3`、`chem-so2`）。全 lane 共改善 34 个模型，其中 22 个在 126 集内。

## 2. 方法

- 逐模型读 `shared-data/demo-packs/demo-true3d-batch*.json` 的 params/steps/formula/note（126 模型全量转储 934 行逐行核对）。
- 读数公式独立验算：用 Python 重新算出并与代码中的公式逐项比对（wireB、pointE、doubleslitDx、自由落体、串并联、欧姆、凹透镜、折射、全反射角、电容、变压器、交流有效值、向心力、开普勒、卫星速度、浮力、压强、衰变、单摆周期、碰撞、理想气体、棱柱体积、圆锥展开、球截面、弦长、洛伦兹半径/周期、弧面滑槽、 多普勒、盐水解 pH、圆锥曲线判别式、向量点积/夹角/投影/共线/分解、统计直方图/中位数/二项/正态/数列求和、有丝分裂/减数分裂染色体数、血型杂交等）。
- 分子几何：17 个 mol 模型全部从原子坐标重算键长键角（苯 120°/1.39 Å、乙炔 180°/1.20 Å、乙烯 121.5°、乙烷/甲烷 109.5°、CO₂ 180°/1.16 Å、H₂O 104.5°/0.96 Å、H₂O₂ O–O 1.45 Å/O–O–H 94.8°、H₂S 92°/1.35 Å、N₂ 1.10 Å、NH₃ 107°/1.01 Å、O₂ 1.208 Å、PCl₃ 100°/2.04 Å、SO₂ 119°/1.43 Å）。氢键审计输出中多余的 127.8° 角是把氢键当共价键计数的假象，真实 H–O–H 角均为 104.5°。
- 场景与读数双端核对：iOS `ios/StudyBot/True3DViews.swift` 与 Android `android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt` 的场景分支与读数分支逐项比对。
- 开关与视角：iOS `defaultCamera` (5.4, 4.9, 7.2)→(0, 0.7, 0)，约 25° 俯角、36.9° 方位角，`allowsCameraControl`；Android 方位角 0.6 rad、仰角 0.44 rad；`coords` 默认关、`letters`/`numbers` 默认开、`pure` 一键全关；iOS 与 Android 的开关分组口径一致（Android 用 model/coords/fx 分组）。

## 3. v9.9 返工回归核查（F1–F5，全部确认）

> 说明：v9.9 Lane D 的修复在 `origin/main = 0b60502` 中**不存在**（`git merge-base --is-ancestor d2710da origin/main` 为否；v9.7 Lane 4 的 `bd3d30c` 在 main 中）。本 lane 把 v9.9 Lane D 分支尖 `d2710da` 的 8 个文件 cherry-pick 入本分支（shared-data + iOS Resources + Android assets 的 `demo-true3d-batch5.json`、`demo-true3d-batch6.json`，以及 `True3DViews.swift`、`True3DView.kt`；未带入临时验证 workflow 与 V99 报告文件）。以下 5 项均在 cherry-pick 后复核确认：

- **F1 氢键几何（chem-hbond）**：从原子坐标重算——O…O 2.76 Å、H…O 1.80 Å、供体 O—H…O 180.0°、两个 H—O–H 均为 104.5°、全部 O—H 0.96 Å。✓
- **F2 光合作用（bio-photosynthesis）**：phase/light 接线在 iOS 场景（`buildBio`）与读数区均存在；Android 读数区有 photosynthesis 分支。✓
- **F3 神经脉冲（bio-nerve）**：nerve 分支在双端场景与读数区均存在。✓
- **F4 直方图 w（chart-freq / chart-freq-line / chart-median）**：双端场景与读数区均读 `w`；`found`/`medianFound` 哨兵修复双端均在。✓
- **F5 rot（solid3d / sphere3d）**：iOS 两处 `g.eulerAngles = SCNVector3(0, Float(p("rot", 0) * π/180), 0)`；Android `rotMatrix(ry)` 包裹全部 Draw。✓

## 4. 本 lane 返工清单（R1–R4）

### R1 — 烧杯 `c` 死滑杆 × 10 个模型（双端场景 + 读数）

模型：`chem-caco3-hcl`、`chem-al-hcl`、`chem-mg-hcl`、`chem-neutralization`、`chem-h2-burn`、`chem-photosynthesis`、`chem-respiration`、`chem-salt-hydrolysis`、`chem-esterification`、`chem-benzene-nitration`。其中 8 个在 126 集内，2 个（`chem-caco3-hcl`、`chem-neutralization`）为 v9.9 已审、顺带修复。

问题：`c`（浓度/流量/光照）在 `buildBeaker` 与各模型读数分支中完全不读，只有 `zn/fe-cuso4` 用它；拖滑杆无任何变化。

修复（iOS `buildBeaker` + 读数区、Android 同口径镜像）：
- 按默认值归一的 `cRate`：酸类 `c/1`、滴定与水解 `c/0.5`、其余 `c/2`——默认值时系数为 1，默认画面与默认读数不变。
- 气泡数 `nB = min(24, max(1, Int(prog*8*cRate)))`（原 `max(1, Int(prog*8))`）。
- 滴定：终点 `endProg = min(0.95, max(0.2, 0.95*0.5/max(c,0.05)))`；溶液颜色用 `min(1, prog/endProg)`；读数终点判断由固定 0.95 改为 `endProg`。
- `h2-burn` 火焰高度乘 `(0.7+0.3*cRate)`。
- `salt-hydrolysis`：新增场景分支画 OH⁻ 示意点，数量 `max(1, Int(c*6))`（默认 3 个）；读数新增 pH = 14+log10(√(5.56e-10·c))（Kh=Kw/Ka≈5.6×10⁻¹⁰；c=0.5 时 pH 9.22，c=0.1 时 8.87，c=1 时 9.37，均已验算）。
- 酯化/苯分层厚度乘配比系数（酯化 `(c/(c+1))/(2/3)`、苯 `c`）。
- 读数区每模型新增第三行（速率 ∝ c、终点 %、火焰 ∝ 流量、O₂/CO₂ 速率 ∝ 光强/葡萄糖、pH、分层 ∝ c/(c+1) 或配比），除 pH 计算外均标（示意）。

### R2 — bio3d 读数回显 × 3 个模型（双端）

模型：`bio-ecosystem`、`bio-evolution`、`chem-protein`。此前读数区无分支，落到参数回显。

修复：iOS 与 Android 读数区新增计算分支——ecosystem（level 名 + 角色）、evolution（A 频率用场景同口径 logistic 公式 `0.5/(1+exp(−s(t−5)))+0.1`，标示意；t=5,s=0.5 时 0.35；t=10,s=0.5 时 0.56）、protein（t → 一级/二级/三级结构名）。

### R3 — iOS mol3d 读数与 Android 对齐（17 个分子模型）

问题：iOS 分子读数只有参数回显 + CPK 说明；Android 已给分子信息。

修复：iOS `mol3d` 读数分支改为分子式（note）+ 原子数 + 化学键数 + 球棍模型说明，与 Android 同口径。覆盖全部 17 个 mol 模型，其中 7 个在 126 集内、10 个为 v9.9 已审。

### R4 — 数据文案修正 × 4 个模型（三镜像同步）

- `math-func-hook` 步骤②：“拐点在 x=±√(b/a)”→“极值点在 x=±√(b/a)”（y''=2b/x³ 恒不为 0，无拐点）。
- `chem-rxn-haber-3d` 步骤①：“液氨从塔顶出”→“反应后气体从塔顶出，冷却分离出液氨”（与同模型 phenomenon 字段“塔顶冷凝出液氨”一致；塔顶出的是气体混合物）。
- `math-solid-cone-unfold` 步骤②：“拖动进程：侧面由圆锥展开成扇形。”→“看扇形：展开图是扇形，半径 l、弧长 2πr；拖 r、h 看扇形跟着变。”（该模型无 prog 参数，进程不驱动展开；场景静态画扇形）。
- `phys-pendulum` 步骤②：“摆角 <5° 时做简谐运动”→“摆角很小（≤10°）时近似做简谐运动”（滑杆范围 2–10°）。同步修了代码内文案：iOS 场景标签 + 注释 + 读数；Android 读数第一行（原“摆角 X° < 5°”在 θ=10 时为假）→“摆角 X°，小摆角近似”；Android 第二行（周期与质量、振幅无关）原本正确，未动。

## 5. 逐项 verdict（126 个模型：通过 104 / 返工 22）

> “返工”指本 lane 新增修复（§4）。v9.9 返工项（F1–F5，§3）随 cherry-pick 入分支、复核通过，在此表中记为“通过”。

### 数学（53）

- `math-chart-arith-sum`（curve3d/chart-arith-sum，batch6.json）— 通过
- `math-chart-binomial`（curve3d/chart-binomial，batch6.json）— 通过
- `math-chart-freq`（curve3d/chart-freq，batch6.json）— 通过
- `math-chart-freq-line`（curve3d/chart-freq-line，batch6.json）— 通过
- `math-chart-median`（curve3d/chart-median，batch6.json）— 通过
- `math-chart-normal`（curve3d/chart-normal，batch6.json）— 通过
- `math-chart-regression`（curve3d/chart-regression，batch6.json）— 通过
- `math-chart-scatter`（curve3d/chart-scatter，batch6.json）— 通过
- `math-chart-sum-geo`（curve3d/chart-sum-geo，batch6.json）— 通过
- `math-conic-chord`（curve3d/conic-chord，batch6.json）— 通过
- `math-conic-circle-std`（curve3d/conic-circle-std，batch6.json）— 通过
- `math-conic-ellipse`（curve3d/conic-ellipse，batch6.json）— 通过
- `math-conic-ellipse-focus`（curve3d/conic-ellipse-focus，batch6.json）— 通过
- `math-conic-hyperbola`（curve3d/conic-hyperbola，batch6.json）— 通过
- `math-conic-hyperbola-asym`（curve3d/conic-hyperbola-asym，batch6.json）— 通过
- `math-conic-line-circle`（curve3d/conic-line-circle，batch6.json）— 通过
- `math-conic-line-ellipse`（curve3d/conic-line-ellipse，batch6.json）— 通过
- `math-conic-parabola-down`（curve3d/conic-parabola-down，batch6.json）— 通过
- `math-conic-parabola-focus`（curve3d/conic-parabola-focus，batch6.json）— 通过
- `math-conic-parabola-left`（curve3d/conic-parabola-left，batch6.json）— 通过
- `math-conic-parabola-right`（curve3d/conic-parabola-right，batch6.json）— 通过
- `math-conic-parabola-up`（curve3d/conic-parabola-up，batch6.json）— 通过
- `math-conic-section`（curve3d/conic-section，batch6.json）— 通过
- `math-conic-tangent`（curve3d/conic-tangent，batch6.json）— 通过
- `math-func-abs`（curve3d/func，batch6.json）— 通过
- `math-func-comp-cos`（curve3d/func，batch6.json）— 通过
- `math-func-cos`（curve3d/func，batch6.json）— 通过
- `math-func-cubic`（curve3d/func，batch6.json）— 通过
- `math-func-exp`（curve3d/func，batch6.json）— 通过
- `math-func-exp-decay`（curve3d/func，batch6.json）— 通过
- `math-func-exp-linear`（curve3d/func，batch6.json）— 通过
- `math-func-frac-linear`（curve3d/func，batch6.json）— 通过
- `math-func-hook`（curve3d/func，batch6.json）— 【返工】
- `math-func-log-shift`（curve3d/func，batch6.json）— 通过
- `math-func-odd`（curve3d/func，batch6.json）— 通过
- `math-func-poly-quad`（curve3d/func，batch6.json）— 通过
- `math-func-power`（curve3d/func，batch6.json）— 通过
- `math-func-quadratic`（curve3d/func，batch6.json）— 通过
- `math-func-quartic`（curve3d/func，batch6.json）— 通过
- `math-func-reciprocal`（curve3d/func，batch6.json）— 通过
- `math-func-sincos-sum`（curve3d/func，batch6.json）— 通过
- `math-func-sqrt-shift`（curve3d/func，batch6.json）— 通过
- `math-func-tan-shift`（curve3d/func，batch6.json）— 通过
- `math-solid-cone-unfold`（solid3d/cone-unfold，batch4.json）— 【返工】
- `math-solid-prism-hex`（solid3d/prism-hex，batch4.json）— 通过
- `math-solid-sphere-section`（solid3d/sphere-section，batch4.json）— 通过
- `math-vector-add`（curve3d/vector-add，batch6.json）— 通过
- `math-vector-angle`（curve3d/vector-angle，batch6.json）— 通过
- `math-vector-collinear`（curve3d/vector-collinear，batch6.json）— 通过
- `math-vector-coord`（curve3d/vector-coord，batch6.json）— 通过
- `math-vector-decomp`（curve3d/vector-decomp，batch6.json）— 通过
- `math-vector-dot`（curve3d/vector-dot，batch6.json）— 通过
- `math-vector-proj`（curve3d/vector-proj，batch6.json）— 通过

### 物理（35）

- `phys-adiabatic`（piston3d/adiabatic，batch3.json）— 通过
- `phys-bfield`（magnet3d/bfield，batch2.json）— 通过
- `phys-buoyancy`（vessel3d/buoyancy，batch3.json）— 通过
- `phys-carnot`（piston3d/carnot，batch3.json）— 通过
- `phys-collision`（collision3d/collision，batch3.json）— 通过
- `phys-current`（circuit3d/current，batch3.json）— 通过
- `phys-decay`（decay3d/decay，batch3.json）— 通过
- `phys-doppler`（wave3d/doppler，batch3.json）— 通过
- `phys-doubleslit`（doubleslit3d/doubleslit，batch3.json）— 通过
- `phys-efield`（efield3d/None，batch2.json）— 通过
- `phys-em-induction`（magnet3d/em-induction，batch2.json）— 通过
- `phys-field-composite-3d`（field3d/None，batch1.json）— 通过
- `phys-freefall`（drop3d/None，batch2.json）— 通过
- `phys-friction`（track3d/friction，batch3.json）— 通过
- `phys-groove-momentum-3d`（groove3d/None，batch1.json）— 通过
- `phys-harmonic`（wave3d/harmonic，batch3.json）— 通过
- `phys-ideal-gas`（piston3d/ideal，batch3.json）— 通过
- `phys-interference`（wave3d/interference，batch3.json）— 通过
- `phys-lens`（lens3d/lens，batch3.json）— 通过
- `phys-lens-concave`（lens3d/concave，batch2.json）— 通过
- `phys-lorentz`（magnet3d/lorentz，batch2.json）— 通过
- `phys-mech-energy`（track3d/energy，batch3.json）— 通过
- `phys-momentum-theorem`（track3d/impulse，batch3.json）— 通过
- `phys-newton2`（track3d/newton，batch3.json）— 通过
- `phys-ohm`（circuit3d/ohm，batch2.json）— 通过
- `phys-parallel`（circuit3d/parallel，batch2.json）— 通过
- `phys-pendulum`（pendulum3d/pendulum，batch3.json）— 【返工】
- `phys-pressure`（vessel3d/pressure，batch3.json）— 通过
- `phys-pv`（piston3d/pv，batch3.json）— 通过
- `phys-refraction`（lens3d/refraction，batch2.json）— 通过
- `phys-series`（circuit3d/series，batch2.json）— 通过
- `phys-sound`（wave3d/sound，batch3.json）— 通过
- `phys-standing-wave`（wave3d/standing，batch3.json）— 通过
- `phys-thermo1`（piston3d/thermo1，batch3.json）— 通过
- `phys-uniformly-acc`（track3d/uacc，batch3.json）— 通过

### 化学（29）

- `chem-al-hcl`（beaker3d/al-hcl，batch5.json）— 【返工】
- `chem-benzene-nitration`（beaker3d/benzene，batch5.json）— 【返工】
- `chem-c2h2`（mol3d/c2h2，batch4.json）— 【返工】
- `chem-c2h6`（mol3d/c2h6，batch4.json）— 【返工】
- `chem-corrosion`（beaker3d/corrosion，batch5.json）— 通过
- `chem-electrolysis-water`（electro3d/electrolysis-water，batch5.json）— 通过
- `chem-esterification`（beaker3d/esterification，batch5.json）— 【返工】
- `chem-fe-cuso4`（beaker3d/fe-cuso4，batch5.json）— 通过
- `chem-galvanic-ext`（electro3d/galvanic-ext，batch5.json）— 通过
- `chem-h2-burn`（beaker3d/h2-burn，batch5.json）— 【返工】
- `chem-h2o2`（mol3d/h2o2，batch4.json）— 【返工】
- `chem-h2s`（mol3d/h2s，batch4.json）— 【返工】
- `chem-mg-hcl`（beaker3d/mg-hcl，batch5.json）— 【返工】
- `chem-n2`（mol3d/n2，batch4.json）— 【返工】
- `chem-nitric-acid`（plant3d/nitric-acid，batch5.json）— 通过
- `chem-o2`（mol3d/o2，batch4.json）— 【返工】
- `chem-pcl3`（mol3d/pcl3，batch4.json）— 【返工】
- `chem-photosynthesis`（beaker3d/photosynthesis，batch5.json）— 【返工】
- `chem-protein`（bio3d/protein，batch5.json）— 【返工】
- `chem-rate-energy`（curve3d/energy-curve，batch5.json）— 通过
- `chem-respiration`（beaker3d/respiration，batch5.json）— 【返工】
- `chem-rxn-ammonia-3d`（reaction3d/None，batch1.json）— 通过
- `chem-rxn-chloralkali-3d`（reaction3d/None，batch1.json）— 通过
- `chem-rxn-ethylene-3d`（reaction3d/None，batch1.json）— 通过
- `chem-rxn-haber-3d`（reaction3d/None，batch1.json）— 【返工】
- `chem-rxn-iron-3d`（reaction3d/None，batch1.json）— 通过
- `chem-rxn-sulfuric-3d`（reaction3d/None，batch1.json）— 通过
- `chem-salt-hydrolysis`（beaker3d/salt-hydrolysis，batch5.json）— 【返工】
- `chem-seawater`（plant3d/seawater，batch5.json）— 通过

### 生物（9）

- `bio-blood-type`（bio3d/blood-type，batch7.json）— 通过
- `bio-ecosystem`（bio3d/ecosystem，batch7.json）— 【返工】
- `bio-energy-flow`（bio3d/energy-flow，batch7.json）— 通过
- `bio-evolution`（bio3d/evolution，batch7.json）— 【返工】
- `bio-genetic-code`（bio3d/genetic-code，batch7.json）— 通过
- `bio-mendel`（bio3d/mendel，batch7.json）— 通过
- `bio-mitosis-3d`（mitosis3d/None，batch1.json）— 通过
- `bio-phototropism`（bio3d/phototropism，batch7.json）— 通过
- `bio-population`（bio3d/population，batch7.json）— 通过

## 6. 程序化审计（全部 185 个真 3D 模型）

审计脚本：`/tmp/v910-audit.py`（结果 `/tmp/v910-audit.json`，未入仓库）。检查项：id 唯一性、元数据完整性（name/desc/formula/point/q/kw + 全角括号“（真 3D）”标记）、参数范围、19 个 `func` 表达式求值（默认值 + 逐参数极值，x ∈ [−5,5]）、17 个 mol 模型键长键角重算、双端渲染器 + 双端读数函数的场景覆盖、分支感知死参数扫描、中文词“语文”检查、开关计数。

- **0 META、0 PARAM、0 EXPR、0 MOL、0 STEPS 问题**；id 唯一；0 个模型含“语文”。
- 死参数：修复前 19 个候选 → 本 lane 修复后 **10 个烧杯 `c` 已清零**，剩余 9 个候选全部人工核实为误报（`default:`/`else` 分支内读取）：series R1/R2、bfield I/r、centripetal r/w、newton F、sound f、crystal t。
- 覆盖提示 68 条：62 条 COVER-DEFAULT（形状由 `default:`/`else` 分支处理，已逐项核实为正确分支，如 buildSphere default=frustum、buildCircuit default=series、buildMol 通用分子分支等）；6 条 COVER 为单形状 builder 无 switch（buildDecay、buildPendulum、buildDoubleslit 单形状函数；buildVessel `if shape == "pressure"` 否则浮力；iOS buildPlant 海水提溴/提镁由三元 else 分支处理）。
- 开关与视角：见 §2 末段；与 v9.9 §1 结论一致，未发现回归。

## 7. 镜像同步与静态校验

- 12 个 JSON 文件在 shared-data / iOS Resources / Android assets 三镜像 md5 全部一致（修复后逐文件核对）。
- Swift 与 Kotlin 文件括号/圆括号/方括号粗计数与基线 HEAD 一致（括号 0、圆括号 −1、方括号 +1，均为字符串字面量造成的既有计数假象，与 v9.9 备注相同）。
- JSON 格式注意：`demo-true3d-batch1.json` 原文件为 2 空格缩进，本 lane 的文案修复改用纯文本替换，仅改 1 行，未整文件重排；batch3/batch4/batch6 同样各仅改 1 行。batch6 尾换行已恢复。
- 修复后数值复核：默认值下气泡数、火焰高度、分层厚度、滴定终点（c=0.5 时 0.95）与旧版完全一致；pH、终点提前、酯层系数、进化频率已逐值验算（见 §4）。

## 8. 未完成 / 遗留（不属于本 lane 范围，需后续处理）

1. `bio-cell-structure` 读数也是参数回显（双端），但它是 v9.9 已审模型、不在本 lane 126 集内——未动，留作后续 lane 处理。
2. Android `buildPlant` 在 GL 层不区分海水提溴/提镁（两塔外观相同，区分只在读数区）；iOS 靠塔名区分。与 v9.7 C6 同口径的既有限制（Android GL 无 3D 文字，文字在读数区）。
3. **无真机验证**：本 lane 全部为静态校验 + 数值验算；Swift/Kotlin 是否编译通过、滑杆在真机上是否生效，需云端编译与真机（iPhone 17 Pro Max）验证。
4. 本 lane 未跑云端编译；CI 由合入 lane 负责。
5. v9.9 Lane D 的报告文件（V99-TRUE3D-REVIEW.md）与临时验证 workflow 不在本分支；v9.9 修复的来源提交为 `d2710da`（分支尖 `1b2d7ef`），合入时请注意该报告文件的归属。

## 9. 附录：改动文件清单

- `shared-data/demo-packs/demo-true3d-batch{1,3,4,6}.json`（各 1 行文案）+ `demo-true3d-batch{5,6}.json`（v9.9 cherry-pick，26/18 行）——三镜像同步
- `ios/StudyBot/True3DViews.swift`（v9.9 回归 + R1–R4）
- `android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt`（v9.9 回归 + R1–R4）
- `shared-data/demo-packs/V910-TRUE3D-REVIEW.md`（本报告）
