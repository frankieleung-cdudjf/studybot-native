# 化境ChemX 真 3D 资产库

原创程序化生成的 PBR 贴图、实验室 IBL 环境图与精细仪器 OBJ 模型库，
由 `generate_assets.py` 以固定种子生成，可完全复现（numpy + Pillow）。

- 贴图：62 张 4096×4096（18 种材质）
- 模型：25 件 OBJ，共 534,089 顶点 / 983,556 面
- 环境图：environment_lab.png 4096×2048 等距柱状暗场实验室（IBL：窗光+顶灯条）
- 全部文件总字节：233,462,216（约 233.5 MB）

## 目录

```
textures/            <name>_albedo/_normal/_roughness[/_metalness].png
models/              25 件 .obj + materials.mtl（贴图路径 ../textures/…）
environment_lab.png  实验室环境图（IBL / 反射探针）
contact-sheet.png    预览拼图
manifest.json        机器可读清单：计数、字节、校验、运行时引用映射
generate_assets.py   生成器（python3 generate_assets.py 重新生成全部）
```

## 贴图约定

- albedo / normal 为 RGB，roughness / metalness 为单通道灰度（L）。
- 法线为切线空间 OpenGL Y+，由高度场中心差分求导生成，非纯色占位。
- 金属（拉丝钢/铸铁/铜/锌）另带 metalness 图，氧化/锈蚀区金属度降低。
- 拉丝与木纹方向沿纹理 V 轴：映射到回转体/杆件时沿其轴向。
- paper_label 为整面版式（边框+横线），UV 按 0..1 整面使用。
- glass 的 albedo 近白，靠运行时 transmission/opacity 呈现玻璃质感；
  粗糙度图含指纹脊纹与微划痕，法线含对应凹凸。

## 材质表

| 材质 | 中文 | 贴图 | 用途 |
|---|---|---|---|
| bench | 深色实验台石材 | albedo/normal/roughness | 实验台面/舞台大面，深色哑光+抛光微反射，衬托发光粒子 |
| brushed_steel | 拉丝不锈钢 | albedo/normal/roughness/metalness | 铁架台杆、夹具、天平梁柱、金属件 |
| cast_iron | 铸铁 | albedo/normal/roughness/metalness | 铁架台底座、铁圈、重型支架 |
| glass | 玻璃 | albedo/normal/roughness | 全部玻璃器皿（配合透明/折射材质，albedo 近白，极干净） |
| rubber | 橡胶 | albedo/normal/roughness | 胶头滴管胶帽、塞子、垫脚、软管、导线绝缘皮 |
| ceramic | 陶瓷釉面 | albedo/normal/roughness | 坩埚、蒸发皿、研钵、燃烧匙 |
| cork | 软木 | albedo/normal/roughness | 瓶塞、圆底烧瓶垫圈、夹子衬垫 |
| copper | 铜 | albedo/normal/roughness/metalness | 铜电极、导线、酒精灯灯芯座、铜片 |
| zinc | 锌 | albedo/normal/roughness/metalness | 锌电极、锌粒/锌片（锌花晶面） |
| teal_plastic | 青色塑料 | albedo/normal/roughness | 活塞手柄、试剂瓶盖、塑料夹具、洗瓶、电源外壳 |
| paper_label | 纸标签 | albedo/normal/roughness | 试剂瓶标签、温度计刻度背板（UV 整面 0..1） |
| wood | 木材 | albedo/normal/roughness | 天平台座、试管架、木垫块 |
| liquid | 液体（可染色） | albedo/normal/roughness | 电解液/溶液液面：波纹+微气泡，multiply 着色复用 |
| graphite | 石墨 | albedo/normal/roughness/metalness | 石墨电极棒、碳棒（层状鳞片半金属） |
| platinum | 铂 | albedo/normal/roughness/metalness | 铂电极/铂丝（亮冷银低粗糙度） |
| iron | 铁 | albedo/normal/roughness/metalness | 铁电极、铁钉镀件（细锈雀斑+划痕露亮铁） |
| lead_plate | 铅极板 | albedo/normal/roughness/metalness | 铅蓄电池极板膏体（PbO2 正极用 tint 变体） |
| agar_gel | 琼脂凝胶 | albedo/normal/roughness | 盐桥琼脂芯、凝胶电解质 |

运行时另有变体材质（复用贴图 + 因子，见 materials.mtl 与
manifest.json 的 runtime_materials）：frosted_glass（磨口）、amber_glass（棕色瓶）、
liquid_blue / liquid_amber（液体，贴图 liquid）、dark_marking（刻度）、
mercury_red（红液）、lead_dioxide（PbO2 正极，贴图 lead_plate 着色）。

## 模型表

| 模型 | 中文 | 顶点 | 面 | 尺寸 m (x×y×z) | 说明 |
|---|---|---:|---:|---|---|
| beaker | 烧杯 | 5,922 | 11,176 | 0.091×0.105×0.084 | 250 mL 双壁玻璃烧杯：壁厚 1.6 mm、卷边口、导流嘴、正面弧形刻度 |
| test_tube | 试管 | 8,494 | 16,896 | 0.024×0.149×0.024 | 圆底双壁试管：半球底、外翻卷边口 |
| conical_flask | 锥形瓶 | 18,493 | 36,408 | 0.084×0.146×0.084 | 250 mL 锥形瓶：锥体双壁、圆肩过渡、直颈卷边、刻度 |
| round_flask | 圆底烧瓶 | 20,558 | 40,224 | 0.100×0.155×0.100 | 球体双壁圆底烧瓶 + 直颈磨口 + 软木垫圈 |
| volumetric_flask | 容量瓶 | 20,994 | 41,376 | 0.078×0.187×0.078 | 平底梨形瓶体、细长颈、颈部标线环、磨口玻璃塞 |
| burette | 滴定管 | 93,285 | 167,500 | 0.044×0.610×0.028 | 50 mL 酸式滴定管：长管双壁、51 道刻度环几何、活塞、尖嘴、上口喇叭 |
| funnel | 漏斗 | 16,416 | 30,912 | 0.096×0.146×0.096 | 60 度锥形漏斗：双壁锥体、卷边、长颈管、内壁导流棱 |
| sep_funnel | 分液漏斗 | 33,883 | 65,580 | 0.078×0.239×0.078 | 梨形分液漏斗：双壁球体、上口磨口塞、下活塞与尖嘴管 |
| gas_jar | 集气瓶 | 11,198 | 21,504 | 0.092×0.206×0.092 | 厚壁集气瓶：磨口瓶口、毛玻璃盖片带提钮、底座环 |
| reagent_bottle | 试剂瓶 | 15,579 | 30,824 | 0.069×0.153×0.069 | 棕色细口试剂瓶：圆肩、磨口塞、正面纸标签弧面片 |
| condenser | 冷凝管 | 12,525 | 19,008 | 0.128×0.380×0.047 | 直形冷凝管：内管贯通、外套管双壁、上下斜支管带宝塔纹、磨口接头、冷却水层 |
| alcohol_lamp | 酒精灯 | 28,102 | 53,856 | 0.150×0.106×0.080 | 玻璃灯体带燃料液面、铜灯芯座、棉灯芯焦头、旁置玻璃灯帽 |
| stand | 铁架台 | 22,757 | 37,656 | 0.310×0.655×0.210 | 实验台面石材板（可隐藏分组）+ 铸铁底座（叠层）+ 不锈钢杆 + 铁圈 + 双爪夹（螺杆螺纹/翼形旋钮/软木衬垫） |
| crucible | 坩埚 | 17,374 | 34,176 | 0.144×0.056×0.076 | 陶瓷坩埚：厚壁锥杯、釉面带、旁置带提钮坩埚盖 |
| evaporating_dish | 蒸发皿 | 16,021 | 31,872 | 0.124×0.042×0.119 | 浅口陶瓷蒸发皿：双壁弧面、导流嘴、底足环 |
| thermometer | 温度计 | 22,818 | 42,720 | 0.018×0.321×0.017 | 红液温度计：玻璃杆、感温泡、红色液柱、纸刻度背板与刻度齿、顶部挂环 |
| dropper | 胶头滴管 | 25,542 | 49,632 | 0.027×0.184×0.027 | 玻璃滴管：锥形尖嘴双壁、管内液柱、橡胶胶帽带防滑棱 |
| mortar | 研钵 | 28,954 | 57,216 | 0.259×0.067×0.126 | 陶瓷研钵：厚壁碗、底足、导流嘴；旁置斜放研杵（杵头+柄） |
| balance | 托盘天平 | 68,444 | 119,084 | 0.436×0.317×0.150 | 托盘天平：木底座、钢立柱、横梁、指针刻度盘、双盘三链悬挂、调平螺脚、砝码组 |
| cell | 原电池 | 15,431 | 25,668 | 0.116×0.217×0.116 | 铜锌原电池：玻璃槽、电解液、锌片/铜片电极、盐桥 U 形管带棉塞、导线与接线柱 |
| salt_bridge | 盐桥 | 10,792 | 20,136 | 0.122×0.147×0.018 | 倒 U 形玻璃盐桥：双壁感管体、琼脂凝胶芯、两端棉塞与磨口塞环 |
| graphite_electrode | 石墨电极 | 5,267 | 9,984 | 0.184×0.170×0.061 | 石墨棒电极：圆头碳棒、铜导线、鳄鱼夹与绝缘手柄 |
| iron_nail | 铁钉 | 4,889 | 9,216 | 0.021×0.115×0.021 | 铁钉：尖头钉身、扁圆钉头，上半段镀铜层与液面分界环 |
| lead_acid_cell | 铅蓄电池 | 3,240 | 2,376 | 0.154×0.186×0.100 | 铅蓄电池单格：透明槽、Pb/PbO2 网格极板组、隔板、硫酸电解液与接线柱 |
| dc_power_supply | 直流电源 | 7,111 | 8,556 | 0.196×0.135×0.171 | 学生直流电源：机箱、电压表盘、调节旋钮、正负接线柱与电源开关 |

## 模型约定

- 单位米，Y 轴向上，原点在底座中心（滴管液滴、铁架台台面板略低于原点）。
- 回转体分段 144–192（SEG_SCALE=1.5 加密，尺寸/原点/部件名不变）；玻璃器皿为双壁剖面（壁厚 + 卷边/磨口），非单面壳。
- 刻度为真实几何：滴定管 51 道刻度环 + 长刻度弧带，其余器皿为弧形刻度齿。
- 每个部件为独立分组（g），材质以 usemtl 引用 materials.mtl；
  铁架台的 bench_top_slab 分组可按场景需要隐藏。
- UV 为每部件 0..1（标签弧面整面映射）；如需统一纹理密度可在运行时调 repeat。

## 运行时接入提示

1. 加载 models/*.obj + materials.mtl，贴图按 ../textures/ 相对路径解析；
   若引擎不支持 MTL 的 map_Pr/map_Pm/norm 扩展，按 manifest.json 的
   runtime_materials 映射手动绑定 albedo/normal/roughness/metalness。
2. environment_lab.png 作为等距柱状 IBL 环境（场景环境光/反射）。
3. glass/frosted_glass/amber_glass/liquid_* 建议用 transmission + IOR +
   thickness（参数在 manifest），无透射管线时退回 opacity 混合。
4. 运行时资产引用：基础贴图经 materials.mtl 绑定到模型材质
   （bench 经铁架台台面板分组），环境图经 manifest 的 ibl 槽位引用；
   contact-sheet / README / manifest 为预览与文档，不进运行时包。
