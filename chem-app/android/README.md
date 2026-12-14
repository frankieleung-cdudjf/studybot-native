# 化境 ChemRealm · 安卓原生端

Kotlin + Jetpack Compose，包名 `com.tifen.chem`，版本 1.0.0，minSdk 26 / targetSdk 34。
原创 UI：深色底 + 青绿渐变大卡片、圆角胶囊搜索、彩色圆角宫格、卡片列表、胶囊筛选；
动画：spring 按压回弹、列表错峰淡入上移、页面平滑转场、收藏星标弹跳、周期表格子点按缩放。

## 功能
首页（化合物搜索直达 / 六宫格 / 公式与知识点横幅 / 常用化合物横滑 / 常用实验）、
化合物查询与详情、实验方法与详情、反应方程式（分类+类型双筛选）、
摩尔质量计算器（括号/结晶水解析、元素组成与质量分数）、
元素周期表（18 列 + 镧锕系两行、分类配色、详情与相邻跳转）、
计算公式、知识点（册→章→考点三级展开+搜索）、四类收藏（SharedPreferences 持久化）。
底部导航：首页 / 化合物 / 实验 / 周期表 / 收藏。

## 数据
`app/src/main/assets/chem-data.json`，schema 见任务说明；
CI 构建前从 `chem-app/shared/chem-data.json` 同步覆盖。
元素质量优先读 assets，缺失时计算器有内置常用元素兜底。

## 构建
`./gradlew assembleRelease`（JDK 21，SDK 34）。release 用 debug keystore 签名。
CI：`.github/workflows/chem-android.yml`，artifact `ChemLab-apk`，Release 标签 `chem-latest`。
