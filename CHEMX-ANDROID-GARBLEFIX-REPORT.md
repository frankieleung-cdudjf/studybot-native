# 化境 ChemX 安卓线 E：公式、符号、数字乱码全量清零报告

分支 `chemx-android-garblefix-1216`（基线 471970f8）。未 push main、未集成、未出 APK。
无 JDK，未编译，待 CI。渲染按安卓原生 Compose Text/FlowRow + AnnotatedString
基线偏移实现，字号走 sp 随系统字体缩放，不硬套 iOS 排版控件；苹果风仅 UI 动画。

## 扫描口径与脚本

- `scripts/check_chemx_garble.py`：全量扫描安卓 assets 三份 JSON 用户可见字符串
  （chem-data 41,744 / industrial 31,673 / calc-topics 0）+ Kotlin 字符串字面量
  4,326 条，分类计数；硬指标 >0 退出码 1，可作 CI 闸门。
- `scripts/normalize_chemx_garble.py`：数据规范化，幂等（复跑 0 改动），
  三副本（android assets / ios Resources / shared）同步写入。
- 内部字段不计可见：id、searchAliases、model3d/priorityReason、schema、
  generatedFrom、formulaNotation、questions.type 枚举等。
- calc-topics.json 定性：安卓代码未读取（iOS TopicsView 读取），整文件按内部
  文件计；其中 calcTopics 可见字段仍已规范化（c^d→cᵈ、N_A→Nₐ 等），
  meta 字段（formulaNotation/renderingNotes/audit18/logicSpec）保留原文。

## 分类计数（修前 → 修后，用户可见 occ）

### chem-data.json
| 类别 | 修前 | 修后 |
|---|---|---|
| 半角标点混杂 | 8424 | 0 |
| 斜杠分数 | 17 | 0 |
| 裸上下标 O_z | 1 | 0 |
| 化学式下标丢失 | 2 | 0 |
| 电荷上标丢失 H+/OH- | 3 | 0 |
| \frac 标记（ChemText 真横条） | 75 | 102 |

### industrial.json
| 类别 | 修前 | 修后 |
|---|---|---|
| LaTeX 其他（\mathrm/\cdot/\rightarrow/mathrm 残片/750^ C） | 227 | 0 |
| _{}/^{} 上下标残留 | 297 | 0 |
| 裸 _x/^x（N_A、K_sp、10^5 等） | 674 | 0 |
| $…$ 定界符 | 517 | 0 |
| 全角数学符号 ＋＝＜＞－＿． | 927+112 | 0 |
| ASCII 箭头 --X--> / 双等号 == | 84 / 31 | 0 |
| 化学式下标丢失 Fe2O3 类 | 715 | 0 |
| 电荷上标丢失 Fe3+/SO42- 类 | 188 | 0 |
| 斜杠分数 | 17 | 0 |
| 单位斜杠 mol/L、kJ/mol 类 | 103 | 0 |
| 半角标点混杂 | 54 | 0 |
| 内部话术（未刊/未入库/见answer/lane 转录） | 18 | 0 |
| 占位（方框待补充） | 1 | 0 |
| \frac 标记 | 25 | 57 |

另修复：截断 apparatus.label（「加过量$\m」类 7 处）、q59 流程节点
} / mathrm{ 残片、q180 截断标签与「③2.80.45」乱码、电子排布壳层数字
误上标（2p⁶³s²→2p⁶3s²、3d⁵⁴s²→3d⁵4s²）、电荷误下标（S₂O₈₂-→S₂O₈²⁻）、
等号下条件乱码（=_300℃→—300℃→）、枚举系数误下标防护（(4)4NH₃ 不变）、
萃取剂 P204/P507 不误下标、pH 开始/完全对斜杠改顿号明示（非分数）。

### Kotlin 字面量
斜杠分数 12→0（改 \frac 横条/普通分数符 ⅛¼½）、单位斜杠 68→0
（mol·L⁻¹ 等负指数）、半角标点 1→0、全角等号按钮 1→0。

**硬指标合计：12925 → 0**（扫描脚本退出码 0）。

## 渲染规范化（数据之外的兜底）

- `Ui.kt` ChemText：normalize（斜杠分数→\frac、单位斜杠→负指数、
  LaTeX/$ 清理、全角符号→半角、化学式上下标补齐）后渲染；
  \frac 分子在上分母在下、横线只覆盖分子分母较宽者；
  _b/_c/K_c/k_正/Δ_fH 等 Unicode 无下标字母走 AnnotatedString
  BaselineShift 基线偏移 + 小字号；stripMarkup 供列表预览
  （分数→⅛/（分子/分母），绝不露 \frac 原文）。
- `Data.kt` subFormula 改电荷感知：Fe3+→Fe³⁺、SO42-→SO₄²⁻、NH4+→NH₄⁺，
  枚举 (4)4 与 P204 不误下标，幂等。
- 表面补 ChemText：计算器结果/步骤/提醒、反应 note、现象对应、
  考点 bullet、例题答案/解析、晶胞例题；工业题列表预览走 stripMarkup。

## 校验

- 三份 JSON × 三副本全部合法且 md5 一致（chem-data / industrial / calc-topics）。
- `validate_equations.py`：1901 条方程式，配平通过 1898，未配平 3
  （聚合反应 n 系数，既有问题与修前一致，非本线引入）；尾随条件/注释 0；
  formulas 斜杠残留 0。
- `validate_chem_data.py`：全部校验通过，三副本 MD5 一致。
- 损坏模式抽查：枚举下标 0、P₂₀₄/P₅₀₇ 0、混合上下标 0、花括号不平衡 0。
- 无 JDK，未编译，未真机验收，待 CI + vivo X100 点验。

## 软保留清单（逐项理由，不报假 0）

1. `\frac{分子}{分母}` 标记 chem-data 102 + industrial 57 + kt 13 处：
   既定分数标记，ChemText 渲染真横条，非原文外露。
2. `_b/_c/K_c/k_正/Δ_fH/_ad` 等标记 industrial 85 处：Unicode 无对应
   下标字母，ChemText 基线偏移渲染；列表预览 stripMarkup 去标记。
3. `□` 26 处：原卷系数填空框与晶胞空位符号，题面本义。
4. 长小数 0.1000/0.02000 等 10 处：有效数字规范写法，非数字格式异常。
5. Kotlin 输入示例 H2SO4 / Ba2+ + SO4^2- / 1.8e-5 共 60 处：
   教用户键入格式的提示文本，展示排版已另行规范。
6. Kotlin `$` 模板与 `==` 代码 601 处：字符串模板/代码，非可见文案。
7. 内部字段半角标点 783 处（priorityReason 等）与 searchAliases
   平面化学式 178 处：不上屏，搜索别名本须平面写法。
8. Ksp/Ka/Kb 常规写法保留（K_sp 已改 Kₛₚ，K_a1 已改 Kₐ₁）。
9. 气体混合/催化剂斜杠（CO2/H2、Cu/ZnO 类）保留：分隔义非除法。
10. [图：…]/（图转述）类题图文字转述保留：内容转述非占位，
    与「图示见原卷」占位已区分（占位类已清零）。

## 与 B/D 线冲突风险

- B 线（equationfix 25af2f4f）：同改 Data.kt（B 改方程式解析，本线改
  subFormula，未重叠函数）、Compounds/Experiments/Lists/Substance/Topics
  （本线多为单位字符串与 Text→ChemText，合并需逐处看）；
  本线未重复 B 的 JSON 外露/条件上等号修复。
- D 线（periodictable-data 5fbef4da）：同改三份 chem-data.json
  （D 改 elements 数值，本线改可见文本标点/上下标，elements 段基本未动，
  但同文件大 diff 合并冲突面大，建议集成时以 D 为基重跑
  normalize 脚本再扫一遍）；Periodic.kt 本线仅 3 处单位字符串。
- 集成建议：先合 B/D，再在本线数据上复跑
  `normalize_chemx_garble.py` + `check_chemx_garble.py` 确认硬指标 0。
