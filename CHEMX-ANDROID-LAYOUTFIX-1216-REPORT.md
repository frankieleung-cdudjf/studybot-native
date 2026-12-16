# 化境 ChemX 安卓布局线 C 报告（2026-12-16）

分支 `chemx-android-layoutfix-1216`，基于 `github/main` @471970f8
（本地 `origin/main` @833ce91c 为其祖先且 chem-app 大幅落后，故用远端 main，
与 B/D 线同基线）。未 push main、未集成、未出 APK。

## 安卓原生适配（Victoria 新要求：不强行苹果风）
- 底部导航换 Material3 `NavigationBar/NavigationBarItem` 原生控件
  （涟漪、选中指示器、手势导航栏 insets 由控件处理、大字体标签自适应），
  删除自绘 iOS 式 Tab；卡片/筛选 chip 恢复 Material 涟漪，保留按压弹簧动画。
- 预测性返回：Manifest `enableOnBackInvokedCallback=true` +
  `PredictiveBackHandler`（activity-compose 1.9.2），侧滑返回页面随进度
  缩放/平移/淡出，取消自动复位；栈底交系统（回桌面动画）。
- edge-to-edge 保留 `enableEdgeToEdge()` + statusBarsPadding +
  NavigationBar 自带 navigationBars insets；返回按钮/收藏/搜索清空 48dp 热区。
- 动态取色可选（设置→外观→动态取色，默认关，Android 12+）：
  `dynamicDark/LightColorScheme` + Palette 主色跟随系统壁纸，持久化+备份导入导出。
- 字体缩放：固定高容器改 heightIn、chip/标签可换行、筛选 chip 换行不横滚裁切。

## 周期表
- 竖屏默认 19 列（周期标列+18 族）等比缩放一屏看全（360dp 宽格约 18.3dp、
  412dp 约 21.1dp），删除横向滚动裁切，仅纵向滚动；镧系/锕系各完整 15 个；
  族标 IA…0 自适应小字完整显示。
- 格内序数+符号+相对原子质量任何格宽都显示（小格省中文名，详情可见）；
  横屏按钮才横屏全屏、离开/切回恢复竖屏（原逻辑保留）。
- 与 D 线冲突区：`Periodic.kt` ElementCell 格内显示（本线 trimNum(e.mass)，
  D 线 massText 原样含 [98]）——集成保留 D 线 massLabel + 本线布局/字号；
  D 线 trendValue 数值优先改动与本线无重叠。

## 难度竖排 / Row 挤压全类
- 新增 `WrapRow`（FlowRow 封装）替换 10 处 chip/难度 Row：实验详情难度行、
  实验列表、实验3D 卡、工业流程题、反应卡、公式卡、分子卡、例题卡、
  反应详情 ΔH 行、周期表趋势筛选。
- 筛选 chip（CategoryCapsules）横滚改自动换行；TagChip/ToggleChip/
  SegmentedRow 文案可换行、最小高 28/48/48dp；搜索框 min 56dp。
- 固定高：heightIn 共 12 处（3D 舞台 400/360/380/320→min/max、
  缩略图 118、按钮/chip 最小高）；其余 .height 多为 Spacer 间距（保留），
  非 Spacer 固定高容器清零。底部内容 Spacer 32dp + NavigationBar 在内容外，
  不遮挡。

## 内部话术 / 模板句
- 用户可见文案改用户语言约 65 处：真3D/PBR/逐件建模/粒子预算/模型简标/
  防发烫/fps/MSAA/纹理/LOD/GPU/OBJ/全量/全覆盖/数据标注/内置精选等清零
  （代码注释与设置键名除外）；设置画质三档改用户语言，流畅度用「帧/秒」。
- 数据侧模板句（ΔH/离子说明/priorityReason 共 700+ 次）多未被解析显示；
  未改 JSON（避 B/D 冲突），在 ChemText 中央加 `userFacingText` 清洗兜底，
  任一表面直显也先转用户语言。
- 硬编码颜色：TagChip 浅色模式亮字压暗（readableOnSurface，白字保留）、
  周期表族标/符号/例题正确绿同理；3D 舞台/渐变上白字与场景色为有意保留。

## 验证
- 本机无 JDK/kotlinc，未编译，待 CI；已做括号平衡（与基线一致）、
  周期表几何核算（19 列=屏宽、镧锕行 19 列）、内部话术 grep 清零、
  固定高容器 grep 清零。PredictiveBackHandler API 按官方文档核对
  （activity-compose ≥1.8）。
- 未真机：vivo X100 竖屏周期表小字可读性、预测性返回手势、NavigationBar
  手势栏避让、大字体（fontScale 1.3+）各页、动态取色、3D 舞台 heightIn 高度。

## 与 B/D 线冲突风险
- B（方程式）：Substance.kt ΔH 文案行、Lists/ProcessDetail 文案行可能小冲突；
  未动 Equation/Ionic/Data。
- D（周期表数据）：Periodic.kt ElementCell 显示区必冲突（见上，保留 D 数值）；
  未动 chem-data.json/Data.kt。
- 3D 线：GlHost.kt 仅改降级页两句文案，可能小冲突。
- versionName 仍 1.0.0，留集成出包时统一 bump（避 build.gradle 冲突）。
