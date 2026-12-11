# StudyBot v9.6 Lane 2 报告（真 3D 继续迁移：化学 + 数学 + 生物，全部完成）

分支：`v96-true3d`（基于 `origin/v95-true3d` 9787fc0）。本轮只交分支 commit 与报告，
**不发任何中间 IPA/APK**（最终版未完成，按用户命令）。

> 注意：主工作树 `app-native/` 当时被另一并行 lane（v96-mock）占用并切换了分支，
> 为避免互相覆盖，本 lane 在独立 worktree
> `~/workspace/goals/xinjiang-gaokao-physics-tutoring/app-native-v96-true3d/`
> 上开发，分支仍为 `v96-true3d`，push 到同一仓库。

## 一、本轮完成

### 数据（Batch 5/6/7，共 96 个）

| 批次 | 内容 | 数量 |
|---|---|---|
| Batch 5 | 化学 28：离子晶格返工 7 + 反应装置 10 + 净新增 11 | 28 |
| Batch 6 | 数学 50：坐标类迁移 49 + 新增圆锥截面 1 | 50 |
| Batch 7 | 生物 18：迁移 16 + 净新增 2（DNA 复制、植物向光性） | 18 |
| 数据修正 | `math-func-odd` expr 去 c；`math-vector-add` point 乱码修复 | 2 处 |

- `demo-math.json`、`demo-physics.json`、`demo-chem.json`、`demo-bio.json` 全部清空
  （0 条）；`demo-geo.json` 16 条未动（地理保留 2D）。
- Batch 1–7 共 185 个真 3D 模型，id 唯一（0 重复；`chem-benzene` 已是 Batch 4 苯分子，
  硝化反应另用新 id `chem-benzene-nitration`）。
- 数学计数口径：49 个现存坐标模型 + 新增圆锥截面 1 个 = 50（v9.5 报告“46 + 4 待定”
  中的 4 个待定实为函数/向量/圆锥曲线/数列四类 curve3d builder 待建，现存条目为
  46 可迁移 + 3 数据错需补 = 49；第 50 个为待新增 #15 圆锥截面单独立项）。

### iOS 实现（`ios/StudyBot/True3DViews.swift`，+1323 行）

新场景 builders（`lattice3d` / `beaker3d` / `electro3d` / `plant3d` / `curve3d` /
`bio3d`）+ `True3D` 纯函数（晶格信息、电解水气体比、正态 PDF、二项分布、等比/等差
求和、减数分裂染色体数、血型棋盘格）+ 读数面板 6 个新 scene case；`mol3d` 增加
键级 0 = 氢键虚线（3 段短棍）。全部沿用通用显示控制（坐标系默认关、字母/数值
各自独立开关、纯模型一键全关、默认 3D 斜视角 36.9°/25°、重置视角）。

### 安卓实现（`android/.../True3DView.kt`，净 +675 行：新增约 1200 行，旧版读数 when 删除约 536 行）

与 iOS 同口径的 `True3DMath` 纯函数、6 个新场景 builders、`true3DReadouts()` 6 个
新 scene case；`mol3d` 键级 0 氢键虚线。已知差异（沿用 Batch 1/2 口径）：Android
GL 层无 3D 钉住文字，字母与数值读数放在下方读数面板。

### 捆绑包同步修复（本轮发现并修复的旧问题）

- 此前 `ios/StudyBot/Resources/demo-packs/` 与 `android/app/src/main/assets/demo-packs/`
  是旧数据：Batch 3/4 的 JSON 从未同步进去，demo-math.json 仍含 65 条旧 2D（含已迁移
  的 15 个立体几何）、demo-physics.json 仍含 32 条旧 2D、batch2 漏了 v9.5 追加的
  楞次定律第 5 步。本轮把 shared-data/demo-packs/ 全部 12 个 JSON 同步进两端捆绑包，
  并注册 batch5/6/7（Stores.swift、Repository.kt）。两端捆绑包现为 201 个模型
  （185 真 3D + 16 地理 2D）。
- Android 读数双实现统一：`True3DReadout` composable（旧版，只覆盖 Batch 1/2 的
  9 个场景）与 DemoScreen 调用的 `true3DReadouts()`（全场景）此前并存，详情页会
  渲染两份读数，且新场景在旧版里掉回参数回显。本轮旧版改为直接调用
  `true3DReadouts()`，单份口径。

## 二、累计进度

- **真 3D：89 → 185 / 185，全部完成**（Batch 1 的 13 + Batch 2 的 10 + Batch 3 的
  35 + Batch 4 的 31 + Batch 5 的 28 + Batch 6 的 50 + Batch 7 的 18）。
- **剩余 0 个**。地理 16 个模型保留 2D，不计入真 3D 目标。
- App 模型总数：**201**（185 真 3D + 16 地理 2D）。

## 三、各批次明细

### Batch 5 化学 28 个

- 离子晶格返工 7（新场景 `lattice3d`，按 CHEMISTRY-REFERENCE-REVIEW.md §1.2 逐项改）：
  NaCl（a=563 pm，配位 6）、KCl（629 pm）、CaO（481 pm）、MgO（421 pm）、
  Fe₂O₃（赤铁矿示意，Fe³⁺:O²⁻=2:3）、CaCO₃（方解石，CO₃²⁻ 平面三角形）、
  石墨（层状，层间距 335 pm）。晶格常数已用公开晶体结构表核对。
- 反应装置 10（新场景 `beaker3d`/`electro3d`）：锌/铁与硫酸铜置换、碳酸钙与盐酸、
  氢气燃烧、铝/镁与盐酸、中和滴定、光合作用、呼吸作用、电解水（H₂:O₂=2:1）。
  方程式沿用复核报告已验算正确的版本；溶液颜色随进程变，气泡数随进程增，
  离子带电荷标注（Zn²⁺/Cu²⁺/SO₄²⁻、H⁺/OH⁻ 等）。
- 净新增 11：晶体结构 CsCl/金刚石对比（`chem-crystal`，#32 补项）、盐类水解、
  酯化反应、苯的硝化、电化学腐蚀、工业制硝酸、海水提溴/提镁（新场景 `plant3d`）、
  原电池系列扩展（铜锌/银锌/氢氧燃料电池）、活化能曲线（`curve3d`，有/无催化剂
  Ea 100→60 kJ/mol）、分子间氢键（`mol3d`，O—H…O 虚线）、蛋白质结构（一/二/三级）。

### Batch 6 数学 50 个

- 新场景 `curve3d`：函数 19 个用两端已有的表达式求值器采样（渐近线处断开，
  零点绿点、极值点橙点）；圆锥曲线 14 个参数化绘制（焦点/准线/渐近线/弦长/
  切线/判别式）；向量 7 个箭头（只用点积与投影，禁叉乘，符合规范）；统计与数列
  9 个（等比/等差求和柱体、二项分布、正态曲线、直方图/折线图/中位数、散点图/
  回归直线）；新增圆锥截面（圆锥 + 切割平面，θ 与 α 比较定类型）。
- 关键读数（默认参数，独立验算通过）：直线与椭圆 Δ=756>0 相交；弦长 l=2√3≈3.46；
  椭圆 c=√5≈2.24、e≈0.75；双曲线 c=√8≈2.83、e≈1.41；等比 S₅=1.94；等差 S₅=25；
  二项 P(X=3)=0.3125、E=2.5、D=1.25；正态峰值 f(μ)≈0.40；向量 a·b=4、夹角
  cosθ=0.8、投影数量≈1.79。

### Batch 7 生物 18 个

- 新场景 `bio3d`：DNA 双螺旋（反向平行、A—T/G—C、螺距 3.4 nm/10 对）首项；
  其余 15 个按 BIOLOGY-REFERENCE-REVIEW.md 逐项重参数化（通用 phase/speed 已全部
  替换为内容相关参数，如减数分裂用“时期”、种群增长用“时间 t / K 值”、
  血糖调节用“血糖浓度”）；净新增 DNA 复制（半保留复制）与植物向光性。
- 染色体数目口径统一：人体 2n=46，复制后 92 条染色单体，减数分裂后 n=23；
  减数分裂图示为 2 对同源染色体示意，真实数目在读数面板（画面标注“示意”）。

## 四、验证结果（诚实说明）

- 校验脚本 `/tmp/v96-check.py`：**883 项通过，0 项失败**。覆盖：JSON 有效性与
  id 唯一（185/185）、四科旧 JSON 已清空、Batch 5/6/7 共 96 个、engine/scene/
  shape 枚举、steps 均为 4 步且非模板文案、19 个函数 expr 变量均有参数定义且
  采样有值、读数公式独立验算（见 §三）、Swift/Kotlin 括号配对、两端 dispatch
  与读数 case 各 27 个场景无重复、`p("key")` 均有参数定义、两端注册与捆绑包
  201 个模型。
- 校验中发现并已修正：`bio-nerve` 写了 5 步（已并为 4 步）；expr 在渐近线处
  定义域外求值（校验器已按 App 求值器口径返回空值跳过，非数据错误）。
- **未编译、未真机验证**：本机无 Xcode、无 kotlinc/Android SDK，Swift 与 Kotlin
  均未编译、未在真机/模拟器上运行。双端编译验证由 Lane 1 在主线负责（本 lane
  不负责编译）。iOS 读数面板与 Android `true3DReadouts()` 口径已逐项对齐，
  但两端渲染效果未经视觉验证。
- 未动项：18 道三电荷题、v8.3 文件、圆槽与原电池（已通过用户验收）、地理 16 个
  模型（保留 2D）、`main` 分支。无付费操作，无编造数据（读数公式均经独立验算；
  图表类示意频数/散点已在步骤与读数中注明“示意”）。

## 五、本轮 commits（分支 `v96-true3d`）

1. 数据：Batch 5/6/7 + 四科旧 JSON 清空 + 清单更新 + 本报告。
2. iOS：6 个新场景 + 纯函数 + 读数面板 + mol3d 氢键。
3. 安卓：6 个新场景 + 纯函数 + 计算读数 + 旧版读数统一 + DemoScreen 接线不变。
4. 捆绑包同步：两端 demo-packs 全部 12 个 JSON + 注册 batch5/6/7。

（具体 commit hash 见 push 后 git log。）
