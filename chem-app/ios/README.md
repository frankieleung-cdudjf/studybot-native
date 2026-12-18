# 化境ChemX · iOS 原生端

独立高中化学专项 App（SwiftUI），与 StudyBot 完全分离。

- 显示名：化境ChemX（App 内标题「化境ChemX」）；Bundle ID `com.tifen.chem`；版本 1.6.1；最低 iOS 16（iPad 第9代 iPadOS 16.6.1 可装；Mac Catalyst 最低 macOS 15 不变）
- 工程：`ChemLab.xcodeproj`（scheme `ChemLab`），由 `gen_pbxproj.py` 生成
  （确定性 UUID、经典 group；改 Swift 文件清单后重跑该脚本）
- 图标：`make_icon.py` 生成的原创 1024 PNG（橙红渐变 + 试管 + 原子轨道椭圆与电子点）；启动图同款 Logo
- 数据：`ChemLab/Resources/chem-data.json`，源文件为
  `chem-app/shared/chem-data.json`，合入/构建前同步副本；
  CI（`.github/workflows/chem-ios.yml`）构建时若 shared 真数据存在会自动覆盖同步
- 真 3D 资产：`ChemLab/Resources/Textures3D/`（41 张 PBR 贴图）与
  `ChemLab/Resources/Models3D/`（20 件 OBJ 仪器模型 + materials.mtl）
  均以文件夹引用打包；实验场景优先用 OBJ 本体（ModelIO 加载、材质名
  校验失败回退自写解析器），液体/火焰/粒子/高亮等动态层程序化叠加，
  资产缺失时整件回退程序化建模
- CI：push main 且 `chem-app/ios/**` 变更时，macos-15 + Xcode 16 未签名
  archive 打包 IPA，artifact 名 `ChemLab-ipa`，发布到 `chem-latest` 标签
  （allowUpdates，不碰 StudyBot 的 `latest-v9`）
- macOS：Mac Catalyst 同源（最低 macOS 15，⌘1...⌘5 切 Tab、菜单栏切外观、
  鼠标拖拽 orbit），CI `.github/workflows/chem-macos.yml` 出未签名
  `ChemLab-macOS.zip` 发布到 `chem-mac-latest`；详见 `MACOS-CATALYST.md`

## 功能

底部 Tab：首页 / 化合物 / 实验 / 周期表 / 收藏。

- 首页：胶囊搜索（回车直达化合物结果）、六宫格入口、计算公式与知识点横幅、
  常用化合物横滑、常用实验列表
- 化合物：分类胶囊动态筛选 + 搜索 + 详情（外观/性质/用途/危害/高考要点/相关反应）+ 收藏
- 实验方法：分类筛选 + 难度星级 + 详情（目的/原理/仪器/编号步骤/现象/结论/误差/安全/考点）+ 收藏
- 反应方程式：无机/有机 + 类型双筛选 + 搜索 + 卡片收藏
- 计算工具箱（18 个工具）：摩尔质量、方程式配平/离子方程式检查、氧化还原电子转移、
  物质的量综合、最简式/分子式推断、产率与纯度、pH、浓度/稀释、平衡常数/转化率/三段式、
  溶解度/沉淀、滴定、缓冲溶液、气体摩尔体积、混合气体十字交叉、反应速率、反应热、
  电化学法拉第、晶胞密度；每工具带模式切换、例题一键填入、分步解答、单位、
  易错提醒与中文错误提示，结果可复制（ChemCalculators*.swift 引擎 + CalculatorToolsView 目录）
- 元素周期表：18 列网格、镧锕系单独两行、分类配色、搜索高亮、点按详情
- 计算公式：分类筛选 + 搜索 + 表达式/变量/备注/例题卡片 + 收藏
- 知识点：册 → 章 → 考点三级展开，考点搜索与详情
- 我的收藏：化合物/实验/方程式/公式四类，UserDefaults 持久化

视觉：深色底 + 青绿渐变大卡片（App 内品牌色青绿，Logo/启动图橙红） + 彩色圆角宫格 + 胶囊搜索/筛选（原创文案与图标）；
spring 弹性转场、卡片按压缩放回弹、列表错峰淡入上移、星标弹跳、周期表格子点按缩放；
毛玻璃材质仅用于导航/Tab/重点控件，内容区标准材质。适配深色模式、安全区、
44pt 热区与 Dynamic Type；大列表 LazyVStack 懒加载。
