# 化境 ChemX 安卓方程式 JSON 原文外露整改（线 B）

分支：`chemx-android-equationfix-1216`（基于 origin/main 471970f8）
范围：仅安卓 ChemX（chem-app/android），不 push main、不出 APK，未真机验收。

## 根因

`Data.kt` 旧 `reactionList` 先用 `optString` 按字符串读方程式字段；
org.json 会把结构化数组 `[{"equation":…,"cond":…,"ionic":…}]` 强转成
JSON 原文字符串，非空后短路返回，结构化解析分支永远走不到。实验详情/
3D/虚拟模拟的方程式卡于是把 JSON 原文当一条方程式渲染，等号被撑成
超长双横线、方程式断裂（粗盐提纯、工业合成氨截图）。
iOS `Models.swift equationItems` 先试 `[EquationItem]` 数组、后试单
字符串，且 Swift 解码数组为 String 会失败，故 iOS 不外露；安卓照此顺序
并加类型守卫，同时补齐 iOS 未解析的 cond/ionic/ionicApplicable 字段。

同类隐患一并修复：`s()`/`strList`/`optText`/`Industrial.indS` 等所有
optString 强转路径（对象/数组元素一律跳过或逐字段解析）；化合物数据
实际字段 `reactionDetails` 此前未被读取；反应表 `cond/ionic/
ionicApplicable/ionicNote/enthalpy{}` 此前未解析；专题数据
`sections[].cards[]` 此前只读到标题；工业步 `apparatus{label,role}`
与 `ionicEquation` 此前丢失。

## 修复

- 解析：`reactionList` 先数组后单字符串，逐字段解析 equation/
  cond/ionic/ionicApplicable/ionicNote/phenomenon；`s()` 类型守卫；
  optText 对象仅已知字段译中文标签，未知英文键名不外露。
- 渲染：化学方程式、离子方程式、现象对应分行；`ionicApplicable=false`
  只说明不写离子式的原因，不推导伪离子式；条件置于等号上下
  （△ 单独一侧、催化剂/浓硫酸等另一侧，逗号转顿号），不在方程式后
  另注汉字；工业箭头内条件（—高温/催化剂→）提取上等号；多条方程式
  （；分隔）分行；长式按 + 适宽换行、词块可软换行不截断；上下标保持。
- 表面全覆盖：实验详情、实验 3D、虚拟模拟、物质反应圈、化合物详情、
  反应列表/详情、专题、工业专区分步卡、搜索/收藏（复用同一卡片）。
- 防御兜底：parseEquation/ionicInfo 若仍收到 JSON 原文只提取字段值。

## 全量计数（scripts/check_chemx_equation_json.py）

- 实验 111（93 有结构化方程式，共 173 条；18 无方程式且有 equationsNote）
- 化合物 342（341 有 reactionDetails，共 1548 条）
- 反应 353（离子适用 187 / 不适用 166）
- 专题 5（结构化方程式 27 条）；工业主题 28、步 115（80 有方程式、30 有离子式）
- 结构化方程式总计 2101 条（带 cond 927、离子适用 1090、不适用 984）
- 用户可见文本模拟检查 2326 条，JSON 特征外露 **0**（硬指标）
- ionicApplicable 与 ionic 自洽不一致 0

## 验证

- `python3 scripts/check_chemx_equation_json.py` PASS（计数+源码防线 14 项）。
- 新增 Kotlin 单测 `EquationParsingTest`（8 例）+ junit 依赖；
  本机无 JDK，未能本地编译/跑单测，待 CI 或有 JDK 环境验证。
- 未真机验收，不得称已修复上机；需 vivo X100 点验粗盐提纯、工业合成氨、
  物质反应圈、工业专区等表面。

## 缺口

- 本机无 JDK：安卓编译与单测未实跑（仅静态自检+脚本模拟）。
- 专题条目未标注 ionicApplicable（null），按自带 ionic 展示；其余
  无标注条目仍走 Ionic.kt 推导兜底。
- 工业步条件为描述性长文本（如温度/压强范围），保留在分步详情
  「条件」行；方程式自身条件已上等号。
