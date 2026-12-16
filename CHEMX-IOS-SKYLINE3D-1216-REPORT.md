# 化境 ChemX iOS 立体周期表真 3D 重做（任务 A）

分支：`chemx-ios-skyline3d-1216`（基于 `chemx-ios-periodic-atom-1216` @ 5951345a）
范围：仅「立体表」模式；原子舞台（电子层/电子云/轨道形状/周期律）未动。不出 IPA、不合 main，集成线统一处理。

## 改动文件

- 新增 `chem-app/ios/ChemLab/PeriodicSkyline3D.swift`（约 1590 行）：全部新实现。
- `chem-app/ios/ChemLab/AtomHallView.swift`：删除 Canvas 2.5D 立体表
  （`AtomSkylineMetric` 枚举、`skylineMetric` 状态、`skylineGrid/Height/Color/Tops/drawSkyline`
  及旧 `skylineStage`，共删约 170 行），`skylineStage` 改为调用
  `PeriodicSkylineStage(elements:selectedZ:onOpenAtom:)`；更新模式说明文案与文件头注释。
- `chem-app/ios/ChemLab.xcodeproj/project.pbxproj`：手工新增 PeriodicSkyline3D.swift
  四处注册（BuildFile/FileReference/group/Sources），未整表重生成。
- `chem-app/ios/gen_pbxproj.py`：SWIFT_FILES 补 PeriodicSkyline3D.swift，并补齐此前
  漏登记的 DiyLab/ExamAnalysis/DiveCamera/SceneAssembly 与 diy-lab.json/exam-analysis.json
  ——原脚本重跑会把这 4 个 Swift 文件和 2 个 JSON 从工程里删掉（本次实测发现），
  集成线切勿在未同步脚本上重跑生成。

## 几何 / 材质 / 光照方案

- 键帽柱 = 柱身 + 键帽头。柱身：圆角矩形截面锥台（底 0.49 → 顶 0.40 宽，
  单位高，scale.y 编码指标），共享竖向渐变贴图 × 分类色 multiply，深蓝金属渐变。
- 键帽头：固定高 0.235 的倒角键帽（裙边外扩 0.60 宽 → 侧壁内收 → 倒角 →
  顶缘 0.464 宽 → 顶面微凹碟面下沉 0.025），不随柱高拉伸，倒角比例恒定。
  侧面+碟面合并为一份几何两个 element（材质 0/1），一次绘制。
- 顶面贴图：118 格拼一张 2048×1024 图集（16×8、每格 128px）：深蓝碟面
  （中心微亮边缘压暗）+ 分类色发光描边（外辉光+内实线）+ 序数/符号/中文名。
  每元素克隆材质改 contentsTransform 取格，无 118 张独立贴图。
  几何全场只建柱身/键帽头 2 份共享（节点持浅拷贝以挂各自材质）。
- 配色：深蓝基调 + 分类色描边/柱身（碱金属橙铜、碱土琥珀、过渡钢蓝、ds 青绿、
  卤素绿、稀有气体薰衣草紫、类金属紫、p 区天青、镧系紫品红、锕系玫红），
  不用彩虹平涂。
- 展厅：SCNFloor 反射地面、椭圆展台圆盘+青色光圈、键盘底座托盘（深蓝金属
  机身+内凹面板+四边发光描边）、三道弧形背景灯带、两侧光柱、雾效、星点背景图。
- 光影：PBR（metalness/roughness/clearCoat）+ IBL（environment_lab.png，
  缺失回退环境光）+ 唯一方向光阴影 + 冷补光 + 轮廓光 + HDR/Bloom/暗角（随画质档）。
- 柱高五指标：最外层电子数 / 第一电离能 / 电负性 / 原子半径 / 相对原子质量
  （对数压缩，图注明说）。数据：AtomConfig、chem-data mass、PeriodicTrendData
  （与周期表递变色阶同一数据源）。缺失（电负性 5、电离能 24、半径 24 个元素）
  柱高压到 0.22 并灰显，读数显示「无可靠数据」，不填假数。
- 反常峰：第一电离能模式下金色弧管+标签牌标注 Be>B、Mg>Al、N>O、P>S
  （数值已核：899>801、738>578、1402>1314、1012>1000），可开关。
- 选中：整柱升起 0.34 + 金色顶缘框 + 浮牌读数（符号/中文名/指标值）+ 顶面增辉。
- 镧系/锕系下方两行（行距与主表拉开 0.35），与课本排布一致。

## 交互

自研轨道手势（不用 allowsCameraControl）：拖动旋转带惯性指数阻尼、捏合缩放
（距离 9…30）、俯角钳制 0.18…1.25、点键帽选中升起、双击回电子层舞台
（另有读数卡「看原子结构」按钮）、自动旋转（约 63 秒/圈）可暂停、复位视角。
左缘 28pt 内不接管触摸，系统边缘返回优先；页面 ScrollView 滚动手势等场景
拖动失败才生效（拖键帽区旋转时页面不跟滚，场景外滚动不受影响）。

行为变化（请集成线知悉）：旧版点柱立即回电子层；新版单击只选中升起
（否则选中高亮无从看），双击或按钮回舞台。

## 性能档位与降档明说

全部联动 RenderSettings，界面底部有当前档位明说行：
- 帧率 min(effectiveFPS, 60) 封顶；低功耗/发烫自动 30fps。
- MSAA ≤2x；低功耗/发烫关。
- 阴影图 1024（低 LOD 768）、采样 8；低功耗/严重发烫关阴影。
- 地面反射仅均衡/精细档且阴影开启时开（reflectivity 0.16），流畅/低功耗/发烫关。
- HDR/Bloom 随 hdrEnabled（低功耗/发烫关）。
- 静止（无自转/惯性/动画）停渲染循环；离屏 dismantle 释放场景/图集/手势。
- 绘制量：118 柱身 + 118 键帽头 + 展厅约 15 + 弧线 12 ≈ 265 draw call；
  图集显存约 8MB。

## 外观与方向

展厅为深蓝舞台卡（与实验 3D 舞台同规矩），页面 chrome/读数卡/指标条随
外观三档（跟随系统/浅色/深色），不全局锁暗。周期表默认竖屏、横屏仅显式
按钮的既有逻辑在 PeriodicTableView，未动。

## 未验证项（无模拟器/真机，必须明说）

本机无 Xcode/Swift 工具链，未编译、未截图。以下均待集成线 CI 编译 + 真机点验：
- Swift 编译（API 按仓库既有 SceneKit 用法镜像编写，但未经编译器验证）。
- 顶面图集 UV 朝向与 contentsTransform 取格方向（符号是否正向/不镜像/不错格）。
- 键帽倒角/碟面质感、配色高级感、Bloom 强度、阴影质量是否达标。
- 竖屏初始视角（距离 19.5、俯角 0.72、方位 -0.32）全表是否完整入框、符号可读性。
- 手势与 ScrollView/边缘返回的实际互斥表现、惯性手感、点选命中率。
- 265 draw call 在 iPhone 17 Pro Max 的帧率/发热；反射地面开销。
- 浮牌/弧线标签 billboard 朝向与遮挡。

## 与 B 线集成冲突点

- AtomHallView.swift：本线删了立体表段（旧 945–1110 行）并改模式说明文案、
  文件头注释；B 线若改原子舞台段（drawStage/drawNucleus 等）无重叠，
  若改 skyline 相关或 mode.note 需手工合并。
- project.pbxproj / gen_pbxproj.py：B 线若新增文件并重跑生成脚本，
  须基于本线同步后的脚本，否则会删 DiyLab 等 4 文件 + 2 JSON（见上）。
- PeriodicSkyline3D.swift 为全新文件，与 B 线无冲突（除非 B 线同名）。
- selectedZ 绑定语义不变；onOpenAtom 回调切 mode=.shell。
