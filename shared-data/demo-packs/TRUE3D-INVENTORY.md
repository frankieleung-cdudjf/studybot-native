# 真 3D 全体系可视化完整清单（TRUE3D-INVENTORY）

> 规划文档（不随包进 App）。范围：真 3D 只做数学、物理、化学、生物四科；
> **地理 16 个模型除外，保留原有 2D 图示/场景画布**（用户 2026-12-11 修正：地理不太需要 3D，没必要大费周章）。
> 本清单四科模型数与地理除外数分开计数。

## 最终标准（2026-12-11 用户发 3 张抖音参照图）

参照图（workspace/user/files/）：
1. `08D105C3-...-photo-5B843095-....jpg` —— 抖音 @物理模型可视化《小球与弧面滑块》（水平动量守恒）：
   深色背景、360° 3D 立体场景、发光轨迹弧线、弧面滑块、实时读数标签（小球初速度 8.0 m/s、
   小球 vₓ、滑块 v）、底部标尺、阶段文案（落回弧口·沿曲面回滑）。
2. `61B154A0-...-photo-98992AAA-....jpg` —— 抖音《三棱锥找外接球球心》：左侧 1–4 步文字步骤、
   线框球体、红色虚线垂线、O（球心）、O₁（底面外心）、M（侧棱中点）、底面三角形，黑色背景。
3. `1F05076C-...-photo-CA09F561-....jpg` —— 抖音 @学长26号呀《假如球里混进去一个三棱锥》：
   线框球 + 内接三棱锥、黄色虚线底面圆、h、R、r、O、O₁ 标注。

标准（以此为准绳）：

## 视角纠正（2026-12-11 用户纠正“上帝视角”，v9.4 Lane D 执行）
- “上帝视角”**不是死板的俯视**，而是 **360° 空间 3D、正常的 3D 视角渲染**：默认 3D 斜视角
  （带透视、有纵深、可看清立体结构），相机支持 360° 自由旋转、缩放、平移，用户能从任意角度
  看全过程；“上帝视角”只理解为“能完整看到全运动过程、不被遮挡”，不是俯视镜头。
- 检查点：每个真 3D 模型默认机位应为斜视角（方位角 30–45°、俯仰角 20–35°），能同时看清立体
  结构与运动全过程；轨道相机（OrbitControls / SceneKit 轨道 / Android 自绘轨道）保留 360°
  旋转+缩放+平移；不要出现“固定俯视相机”或“只能俯视”的实现。
- 落地口径（两端一致）：默认机位方位角 34–37°、俯仰角 25°——iOS `True3DSceneView.defaultCamera`
  （默认 (5.4, 4.9, 7.2)→(0, 0.7, 0)，圆槽 (6.2, 5.9, 8.6)→(0.1, 1.0, 0)）、Android
  `True3DRenderer`（azimuth 0.6 rad、elevation 0.44 rad、distance 11 / 圆槽 12.5）、演示空间
  OrbitControls 同口径；详情页“重置视角”一键恢复默认机位；iOS 轨道相机（allowsCameraControl）
  自带旋转+缩放+平移，Android 双指拖动平移由渲染器 targetOff 实现。
- 碰撞/运动类要像参照 1 那样：完整的 360° 3D 立体观察全运动过程，支持调不同参数出不同轨迹
  （初速度、质量、弧面半径等），实时读数标签跟随运动。
- 坐标系开关：不是无脑一直带坐标系——有时会和虚实线、电场线混淆。每个 3D 场景加一个坐标系开关：
  需要就打开（支持变更坐标、提供不同情况），不需要就关闭。
- 标注开关：球体等模型可选择标注具体数字和点位字母（O、O₁、M、R、r、h 等），也可以一键各自关闭，
  变成纯模型；数字标注与字母标注各自独立开关更方便。
- 步骤文案：像参照 2 那样，几何找球心类模型配 1–4 步文字步骤，与画面同步高亮。
- 画面质感：参照截图的深色背景、发光轨迹、线框球体、实时读数标签作为视觉标杆。

## 微观粒子细节标准（2026-12-11 用户追加第 4 张参照图）

参照图：`32AF10CE-...-photo-BE72DE43-....jpg` —— 微观化学 / 锌铜原电池《不用插电为什么能发电》：
深色背景、双烧杯（Zn 极 + 硫酸锌溶液 ZnSO₄、Cu 极 + 硫酸铜溶液 CuSO₄）、顶部用电器、
导线上的电子沿 Zn→Cu 移动（标注“电子：Zn → Cu”）、盐桥 KNO₃ 里 K⁺（紫球）/NO₃⁻（青球）离子移动、
溶液里 Zn²⁺ / Cu²⁺ 离子球带电荷标注、电极标注“负极 / 阳极 Zn”“正极 / 阴极 Cu”、
文案“电子走导线，离子走盐桥，共同构成回路”。

标准（这才是兼顾了所有细节）：
- 化学变化里要把具体的电子和具体的离子都做出来，移动轨迹可视化：每个微观粒子都要有身份
  （电子 e⁻、Zn²⁺、Cu²⁺、K⁺、NO₃⁻ 等带电荷标注）、有运动轨迹（电子走导线、离子走盐桥/溶液）、
  有标注（电极、溶液、盐桥、用电器）。
- 其他科目按同样的精细水平：物理的力/速度矢量与轨迹、数学的点位字母与数值、
  生物的分子/离子/染色体，每一个元素都要有身份、有轨迹、有标注。
- 本标准先做到演示空间的渲染里给她把关，她点头之前不许往 App 里塞（同上流程）。

## 流程：演示先行，App 暂缓入库（用户 2026-12-11 定）

- 先按上面最终标准在演示空间（zhen-3dmo-xing-xiao-guo-yan-shi）里生成一批渲染给她把关，
  **她点头之前不许往 App 里塞**。
- App 端本轮只做清单与分批计划（即本文件），演示通过后再按同一标准批量落地。
- Batch 1 的 13 个模型与两端实现代码已写好，暂存在分支 `v93-true3d`（commit `415ef95`），
  已从 v9.3 主线撤回（revert commit `d05857b`），未进本次 IPA/APK；待她点头后，按最终标准
  补开关（坐标系开关、数字/字母标注独立开关、步骤同步高亮）再合入。

## 覆盖范围（超级广，到算力极限，截图只是举例）

- 化学：所有需要掌握的各种反应、工业反应（合成氨、硫酸、氯碱等全套）。
- 生物：各类模型——DNA、基因遗传、遗传因子、稳态环境、细胞内 mRNA 与 tRNA 如何编译遗传信息
  （转录翻译全过程）等。
- 数学：各种问题（立体几何球类、函数、解析几何等）。
- 原则：覆盖面超级广，一直到算力极限；各种考点、考生能遇到的情形全部覆盖。
- 下面“待新增 51 个”只是第一批清单，覆盖到算力极限之前清单持续扩充。

## 计数总账

- 既有模型：**172** 个（四科 156 + 地理 16）
- Batch 1 新增：**13** 个（物理 2、数学 4、化学 6、生物 1，全部四科）
- Batch 2（v9.4 Lane D，P0 返工 + phys-efield 迁移）：**10** 个——9 个 P0 返工
  （串联/并联/欧姆定律/电磁感应/洛伦兹力/通电导线磁场/凹透镜/折射定律/自由落体）
  与 1 个"通过"项迁移（点电荷电场）。10 个均为替换既有 2D 条目（同 id，旧 2D 条目
  已从 demo-physics.json 删除），模型总数不变。
- 待迁移（既有四科 2D → 真 3D）：**146** 个（156 − Batch 2 已迁 10）
- 待新增（未来批次）：**40** 个（51 − 去重合并 11，见下"去重/合并方案"）
- **真 3D 目标总量：209 个**（156 待迁移 + 13 Batch 1 + 40 净新增；原 220 口径含
  11 个与既有模型重叠的待新增项，去重后不再单独立项）
- **真 3D 已完成：23/209**（Batch 1 的 13 + Batch 2 的 10）；剩余 **186** 个
  （146 待迁移 + 40 净新增），见本文件待迁移表与报告 V94-LANE-D-REPORT.md。
- 地理除外：**16** 个，保留 2D，不计入真 3D 目标
- 模型总数：**185** 个（172 既有 + 13 Batch 1；Batch 2 是替换，不新增总数）

## v9.5 Lane 2 计数修正（2026-12-11）

- **目标总量由 209 修正为 185**：净新增由 40 修正为 **16**（物理 3、数学 0、化学 11、
  生物 2）。数化生逐项复核发现旧 40 口径把大量待新增项重复计数——物理 11、数学 12、
  化学 3、生物 8 个待新增项经逐项对照均已并入既有模型（见 MATH/CHEMISTRY/BIOLOGY-
  REFERENCE-REVIEW.md 的去重/合并方案），不再单独立项。既有 2D 待迁移 156 与
  Batch 1 的 13 不变：156 + 13 + 16 = **185**。
- **真 3D 已完成：89/185**（Batch 1 的 13 + Batch 2 的 10 + Batch 3 的 35 +
  Batch 4 的 31）。Batch 3：物理 35（P1 返工 21 + 需补参照迁移 11 + 新立项 3，
  其中电磁感应追加楞次定律第 5 步计入 Batch 2）；Batch 4：数学立体几何 15 + 化学
  共价分子 16。物理 47/47 全部完成。
- 剩余 **96** 个（89 + 96 = 185）：数学坐标类 50 + 化学 17（离子化合物晶格 7 +
  反应装置 10）+ 生物 16 + 净新增化学 11 + 净新增生物 2。
- 模型总数：**187** 个（Batch 3 新立项 3 个：单摆/双缝干涉/碰撞系列；数学
  `math-func-cos-type` 与 `math-func-comp-cos` 重复，已删 1 个；其余均为替换既有
  2D 条目，同 id，旧条目已从 demo-physics.json / demo-math.json / demo-chem.json
  删除）。demo-physics.json 已清空（0 条，32 条旧 2D 全部由 Batch 3 替换）；
  demo-math.json 65→49；demo-chem.json 33→17；demo-bio.json 16、demo-geo.json 16 未动。
- 详见报告 V95-LANE2-REPORT.md。

## v9.6 Lane 2 完成（2026-12-11）：真 3D 89 → 185 / 185，全部完成

- **Batch 5 化学 28**（`demo-true3d-batch5.json`）：离子晶格返工 7（NaCl/KCl/CaO/MgO/
  Fe₂O₃/CaCO₃/石墨，全部由“单个分子”改画晶格，新场景 `lattice3d`）+ 反应装置 10
  （新场景 `beaker3d`/`electro3d`：锌/铁置换、碳酸钙与盐酸、氢气燃烧、铝/镁与盐酸、
  中和滴定、光合/呼吸、电解水）+ 净新增 11（晶体结构 CsCl/金刚石对比、盐类水解、
  酯化反应、苯的硝化、电化学腐蚀、工业制硝酸、海水提溴/提镁、原电池系列扩展、
  活化能曲线、分子间氢键、蛋白质结构）。其中 `chem-benzene-nitration` 新 id
  （`chem-benzene` 已是 Batch 4 苯分子，避免重复 id）。
- **Batch 6 数学 50**（`demo-true3d-batch6.json`）：49 个坐标类迁移（新场景
  `curve3d`：函数 19 用表达式求值器采样、圆锥曲线 14 参数化、向量 7 箭头、
  统计/数列 9 柱体与曲线）+ 新增 1 个圆锥截面（`math-conic-section`，待新增 #15
  并入圆锥曲线路线，补足数学 50 个）。数据修正 2 处：`math-func-odd` 的 expr 去掉
  无用 c（`a*x^3+b*x`，奇函数须过原点）；`math-vector-add` 的 point 乱码已修。
- **Batch 7 生物 18**（`demo-true3d-batch7.json`）：16 个迁移（新场景 `bio3d`：
  DNA 双螺旋首项，余 15 个按复核清单逐项重参数化）+ 净新增 2（DNA 复制、
  植物向光性）。染色体数目口径统一：2n=46，复制后 92 条染色单体，减数分裂后 n=23。
- **剩余 0 个**：demo-math/demo-physics/demo-chem/demo-bio.json 全部清空（0 条）；
  真 3D 模型 185 个 id 唯一；App 模型总数 201（185 真 3D + 16 地理 2D）。
- **捆绑包同步修复**：此前 ios/StudyBot/Resources/demo-packs/ 与
  android/app/src/main/assets/demo-packs/ 是旧数据——Batch 3/4 的 JSON 从未同步进去，
  demo-math.json 仍含 65 条旧 2D（含已迁移的 15 个立体几何）、demo-physics.json 仍含
  32 条旧 2D、batch2 漏了楞次定律第 5 步。本轮把 shared-data/demo-packs/ 全部 12 个
  JSON 同步进两端捆绑包（含 batch3–7），并注册 batch5/6/7（Stores.swift、
  Repository.kt）。Xcode 工程对 demo-packs 是文件夹引用，新增文件自动进包。
- **Android 读数双实现统一**：`True3DReadout` composable（旧版，只覆盖 Batch 1/2 的
  9 个场景）与 DemoScreen 调用的 `true3DReadouts()`（全场景）此前并存，详情页会
  渲染两份读数，且新场景在旧版里掉回参数回显。本轮旧版改为直接调用
  `true3DReadouts()`，单份口径（删除旧版 when 约 536 行）。
- 详见报告 V96-LANE2-REPORT.md。

## 演示空间样板对照（zhen-3dmo-xing-xiao-guo-yan-shi）

演示空间已产出，可玩样板 **6 组场景 / 7 个模型**（Three.js，本地 three.min.js）：
原电池（开关通断/电子流/电流表指针/极板变薄变厚）、带电粒子 in 磁场、分子结构（甲烷/水）、
抛体运动、正方体截面、二元函数曲面。标准：深色舞台 #101c24、轨道旋转+缩放、标注钉在零件上、
滑杆即时驱动、实时读数 4 格 + 现象 + 方程式、主光+环境光+青色轮廓光、ACES 色调映射。

**对照差异（重要）：**演示空间文案称“11 个可玩模型”，并列出 4 个新增 tab——
外接/内切球、小球+光滑圆槽、有丝分裂、工业化学反应——但这 4 个 tab **只有标题，没有面板、
没有场景组、没有读数更新器、没有相机视角**，点击会抛错（`getElementById('panel-sphere')` 为 null）。
即演示空间对本轮新增的 4 类样板只有标题，没有可玩实现。本线 Batch 1 按原电池互动标准 + 
演示空间文案描述自行设计了这 4 类，未照抄不存在的样板。演示空间本身是另一条线在做，
本线未改演示空间。另：演示空间**无地理类 3D 样板**，范围修正后无需从演示空间去掉任何内容。

## Batch 1 已实现但暂缓入库（13 个，engine="scenekit"，分支 v93-true3d，待她点头）

| 模型 id | 学科 | 场景 | 控件 | 动态过程 | 实时读数 |
|---|---|---|---|---|---|
| `phys-field-composite-3d` | 物理 | field3d | 8 个（6 参数 + 播放/进程） | ① 输入入射点坐标（x₀，y₀）与入… | 质子：r = mv/qB，T = 2πm/qB；… |
| `math-sphere-cuboid-3d` | 数学 | sphere3d | 5 个（3 参数 + 播放/进程） | ① 拖长、宽、高滑杆，看外接球半径与… | 参数回显… |
| `math-sphere-tetra-3d` | 数学 | sphere3d | 4 个（2 参数 + 播放/进程） | ① 拉棱长 a，看 R、r 与球心高… | 参数回显… |
| `math-sphere-cylinder-cone-3d` | 数学 | sphere3d | 5 个（3 参数 + 播放/进程） | ① 在圆柱与圆锥之间切换，看球心位置… | 参数回显… |
| `math-sphere-frustum-3d` | 数学 | sphere3d | 6 个（4 参数 + 播放/进程） | ① 在圆台与正四棱台之间切换，同一套… | 参数回显… |
| `chem-rxn-haber-3d` | 化学 | reaction3d | 5 个（3 参数 + 播放/进程） | ① 看合成塔装置：原料气从塔底进，铁… | 参数回显… |
| `chem-rxn-sulfuric-3d` | 化学 | reaction3d | 5 个（3 参数 + 播放/进程） | ① 看流程：沸腾炉制 SO₂ → 接… | 参数回显… |
| `chem-rxn-chloralkali-3d` | 化学 | reaction3d | 5 个（3 参数 + 播放/进程） | ① 看电解槽：阳极室与阴极室被离子交… | 参数回显… |
| `chem-rxn-iron-3d` | 化学 | reaction3d | 5 个（3 参数 + 播放/进程） | ① 看高炉结构：炉料从炉顶加，热空气… | 参数回显… |
| `chem-rxn-ammonia-3d` | 化学 | reaction3d | 5 个（3 参数 + 播放/进程） | ① 看装置：固体混合物装大试管，试管… | 参数回显… |
| `chem-rxn-ethylene-3d` | 化学 | reaction3d | 5 个（3 参数 + 播放/进程） | ① 看装置：温度计水银球浸入液面下，… | 参数回显… |
| `bio-mitosis-3d` | 生物 | mitosis3d | 4 个（2 参数 + 播放/进程） | ① 拖时期滑杆，逐期看染色体数目、形… | 染色体 46 条（复制后 92 条染色单体）；后… |
| `phys-groove-momentum-3d` | 物理 | groove3d | 9 个（5 参数 + 播放/进程 + 初速度预设 + 7 阶段跳转） | ① 选初速度预设 4.0/8.0 m/s，看共速与是否离口… | 时间线由弧面约束动力学数值积分（RK4）算出；v₀=4.0→共速 1.00 m/s，v₀=8.0→飞出共速 2.00 m/s（m:M=1:3，R=1 m，见 groove-verify.py） |

### Batch 1 分科明细

- 物理 2 个：`phys-field-composite-3d`, `phys-groove-momentum-3d`
- 数学 4 个：`math-sphere-cuboid-3d`, `math-sphere-tetra-3d`, `math-sphere-cylinder-cone-3d`, `math-sphere-frustum-3d`
- 化学 6 个：`chem-rxn-haber-3d`, `chem-rxn-sulfuric-3d`, `chem-rxn-chloralkali-3d`, `chem-rxn-iron-3d`, `chem-rxn-ammonia-3d`, `chem-rxn-ethylene-3d`
- 生物 1 个：`bio-mitosis-3d`

## Batch 2 已实现（v9.4 Lane D，10 个，全部物理，替换既有 2D 条目）

> P0 返工清单（复核报告 PHYSICS-REFERENCE-REVIEW.md §5.1）前 10 项全做，圆槽由
> v94-groove 重做已合入（Batch 1 部分）。参照：人教版必修三/选必一/选必二标准实验图
> + 复核报告 §5.1 逐项返工要点；读数公式逐项独立验算（见 V94-LANE-D-REPORT.md §3）。
> 新场景：circuit3d（串联/并联/欧姆定律）、magnet3d（通电导线磁场/洛伦兹力/电磁感应）、
> lens3d（凹透镜/折射定律）、drop3d（自由落体）、efield3d（点电荷电场）。
> 全部 10 个带通用开关（坐标系/字母/数值/纯模型）与默认 3D 斜视角（方位角 34–37°、
> 俯仰角 25°）。数据文件 demo-true3d-batch2.json（三份同步）。

| 模型 id | 场景 | 返工要点（复核报告） | 读数 |
|---|---|---|---|
| `phys-series` | circuit3d/series | 两个串联电阻 + 两电压表，电流处处相等、电压按电阻分配 | I=0.40A，U₁=2.0V，U₂=4.0V（U=6V，R₁=5Ω，R₂=10Ω） |
| `phys-parallel` | circuit3d/parallel | 两条支路 + 支路电流表，电压相等、电流反比分配 | I=1.80A，I₁=1.20A，I₂=0.60A |
| `phys-ohm` | circuit3d/ohm | 电源/电流表/电压表/滑动变阻器/定值电阻全套 | I=0.40A，U_R=4.0V（R=10Ω，Rh=5Ω） |
| `phys-em-induction` | magnet3d/em-induction | 条形磁铁进出线圈 + 灵敏电流计，磁通变化与感应电流方向联动 | E=nΔΦ/Δt，插入/拔出指针反向 |
| `phys-lorentz` | magnet3d/lorentz | B 场 × 标识 + 带电粒子圆周轨迹 + 洛伦兹力指向圆心 | r=0.42cm（示意比例），T=131ns（默认 B=0.5T；109ns 是 field3d 的 B=0.6T 口径，v9.14 订正） |
| `phys-bfield` | magnet3d/bfield | 同心圆磁感线 + 右手螺旋方向标识 | r=5cm 处 B=20.0μT |
| `phys-lens-concave` | lens3d/concave | 凹透镜（边缘厚、中间薄），像恒为正立缩小虚像 | \|v\|=6.67cm，m=0.33 |
| `phys-refraction` | lens3d/refraction | 两种介质分界面 + 入射/折射光线 + 法线，折射角随 n 变化 | θ₂=19.47°，C=41.81° |
| `phys-freefall` | drop3d | 竖直下落 + 高度标尺 + g 标注 | t=2.02s，落地 v=19.8m/s |
| `phys-efield` | efield3d | 复核唯一"通过"项：+Q 径向电场线原样迁移，加 E 矢量与试探电荷 | r=0.5m 处 E=72kV/m |

## 待新增去重/合并方案（v9.4 Lane D，复核报告 §2.3 的 12 个重叠项）

> 决定：11 个合并进既有模型返工、不单独立项；1 个（N13 碰撞系列）与圆槽同属动量章、
> 按圆槽标准单独立项；2 个全新（N3 单摆、N10 双缝干涉）单独立项。
> 待新增由 51 个减为净新增 40 个（物理 3、数学 12、化学 14、生物 11）。

| 序号 | 待新增 | 决定 |
|---|---|---|
| N1 | 圆周运动与向心力（转盘/圆锥摆） | 合并进 `phys-centripetal` 返工（P1 #16），不单独立项 |
| N2 | 弹簧振子简谐振动 | 合并进 `phys-harmonic` 返工（P1 #24），不单独立项 |
| N3 | 单摆周期 | 全新，单独立项（待补参照） |
| N4 | 波的干涉与衍射（双波源） | 合并进 `phys-interference` 返工（P1 #25，机械波干涉；光学双缝另立 N10） |
| N5 | 电场线与等势面 | 合并进 `phys-efield-lines` 返工（P1 #15）；等势面已随 `phys-efield` 迁移 |
| N6 | 电容器充放电 | 合并进 `phys-capacitor` 返工（P1 #11），不单独立项 |
| N7 | 楞次定律 | 合并进 `phys-em-induction`（Batch 2 已做：插入/拔出方向即楞次定律；后续在该模型内加楞次定律专项步骤） |
| N8 | 交流发电机 | 合并进 `phys-ac` 返工（P1 #13），不单独立项 |
| N9 | 光的折射与全反射 | 合并进 `phys-refraction`（Batch 2 已做）+ `phys-total-reflection` 返工（P1 #20） |
| N10 | 双缝干涉 | 全新，单独立项（待补参照；与 N4 的机械波干涉分开） |
| N11 | 原子核衰变链 | 合并进 `phys-decay` 返工（P1 #29），不单独立项 |
| N12 | 天体运动与开普勒轨道 | 合并进 `phys-kepler` + `phys-satellite` 返工（P1 #17/#18），不单独立项 |
| N13 | 弹性碰撞与非弹性碰撞系列 | 与圆槽同属动量章，按圆槽标准单独立项（待补碰撞参照） |
| N14 | 气体三过程 p-V 图 3D | 合并进 `phys-pv` + `phys-ideal-gas` 返工（需补参照项），不单独立项 |

## 待迁移：既有四科 156 个模型（2D Canvas → 真 3D，分批做）

按演示空间的四类通用场景组件归类：实验器材类 / 场与运动类 / 分子与结构类 / 数学图形类。
下表逐项列出全部 156 个，状态均为“待做”。

分科：数学 65、物理 42、化学 33、生物 16。

| 序号 | 模型 id | 模型名 | 学科 | 场景（2D） | 状态 |
|---|---|---|---|---|---|
| 1 | `bio-blood-type` | 血型遗传 | 生物 | dna | 待做 |
| 2 | `bio-cell-structure` | 细胞结构 | 生物 | cell | 待做 |
| 3 | `bio-dna` | DNA 双螺旋结构 | 生物 | dna | 待做 |
| 4 | `bio-ecosystem` | 生态系统的组成 | 生物 | ecosystem | 待做 |
| 5 | `bio-energy-flow` | 生态系统能量流动 | 生物 | ecosystem | 待做 |
| 6 | `bio-evolution` | 生物进化 | 生物 | dna | 待做 |
| 7 | `bio-gene-expression` | 基因的表达 | 生物 | dna | 待做 |
| 8 | `bio-genetic-code` | 遗传密码与性状 | 生物 | dna | 待做 |
| 9 | `bio-hormone` | 血糖调节 | 生物 | cell | 待做 |
| 10 | `bio-immunity` | 人体免疫过程 | 生物 | cell | 待做 |
| 11 | `bio-meiosis` | 减数分裂 | 生物 | cell | 待做 |
| 12 | `bio-mendel` | 孟德尔分离定律 | 生物 | dna | 待做 |
| 13 | `bio-nerve` | 神经冲动传导 | 生物 | cell | 待做 |
| 14 | `bio-photosynthesis` | 光合作用过程 | 生物 | cell | 待做 |
| 15 | `bio-population` | 种群增长曲线 | 生物 | ecosystem | 待做 |
| 16 | `bio-respiration` | 有氧呼吸过程 | 生物 | cell | 待做 |
| 17 | `chem-al-hcl` | 铝与盐酸反应 | 化学 | beaker | 待做 |
| 18 | `chem-benzene` | 苯分子 C₆H₆ | 化学 | molecule | 待做 |
| 19 | `chem-c2h2` | 乙炔分子 C₂H₂ | 化学 | molecule | 待做 |
| 20 | `chem-c2h4` | 乙烯分子 C₂H₄ | 化学 | molecule | 待做 |
| 21 | `chem-c2h6` | 乙烷分子 C₂H₆ | 化学 | molecule | 待做 |
| 22 | `chem-caco3` | 碳酸钙 CaCO₃ | 化学 | molecule | 待做 |
| 23 | `chem-caco3-hcl` | 碳酸钙与盐酸反应 | 化学 | beaker | 待做 |
| 24 | `chem-cao` | 氧化钙 CaO | 化学 | molecule | 待做 |
| 25 | `chem-ch4` | 甲烷分子 CH₄ | 化学 | molecule | 待做 |
| 26 | `chem-co` | 一氧化碳分子 CO | 化学 | molecule | 待做 |
| 27 | `chem-co2` | 二氧化碳分子 CO₂ | 化学 | molecule | 待做 |
| 28 | `chem-electrolysis-water` | 电解水 | 化学 | electrolysis | 待做 |
| 29 | `chem-fe-cuso4` | 铁与硫酸铜溶液反应 | 化学 | beaker | 待做 |
| 30 | `chem-fe2o3` | 氧化铁 Fe₂O₃ | 化学 | molecule | 待做 |
| 31 | `chem-graphite` | 石墨层状结构 | 化学 | molecule | 待做 |
| 32 | `chem-h2-burn` | 氢气燃烧 | 化学 | flame | 待做 |
| 33 | `chem-h2o` | 水分子 H₂O | 化学 | molecule | 待做 |
| 34 | `chem-h2o2` | 过氧化氢分子 H₂O₂ | 化学 | molecule | 待做 |
| 35 | `chem-h2s` | 硫化氢分子 H₂S | 化学 | molecule | 待做 |
| 36 | `chem-hcl` | 氯化氢分子 HCl | 化学 | molecule | 待做 |
| 37 | `chem-kcl` | 氯化钾 KCl | 化学 | molecule | 待做 |
| 38 | `chem-mg-hcl` | 镁与盐酸反应 | 化学 | beaker | 待做 |
| 39 | `chem-mgo` | 氧化镁 MgO | 化学 | molecule | 待做 |
| 40 | `chem-n2` | 氮气分子 N₂ | 化学 | molecule | 待做 |
| 41 | `chem-nacl` | 氯化钠 NaCl | 化学 | molecule | 待做 |
| 42 | `chem-neutralization` | 盐酸与氢氧化钠中和反应 | 化学 | beaker | 待做 |
| 43 | `chem-nh3` | 氨分子 NH₃ | 化学 | molecule | 待做 |
| 44 | `chem-o2` | 氧气分子 O₂ | 化学 | molecule | 待做 |
| 45 | `chem-pcl3` | 三氯化磷分子 PCl₃ | 化学 | molecule | 待做 |
| 46 | `chem-photosynthesis` | 光合作用 | 化学 | flask | 待做 |
| 47 | `chem-respiration` | 有氧呼吸 | 化学 | flask | 待做 |
| 48 | `chem-so2` | 二氧化硫分子 SO₂ | 化学 | molecule | 待做 |
| 49 | `chem-zn-cuso4` | 锌与硫酸铜溶液反应 | 化学 | beaker | 待做 |
| 50 | `math-chart-arith-sum` | 等差数列前 n 项和 | 数学 | coordinate | 待做 |
| 51 | `math-chart-binomial` | 二项分布 | 数学 | coordinate | 待做 |
| 52 | `math-chart-freq` | 频率分布直方图 | 数学 | coordinate | 待做 |
| 53 | `math-chart-freq-line` | 频率分布折线图 | 数学 | coordinate | 待做 |
| 54 | `math-chart-median` | 中位数与众数 | 数学 | coordinate | 待做 |
| 55 | `math-chart-normal` | 正态分布 | 数学 | coordinate | 待做 |
| 56 | `math-chart-regression` | 回归直线 | 数学 | coordinate | 待做 |
| 57 | `math-chart-scatter` | 散点图与相关关系 | 数学 | coordinate | 待做 |
| 58 | `math-chart-sum-geo` | 等比数列前 n 项和 | 数学 | coordinate | 待做 |
| 59 | `math-conic-chord` | 圆的弦长 | 数学 | coordinate | 待做 |
| 60 | `math-conic-circle-std` | 圆的标准方程 | 数学 | coordinate | 待做 |
| 61 | `math-conic-ellipse` | 椭圆标准方程 | 数学 | coordinate | 待做 |
| 62 | `math-conic-ellipse-focus` | 椭圆焦点与焦距 | 数学 | coordinate | 待做 |
| 63 | `math-conic-hyperbola` | 双曲线标准方程 | 数学 | coordinate | 待做 |
| 64 | `math-conic-hyperbola-asym` | 双曲线渐近线 | 数学 | coordinate | 待做 |
| 65 | `math-conic-line-circle` | 直线与圆的位置关系 | 数学 | coordinate | 待做 |
| 66 | `math-conic-line-ellipse` | 直线与椭圆位置关系 | 数学 | coordinate | 待做 |
| 67 | `math-conic-parabola-down` | 抛物线（开口向下） | 数学 | coordinate | 待做 |
| 68 | `math-conic-parabola-focus` | 抛物线焦点与准线 | 数学 | coordinate | 待做 |
| 69 | `math-conic-parabola-left` | 抛物线（开口向左） | 数学 | coordinate | 待做 |
| 70 | `math-conic-parabola-right` | 抛物线（开口向右） | 数学 | coordinate | 待做 |
| 71 | `math-conic-parabola-up` | 抛物线（开口向上） | 数学 | coordinate | 待做 |
| 72 | `math-conic-tangent` | 圆的切线 | 数学 | coordinate | 待做 |
| 73 | `math-func-abs` | 绝对值函数 | 数学 | coordinate | 待做 |
| 74 | `math-func-comp-cos` | 余弦型函数 | 数学 | coordinate | 待做 |
| 75 | `math-func-cos` | 余弦函数 | 数学 | coordinate | 待做 |
| 76 | `math-func-cos-type` | 余弦型函数 | 数学 | coordinate | 待做 |
| 77 | `math-func-cubic` | 三次函数 | 数学 | coordinate | 待做 |
| 78 | `math-func-exp` | 指数函数 | 数学 | coordinate | 待做 |
| 79 | `math-func-exp-decay` | 指数衰减函数 | 数学 | coordinate | 待做 |
| 80 | `math-func-exp-linear` | 指数与一次复合 | 数学 | coordinate | 待做 |
| 81 | `math-func-frac-linear` | 分式函数 | 数学 | coordinate | 待做 |
| 82 | `math-func-hook` | 对勾函数 | 数学 | coordinate | 待做 |
| 83 | `math-func-log-shift` | 对数函数平移 | 数学 | coordinate | 待做 |
| 84 | `math-func-odd` | 奇函数 | 数学 | coordinate | 待做 |
| 85 | `math-func-poly-quad` | 一般二次函数 | 数学 | coordinate | 待做 |
| 86 | `math-func-power` | 幂函数 | 数学 | coordinate | 待做 |
| 87 | `math-func-quadratic` | 二次函数顶点式 | 数学 | coordinate | 待做 |
| 88 | `math-func-quartic` | 四次函数 | 数学 | coordinate | 待做 |
| 89 | `math-func-reciprocal` | 反比例函数 | 数学 | coordinate | 待做 |
| 90 | `math-func-sincos-sum` | 正弦余弦叠加 | 数学 | coordinate | 待做 |
| 91 | `math-func-sqrt-shift` | 平方根函数平移 | 数学 | coordinate | 待做 |
| 92 | `math-func-tan-shift` | 正切函数平移 | 数学 | coordinate | 待做 |
| 93 | `math-solid-cone` | 圆锥 | 数学 | solid3d | 待做 |
| 94 | `math-solid-cone-unfold` | 圆锥侧面展开图 | 数学 | solid3d | 待做 |
| 95 | `math-solid-cube-section` | 正方体截面 | 数学 | solid3d | 待做 |
| 96 | `math-solid-cuboid` | 长方体 | 数学 | solid3d | 待做 |
| 97 | `math-solid-cylinder` | 圆柱 | 数学 | solid3d | 待做 |
| 98 | `math-solid-cylinder-unfold` | 圆柱侧面展开图 | 数学 | solid3d | 待做 |
| 99 | `math-solid-frustum` | 圆台 | 数学 | solid3d | 待做 |
| 100 | `math-solid-octa` | 正八面体 | 数学 | solid3d | 待做 |
| 101 | `math-solid-prism-hex` | 正六棱柱 | 数学 | solid3d | 待做 |
| 102 | `math-solid-prism-tri` | 正三棱柱 | 数学 | solid3d | 待做 |
| 103 | `math-solid-pyramid-quad` | 正四棱锥 | 数学 | solid3d | 待做 |
| 104 | `math-solid-pyramid-tri` | 正三棱锥 | 数学 | solid3d | 待做 |
| 105 | `math-solid-sphere` | 球 | 数学 | solid3d | 待做 |
| 106 | `math-solid-sphere-section` | 球的截面 | 数学 | solid3d | 待做 |
| 107 | `math-solid-tetra` | 正四面体 | 数学 | solid3d | 待做 |
| 108 | `math-vector-add` | 向量加法平行四边形法则 | 数学 | coordinate | 待做 |
| 109 | `math-vector-angle` | 向量夹角 | 数学 | coordinate | 待做 |
| 110 | `math-vector-collinear` | 向量共线定理 | 数学 | coordinate | 待做 |
| 111 | `math-vector-coord` | 平面向量的坐标运算 | 数学 | coordinate | 待做 |
| 112 | `math-vector-decomp` | 平面向量基本定理与分解 | 数学 | coordinate | 待做 |
| 113 | `math-vector-dot` | 向量数量积 | 数学 | coordinate | 待做 |
| 114 | `math-vector-proj` | 向量的投影 | 数学 | coordinate | 待做 |
| 115 | `phys-ac` | 交流电 | 物理 | circuit | 待做 |
| 116 | `phys-adiabatic` | 绝热过程 | 物理 | piston | 待做 |
| 117 | `phys-bfield` | 通电导线磁场 | 物理 | field | 已做（Batch 2，v9.4 Lane D） |
| 118 | `phys-buoyancy` | 浮力 | 物理 | beaker | 待做 |
| 119 | `phys-capacitor` | 平行板电容器 | 物理 | circuit | 待做 |
| 120 | `phys-carnot` | 卡诺循环 | 物理 | piston | 待做 |
| 121 | `phys-centripetal` | 向心力 | 物理 | orbit | 待做 |
| 122 | `phys-current` | 电流 | 物理 | circuit | 待做 |
| 123 | `phys-decay` | 放射性衰变 | 物理 | coordinate | 待做 |
| 124 | `phys-doppler` | 多普勒效应 | 物理 | wave | 待做 |
| 125 | `phys-efield` | 点电荷电场 | 物理 | field | 已做（Batch 2，v9.4 Lane D） |
| 126 | `phys-efield-lines` | 电场线 | 物理 | field | 待做 |
| 127 | `phys-em-induction` | 电磁感应 | 物理 | field | 已做（Batch 2，v9.4 Lane D） |
| 128 | `phys-freefall` | 自由落体运动 | 物理 | track | 已做（Batch 2，v9.4 Lane D） |
| 129 | `phys-friction` | 摩擦力 | 物理 | track | 待做 |
| 130 | `phys-harmonic` | 简谐运动 | 物理 | wave | 待做 |
| 131 | `phys-hooke` | 胡克定律 | 物理 | track | 待做 |
| 132 | `phys-ideal-gas` | 理想气体状态方程 | 物理 | piston | 待做 |
| 133 | `phys-interference` | 波的干涉 | 物理 | wave | 待做 |
| 134 | `phys-kepler` | 开普勒定律 | 物理 | orbit | 待做 |
| 135 | `phys-lens` | 凸透镜成像 | 物理 | lens | 待做 |
| 136 | `phys-lens-concave` | 凹透镜成像 | 物理 | lens | 已做（Batch 2，v9.4 Lane D） |
| 137 | `phys-lorentz` | 洛伦兹力 | 物理 | field | 已做（Batch 2，v9.4 Lane D） |
| 138 | `phys-mech-energy` | 机械能守恒 | 物理 | track | 待做 |
| 139 | `phys-momentum-theorem` | 动量定理 | 物理 | track | 待做 |
| 140 | `phys-newton2` | 牛顿第二定律 | 物理 | track | 待做 |
| 141 | `phys-ohm` | 欧姆定律 | 物理 | circuit | 已做（Batch 2，v9.4 Lane D） |
| 142 | `phys-parallel` | 并联电路 | 物理 | circuit | 已做（Batch 2，v9.4 Lane D） |
| 143 | `phys-photoelectric` | 光电效应 | 物理 | lens | 待做 |
| 144 | `phys-power` | 电功率 | 物理 | circuit | 待做 |
| 145 | `phys-pressure` | 压强 | 物理 | beaker | 待做 |
| 146 | `phys-pv` | 等温变化 | 物理 | piston | 待做 |
| 147 | `phys-reflection` | 平面镜反射 | 物理 | lens | 待做 |
| 148 | `phys-refraction` | 折射定律 | 物理 | lens | 已做（Batch 2，v9.4 Lane D） |
| 149 | `phys-satellite` | 卫星运动 | 物理 | orbit | 待做 |
| 150 | `phys-series` | 串联电路 | 物理 | circuit | 已做（Batch 2，v9.4 Lane D） |
| 151 | `phys-sound` | 声波 | 物理 | wave | 待做 |
| 152 | `phys-standing-wave` | 驻波 | 物理 | wave | 待做 |
| 153 | `phys-thermo1` | 热力学第一定律 | 物理 | piston | 待做 |
| 154 | `phys-total-reflection` | 全反射 | 物理 | lens | 待做 |
| 155 | `phys-transformer` | 变压器 | 物理 | circuit | 待做 |
| 156 | `phys-uniformly-acc` | 匀变速直线运动 | 物理 | track | 待做 |

## 待新增：未来批次 51 个模型

| 序号 | 学科 | 章节锚点 | 模型名 | 场景类型 | 状态 |
|---|---|---|---|---|---|
| 1 | 物理 | 必修二 · 圆周运动 | 圆周运动与向心力（转盘 / 圆锥摆） | field3d | 待做 |
| 2 | 物理 | 选必一 · 机械振动 | 弹簧振子简谐振动（位移—时间同步） | field3d | 待做 |
| 3 | 物理 | 选必一 · 机械振动 | 单摆周期（摆长 / 摆角可调） | field3d | 待做 |
| 4 | 物理 | 选必一 · 机械波 | 波的干涉与衍射（双波源） | field3d | 待做 |
| 5 | 物理 | 第九章 · 静电场 | 电场线与等势面（点电荷 / 平行板） | field3d | 待做 |
| 6 | 物理 | 第九章 · 静电场 | 电容器充放电（极板电荷 / 电压读数） | field3d | 待做 |
| 7 | 物理 | 选必二 · 电磁感应 | 楞次定律（磁通变化 / 感应电流方向） | field3d | 待做 |
| 8 | 物理 | 选必二 · 交变电流 | 交流发电机（线圈旋转 / 正弦电动势） | field3d | 待做 |
| 9 | 物理 | 选必三 · 光 | 光的折射与全反射（临界角） | field3d | 待做 |
| 10 | 物理 | 选必三 · 光 | 双缝干涉（条纹间距可调） | field3d | 待做 |
| 11 | 物理 | 选必三 · 原子核 | 原子核衰变链（半衰期） | diagram3d | 待做 |
| 12 | 物理 | 必修二 · 万有引力 | 天体运动与开普勒轨道 | field3d | 待做 |
| 13 | 物理 | 必修二 · 动量守恒定律 | 弹性碰撞与非弹性碰撞系列 | groove3d | 待做 |
| 14 | 物理 | 选必三 · 热学 | 气体等温 / 等容 / 等压变化 p-V 图 3D | field3d | 待做 |
| 15 | 数学 | 必修二 · 立体几何初步 | 圆锥曲线（椭圆 / 双曲线 / 抛物线 3D 截面） | sphere3d | 待做 |
| 16 | 数学 | 选必一 · 空间向量 | 空间向量与法向量（平面方程可视化） | sphere3d | 待做 |
| 17 | 数学 | 必修二 · 立体几何初步 | 二面角（平面角可调） | sphere3d | 待做 |
| 18 | 数学 | 必修二 · 立体几何初步 | 球的截面（大圆 / 小圆） | sphere3d | 待做 |
| 19 | 数学 | 必修二 · 立体几何初步 | 棱柱 / 棱锥体积割补 | sphere3d | 待做 |
| 20 | 数学 | 必修一 · 三角函数 | 三角函数图像 3D（正弦 / 余弦 / 正切） | field3d | 待做 |
| 21 | 数学 | 选必二 · 导数 | 导数与切线（切点滑动） | field3d | 待做 |
| 22 | 数学 | 选必三 · 概率 | 正态分布曲面（μ / σ 可调） | field3d | 待做 |
| 23 | 数学 | 选必二 · 复数 | 复数平面（模 / 辐角） | field3d | 待做 |
| 24 | 数学 | 必修二 · 立体几何初步 | 直线与平面位置关系（平行 / 垂直 / 相交） | sphere3d | 待做 |
| 25 | 数学 | 必修二 · 立体几何初步 | 多面体与欧拉公式（V − E + F = 2） | sphere3d | 待做 |
| 26 | 数学 | 必修二 · 立体几何初步 | 旋转体形成（圆柱 / 圆锥 / 圆台） | sphere3d | 待做 |
| 27 | 化学 | 选必一 · 电化学基础 | 电解池系列（电解 CuSO₄ / 电解水） | reaction3d | 待做 |
| 28 | 化学 | 选必一 · 电化学基础 | 酸碱中和滴定 3D（滴定曲线 / 指示剂变色） | reaction3d | 待做 |
| 29 | 化学 | 选必二 · 水溶液中的离子平衡 | 盐类水解（溶液酸碱性） | reaction3d | 待做 |
| 30 | 化学 | 选必一 · 化学反应速率 | 化学反应速率与活化能（能量曲线） | reaction3d | 待做 |
| 31 | 化学 | 选必一 · 化学反应速率 | 催化剂与能量曲线（有 / 无催化剂对比） | reaction3d | 待做 |
| 32 | 化学 | 必修二 · 化学键 | 晶体结构（NaCl / CsCl / 金刚石 / 石墨） | mol3d | 待做 |
| 33 | 化学 | 必修一 · 化学键 | 分子极性与氢键（水分子间作用） | mol3d | 待做 |
| 34 | 化学 | 选必三 · 烃的衍生物 | 酯化反应（乙酸乙酯制取） | reaction3d | 待做 |
| 35 | 化学 | 选必三 · 烃 | 苯的取代与加成反应 | reaction3d | 待做 |
| 36 | 化学 | 选必三 · 生物大分子 | 蛋白质结构（一级 / 二级 / 三级） | mol3d | 待做 |
| 37 | 化学 | 选必一 · 电化学基础 | 金属的电化学腐蚀（吸氧腐蚀 / 析氢腐蚀） | reaction3d | 待做 |
| 38 | 化学 | 选必一 · 化学反应速率 | 工业制硝酸（氨氧化法全流程） | reaction3d | 待做 |
| 39 | 化学 | 必修二 · 化学与可持续发展 | 海水提溴 / 提镁全流程 | reaction3d | 待做 |
| 40 | 化学 | 必修二 · 化学反应与能量 | 原电池系列扩展（铜锌 / 银锌 / 燃料电池） | reaction3d | 待做 |
| 41 | 生物 | 必修一 · 细胞的能量供应 | 光合作用（叶绿体 / 光反应与暗反应） | mitosis3d | 待做 |
| 42 | 生物 | 必修一 · 细胞的能量供应 | 呼吸作用（线粒体 / 有氧呼吸三阶段） | mitosis3d | 待做 |
| 43 | 生物 | 必修一 · 细胞的结构 | 细胞器全景（动植物细胞逐层拆解） | mitosis3d | 待做 |
| 44 | 生物 | 必修二 · 基因的表达 | DNA 复制（半保留复制） | mitosis3d | 待做 |
| 45 | 生物 | 必修二 · 基因的表达 | 蛋白质合成（转录 + 翻译） | mitosis3d | 待做 |
| 46 | 生物 | 必修二 · 遗传的基本规律 | 基因分离与自由组合（杂交实验） | mitosis3d | 待做 |
| 47 | 生物 | 选必一 · 稳态与调节 | 免疫应答（体液免疫 / 细胞免疫） | mitosis3d | 待做 |
| 48 | 生物 | 选必一 · 稳态与调节 | 神经冲动传导（动作电位） | mitosis3d | 待做 |
| 49 | 生物 | 选必一 · 稳态与调节 | 激素调节（血糖 / 甲状腺） | mitosis3d | 待做 |
| 50 | 生物 | 选必一 · 稳态与调节 | 植物向光性（生长素分布） | mitosis3d | 待做 |
| 51 | 生物 | 必修一 · 细胞的增殖 | 减数分裂（与有丝分裂对比） | mitosis3d | 待做 |

## 地理除外（16 个，保留 2D）

以下模型不做真 3D 重做，保留原有 2D 图示/场景画布：

| 序号 | 模型 id | 模型名 | 场景（2D） |
|---|---|---|---|
| 1 | `geo-atmos-circulation` | 大气环流三圈环流 | atmosphere |
| 2 | `geo-climate` | 世界气候类型 | globe |
| 3 | `geo-daylength` | 昼夜长短变化 | globe |
| 4 | `geo-front-cyclone` | 锋面与气旋 | atmosphere |
| 5 | `geo-monsoon` | 季风成因 | atmosphere |
| 6 | `geo-ocean-current` | 世界洋流分布 | globe |
| 7 | `geo-plate` | 板块运动 | mountain |
| 8 | `geo-population` | 人口增长模式 | globe |
| 9 | `geo-pressure-wind` | 等压线与风 | atmosphere |
| 10 | `geo-revolution` | 地球公转与四季 | globe |
| 11 | `geo-river-landform` | 河流地貌 | mountain |
| 12 | `geo-rock-cycle` | 岩石圈物质循环 | mountain |
| 13 | `geo-rotation` | 地球自转 | globe |
| 14 | `geo-seawater` | 海水运动 | water |
| 15 | `geo-soil` | 土壤形成 | mountain |
| 16 | `geo-water-cycle` | 水循环 | water |

## 两端实现状态（Batch 1）

- iOS：原生 SceneKit（系统自带，无外部库）。`True3DViews.swift`：SCNView 轨道相机、
  三光源、SCNText 钉住标注、复合场 Boris 数值积分、球心/半径实时计算、棱的虚实按相机每帧切换。
- Android：OpenGL ES 2.0 自绘（无外部库；未选 Filament——Filament 需境外 Maven 拉包，
  与“不引入新的境外主机”口径冲突，且包体更大）。`True3DView.kt`：GLSurfaceView + 单色着色器 + 
  三角网格/线带 + 触摸轨道相机；与 iOS 同一套公式（True3DMath）。
- 差异（诚实说明）：Android 为平面着色（无光照模型）、无 3D 钉住文字（顶点字母与球心读数在下方读数面板）、
  虚实线按初始视角明暗区分；iOS 虚实线按相机每帧切换，但 SceneKit 无课本式虚线，以明暗区分虚实。
- 验证：程序化断言（数据 13/13、公式独立复算、轨迹 Boris 积分自检、接线核对）全部通过；
  本机无 Xcode/Android SDK，未编译、未真机验证，CI 构建与真机测试待后续。
