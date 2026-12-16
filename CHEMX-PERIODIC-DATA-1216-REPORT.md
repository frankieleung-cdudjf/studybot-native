# 化境 ChemX 安卓整改线D：周期表课本数值全量（2026-12-16）

分支：`chemx-android-periodictable-data-1216`（基于 github/main `471970f8`）
范围：只做数据与数值展示字段接入；未改 3D 引擎、方程式解析、周期表网格布局
（18 族竖屏完整可见由线C负责）。与线C同文件 `Periodic.kt` 仅改
`ElementCell` 格内数值渲染、`ElementDetailScreen` 详情字段、`trendValue`
数据源三处，未动 `PeriodicScreen/PeriodicGrid` 布局与横竖屏逻辑。

## 现状核查（改前）

- `chem-data.json` 元素 118/118 齐全（Z 1–118 无缺号），已有
  `mass/group/period/category/electronConfig/block/metallicity/
  electronegativity(94)/atomicRadiusPm(93)/firstIonizationEnergyKJ(103)`。
- 缺失：价电子排布、电子层排布、常见化合价、价电子数（字段不存在）。
- 安卓 `Data.kt` 只解析子集，`block/metallicity/atomicRadiusPm/
  firstIonizationEnergyKJ/redoxTrend` 在 JSON 里有却被丢弃，详情页改用
  `Periodic.kt` 内置精选表（与 JSON 数值不一致，如 H 半径 53 vs 25 pm）。
- 格内相对原子质量旧条件 `cell >= 46.dp`，手机横屏格约 34dp、竖屏更小，
  永不显示——这正是「格内只有序数+符号」的根因。

## 数据口径（禁止编造，缺失保留 null，UI 显示「—」）

- 相对原子质量 `massText`：人教版附录元素周期表数值，与 IUPAC/CIAAW
  简化标准原子量一致（Fe 55.845、Cu 63.546、Zn 65.38、Ag 107.87、
  Au 196.97、U 238.03）；保留课本尾零（Cr 52.00、Na 22.990、I 126.90）。
  无稳定同位素 34 个元素按课本方括号标最长寿命同位素质量数：
  Tc[98] Pm[145] Po[209] At[210] Rn[222] Fr[223] Ra[226] Ac[227]
  Np[237] Pu[244] Am[243] Cm[247] Bk[247] Cf[251] Es[252] Fm[257]
  Md[258] No[259] Lr[266] Rf[267] Db[268] Sg[269] Bh[270] Hs[277]
  Mt[278] Ds[281] Rg[282] Cn[285] Nh[286] Fl[289] Mc[290] Lv[293]
  Ts[294] Og[294]。注：IUPAC 2021 表 Tc 作 [97]、Ts 作 [293]，
  此处从课本 [98]/[294]，详情页注明方括号含义。
  数值字段 `mass` 未改（计算器继续用），`massText` 与其数值差 <0.005（脚本断言）。
- 价电子排布 `valenceConfig` + 价电子数：由基态电子排布按课本规则导出
  （主族 ns/np；副族/VIII/IB/IIB 含 (n-1)d 且不带填满的 f¹⁴；
  镧系/锕系含 (n-2)f）。如 Fe 3d⁶4s²、Cu 3d¹⁰4s¹、Zn 3d¹⁰4s²、
  Ag 4d¹⁰5s¹、Au 5d¹⁰6s¹、Hf 5d²6s²、U 5f³6d¹7s²、Cl 3s²3p⁵。
- 电子层排布 `shellConfig`：展开稀有气体芯按主量子数求和，如
  Na「K2 L8 M1」、Fe「K2 L8 M14 N2」；脚本断言各层和 == Z（118/118）。
- 常见化合价 `oxidationStates`：高中常用氧化态，主要价态在前
  （Fe +3、+2；Cu +2、+1；Cl -1、+1、+3、+5、+7）。
  He/Ne/Ar 标「0（无常见化合物）」；Rf–Og 无已知常见化合价，
  只标「无已知常见化合价（预测+X）」，不冒充实测。
- 电负性（Pauling）94/118、原子半径 93/118、第一电离能 103/118：
  沿用既有精选值。缺失保留 null：电负性缺 He/Ne/Ar/Pm/Eu/Tb/Yb/Rn/
  Lr/Rf–Og（Pm/Eu/Yb 只有 1.1–1.2 区间、无可靠单值，不填）；
  半径缺 At/Fr/Cm–Og；电离能缺 Rf–Og。半径为经验/共价近似 pm，
  详情页注明不同定义数值不同；电离能 kJ/mol 取整。
- 分区 `block`（s/p/d/ds/f 区）、族/周期、金属/非金属/类金属/稀有气体
  分类沿用既有字段并接入安卓；仅修正 Lv/Ts/Og 的 `metallicity`
  由无依据的「金属」改为「未知（预测…）」。

## 展示接入

- 格内（`ElementCell`）：相对原子质量任何格宽都显示（`massText` 原样，
  含 [98]）；字号分档（≥46dp:8.5sp / ≥30dp:7sp / <30dp:5sp）。
  格 <38dp 时省中文名（详情/搜索仍有），保序数+符号+质量三行不裁切；
  竖屏 18 族完整（格约 19–21dp）时为 5sp/9.5sp/5sp 三行。
  递变色阶开启且格 ≥34dp 时底行改显递变数值（原行为保留）。
- 详情页：相对原子质量（+方括号说明）、周期/族/分区/区、分类、
  价电子排布、价电子数、电子层排布、基态电子排布、常见化合价、
  电负性、原子半径、第一电离能、递变规律、性质、数据口径；
  缺失显示「—（无可靠…）」。颜色全走 Palette，深/浅/跟随系统三档可读。
- 递变色阶半径/电离能改优先读 JSON 全量数据，内置表仅兜底，
  与详情页数值统一。搜索（符号/中文名/英文名/序数）未改，兼容。

## 文件

- `chem-app/shared/chem-data.json`（源）、
  `chem-app/android/app/src/main/assets/chem-data.json`、
  `chem-app/ios/ChemLab/Resources/chem-data.json`：
  三份逐字节一致（CI 由 shared 同步另两份，故三份同改防漂移；
  iOS 解码忽略新增键，`valenceElectrons` 可被其现有字段读到。
  iOS 另有 `valenceDistribution/electronShells/commonValence` 字段名，
  本线未做别名，iOS 详情数值接入不在本线范围）。
  每元素新增 5 字段：`massText/valenceConfig/valenceElectrons/
  shellConfig/oxidationStates`，JSON 格式（indent=1）不变，diff 只含新增行。
- `chem-app/android/.../Data.kt`：`ChemElement` 新增 8 字段并解析。
- `chem-app/android/.../Periodic.kt`：格内/详情/递变数据源（见上）。
- `chem-app/tools/periodic_data.py`：可复现补数+校验脚本
  （`--write` 补全三份 JSON，`--check` 只校验计数/抽查/断言）。

## 验证（未真机验收）

`python3 chem-app/tools/periodic_data.py --check` 通过：
118/118 齐全无缺号；massText/valenceConfig/shellConfig/oxidationStates
均 118/118 非空；电负性 94、半径 93、电离能 103（缺失清单见上）；
方括号 34 个；电子层和=Z、价电子排布/数一致、massText 与 mass 一致
三项断言 118/118；三份 JSON 合法且逐字节一致。

抽查（Z 符号 质量 价电子排布 电子层 化合价 电负性 半径 电离能）：
H 1.008 1s¹ K1 +1、-1 2.2 25 1312；C 12.011 2s²2p² K2 L4 -4、+2、+4
2.55 70 1086；O 15.999 2s²2p⁴ K2 L6 -2、-1 3.44 60 1314；
Na 22.990 3s¹ K2 L8 M1 +1 0.93 180 496；Cl 35.45 3s²3p⁵ K2 L8 M7
-1、+1、+3、+5、+7 3.16 100 1251；Fe 55.845 3d⁶4s² K2 L8 M14 N2
+3、+2 1.83 140 763；Cu 63.546 3d¹⁰4s¹ K2 L8 M18 N1 +2、+1 1.9 135 746；
Zn 65.38 3d¹⁰4s² K2 L8 M18 N2 +2 1.65 135 906；
Ag 107.87 4d¹⁰5s¹ K2 L8 M18 N18 O1 +1 1.93 160 731；
Au 196.97 5d¹⁰6s¹ K2 L8 M18 N32 O18 P1 +3、+1 2.54 135 890；
U 238.03 5f³6d¹7s² K2 L8 M18 N32 O21 P9 Q2 +6、+5、+4、+3 1.38 175 598；
Tc [98]、Pm [145] 方括号原样。

编译：本机有 JDK 21 与 Android SDK，但 Gradle 8.7 daemon 启动即退出
（`Could not receive a message from the daemon`，--offline/--no-daemon
均然；wrapper 下载被 SSL 拦），`:app:compileDebugKotlin` 未跑通，
Kotlin 改动未经编译验证，需 CI/集成线编译确认。未出 APK，未真机验收。

## 缺口 / 待集成确认

1. 格 <38dp 省中文名是保质量不裁切的取舍；线C 若做成竖屏长方形高格
   （高 ≥38dp 而宽小），本线按 `cell` 单参数判档会仍省名，
   集成时需线C/集成线确认格高口径，必要时把判档改看格高。
2. 5sp 质量字在 vivo X100 竖屏 18 族下是否可读、是否裁切，未真机验。
3. 电负性/半径/电离能缺失项（见上）为无可靠数据保留 null，非漏填；
   半径口径为近似混合（经验/共价），未逐元素统一定义。
4. iOS 字段别名未做（见文件节）；La/Ac 的 block 沿用既有「f区」
   （部分教材作 d 区），未改。
5. 编译未验证（见上），集成出包前必须过 CI 编译。
