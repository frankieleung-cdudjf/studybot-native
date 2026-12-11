# StudyBot v9.9 真 3D 模型抽查复核报告（Lane D）

- 复核分支：`v99-true3d-review`（自 `origin/main` 0b60502）
- 复核日期：2026-12-11
- 复核性质：独立抽查复核，不新增模型；只改 demo-packs 数据与 True3D 场景/读数代码，不动 v8.3（`app/`）、不动 18 道三电荷题、不发包、不动语文（全库无语文残留）。
- 工作区：`~/workspace/goals/xinjiang-gaokao-physics-tutoring/app-native-v99-true3d`（独立 worktree，不与 main 及其他分支共用检出）

## 一、清单确认

- 模型总数 **201**，id 唯一、0 重复；真 3D **185**（物理 47、数学 69、化学 50、生物 19），地理 2D **16**。
- 场景 **27** 个（field3d/sphere3d/reaction3d/mitosis3d/groove3d/circuit3d/magnet3d/lens3d/drop3d/
  efield3d/orbit3d/track3d/wave3d/vessel3d/decay3d/piston3d/pendulum3d/doubleslit3d/collision3d/solid3d/
  mol3d/lattice3d/beaker3d/electro3d/plant3d/curve3d/bio3d），两端渲染器均分发全部 27 个场景；
  读数分支两端覆盖全部 27 个场景（v9.7 补齐后无缺失）。
- 默认机位两端一致：iOS `defaultCamera` (5.4, 4.9, 7.2)→(0, 0.7, 0)，俯仰角 25.0°、方位角 36.9°；
  安卓 azimuth 0.6 rad（≈34.4°）、elevation 0.44 rad（≈25.2°）；圆槽 24.8°/35.8°。均为 25° 左右斜视角，
  非俯视；iOS `allowsCameraControl`、安卓拖动/双指手势支持 360° 旋转+缩放+平移。
- 显示开关两端齐全且同口径：`coords`（坐标系，默认关）、`letters`（字母，默认开）、`numbers`（数值，默认开）、
  `pure`（纯模型，一键全关）；步骤高亮两端同步：当前步骤 = `progress × 步骤数`，随播放头/进程滑杆同步。
- 三处 demo-packs（shared-data / iOS Resources / 安卓 assets）12 个 JSON md5 全部一致（12/12）。

## 二、抽查方法与覆盖

- **深抽 58 个**（与 v9.7 深抽的 54 个尽量不重叠，另加回归抽查）：物理 12、数学 12、化学 21（分子 9 + 烧杯 3 + 晶格 8 回归 + 氢键 1 回归）、
  生物 13（新抽 7 + DNA/基因表达 6 回归）。逐项核对场景与考点是否相符、概念错误、参数滑杆是否生效、
  读数公式是否正确、开关是否齐全、默认机位、两端数据是否同步。
- **程序化审计覆盖全部 185 个**：id 唯一、元数据完整、参数范围、19 个 `func` 表达式求值（`^` 按幂处理）、
  分子键长/键角复算、分支级死参数扫描（场景函数 + 读数分支）、场景/形状渲染覆盖、语文检查。
- 深抽结果：**通过 49 个，返工 9 个**（见第四节；另修 1 个潜伏 bug，见 F4 附注）。
- 未深抽剩余：**127 个**（185 − 58），仅程序化审计覆盖，结构与表达式层面 0 问题；深抽未覆盖不等于已验证，见第六节。

## 三、重点三项逐项结论

### 1. 化学离子晶格 8 个：全部通过（是晶格，不是分子）

`chem-nacl`、`chem-kcl`、`chem-cao`、`chem-mgo`（交替离子 n×n×n 网格，奇偶 `(i+j+k)%2`，配位数 6）、
`chem-fe2o3`（2 层 O 各 3 个 + 4 个 Fe 夹层，Fe:O = 4:6 = 2:3）、`chem-caco3`（Ca²⁺ + 平面三角形 CO₃²⁻，键角 120°）、
`chem-graphite`（2 层六边形 C，层间距 335 pm）、`chem-crystal`（CsCl 配位 8 / 金刚石配位 4）。
iOS 与安卓 `buildLattice()` 逐行镜像；晶胞参数与密度全部独立复算通过：
NaCl a=563 pm ρ=2.17（标 2.16）、KCl 629 pm ρ=1.99（标 1.98）、CaO 481 pm ρ=3.35（标 3.34）、
MgO 421 pm ρ=3.59（标 3.58）、Fe₂O₃ a=503/c=1375 pm ρ=5.28（标 5.26）、石墨层内 142 pm、
CsCl a=412 pm ρ=4.00（标 3.99）、金刚石 a=357 pm ρ=3.51（标 3.51）。**结论：8/8 通过，无概念错误。**

### 2. 数学 curve3d：通过，附 4 项返工

- 19 个 `func` 表达式全部通过：默认值与参数极值组合下均能出点；`c`（纵向平移）经表达式求值生效
  （iOS `sampleFunction(expr, params)`、安卓 `ExprEval.eval(expr, x, params)` 均传全量参数表）。
- 圆锥曲线/向量/图表读数公式核对无误；向量三模型回归通过：`math-vector-coord` 读 x1/y1/x2/y2（v9.7 修复仍在），
  `vector-decomp`/`vector-collinear` 单支箭头抑制仍在，两端一致。
- 返工：① `rot` 滑杆在 solid3d/sphere3d 里不读（8 个模型，见 F5）；② 直方图组距 `w` 不读（3 个模型，见 F4）。
  **结论：curve3d 整体通过，返工 4 项已修。**

### 3. 生物 DNA 双螺旋：通过，附 1 项返工

- `bio-dna` / `bio-dna-replication`：每对转 36°、10 对/圈、A—T / G—C 互补循环、
  `nPairs = min(bp, turns×10)` 均正确；两条磷酸—脱氧核糖骨架 rails 仍在（v9.7 修复仍在，两端一致）；
  `bio-gene-expression` 的 `speed` 死参数已删，`phase` 分阶段高亮仍在（0 转录 / 1 加工 / 2 翻译 / 3 全部）。
  **结论：DNA 本体通过，返工 1 项（氢键几何，见 F1）已修。**

## 四、返工清单（逐项，全部已修并复核）

| 编号 | 模型 | 问题 | 修复 | 验证 |
|---|---|---|---|---|
| F1 | `chem-hbond` | 氢键几何概念错误：供体 H 背向受体 O，O—H…O 角仅 31.4°，O…O 2.22 Å 反而短于 H…O 2.98 Å，虚线氢键在图上无从成立（v9.7 只修了分子内键角 104.5°，分子间几何未修） | 按教科书冰晶几何重建原子坐标：O…O 2.76 Å、H…O 1.80 Å、供体角 180°（近直线），两水分子 H—O—H 均为 104.5°、O—H 0.96 Å；note 同步更新 | 复算：O…O 2.76、H…O 1.80、供体角 180.0°、两键角 104.5°/104.5°、4 条 O—H 均为 0.96 |
| F2 | `bio-photosynthesis` | `phase`（0–3）与 `light`（0–3）两端场景与读数全死：步骤③承诺“拖光照：光越强，光反应越快”，拖了画面与读数纹丝不动 | 两端场景按 gene-expression 同口径分阶段高亮（0 光反应 / 1 暗反应 / 2 产物 / 3 全部），`light` 驱动 O₂ 气泡数（0–6 个，示意）；两端读数补 photosynthesis 分支（当前阶段 + 光照强度与 O₂ 速率关系）；另补 respiration 读数分支（阶段名） | 场景/读数两端均读 `phase`/`light`；`light=0` 气泡 0 个，`light=3` 气泡 6 个 |
| F3 | `bio-nerve` | `t`（动作电位进程）与 `phase`（时期）两端场景与读数全死：读数是静态文案，场景是静态曲线 | 两端场景：`t` 驱动动作电位脉冲点沿轴突移动（x = −1.4 + t/10×3.2）；`phase` 标当前阶段（iOS 文字标注，安卓脉冲点按阶段变色，阶段名见读数）；两端读数改为阶段 + t 的动态文案 | `t=0` 脉冲在轴突起点，`t=10` 在末端；4 个阶段文案与场景一致 |
| F4 | `math-chart-freq`、`math-chart-freq-line`、`math-chart-median` | `w`（组距）两端场景与读数全死：组数/形状写死 5 组，步骤②承诺“拖组距：组数变化，形状跟着变”；`n`（样本量）在 freq 两模型里亦从未被读 | 两端场景：freq/freq-line 组数 = clamp(round(25/w), 3, 10)（w=5 时仍为 5 组，默认画面不变），频率为示意三角分布、面积和为 1；median 组数 = n，w 驱动中位数数据值；两端读数补组距/组数/中位数数值；按 v9.7 惯例删 freq 两模型未被承诺的死参数 `n`（median 的 `n` 是组数，现已接线，保留）。附修潜伏 bug：旧代码用 `medianX == 0` 作哨兵，中位数落在中间组（x=0）时竖线右偏一组（旧默认画在 x=0.75），现改用 found 标志，默认中位数线回到 x=0、中位数 2.5 | 数值复算：w=1/2/5/10 → 组数 10/10/5/3，频率和恒为 1；median n=5 时 w=0.5/1/2 → 中位数 1.25/2.50/5.00；默认画面与旧版逐项一致（5 组、频率 [0.1,0.2,0.4,0.2,0.1]、间距 0.75、柱宽 0.6） |
| F5 | `math-sphere-tetra-3d`、`math-solid-sphere`、`math-solid-tetra`、`math-solid-octa`、`math-solid-prism-tri`、`math-solid-pyramid-tri`、`math-solid-pyramid-quad`、`math-solid-prism-hex`（8 个） | `rot`（视角旋转）滑杆在 buildSolid/buildSphere 里完全不读，两端皆然（只在 mol3d/lattice3d/dna 里读） | iOS：两函数末尾加 `g.eulerAngles.y = rot`（外接球球心在 Y 轴上，旋转后位置不变）；安卓：两函数对全部 Draw 叠加绕 Y 轴旋转矩阵（`matMul(rotMatrix(ry), model)`，rot=0 时为单位阵，无变化） | 分支级死参数扫描：rot 8 项清零；其余 solid/sphere 模型无 rot 参数，不受影响 |

返工涉及模型数：数据 4 个（F1 1 + F4 3，其中 freq 两模型删参）；代码直接涉及 14 个（F2 1、F3 1、F4 3、F5 8，另 median 竖线 bug 同属 F4）。

## 五、深抽逐项 verdict（58 个）

- 物理 12（全部通过，读数公式逐项复算）：capacitor（Q=600 μC、E=1.8 mJ）、transformer（U₂=220 V）、
  ac（有效值 155.6 V）、power（P=14.4 W、I=1.2 A）、efield-lines（E=72 kV/m）、centripetal（F=9 N、v=3 m/s）、
  kepler（T=2.83 年）、satellite（v=7.67 km/s）、reflection（45°）、total-reflection（C=41.8°、θ=50° 全反射）、
  photoelectric（E_k=1.31 eV）、hooke（F=20 N）。iOS/Android 数学函数逐项同口径；场景分支逐项确认读参。
- 数学 12（solid3d，全部通过，体积/面积逐项复算）：cone（V=16.76、l=4.47）、cylinder（V=S侧=50.27）、
  sphere（S=V=113.10）、tetra（V=3.18、R=1.84、r=0.61、R:r=3:1）、octa（V=12.73）、frustum（V=40.84）、
  cube-section（t=0.5 → 4 边形）、cuboid（V=18、对角线 4.69）、prism-tri（V=15.59）、pyramid-tri（V=3.90）、
  pyramid-quad（V=12）、cylinder-unfold（S=37.70）。另 sphere3d 4 个（cuboid/tetra/cylcone/frustum）公式复核通过。
- 化学 21：分子 9 个几何复算全部通过（CO 1.13 Å、HCl 1.27 Å、CO₂ 直线 180°/1.16 Å、H₂O 104.5°/0.96 Å、
  NH₃ 107°/1.01 Å、CH₄ 109.5°/1.09 Å、SO₂ 119°/1.43 Å、C₂H₄ 平面 121.5°、苯 C—C 1.39 Å/角 120°/平面）；
  烧杯 3 个（zn-cuso4、neutralization、caco3-hcl）方程式与读数通过（`prog` 经播放头驱动场景，`c` 驱动读数浓度）；
  晶格 8 个见三、1；氢键 1 个返工见 F1。
- 生物 13：cell（layer 驱动膜透明度，两端一致）、respiration（phase 驱动阶段高亮，两端一致；读数分支本次补齐）、
  meiosis（meiosisCounts 逐阶段复核：46/92 → 23/46 → 46/0 → 23/0）、immunity（line/phase 两端一致）、
  hormone（glucose 驱动血糖球半径，两端同公式 r=0.15+0.03·glu）、dna/dna-replication/gene-expression 见三、3；
  photosynthesis、nerve 返工见 F2/F3。

## 六、两端捆绑包同步核对与静态校验

- 本次改动 2 个 JSON（batch5、batch6）已同步复制到两端，三处 md5 再次全部一致（12/12）。
- 代码改动：iOS `True3DViews.swift`、安卓 `True3DView.kt` 各一处文件；括号平衡校验通过
  （iOS {} 584/584、() 5975/5975、[] 557/557；安卓 {} 654/654；() 与 [] 的粗计数与 origin/main 基线同口径各差 1，
  属计数器对字符串内括号的伪影，改动前后增量完全平衡：() +88/+88、[] +3/+3）。
- 程序化审计复跑：185 个模型 0 元数据空缺、0 id 重复、0 参数越界、0 表达式求值失败、0 场景缺失、0 语文残留；
  分支级死参数扫描 27 → 16，剩余 16 项为 `func` 模型的 `c` 参数——经核实为扫描器假阳性
  （`c` 经表达式求值生效，iOS `sampleFunction(expr, params)`、安卓 `ExprEval.eval(expr, x, params)` 均传全量参数表）。

## 七、未抽查的剩余数与已知局限

- 深抽未覆盖 **127 个**模型：程序化审计 0 结构问题；但深抽未覆盖的模型未做逐项人工核对，几何细节与步骤文案仍以程序化结果为准。
- 形状级扫描对共享分支（向量组、DNA 组）的 PARTIAL 提示均为提取器伪影，已逐项人工核实两端同口径。
- 直方图组距映射的已知局限：w∈[1,2] 均对应 10 组、w∈[8,10] 均对应 3 组（整数组数 3–10 档、滑杆 10 档所致，属离散化取整；
  滑杆全程拖动仍可见 10→8→6→5→4→3 六档变化）。
- 安卓 GL 层无 3D 钉住文字是设计如此：文字类信息（阶段名、中位数数值、反应效果）由读数区呈现，GL 只做几何可见变化。
- 本复核未做真机验证（无云端模拟、无 IPA/APK），iOS/Android 代码改动以静态校验 + 云端编译验证为准（见八）。

## 八、云端双端编译验证

- 验证方式：临时工作流 `.github/workflows/v99-true3d-verify.yml`（仅验证、不发包：无 artifact 上传、无 Release 发布、
  不改标签），免费 GitHub 标准 runner。`workflow_dispatch` 需工作流先在默认分支建档（API 404），故改用仅限本分支的
  push 触发；main 上的 `ios.yml`/`android.yml` 未被触发，`latest-v9` Release 未动。
- Run：**48789595633**（https://github.com/frankieleung-cdudjf/studybot-native/actions/runs/48789595633），
  触发：push 073aefd，结论 **success**。
  - `build-android` ✓ 1m57s：`assembleRelease` 成功，`app-release.apk` 55M，
    SHA-256 `9b92887d52fd265014a0a9ff9c506182d73624735fea23f66b6234f03e005b79`（仅日志记录，未上传、未发包）。
  - `build-ios` ✓ 1m40s：Xcode 16.4（iOS 18.5 SDK）未签名 archive 成功，`StudyBot.app`，
    Bundle ID `com.tifen.review`，版本 9.2.0（仅日志记录，未打包 IPA、未发包）。
- 验证通过后临时工作流文件已从分支删除（另见提交记录）；未发任何 IPA/APK。
