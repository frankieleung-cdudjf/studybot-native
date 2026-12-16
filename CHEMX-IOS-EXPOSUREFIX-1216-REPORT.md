# 化境 ChemX iOS 整改线A：反应容器白曝光修复报告（2026-12-16）

基线：`chemx-ios-super-integration-1216 @6482e324`（1.4.0）。本线分支
`chemx-ios-exposurefix-1216`，未合 main、未出 IPA。未真机点验，不得称已修复验收。

Victoria 真机反馈（21:25）：气体收集实验锥形瓶/集气瓶全白曝光，内部液体/
气泡/内容不可见，背景品红饰边、试剂架彩瓶过饱和，台面发青过曝；质感向
立体周期表（skyline）看齐。

## 根因（只读定位，含实测贴图均值）

1. **玻璃四层叠白**：`glass_albedo.png` 均值 (247,251,253) 近纯白、
   `glass_roughness.png` 均值 ≈0.047 镜面。原玻璃材质 = 近白 diffuse 被
   三点光打满 + `reflective.intensity 0.55` + `clearCoat 1.0` +
   着色器 Fresnel/strip emission（前壁 rim 0.72 + strip 0.55，
   emission 不随 alpha 衰减）。双壁 OBJ 单节点 cull .back 仍剩
   外壁前半+内壁后半两层，另有 base_ring/rim_bead 叠加。结果整面
   白纱，容器内液体/气泡/沉淀被吞。磨砂玻璃 opacity 0.48 同理。
2. **液体白镜面**：`liquidMaterial` roughness 0.05 + clearCoat 1.0 +
   reflective 0.45；命名液体 `liquid_albedo` 均值 (238,248,253)、
   reflective 0.8。近无色试剂（盐酸/水/乙醇等 0xE0F2FE、alpha 0.38~0.42）
   直接成白团，液面与气泡无对比。`LiquidHandle.setColor` 还把
   diffuse alpha 与 transparency 双乘（0.72²≈0.52），变色后发灰发白。
3. **曝光链**：`makeStage` HDR 自动曝光 `maximumExposure = +1.2EV`，
   暗场舞台被自动抬亮裁切；gas 预设 exposure −0.10、fill 300、
   rim 720、IBL 0.62、bloom blur 8。skyline 之所以不爆：albedo 全是
   深色（0x0A1E38 级）、reflective 0.45、无 clearCoat 叠加、
   exposure −0.15、bloom blur 6——实验场景参数与材质明度双双高于它。
4. **品红饰边**：非模拟器伪影。`addLabSet` 背景试剂架 7 瓶高饱和原色
   含 0xEC4899（品红）/0x7C3AED（紫），以 transparency 0.45 的玻璃
   材质整瓶发色；DIY 台面架瓶用 `reagentHex` 原色（含酚酞粉）。
5. **台面发青过曝**：bench roughness 图均值 ≈0.38 偏镜面，DIY 台面另叠
   clearCoat 0.75 + reflective 0.42 + 青绿光带 emissive 0.9、窗光板
   emissive 0.95；ceramic albedo 均值 (241,242,240) 近白同理裁切。

## 修复（引擎层统一，非单场景）

改动文件 4 个：`True3DEngine.swift`、`SceneControllers3D.swift`、
`DiyBench3D.swift`、`Apparatus3D.swift`（均在 chem-app/ios/ChemLab/）。

| 参数 | 前 | 后 |
|---|---|---|
| 玻璃 diffuse | 近白 albedo 贴图 | 中明度蓝灰 0x6E93A3（变体 0x7E9AA4/棕 0x8A5A28） |
| 玻璃 roughness | 贴图 ≈0.047 | 标量 0.18（变体 ≥0.28），normal 强度 0.35 |
| 玻璃 transparency | 0.20（磨砂 0.48/棕 0.38） | 0.14（磨砂 0.30/棕 0.32）；中心有效 alpha≈0.07、边缘≈0.31 |
| 玻璃 reflective / clearCoat | 0.55 / 1.0（变体 0.75/0.9） | 0.18 / 0.35 |
| 玻璃着色器 rim/strip（前壁） | 0.72 / 0.55 | 0.22 / 0.14（后壁 0.42/0.30→0.12/0.07，磨砂/棕同步压） |
| 液体 roughness/clearCoat/reflective | 0.05 / 1.0 / 0.45 | 0.24 / 0.35 / 0.15 |
| 液体 emission / alpha 封顶 | 0.05 白纱下无身份 / 0.62 | 0.10 本色自发光 / 0.68，setColor 去双乘 |
| 液体着色器 | 深处 ×0.68、浅处 ×1.06、白面光 0.30 | 深处饱和 1.55×0.60、浅处 ×0.92、白面光 0.10 |
| 近无色试剂 | 0xE0F2FE alpha 0.38~0.42 | 淡青体色 0x8FC3DC~0x9CC8DC alpha 0.52~0.54（渲染可见性着色，标签仍标真实名称） |
| HDR 自动曝光上限 | +1.2EV | +0.35EV |
| 10 套光照预设 | key≤1380 rim≤820 IBL≤0.72 bloom≤0.44 blur≤11 exposure≤0 | key×0.84（≤1159）rim×0.72（≤590）fill×0.75 IBL×0.68（≤0.49）glowAlpha×0.60 bloom×0.62（≤0.24）threshold≥0.86 blur≤6 exposure−0.13（gas −0.10→−0.23） |
| 背景架瓶 | 高饱和原色含品红、transparency 0.45 | 低饱和深色调（无品红/紫原色）、0.32；DIY 架瓶 backdropHex 向灰蓝混 55%（台面放置试剂仍原色保身份） |
| 窗光板/光带/通风橱灯 emissive | 0.85~0.95 | 0.32~0.38，色 0x9FC4CE |
| 台面 | roughness 图 0.38 / DIY clearCoat 0.75 reflective 0.42 | 标量 0.62 乘色压暗 / clearCoat 0.25 reflective 0.15 |
| ceramic / 刻度环 | 近白 albedo / 白 emissive 0.38 | 乘色 0xAEB9BC roughness 0.42 / 0xD7E3E8 emissive 0.10 |

渲染分层与深度策略未动（玻璃后壁→离子→液体→液面→玻璃前壁→标签），
气泡粒子（白环）保留——液体压暗后白环恢复对比。性能红线未动：
60fps 封顶、MSAA≤2x、阴影≤1024 采样 8、HDR/Bloom 随发热降档；
无资产增删、无包体变化（纯参数/着色器常量）。

## 覆盖计数

- 实验场景配置 111 个（Experiment3D `exp-` 计数 111）全部经
  `Chem3D.material/liquidMaterial/makeStage` 引擎层，统一生效；
  DIY 台面（111 实验，diy_bench_audit 总计 experiments=111）经
  bench/electrochemistry 预设 + 同引擎材质，统一生效。
- 工业/分子/微观预设同表缩放；AtomStage 共用 makeStage，
  maximumExposure 封顶对其同样生效（防辉光裁切，可能略暗，待点验）。

## 验证

- 本机无 Xcode/swiftc，未编译；静态核对 + 脚本：
  - `scripts/check_3d_routing.py` OK（models 172 / scenekit 156）。
  - `scripts/diy_bench_audit.py` exit 0（111 实验全覆盖）。
  - `scripts/check_chemx_ios_visible_text.py` 硬指标 occ=10，
    均为既有 Calculator/Questions 等文件条目，非本线改动引入。
  - 静态曝光审计：10 预设 key max 1159、rim max 590、
    bloom max 0.24、blur max 6、IBL max 0.49、exposure max −0.13、
    maximumExposure 0.35，全部在 cap 内。
- 待 CI 编译 + Victoria 真机点验：气体收集（锥形瓶液面/气泡/集气瓶
  气体充填）、滴定变色、沉淀、电化学、DIY 台面架瓶与台面；
  确认不过暗（尤其 titration exposure −0.13、AtomStage 辉光）。
