# 全局符号、数字、乱码核对整改报告（2026-12-14）

范围：shared-data 全部 1,899 个 JSON / 708,994 个字符串 / 28,068 道结构化题，
题目、选项、图示 SVG 标注、答案、解析、公式库（formulas.json）、复习讲义
（review-lessons/catalog）、demo 包、图包，三镜像（shared-data / iOS Resources /
Android assets）同步。基线 origin/main `aedf53f5`。

## 审计发现与整改

| 类别 | 整改前 | 处置 |
|---|---|---|
| 未知 LaTeX 命令（解析器静默丢弃） | 133 处 / 14 种 | 双端解析器补符号表+结构命令，闸门表同步 |
| 控制字符（\frac/\beta/\varphi 首字母被转义吃掉） | 6 处 | 还原命令 |
| HTML 实体（SVG 内 --&gt; 等） | 3 处 | 解码为 --> |
| 数学下标丢失（图标签 K1/v0 等） | 图标签 17 处 | Unicode 下标 |
| 私用区 Symbol 编码（θ/π/μ/ω/×/≈/⇌ 等） | 34 个字符串 / 26 种字形 | 逐字核对上下文映射 |
| NBSP | 13 处 | 普通空格 |
| 公式硬项（斜杠分数/上下标错位） | 73 个字符串 | \frac 横杠式、_{}/^{} |
| SVG 标签 ^/_ 裸写（可映射部分） | 48 处 | Unicode 上下标 |

未知命令明细：\xrightarrow 50、\ell 34、\equiv 14、\rightleftharpoons 9、
\uparrow 7、\ddot 4、\downarrow 4、\overset 3、\colon 2、\pmod 1、
\frown 1、\xrightleftharpoons 1、\xlongequal 1（\a 2 处为 cases 行分隔误报，
闸门已豁免）。双端新增：符号 ell/equiv/uparrow/downarrow/rightleftharpoons/
colon/frown 等，结构命令 xrightarrow/xrightleftharpoons/xlongequal（条件作
箭头上下标，不再丢催化剂/电解等条件）、overset、ddot、pmod、underline、
tilde/widetilde。

## 闸门规则修正（防误伤）

- formula_norm_audit：\cos^240、3d^84s² 不再改成 ^{240}/^{84}（多位指数
  渲染器已整段吃）；双大写下标只认 AB/BC/AC/BA/CB/CA/PQ，不再把
  p_AV_A、N_AV_0、K_HB 误并；1/0.5 不再改成 \frac{1}{0}.5；
  \frac{…} 花括号/e^[…] 内不再塞 $。
- garbled_text_audit：来源标注「…检测T1/浙江A9协作体」题号/联盟名不改下标；
  纸张型号 A0-A6/B1-B6 不改；新增私用区/控制字符/NBSP/双重转义硬项与修复，
  入库前 check 拦截再入。

## 整改后闸门

- garbled_text_audit check：硬乱码 0
- formula_norm_audit check：硬项 0
- figure_audit --gate：total=28187 withfig=6703 unable=1118 missing=0
- slash_fraction_audit：PASS
- 全量 JSON 合法；三镜像 MD5 一致（figure-packs/benchmark spec 不进安装包，
  为既有布局）

## 软保留（明示，不拦截）

- SVG 内 &lt;/&amp; 39 处：XML 必需转义，渲染层解码。
- answerNote 引用原文乱码 � 4 处：说明文字引用，白名单。
- √(复合式) 1,656 处、化/生/物纯文本式 H2O 类 7,640 处、an/Sn 类 174 处：
  可读惯例，保留。
- 单位斜杠 4,741 处、英语斜杠 7,003 处：保留。
- SVG 标签大写下标 U_AB/F_N 等无 Unicode 形态，渲染层 normalizingSVGTextLabels
  归一；基因型占位下划线 A_B_/aa__ 保留原义。
- 英语题奇数 $ 135 处为金额/阅读材料，非公式。
- 三电荷 18 题按既有决定不动。
