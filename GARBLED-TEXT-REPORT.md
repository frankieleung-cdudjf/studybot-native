# 字母乱码全量审计修复报告（线A，2026-12-13）

基线 origin/main 16a302e，合入时 rebase 到 3abacd3（v9.88 扩库 + UI 线并行推进，
冲突取并集：v9.88 新增 144 题一并过闸门，补修其新带入的 14 处图标签下标）。
扫描范围：shared-data 全部 JSON（基线 1150 文件 / 442691 字符串 / 题目 17011 道；
合入后 1174 文件 / 17245 道（含 v9.88 与抖音第8批并行入库，均过闸门）），题干/选项/答案/解析/figure/figureSvg/figure-packs/
review-lessons 全覆盖。闸门脚本 `scripts/garbled_text_audit.py`
（audit 计数 / check 拦截 / fix 确定性修复+三镜像同步 / selftest 截图用例回归）。

## 根源（截图三例逐一实证）

1. **B&#x27;**：数据层 SVG 文本含 HTML 实体（&#x27; 25 处、&gt; 183 处），
   双端 PDF 矢量绘制器用正则抽 `<text>` 后原样 drawText，未解码。
   修复：数据层解码（&#x27;→′、&gt;→>）；双端绘制器 + iOS svgTextContent +
   renderMixed 加实体解码防御层。&lt;/&amp; 20 处是 XML 必需转义，保留在数据层，
   渲染层解码显示（pH&lt;4.6 → pH<4.6）。
2. **3 l3√(3)**：原题数据正确（`$3\le l\le3\sqrt{3}$`，2022 新高考 I 卷），
   是双端 LaTeX 解析器符号表缺 `\le` 等命令、未知命令静默丢弃所致。
   全库未知命令 2198 处：\dfrac 1588、\le 145、\ge 100、\mid 62、\bar 54、
   \geqslant 46、\ne 40、\leqslant 27、\begin/\end{cases} 40、\odot 14、
   \overline 12、\complement 11 等。双端解析器补齐全表（dfrac/tfrac/cfrac、
   le/ge/ne、leqslant/geqslant、mid、bar/overline/hat 组合符、binom、cases 环境、
   sqrt[3] 指数前置 ³√ 等），纯文本根号简单式去括号（√3 而非 √(3)，复合式
   √(2gh) 保留括号标范围），独立变量 l 显示为 ℓ 与 I/1 彻底区分。
3. **A1B1C1**：数学题干/选项/答案/解析字母+单数字下标丢失 1406 处
   （A₁B₁C₁、x₁、F₁、S₃…；纸张型号 A0–A6、数表 A2n 白名单保留），
   希腊字母下标 225 处（μ₁、ξ₁、ν₀…），题图精确标签 126+14 处（>A1<→>A₁<），
   ASCII 撇号 492 处（f'(x)→f′(x)、A'→A′，英语题与 don't 类不碰）。

## 其他确定性修复

- 字面 `\n` 14 处（mock-dy3 物理题干）→ 真换行。
- √(简单被开方数) 数据层 3 处 → √简单式。
- 替换字符 � 仅 4 处，均在福建卷 answerNote 中引用原文乱码的说明文字，保留明示；
  控制字符 0；全角字母 0。

## 无法确定 / 保留明示（不编造，闸门软提示计数）

- 化学/生物/物理纯文本式 H2O、CO2、R1、F1 等 6393 处：全库惯例写法且可读，
  批量转下标牵涉电荷（Fe3+）、同位素、蛋白名（AQP3）误伤风险，未改。
- an/Sn/Tn 类 174 处：an-3 可能是 a_{n-3} 残缺，无法确定，未改。
- √(复合式) 1599 处：括号标明被开方范围，保留。
- review-lessons 图标签 C5/b1 等 26 处：含义未定（疑考点编号），未改；
  其 figureSvg 实体已解码。
- $...$ LaTeX 本身为设计格式（双端原生解析），不算乱码。

## 闸门（防再入）

`python3 scripts/garbled_text_audit.py check`：硬乱码（实体、�、控制字符、
字面 \n、√(简单式)、未知 LaTeX 命令、数学下标丢失、图标签下标/撇号、
非英语 ASCII 撇号）>0 退出码 1。入库线提交前必跑；新增 LaTeX 命令须先双端
解析器加表并同步脚本 KNOWN_LATEX。fix 模式确定性修复并同步三镜像
（shared-data / ios Resources / android assets，.md 不进镜像）。

## 验证

- fix 后 check：硬乱码 0（17245 题全量）。
- selftest：截图题渲染模拟 3≤ℓ≤3√3、dfrac、mid、³√、cases 全 PASS。
- 三镜像 diff 一致（除 .md 与 iOS 根 vector-bank.json 历史布局）。
- 18 道三电荷题未动；v8.3 混合版未动；未发中间安装包；未付费。
- 双端编译：push main 后 GitHub Actions 免费 runner（android.yml / ios.yml
  路径触发），结果见合入汇报。
