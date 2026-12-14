# 化境ChemX · 安卓原生端

Kotlin + Jetpack Compose，包名 `com.tifen.chem`，版本 1.0.0，minSdk 26 / targetSdk 34。
原创 UI：深色底 + 青绿渐变大卡片、圆角胶囊搜索、彩色圆角宫格、卡片列表、胶囊筛选；
动画：spring 按压回弹、列表错峰淡入上移、页面平滑转场、收藏星标弹跳、周期表格子点按缩放。

## 功能
首页（化合物搜索直达 / 六宫格 / 公式与知识点横幅 / 常用化合物横滑 / 常用实验）、
化合物查询与详情、实验方法与详情、反应方程式（分类+类型双筛选）、
计算工具箱 18 个工具（摩尔质量、配平/离子检查、pH、浓度稀释、平衡/三段式、溶解度沉淀、滴定、气体、氧化还原、物质的量、最简式、产率纯度、速率、反应热、电化学、缓冲、混合气体、晶胞密度；带例题、分步解答、易错提醒、结果复制）、
元素周期表（18 列 + 镧锕系两行、分类配色、详情与相邻跳转）、
计算公式、知识点（册→章→考点三级展开+搜索）、四类收藏（SharedPreferences 持久化）。
底部导航：首页 / 化合物 / 实验 / 周期表 / 收藏。

## 数据
`app/src/main/assets/chem-data.json`，schema 见任务说明；
CI 构建前从 `chem-app/shared/chem-data.json` 同步覆盖。
元素质量优先读 assets，缺失时计算器有内置常用元素兜底。

## 真 3D 资产
`app/src/main/assets/textures3d/`（41 张 PBR 贴图）与
`app/src/main/assets/models3d/`（20 件 OBJ 仪器模型 + materials.mtl）。
实验场景优先用 OBJ 本体（自写解析器生成 GLES3 网格、几何缓存共享），
液体/火焰/粒子/高亮等动态层程序化叠加，资产缺失时整件回退程序化建模。

## 构建
`./gradlew assembleRelease`（JDK 21，SDK 34）。release 用 debug keystore 签名。
CI：`.github/workflows/chem-android.yml`，artifact `ChemLab-apk`，Release 标签 `chem-latest`。
