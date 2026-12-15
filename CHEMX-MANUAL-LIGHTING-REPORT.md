# 化境 ChemX 慢工线 B：逐场景调光 + 材质/着色器（2026-12-15）

分支 `chemx-manual-lighting-1215`（基于集成线 fd8e8aed），仅 iOS Swift
渲染/光照文件，未动模型资产与数据，未 push、未合 main、未出包。
无 Xcode，未真编译；已做括号平衡与 pbxproj 未改动检查（无新增文件，
无需改 pbxproj）。着色器为运行时编译，须真机/CI 首编译验证。

## 1. 玻璃定制 shader modifier（ChemShaderKit.applyGlass）
- Fresnel 边缘高光：pow(1-NdotV,3) 边缘辉光 + pow(…,1.6) 软边 alpha 整形。
- 透射感近似：基础 transparency 0.15→0.20，着色器把中心有效 alpha
  压到 ≈0.08（看清溶液内离子）、边缘抬到 ≈0.48（壁厚/轮廓可读），
  厚壁区向玻璃色染色 35%。
- 环境反射：两条假摄影棚柔光箱条形反射（pow24 主条 + pow48 副条），
  叠加既有 environment_lab 反射与 clearCoat。
- 双层壁：glassNode 后壁换冷暗档（边缘辉光 0.42、中心系数 0.34、
  边缘系数 1.65、条形 0.30），前壁亮锐档（0.72/0.40/2.40/0.55）；
  磨砂玻璃（0.30/0.88/1.45/0.18）、棕色玻璃（暖边 0.55）、汞柱
  （弱边、不整形 alpha）各有参数。常量嵌字符串，材质 clone 不丢参。

## 2. 液体体积感（applyLiquid）
- 深度衰减：geometry varying 传局部 Y，LiquidHandle.configure 按容器
  真实内壁底/满液面重嵌常量（setFill 逐帧不换串不重编译）；深处
  亮度 ×0.68、饱和 ×1.38、alpha ×1.12，浅层 ×1.06/×1.08/×0.94，
  pow(h,0.75) 过渡。
- 液面高光环：法线朝上区（smoothstep 0.82–0.97）Fresnel^2.4 高光，
  本体色 0.10+0.55F + 白色 0.30F。
- 弯月面：倾斜法线带（0.22–0.60 且近液面 h>0.55）亮带 0.38，
  模拟爬壁反光圈；与既有凹弯月面几何对齐。

## 3. 金属电极拉丝/各向异性感（applyBrushedMetal）
- 沿局部 X 双频细纹（190/47 rad·unit⁻¹）调制 roughness ±0.065/±0.035，
  条形反射（pow18）被细纹打碎拉长，边缘 Fresnel 本体色回亮 0.20。
- 覆盖 copper/zinc/brushed_steel/platinum/iron（强度 1.0）、
  lead_plate/graphite（0.55）、cast_iron（0.35）；纯色金属
  metalness≥0.85 且 roughness≥0.18 自动挂（镁条 0.9，银镜豁免）；
  电极构建处对石墨/镁保底补挂。platinum/iron/lead_plate 新增环境反射。

## 4. 逐场景光照预设（ChemLightingPreset 数据表，10 套）
暗场三点光（暖主光唯一投影 + 冷补光压暗 + 青绿轮廓勾边）+ 场景
点光（无阴影，衰减 0.5–8.5）+ 低 IBL + 中央微辉光背景（色/强度/
中心高逐场景）+ 雾效景深 + 双层接触阴影（外晕 0.85 + 内核 1.0，
中心 alpha 0.66）。分发：实验按 template/category/heating
（电化学/气体/加热/滴定/分离/平衡/通用台），虚拟实验按 kind，
分子、微观钻进（电化学微观用 电化学档）、工业各一套。
关键差异：电化学轮廓 820 青 + 琥珀点光 15 + Bloom 0.40/阈值 0.78；
气体补光 300/IBL 0.62 保气泡可读；加热主光 1020 转暖 + 橙点光 30 +
Bloom 0.44/0.72 + 暗角 0.50；滴定最亮（主光 1380/补光 380/IBL 0.72/
曝光 0/Bloom 0.18）保刻度与终点变色；分子雾 9–22、阴影覆盖 3.6；
工业雾 16–38、阴影覆盖 9.0。基准台：主光 1250、补光 185、轮廓 660、
IBL 0.78→0.55、雾 13–30 指数 1.6、曝光 -0.15。

## 5. Bloom/暗角/曝光/色调映射
Bloom 阈值 0.75→0.82（基准），只让自发光（电子/火焰/表盘/导线）
起辉，玻璃高光不糊白雾；强度 0.32、模糊半径 9；暗角 0.42/0.62；
曝光 -0.15（范围 -0.7…1.2）。HDR/Bloom 仍随发热/低功耗关闭。

## 6. 表盘/数显自发光（Chem3D.displayMaterial）
贴图同作 diffuse+emission + 清漆玻璃盖 + 着色器中心辉光/边缘压暗：
指针表盘暖背光 emission 0.45→0.85，pH 数显冷背光 0.95，
直流电源 0.7→1.05，天平数显 0.8→1.0。导线接通辉光 0.35→0.62，
电子球 emissive 0.9→1.5（实验/虚拟两处），断开熄灭不变。

## 红线
60fps 硬封顶（configure + 工业页双处 min(…,60)）；MSAA ≤2x 硬封顶
（调用方传 4x 也压回）；阴影图 ≤1024、采样 8、唯一投影光；
发热降档保留并新增 critical 发烫时新建材质不挂着色器
（RenderSettings.shaderEffectsEnabled）；外观三档、周期表竖屏未动；
包体无上限但本线未加资产，质感靠着色器不靠堆贴图。

## macOS（Mac Catalyst 同源）适配点
全部为 SceneKit 跨端 API（shaderModifiers/SCNLight/SCNCamera
bloom/vignetting/fog），无 iOS 专有 API；光照/雾效按世界距离、
辉光为背景渐变贴图，大屏窗口只拉伸渐变不放大参数、不崩；
帧率/MSAA 封顶双端一致。注意：当前 ChemLab pbxproj 无
SUPPORTS_MACCATALYST（SDKROOT=iphoneos），Catalyst 开关需集成线
开启，本线未改 pbxproj。

## 诚实缺口
- 无 Xcode 未真编译：Swift 语法仅括号平衡 + 人工审查；着色器
  （#pragma declaration varying、_surface.diffuseTexcoord 等字段）
  运行时编译，首编译/真机若字段名不符会表现为材质异常，需 CI 验证。
- 参数为按参考视频描述的推算值，未真机逐场景目视调校；玻璃中心/
  边缘 alpha、Bloom 阈值、点光强度是最可能需真机微调的三处。
- 各向异性为条形高光+细纹近似（SceneKit PBR 无原生 anisotropy），
  非真 BRDF；透射为 alpha 整形近似，无真实折射/焦散。
- 着色器在 critical 发烫时只对新建材质生效，已打开场景不热切换。
