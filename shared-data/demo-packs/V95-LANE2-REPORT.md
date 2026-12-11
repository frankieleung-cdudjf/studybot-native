# StudyBot v9.5 Lane 2 报告（真 3D 继续迁移 + 数化生逐项复核）

分支：`v95-true3d`（基于 `origin/main` d542750）。本轮只交分支 commit 与报告，
**不发任何中间 IPA/APK**（最终版未完成，按用户命令）。

## 一、本轮完成

### 数据（已 push：494486f）

| 批次 | 内容 | 数量 |
|---|---|---|
| Batch 3 | 物理 35：P1 返工 21 + 需补参照迁移 11 + 新立项 3（单摆 / 双缝干涉 / 碰撞系列） | 35 |
| Batch 4 | 数学立体几何 15 + 化学共价分子 16 | 31 |
| Batch 2 追加 | `phys-em-induction` 追加第 5 步（楞次定律四步法 + “增反减同”） | 1 步 |
| 数据修复 | 删除重复模型 `math-func-cos-type`；修 4 处数据错误（`math-func-odd` 死参 `c`、`math-vector-add` 乱码字段、`math-conic-line-ellipse` 参数与公式不符、长方体缺 `b` 参数） | — |

- `demo-physics.json` 已清空（0 条，32 条旧 2D 全部由 Batch 3 替换）；`demo-math.json` 65→49；
  `demo-chem.json` 33→17；`demo-bio.json`（16）、`demo-geo.json`（16）未动。
- Batch 1–4 无重复 id，共 89 个真 3D 模型。

### iOS 实现（已 push：203e6d3）

`ios/StudyBot/True3DViews.swift`：新增 11 个场景 builders（track/piston/wave/orbit/vessel/
decay/pendulum/doubleslit/collision/solid/mol）+ 电路（电容/变压器/交流电/电功率/电流表）、
透镜（凸透镜/平面镜反射/全反射/光电效应）、电场（efield-lines，正电荷向外、负电荷向内）
新形状 + 公式集与读数面板。原有 series/parallel/ohm、折射/凹透镜、magnet/drop 读数分支
已保留（一次大段替换曾误删 magnet/drop 读数，已补回并核对）。

### 安卓实现（已 push：60e7b72）

`android/.../True3DView.kt`：与 iOS 同口径的 `True3DMath` 公式集、11 个新场景 builders、
电路/透镜/电场新形状；新增顶层函数 `true3DReadouts()`（与 iOS 读数面板同口径），
`DemoScreen.kt` 对 `engine == "scenekit"` 的模型改用计算读数（此前为通用参数回显）。
已知差异（沿用 Batch 1/2 口径）：Android GL 层无 3D 钉住文字，顶点字母与数值读数放在
下方读数面板。

### 实现期发现并修正的参数口径问题（数据不动，改代码默认值与推导）

逐项核对 builders/读数用的参数键与 Batch 3/4 JSON 定义的参数键后修正 8 处：
绝热过程改由数据参数 `p`、`V` 推导（V₂=2V₁，p₂=37.9 kPa）；衰变半衰期改用 `T`；
单摆摆角改用 `theta`；碰撞改用 `mode` 参数（0 弹性 / 1 完全非弹性）；双缝干涉类模型
（interference）改用数据默认值 L=30、lam=1、d=5（Δx=6 cm，条纹固定间距）；多普勒
f₀=800、v_s=20；驻波 L=1；简谐 A=0.3；向心力 w=3、r=1；开普勒 a=2；压强 F=50、S=0.05；
浮力 V=500；理想气体 V=22.4；热力学第一定律 Q=200、W=120；电功率 U=12；光电效应
ν=8、W₀=2；球截面改用 R=3、d=1；立方体截面随 `t` 变化（3→6 边形）；分子 scale 默认值
与 iOS 对齐为 1 并支持 `rot` 绕 Y 轴旋转。另修 1 处数值错误：浮力悬浮比例误乘 1000，
已改为 F浮/(mg)。

## 二、累计进度

- **真 3D：23 → 89 / 185**（Batch 1 的 13 + Batch 2 的 10 + Batch 3 的 35 + Batch 4 的 31）。
- **目标总量由 209 修正为 185**：净新增由 40 修正为 16（物理 3、数学 0、化学 11、
  生物 2）。旧 40 口径把待新增项重复计数——物理 11、数学 12、化学 3、生物 8 个待新增项
  经逐项对照均已并入既有模型，不再单独立项（详见 MATH/CHEMISTRY/BIOLOGY-
  REFERENCE-REVIEW.md）。既有 2D 待迁移 156 与 Batch 1 的 13 不变：156+13+16=185。
- **物理 47/47 全部完成**（Batch 1 的 2 + Batch 2 的 10 + Batch 3 的 35）。
- App 模型总数：**185 → 187**（新增 3 个新立项模型，删除 1 个重复模型）。

## 三、数化生逐项复核结论（报告已 push：d73b5a0）

- 数学（65 项）：15 个立体几何 = 通过（本轮已迁移）；46 个坐标类模型 = 可迁移
  （曲线作 3D 管状线 + 3D 坐标框，非曲面）；4 处数据错误已修；12 个待新增项全部并入
  既有模型，净新增 0。见 `MATH-REFERENCE-REVIEW.md`。
- 化学（33 项）：16 个共价分子 = 通过（本轮已迁移）；7 个离子化合物（NaCl、KCl、
  CaO、MgO、Fe₂O₃、CaCO₃、石墨）= **必须返工**（把离子化合物画成分子是概念错误，
  须改为晶体晶格，与待新增 #32 合并）；10 个反应装置 = 需补参照（方程式已逐项验算
  全部正确）。净新增 11。见 `CHEMISTRY-REFERENCE-REVIEW.md`。
- 生物（16 项）：1 个可迁移（`bio-dna` 双螺旋）；15 个需补参照，0 个必须返工。
  通病：通用 `phase`/`speed` 参数与内容无关、步骤只有文字，迁移时须按模型逐项
  重参数化。染色体计数标准：人体 2n=46，复制后 92 条染色单体，减数分裂后 23 条。
  净新增 2（DNA 复制、向光性）。见 `BIOLOGY-REFERENCE-REVIEW.md`。
- 物理 26 个需补参照项的参照记录：`PHYSICS-REFERENCE-SUPPLEMENT.md`（单摆 T=2π√(l/g)、
  摆角 <5°、摆长=摆线+球半径；双缝装置顺序与 Δx=lλ/d；楞次定律四步法 + “增反减同”；
  卡诺四阶段 + η=1−Tc/Th；其余 22 项同表）。

## 四、剩余清单（96 个）

| 类别 | 数量 | 内容 |
|---|---|---|
| 数学坐标类迁移 | 50 | 46 个坐标模型 + 4 个待定（函数/向量/圆锥曲线/数列，`curve3d` builder 待建） |
| 化学离子晶格 | 7 | NaCl、KCl、CaO、MgO、Fe₂O₃、CaCO₃、石墨（晶体晶格重做） |
| 化学反应装置 | 10 | 需补参照后迁移（方程式已验算正确） |
| 生物迁移 | 16 | 含 `bio-dna` 双螺旋（下一批首项）；15 个需补参照 |
| 净新增化学 | 11 | 去重后新增模型 |
| 净新增生物 | 2 | DNA 复制、向光性 |

下一批优先：`bio-dna` 双螺旋 → 化学离子晶格（7 个）→ 数学 `curve3d` builder → 生物其余 15 个。

## 五、验证结果（诚实说明）

- 读数公式逐项验算：Batch 3 **44/44 通过**（生成器 `/tmp/v95-gen3.py`，默认参数；
  如串联 I=0.40 A、U₁=2.0 V、U₂=4.0 V；双缝 Δx=1.92 mm；单摆 T=2.01 s；
  弹性碰撞 v₁′=0、v₂′=4 m/s；卡诺 η=50%）；Batch 4 **17/17 通过**
  （生成器 `/tmp/v95-gen4.py`；NH₃ 键角 107° 已验算，生成器曾发现 H/Cl 方位角
  90° 错误，已修正为 120° 后通过）。
- Swift/Kotlin 结构检查：三文件括号配对通过（自研分词器核对，含字符串/注释处理）；
  全部 `p("key", …)` 参数键与 Batch 1–4 JSON 定义的参数键逐项核对，0 个未定义键；
  `True3DMath.*` 调用与定义逐项核对，0 个未定义调用；同 switch 内无重复 case。
- **未编译、未真机验证**：本机无 Xcode、无 kotlinc/Android SDK，Swift 与 Kotlin
  均未编译、未在真机/模拟器上运行。双端编译验证由 Lane 1 在主线负责（本 lane
  不负责编译）。iOS 读数面板与 Android `true3DReadouts()` 口径已逐项对齐，
  但两端渲染效果未经视觉验证。
- 未动项：18 道三电荷题、v8.3 文件、圆槽与原电池（已通过用户验收）、地理 16 个模型
  （保留 2D）、`main` 分支、主工作树 `~/workspace/goals/xinjiang-gaokao-physics-tutoring/app-native/`。
  无付费操作，无编造数据（读数公式均经生成器独立验算）。

## 六、本轮 commits（分支 `v95-true3d`）

1. `d73b5a0` — 4 份复核报告（物理参照补充 + 数学/化学/生物逐项复核）。
2. `494486f` — Batch 3+4 数据 + Stores/Repository 注册。
3. `203e6d3` — iOS Batch 3/4 场景 + 公式集 + 读数面板。
4. `60e7b72` — 安卓 Batch 3/4 场景 + 公式集 + 计算读数面板 + DemoScreen 接线；
   iOS 绝热读数补 p₂。
