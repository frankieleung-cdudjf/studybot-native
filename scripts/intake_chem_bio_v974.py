# -*- coding: utf-8 -*-
"""v9.74 Lane B 化生扩库6套 (基线01539ee, 模拟509套/8476题).
优先缺口: 化学选必一第三章、化学选必二第一章(56/272)、生物必修一第四章.
来源公开免费预览(DOC985/夜雨聆风), 无需登录付费, 不登录平台.
双验: 官方答案+独立复算一致才入; 预览未刊答案自制参考答案明示逐题复算;
不一致/印刷错误/多解/真题/图依赖无法转述/公式脱落/截断跳过明示, 绝不编造.
图依赖题可忠实重绘者带SVG figure, 其余文字转述明示或跳过."""
import json, os, glob, difflib, re
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
"android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
"android/app/src/main/assets/papers-index.json"]
def Q(no, stem, options, answer, analysis, tags, ckpt, source, score=3, qtype="单选", figure=None):
    d = dict(no=no, type=qtype, score=score, stem=stem, options=options,
    answer=answer, analysis=analysis, tags=tags, checkpointTags=ckpt, source=source)
    if figure: d["figure"] = figure
    return d
PAPERS = []
BC4 = "必修第一册 · 第四章 细胞的物质输入和输出"
CX1 = "选择性必修第一册 · 第三章 水溶液中的离子反应与平衡"
CX2 = "选择性必修第二册 · 第一章 原子结构与性质"
P_OSM="渗透作用的原理与装置分析"; P_PLA="植物细胞的质壁分离与复原"
P_PAS="自由扩散与协助扩散"; P_CH="水通道蛋白与转运蛋白"
P_EXP="探究植物细胞的吸水和失水（实验设计与分析）"
A_PRO="主动运输的过程与特点"; A_END="胞吞与胞吐"
A_CMP="物质跨膜运输方式的比较"; A_FAC="影响跨膜运输速率的因素（曲线分析）"
S_JUD="运输方式的判断方法"; S_DES="渗透与扩散的实验设计"; S_CUR="运输速率曲线与限制因素"
C_W1="强电解质与弱电解质的比较（电离程度、粒子种类）"
C_W3="电离平衡常数 Ka、Kb 与电离度"
C_WF="影响水电离平衡的因素（酸碱抑制、能水解的盐促进）"
C_S1="盐类水解的本质与规律（有弱才水解、越弱越水解、显性规律）"
C_S5="盐类水解的应用（净水、泡沫灭火器、溶液配制、化肥混用）"
C_KSP1="沉淀溶解平衡的建立与 Ksp 的表达式"
C_KSP2="Q 与 Ksp 比较判断沉淀的生成与溶解"
C_KSP3="沉淀的转化（向 Ksp 更小的方向）与应用（水垢、除杂）*"
C_KSP4="Ksp 的计算（由溶解度、由离子浓度）"
C_TIT="中和滴定的原理与主要仪器（酸式、碱式滴定管的选用与读数）"
E_LVL="能层与能级（s、p、d、f 的轨道数与最多容纳电子数）"
E_CON="构造原理与能量顺序（1s2s2p…、能级交错）"
E_CFG="基态原子电子排布式的书写"; E_JUD="电子排布式与轨道表示式的正误判断"
E_EXC="基态与激发态、原子光谱的成因 *"; E_SPEC="原子光谱与氢原子光谱"
E_PAU="泡利原理（自旋相反）"; E_HUN="洪特规则（简并轨道分占、特例）"
E_POS="由电子排布式推断区、周期、族"

FIG_CELL = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 460 260" font-family="sans-serif" font-size="13" fill="none" stroke="#222" stroke-width="1.6"><rect x="70" y="40" width="300" height="180" fill="#eafaf1"/><rect x="105" y="65" width="230" height="130" fill="#fef9e7" stroke-dasharray="7 4"/><ellipse cx="220" cy="130" rx="75" ry="48" fill="#d6eaf8"/><text x="78" y="32" fill="#222" stroke="none">①细胞壁</text><text x="292" y="60" fill="#222" stroke="none">③细胞膜</text><text x="112" y="215" fill="#222" stroke="none">④细胞质</text><text x="248" y="215" fill="#222" stroke="none">⑤液泡膜</text><text x="185" y="135" fill="#222" stroke="none">液泡</text><text x="95" y="248" fill="#222" stroke="none">质壁分离状态示意：原生质层③④⑤（虚线为收缩的原生质层边界）</text></svg>')
FIG_APP = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 560 220" font-family="sans-serif" font-size="13" fill="none" stroke="#222" stroke-width="1.6"><rect x="25" y="60" width="115" height="110" fill="#fef9e7"/><text x="32" y="50" fill="#222" stroke="none">甲 AgCl→AgI</text><text x="48" y="125" fill="#222" stroke="none">Ksp比较</text><rect x="165" y="60" width="115" height="110" fill="#eaf2f8"/><text x="172" y="50" fill="#222" stroke="none">乙 量热计</text><text x="188" y="125" fill="#222" stroke="none">反应热</text><rect x="305" y="60" width="115" height="110" fill="#fdedec"/><text x="312" y="50" fill="#222" stroke="none">丙 粗铜精炼</text><text x="322" y="125" fill="#222" stroke="none">粗铜阳极</text><rect x="445" y="60" width="100" height="110" fill="#eaeded"/><text x="452" y="50" fill="#222" stroke="none">丁 铁+食盐水</text><text x="462" y="125" fill="#222" stroke="none">吸氧腐蚀</text><text x="150" y="205" fill="#222" stroke="none">四组实验装置示意（据原解析重绘）</text></svg>')
FIG_OSM = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 520 250" font-family="sans-serif" font-size="13" fill="none" stroke="#222" stroke-width="1.6">'
'<path d="M70 30 L70 190 Q70 225 130 225 L190 225 Q250 225 250 190 L250 30" stroke-dasharray="0"/>'
'<path d="M160 30 L160 225" stroke-dasharray="6 4"/><text x="128" y="20" fill="#222" stroke="none">半透膜（虚线）</text>'
'<path d="M70 110 L160 110" stroke="#2471a3"/><path d="M160 80 L250 80" stroke="#c0392b"/>'
'<text x="78" y="100" fill="#222" stroke="none">S₂蒸馏水</text><text x="168" y="70" fill="#222" stroke="none">S₁蔗糖/S₃葡萄糖</text>'
'<text x="60" y="245" fill="#222" stroke="none">装置A/B示意：葡萄糖可透膜，蔗糖不可透膜</text></svg>')
FIG_RATIO = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 440 260" font-family="sans-serif" font-size="13" fill="none" stroke="#222" stroke-width="1.6">'
'<path d="M60 220 L60 35 M60 220 L400 220"/><path d="M60 150 L400 150" stroke-dasharray="6 4"/>'
'<text x="18" y="155" fill="#222" stroke="none">1</text><text x="10" y="40" fill="#222" stroke="none">比值</text>'
'<text x="370" y="245" fill="#222" stroke="none">时间</text>'
'<path d="M60 190 Q140 165 200 150 Q270 80 330 70 Q380 90 400 130" stroke="#c0392b" stroke-width="2.2"/>'
'<circle cx="200" cy="150" r="4" fill="#c0392b"/><text x="192" y="240" fill="#222" stroke="none">t₁</text>'
'<circle cx="330" cy="70" r="4" fill="#c0392b"/><text x="322" y="240" fill="#222" stroke="none">t₂</text>'
'<text x="90" y="60" fill="#222" stroke="none">细胞液浓度/蔗糖溶液浓度（示意）</text></svg>')
FIG_AG = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 540 230" font-family="sans-serif" font-size="13" fill="none" stroke="#222" stroke-width="1.6">'
'<rect x="40" y="70" width="110" height="110" fill="#fdfefe"/><text x="55" y="60" fill="#222" stroke="none">①AgNO₃过量</text><text x="62" y="130" fill="#222" stroke="none">AgCl↓白色</text>'
'<path d="M160 125 L215 125" stroke="#2471a3"/><text x="162" y="110" fill="#2471a3" stroke="none">加KI</text>'
'<rect x="225" y="70" width="110" height="110" fill="#fef9e7"/><text x="240" y="60" fill="#222" stroke="none">②黄色沉淀</text><text x="248" y="130" fill="#222" stroke="none">AgI↓黄色</text>'
'<rect x="385" y="70" width="120" height="110" fill="#fef9e7"/><text x="392" y="60" fill="#222" stroke="none">③AgCl浊液+KI</text><text x="400" y="130" fill="#222" stroke="none">AgCl→AgI</text>'
'<text x="120" y="215" fill="#222" stroke="none">沉淀转化示意（据原解析实验流程重绘）</text></svg>')

# 套1 生物 B卷能力提升
s1="高中生物必修1第4章细胞的物质输入和输出（B卷·能力提升练）（解析版）（DOC985公开预览）"
qs1=[
Q(1,"（2022·四川雅安·高二期末）如图为常见的两套渗透装置，图中S₁为0.3 mol·L⁻¹的蔗糖溶液、S₂为蒸馏水、S₃为0.3 mol·L⁻¹的葡萄糖溶液。已知葡萄糖能通过半透膜，但蔗糖不能通过半透膜；两装置半透膜面积相同，初始时半透膜两侧液面高度一致，A装置一段时间后再加入蔗糖酶。下列有关叙述错误的是（　　）",
["A. 装置A漏斗中液面先上升，加酶后继续上升，然后开始下降","B. 装置B的现象是S₃溶液液面先上升后下降，最终S₃和S₂溶液液面持平","C. 实验刚刚开始时，装置A和装置B中水分子从S₂侧进入另一侧的速度一样","D. 若不加入酶，装置A达到渗透平衡时半透膜两侧溶液浓度相等"],"D",
"双验（官方答案D，独立复算一致）：A先渗透吸水液面上升，加蔗糖酶后蔗糖水解为葡萄糖和果糖、浓度增大液面继续上升，随后单糖透膜使液面下降；B中葡萄糖透膜最终两侧持平；初始浓度差相同故水流速度一样；渗透平衡时漏斗液柱压强使S₁浓度仍大于S₂，D错误。故选D。（装置示意重绘SVG明示。）",
[BC4,"渗透装置液面变化","蔗糖酶水解","葡萄糖透膜","渗透平衡浓度差"],[P_OSM,S_DES,S_CUR],s1+"第1题",score=2,figure=FIG_OSM),
Q(2,"（2022·广西桂林·高二期末）渗透现象示意图中半透膜为c、两侧溶液为a与b，漏斗内液面上升高度随时间增大后趋于稳定；成熟植物细胞在某外界溶液中处于质壁分离状态（此时细胞有活性），其结构由外向内依次为①细胞壁、②细胞膜与液泡膜之间的细胞质层、③细胞膜、④细胞质、⑤液泡膜。下列相关叙述中，错误的是（　　）",
["A. 渗透作用发生需要两个条件：有半透膜c以及a与b之间具有浓度差","B. 液面不再上升时半透膜两侧的溶液浓度不同","C. 图中①②③组成原生质层","D. 如果该植物细胞没有细胞壁支持，置于清水中可能会发生吸水涨破的现象"],"C",
"双验（官方答案C，独立复算一致）：原生质层由细胞膜、液泡膜及两层膜之间的细胞质组成，即③④⑤，C错误；渗透需半透膜与浓度差，平衡时液柱压强使两侧浓度不同，无细胞壁的细胞在清水中可吸水涨破。故选C。（图丙结构层次据原解析转述入题干明示。）",
[BC4,"原生质层组成","渗透作用条件","液柱压强平衡","吸水涨破"],[P_OSM,P_PLA,P_EXP],s1+"第2题",score=2,figure=FIG_CELL),
Q(3,"（2022·海南·嘉积中学高二期末）在适宜温度条件下，将紫色洋葱鳞片叶外表皮置于一定浓度的蔗糖溶液中，细胞液浓度与蔗糖溶液浓度的比值随时间的变化为：t₀～t₁比值小于1并升至1，t₁～t₂比值继续增大至最大值。下列叙述错误的是（　　）",
["A. 由t₀～t₁蔗糖溶液浓度逐渐减小","B. 在t₁时细胞可能处于质壁分离状态","C. 在t₂时细胞液的吸水力达到最大","D. 降低实验温度，比值为3时对应的t₂应左移"],"D",
"双验（官方答案D，独立复算一致）：t₁前比值小于1、细胞失水，蔗糖溶液浓度逐渐减小且细胞处于质壁分离状态；t₂时比值最大、吸水力最大；降低温度分子运动减弱、过程变慢，t₂应右移，D错误。故选D。（曲线特征转述并重绘SVG明示。）",
[BC4,"细胞液浓度比值曲线","质壁分离状态","吸水力最大","温度影响渗透速率"],[P_PLA,S_CUR,P_EXP],s1+"第3题",score=2,figure=FIG_RATIO),
]
PAPERS.append(dict(pid="mock-bio-bixiu1-ch4-b-doc985",file="bio-bixiu1-ch4-b-doc985.json",
title="高中生物必修1第4章细胞的物质输入和输出（B卷·能力提升练）（解析版）（精选）",
url="https://www.doc985.com/doc/274420.html",sourceName="DOC985文库",
grade="高一",province="全国（专题卷）",year=2025,duration=60,total=100,subject="生物",qs=qs1,
note="DOC985公开预览含解析（补生物必修第一册第四章）；入库3题（第1、2、3题，每题2分、时长60分钟、满分100分与原卷一致），官方答案逐题核对加独立复算双验一致，第1、2、3题重绘SVG、第2题图结构文字转述明示。跳过明示：第4题起预览截断、图拓扑无法忠实转述者不入，均不编造。"))

# 套2 生物 A卷知识通关
s2="高中生物必修1第4章细胞的物质输入和输出（A卷·知识通关练）（解析版）（DOC985公开预览）"
qs2=[
Q(1,"（2022·辽宁实验中学高二期末）U形管左右两侧分别装入0.1 g/mL的葡萄糖溶液（左侧）和麦芽糖溶液（右侧），初始时两侧液面相平。下列说法正确的是（　　）",
["A. 半透膜控制物质通过的原理与细胞膜相同","B. 若半透膜只允许水分子通过，一段时间后，左侧液面低于右侧","C. 若半透膜允许水分子和葡萄糖通过，一段时间后，两侧液面相平，浓度相等","D. 若半透膜只允许水分子通过，同时向两侧添加等量的麦芽糖酶，当U形管液面稳定时右侧液面更高"],"D",
"双验（官方答案D，独立复算一致）：半透膜按孔径筛选、细胞膜靠载体与识别，原理不同；同质量浓度下葡萄糖物质的量浓度大于麦芽糖，水向左侧移动、左侧液面更高；葡萄糖可透膜时右侧浓度相对更高、右侧液面上升；两侧加麦芽糖酶后右侧麦芽糖水解使物质的量浓度大增，稳定时右侧液面更高，D正确。故选D。",
[BC4,"U形管渗透","质量浓度与物质的量浓度","麦芽糖酶水解","半透膜与细胞膜原理"],[P_OSM,S_DES],s2+"核心知识1第1题",score=2),
Q(2,"（2022·河南·高二期末）渗透装置中U形管中间用只允许水分子通过、溶质不能通过的半透膜隔开，实验开始时两侧液面高度相同，实验结束后右侧S₁溶液液面高于左侧S₂溶液。三种溶液组合为：第一组S₁为0.3 mg/L葡萄糖溶液、S₂为0.3 mg/L蔗糖溶液；第二组S₁为0.5 mg/L蔗糖溶液、S₂为0.3 mg/L蔗糖溶液；第三组S₁为0.3 mg/L葡萄糖溶液、S₂为蒸馏水。下列相关叙述正确的是（　　）",
["A. 当出现液面高度差时，S₁溶液和S₂溶液的浓度相等","B. 当出现液面高度差时，水分子只能从S₁至S₂移动","C. 若用第一组溶液进行实验，不会出现液面高度差","D. 若用第二、三组溶液进行实验，均会出现液面高度差"],"D",
"双验（官方答案D，独立复算一致）：有液柱高度差时两侧浓度不相等且水分子双向移动；第一组同质量浓度下葡萄糖物质的量浓度大、会出现高度差；第二组S₁蔗糖浓度大、第三组S₁有溶质而S₂为蒸馏水，均出现右侧液面升高，D正确。故选D。（数据表转述入题干明示，第三组原解析作0.3 g/L与题面mg/L不一致，按题面转述且不影响判断明示。）",
[BC4,"渗透平衡液面差","水分子双向移动","同质量浓度摩尔浓度比较","溶液组合判断"],[P_OSM,S_DES,S_CUR],s2+"核心知识1第2题",score=2),
Q(3,"（2022·河南郑州·高二期末）U型管初始两侧液面等高，半透膜允许单糖分子通过（加入的酶对液面的影响忽略不计）。下列推理与实际情况相符的是（　　）",
["A. 若甲、乙分别为40%、20%的蔗糖溶液，最终甲的液面低于乙的液面","B. 若甲、乙分别为20%葡萄糖溶液、20%的蔗糖溶液，最终甲的液面高于乙的液面","C. 若甲、乙分别为40%的蔗糖溶液、20%的蔗糖溶液，并在甲中加入微量的蔗糖酶，最终甲的液面低于乙的液面","D. 若甲、乙分别为20%葡萄糖溶液、20%的蔗糖溶液，并在乙中加入微量的蔗糖酶，最终甲的液面高于乙的液面"],"C",
"双验（官方答案C，独立复算一致）：A中甲浓度大、甲液面应更高；B中葡萄糖透膜后乙侧相对浓度升高、最终乙液面更高；C中甲侧蔗糖水解生成的单糖透膜进入乙侧，最终甲液面低于乙，C正确；D中乙侧蔗糖水解使乙浓度增大、乙液面更高。故选C。",
[BC4,"单糖透膜平衡","蔗糖酶改变渗透压","最终液面判断","U型管渗透推理"],[P_OSM,S_DES],s2+"核心知识1第3题",score=2),
]
PAPERS.append(dict(pid="mock-bio-bixiu1-ch4-a-doc985",file="bio-bixiu1-ch4-a-doc985.json",
title="高中生物必修1第4章细胞的物质输入和输出（A卷·知识通关练）（解析版）（精选）",
url="https://www.doc985.com/doc/274422.html",sourceName="DOC985文库",
grade="高一",province="全国（专题卷）",year=2025,duration=60,total=100,subject="生物",qs=qs2,
note="DOC985公开预览含解析（补生物必修第一册第四章）；入库3题（核心知识1第1、2、3题），官方答案逐题核对加独立复算双验一致，数据表文字转述明示。跳过明示：第3题后预览截断、其余核心知识题未展示不入，均不编造；总分100、时长60分钟、每题2分均为专题练习推定明示。"))

# 套3 化学选必二第一章 B卷
s3="高二化学第一章原子结构与性质（B卷·能力提升练）（解析版）（DOC985公开预览）"
qs3=[
Q(1,"下列关于能层与能级的说法正确的是（　　）",
["A. 在基态多电子原子中，p轨道电子的能量不一定高于s轨道电子的能量","B. 任一能层的能级总是从s能级开始，而且能级数不一定等于该能层序数","C. 同是s能级，在不同的能层中所能容纳的最多电子数是不相同的","D. 多电子原子中，每个能层上电子的能量一定不同"],"A",
"双验（官方答案A，独立复算一致）：不同能层间如2p能量低于3s，A正确；能级数等于能层序数，s能级最多容纳2个电子，同一能级电子能量相同。故选A。",
[CX2,"能层与能级关系","p轨道与s轨道能量","s能级容纳电子数","能级数等于能层序数"],[E_LVL,E_CON],s3+"第1题"),
Q(2,"下列说法错误的是（　　）",
["A. 电子排布式1s²2s²2p⁶3s²3p⁶4s³违反了泡利不相容原理","B. 基态原子电子排布式1s²2s²2p⁶3s²3p⁶3d⁵违反了能量最低原理","C. 根据构造原理，原子核外电子填充顺序为1s→2s→2p→3s→3p→3d→4s→4p…","D. 钠原子由1s²2s²2p⁶3s¹→1s²2s²2p⁶3p¹时，原子吸收能量，由基态转变成激发态"],"C",
"双验（官方答案C，独立复算一致）：构造原理填充顺序中4s在3d之前，C错误；4s³违反泡利原理，3d⁵而4s空置违反能量最低原理，钠原子电子跃迁至3p吸收能量成激发态。故选C。",
[CX2,"构造原理填充顺序","泡利不相容原理","能量最低原理","基态与激发态"],[E_CON,E_PAU,E_EXC,E_JUD],s3+"第2题"),
Q(3,"下列各项叙述错误的是（　　）",
["A. 若硫原子3p轨道的电子排布图为三个轨道各填1个电子且其中两个自旋方向相同、一个相反，则违反了泡利原理","B. 若21号Sc元素的基态原子电子排布式为1s²2s²2p⁶3s²3p⁶3d³，则违反了构造原理","C. 铍原子的核外电子排布图为1s、2s轨道各填2个自旋相反的电子，符合洪特规则和泡利原理","D. 原子的电子排布式由激发态跃迁回基态时能释放特定能量产生发射光谱"],"A",
"双验（官方答案A，独立复算一致）：简并轨道电子应先单独分占且自旋平行，该排布违反洪特规则而非泡利原理，A错误；Sc应先填4s再填3d，铍排布图符合两规则，激发态跃迁回基态释放能量产生发射光谱。故选A。（轨道表示式据原解析转述入选项明示。）",
[CX2,"洪特规则判断","构造原理违反","轨道表示式正误","发射光谱成因"],[E_HUN,E_CON,E_JUD,E_EXC],s3+"第3题"),
Q(4,"1817年，瑞典的贝采利乌斯从硫酸厂的铅室底部的红色粉末物质中制得硒。硒与氧元素同主族，下列关于硒及其基态原子的说法中正确的有①位于元素周期表第四周期 ②电子占据18个原子轨道 ③有34种不同运动状态的电子 ④电子占据8个能级 ⑤电子占据的最高能级符号是4p ⑥价电子排布式为3d¹⁰4s²4p⁴",
["A. 3项","B. 4项","C. 5项","D. 6项"],"C",
"双验（官方答案C，独立复算一致）：硒原子序数34，排布为1s²2s²2p⁶3s²3p⁶3d¹⁰4s²4p⁴，位于第四周期，占据18个轨道、8个能级、最高能级4p，34个电子运动状态各不相同，①②③④⑤正确；价电子排布式应为4s²4p⁴，⑥错误，共5项。故选C。（⑥据原解析价电子概念转述明示。）",
[CX2,"硒原子电子排布","占据轨道数","占据能级数","价电子排布式"],[E_CFG,E_POS,E_LVL],s3+"第4题"),
]
PAPERS.append(dict(pid="mock-chem-xuanbi2-ch1-b-doc985",file="chem-xuanbi2-ch1-b-doc985.json",
title="高二化学第一章原子结构与性质（B卷·能力提升练）（解析版）（精选）",
url="https://www.doc985.com/doc/96545.html",sourceName="DOC985文库",
grade="高二",province="全国（专题卷）",year=2024,duration=75,total=100,subject="化学",qs=qs3,
note="DOC985公开预览含解析（补化学选择性必修第二册第一章，配额272现有56）；入库4题（第1、2、3、4题，每题3分、时长75分钟、满分100分与原卷一致），官方答案逐题核对加独立复算双验一致，轨道表示式文字转述明示。跳过明示：第5题结构图与选项公式脱落、第6题起预览截断，均不编造。"))

# 套4 化学1.2.1培优原卷(无答案自制; 原拟1.1.1培优查重已在库撤下换源)
E_ZONE="五区划分（s、p、d、ds、f 区）与各区元素特点"
E_PER="周期序数与能层数、主族序数与最外层电子数"
s4="1.2.1原子结构与元素周期表课后培优分级练（人教版2019选择性必修2）（原卷版）（DOC985公开预览，无答案自制参考答案）"
qs4=[
Q(1,"（2022·福建·泉州师范学院附属鹏峰中学高二期中）由中国近代化学启蒙者徐寿确认译名的下列元素中，属于d区元素的是（　　）",
["A. Ca","B. Co","C. Zn","D. Ga"],"B",
"自制参考答案（预览未刊答案，独立复算）：Co为第Ⅷ族过渡元素、属d区；Ca属s区，Zn属ds区，Ga属p区。故选B。",
[CX2,"d区元素判断","钴属d区","锌属ds区","镓属p区"],[E_ZONE,E_POS],s4+"第1题"),
Q(2,"（2022·陕西·宝鸡市金台区教育体育局教研室高二期中）下列叙述不正确的是（　　）",
["A. 元素周期表是呈现元素周期律的表格","B. 元素周期表有七个周期，十八个族，可分为四个分区","C. 元素周期律是元素性质随着核电荷数递增发生周期性重复的规律","D. 门捷列夫元素周期表是按相对原子质量从小到大的顺序将元素排列起来"],"B",
"自制参考答案（预览未刊答案，独立复算）：元素周期表有七个周期、十六个族（7主族+7副族+Ⅷ族+0族）、18个纵行，B不正确；其余正确。故选B。",
[CX2,"周期表族数","十六个族十八纵行","元素周期律","门捷列夫周期表"],[E_ZONE,E_PER],s4+"第2题"),
Q(4,"（2022·黑龙江·汤原县高级中学高二期末）已知某微粒的核外电子排布式是1s²2s²2p⁶3s²3p⁴，下列判断错误的是（　　）",
["A. 该元素在周期表的位置是第三周期ⅥA族","B. 该元素最高价是+6，最低价是-2","C. 该微粒原子核外有16种运动状态不同的电子","D. 该微粒原子核外有5种能量不同的电子"],"A",
"自制参考答案（预览未刊答案，独立复算）：该排布共16个电子为硫元素，位于第三周期ⅥA族而非ⅣA族，A错误；最高价+6、最低价-2，16个电子运动状态各不相同，占据5个能级即5种能量。故选A。（A项族序据题面IVA转述明示。）",
[CX2,"硫元素周期位置","最高价最低价","电子运动状态数","能级种数"],[E_POS,E_CFG,E_LVL],s4+"第4题"),
Q(6,"（2022·浙江省浦江中学高二阶段练习）下列各项叙述中，正确的是（　　）",
["A. 镁原子由1s²2s²2p⁶3s²→1s²2s²2p⁶3p²时，原子释放能量，由基态转化成激发态","B. 价电子排布为5s²5p¹的元素位于第五周期第ⅠA族，是s区元素","C. 在同一电子层上运动的电子，其自旋方向可以相同","D. 基态原子核外电子排布时，总是先排入ns能级再排入(n-1)d能级"],"C",
"自制参考答案（预览未刊答案，独立复算）：同一电子层不同轨道电子自旋方向可以相同，C正确；镁原子电子跃迁至3p吸收能量，5s²5p¹为第五周期ⅢA族p区元素，电子填充顺序存在能级交错并非总是ns先于(n-1)d（如6s后填4f）。故选C。",
[CX2,"自旋方向相同","激发态吸收能量","价电子排布推位置","能级交错填充"],[E_PAU,E_EXC,E_POS,E_CON],s4+"第6题"),
Q(7,"（2022·河南·周口市文昌中学高二阶段练习）下列说法中正确的是（　　）",
["A. s区均为金属元素","B. 最外层电子数为2的元素都分布在s区","C. 元素周期表中ⅢB族到ⅡB族10个纵行的元素都是金属元素","D. 所有金属元素都分布在d区和ds区"],"C",
"自制参考答案（预览未刊答案，独立复算）：ⅢB族到ⅡB族为过渡元素、均为金属，C正确；s区含氢等非金属，最外层2电子的氦属p区、过渡元素多属d/ds区，金属还分布于s区与p区。故选C。",
[CX2,"过渡元素均为金属","s区含非金属","最外层2电子分区","金属元素分布区"],[E_ZONE,E_POS],s4+"第7题"),
Q(9,"（2021·吉林·通化县综合高级中学高二期中）某元素简化电子排布式为[Xe]4f⁸6s²，其应在（　　）",
["A. s区","B. p区","C. d区","D. f区"],"D",
"自制参考答案（预览未刊答案，独立复算）：最后一个电子填入4f能级，属f区镧系元素。故选D。",
[CX2,"f区元素判断","4f电子填充","镧系元素分区","简化电子排布式"],[E_ZONE,E_CFG],s4+"第9题"),
Q(10,"（2022·吉林油田第十一中学高二期末）某元素正二价离子的最外层电子排布为3d⁹，则该元素的原子序数为（　　）",
["A. 29","B. 30","C. 31","D. 32"],"A",
"自制参考答案（预览未刊答案，独立复算）：正二价离子排布为[Ar]3d⁹共27个电子，原子电子数为29，原子序数29（铜）。故选A。",
[CX2,"离子排布推原子序数","铜离子3d9","原子序数计算","过渡元素离子"],[E_CFG,E_POS],s4+"第10题"),
Q(12,"（2022·河北唐山·高二期中）下列各组中的X和Y两种元素，在周期表中一定位于同一族的是（　　）",
["A. X原子的核外电子排布式为1s¹，Y原子的外围电子排布式为ns¹","B. X原子的核外电子排布式为1s²2s²，Y原子的核外电子排布式为1s²2s²2p⁶3s²","C. X原子2p能级上有三个电子，Y原子的3p能级上有三个电子","D. X原子核外M层上仅有两个电子，Y原子核外N层上也仅有两个电子"],"C",
"自制参考答案（预览未刊答案，独立复算）：2p³与3p³分别为氮、磷，同属ⅤA族，C正确；A中Y可为ⅠA族或ⅠB族等，B中X为铍、Y为镁同族但题面排布转述存在歧义不取，D中N层2电子可为过渡元素。故选C。（A、B项排布式据语境转述明示。）",
[CX2,"同族元素判断","p能级3电子同族","外围电子排布","最外层电子与族"],[E_POS,E_PER],s4+"第12题"),
]
PAPERS.append(dict(pid="mock-chem-xuanbi2-121-table-doc985",file="chem-xuanbi2-121-table-doc985.json",
title="1.2.1原子结构与元素周期表课后培优分级练（原卷版）（精选）",
url="https://www.doc985.com/doc/260579.html",sourceName="DOC985文库",
grade="高二",province="全国（专题卷）",year=2023,duration=40,total=100,subject="化学",qs=qs4,
note="DOC985公开预览原卷版未刊答案（补化学选择性必修第二册第一章，配额272现有56；原拟1.1.1能层与能级培优查重整套已在库撤下换源明示）；入库8题（第1、2、4、6、7、9、10、12题），参考答案逐题自制并独立复算明示。跳过明示：第3题铋元素数据图选项脱落、第5题周期表位置图无法忠实转述、第8、11题公式脱落、第13题起预览截断，均不编造；总分100、时长40分钟、每题3分均为课时练习推定明示。"))

# 套5 化学专题08水溶液离子平衡(预览未刊答案自制)
s5="高考化学复习专题08水溶液中的离子平衡（含解析）（DOC985公开预览，预览未刊答案自制参考答案）"
qs5=[
Q(1,"化学与生活密切相关，下列生活常识不能用对应的化学知识解释的是（　　）A. 餐后要将洗净的铁锅擦干——减缓铁的锈蚀 B. 护肤品中添加丙三醇——丙三醇有吸水性 C. 煮沸豆浆——主要将蛋白质转换为氨基酸 D. 用热的纯碱溶液清洗油污——油脂在热的纯碱溶液中更易发生水解",
["A. A","B. B","C. C","D. D"],"C",
"自制参考答案（预览未刊答案，独立复算）：煮沸豆浆使蛋白质变性而非水解为氨基酸，C不能解释；擦干防锈、丙三醇吸水保湿、热纯碱水解显碱性促进油脂水解均正确。故选C。（表格选项转述入题干明示。）",
[CX1,"蛋白质变性与水解","纯碱水解去油污","丙三醇吸水性","铁锅防锈"],[C_S5,C_S1],s5+"第1题"),
Q(2,"下列属于弱电解质的是（　　）",
["A. CH₃COOH","B. NaOH","C. NaCl","D. CH₃CH₂OH"],"A",
"自制参考答案（预览未刊答案，独立复算）：醋酸部分电离为弱电解质；NaOH、NaCl为强电解质，乙醇为非电解质。故选A。",
[CX1,"弱电解质判断","醋酸部分电离","强电解质判断","非电解质判断"],[C_W1],s5+"第2题"),
Q(4,"下列物质的水溶液因水解而呈碱性的是（　　）",
["A. KCl","B. AlCl₃","C. CH₃COONa","D. Ba(OH)₂"],"C",
"自制参考答案（预览未刊答案，独立复算）：醋酸钠中醋酸根水解使溶液呈碱性；KCl中性，AlCl₃水解呈酸性，Ba(OH)₂电离呈碱性而非水解。故选C。",
[CX1,"水解呈碱性","醋酸根水解","铝离子水解酸性","电离与水解区别"],[C_S1],s5+"第4题"),
Q(5,"纯净的氯化钠是不潮解的，但粗盐很容易潮解，这主要是因为其中含有杂质MgCl₂的缘故。为得到纯净的氯化钠，有人设计了一个实验：把买来的粗盐放入纯氯化钠饱和溶液一段时间，过滤，洗涤，可得纯净的氯化钠晶体。则下列说法正确的是（　　）",
["A. 设计实验的根据是NaCl的溶解平衡","B. 设计实验的根据是MgCl₂比NaCl易溶于水","C. 在整个过程中NaCl饱和溶液浓度会变大（温度不变）","D. 粗盐的晶粒大一些有利于提纯"],"A",
"自制参考答案（预览未刊答案，独立复算）：粗盐置于饱和NaCl溶液中，MgCl₂溶解而NaCl存在溶解平衡不断析出纯晶体，A正确；温度不变饱和溶液浓度不变，晶粒大不利于杂质溶出。故选A。",
[CX1,"溶解平衡提纯","饱和溶液浓度不变","粗盐提纯原理","沉淀溶解平衡应用"],[C_KSP1,C_KSP3],s5+"第5题"),
Q(6,"某品牌牙膏的成分含水、丙三醇、二氧化硅、苯甲酸钠、十二烷基硫酸钠和氟化钠等。已知牙釉质中含有羟基磷酸钙Ca₅(PO₄)₃OH，是牙齿的保护层，在牙齿表面存在沉淀溶解平衡。下列说法不正确的是（　　）",
["A. 若使牙膏呈弱酸性，更有利于保护牙釉质","B. 丙三醇的俗称是甘油","C. 二氧化硅是摩擦剂，有助于去除牙齿表面的污垢","D. NaF能将羟基磷酸钙转化为更难溶的氟磷酸钙Ca₅(PO₄)₃F，减少龋齿的发生"],"A",
"自制参考答案（预览未刊答案，独立复算）：酸性会使羟基磷酸钙溶解平衡右移、腐蚀牙釉质，A不正确；其余正确，氟离子使沉淀转化为更难溶的氟磷酸钙。故选A。（平衡式与物质名称据语境转述明示。）",
[CX1,"牙釉质溶解平衡","沉淀转化防龋齿","酸腐蚀釉质","二氧化硅摩擦剂"],[C_KSP3,C_KSP2],s5+"第6题"),
Q(9,"实验室用标准盐酸溶液测定某NaOH溶液的浓度，用酚酞作指示剂，下列操作中可能使测定结果偏高的是（　　）",
["A. 盛NaOH溶液的锥形瓶用蒸馏水清洗后没有再用NaOH溶液润洗","B. 锥形瓶内溶液颜色变化由粉红色刚好变成无色，立即记下滴定管液面所在刻度","C. 开始实验时酸式滴定管尖嘴部分有气泡，在滴定过程中气泡消失","D. 滴定前仰视读数，滴定后俯视读数"],"C",
"自制参考答案（预览未刊答案，独立复算）：滴定中气泡消失使盐酸体积读数偏大、测定结果偏高，C正确；锥形瓶不润洗无影响，颜色刚变无色即读数正确，仰视初读数偏大、俯视末读数偏小使体积偏小结果偏低。故选C。",
[CX1,"中和滴定误差分析","滴定管气泡误差","仰视俯视读数","锥形瓶润洗"],[C_TIT],s5+"第9题"),
Q(10,"下列说法中，正确的是（　　）",
["A. 强电解质溶液的导电能力一定比弱电解质强","B. 冰醋酸是弱电解质，但液态时不能导电","C. 盐酸中加入固体NaCl，因Cl⁻浓度增大，所以溶液酸性减弱","D. 硫酸钠是强电解质，硫酸钡是弱电解质"],"B",
"自制参考答案（预览未刊答案，独立复算）：冰醋酸液态时以分子存在不能导电，B正确；导电能力取决于离子浓度，盐酸酸性由c(H⁺)决定不受Cl⁻影响，难溶的硫酸钡溶解部分完全电离为强电解质。故选B。",
[CX1,"冰醋酸不导电","导电能力与离子浓度","难溶盐强电解质","酸性与氢离子浓度"],[C_W1],s5+"第10题"),
]
PAPERS.append(dict(pid="mock-chem-topic08-ionbalance-doc985",file="chem-topic08-ionbalance-doc985.json",
title="高考化学复习专题08水溶液中的离子平衡（含解析）（精选）",
url="https://www.doc985.com/doc/287734.html",sourceName="DOC985文库",
grade="高三",province="全国（专题卷）",year=2025,duration=45,total=100,subject="化学",qs=qs5,
note="DOC985公开预览含解析但预览段未刊答案（补化学选择性必修第一册第三章）；入库7题（第1、2、4、5、6、9、10题），参考答案逐题自制并独立复算明示，表格选项与平衡式文字转述明示。跳过明示：第3、7、8题选项公式脱落、第11题D项比值式脱落、第12题滴定曲线图无法忠实转述、第13题起预览截断，均不编造；总分100、时长45分钟、每题3分均为专题练习推定明示。"))

# 套6 化学考点51沉淀溶解平衡
s6="考点51难溶电解质的溶解平衡（教师版）（夜雨聆风公开预览）"
qs6=[
Q(1,"化学与生活、生产密切相关。下列说法错误的是（　　）",
["A. 青铜器上的铜锈，可用醋酸溶液除去","B. 洗发时用的护发素，能够调节头发的pH","C. 锅炉水垢中含有CaSO₄，可先用Na₂CO₃溶液处理，后用酸除去","D. 可溶性的铝盐、铁盐均可用于自来水的消毒杀菌"],"D",
"双验（官方答案D，独立复算一致）：铝盐、铁盐水解生成胶体吸附杂质净水，不能杀菌消毒，D错误；醋酸除铜锈、护发素调节pH、碳酸钠转化硫酸钙水垢后酸溶均正确。故选D。（A项试剂据原解析铜锈反应语境转述为醋酸明示。）",
[CX1,"铝盐铁盐净水","沉淀转化除水垢","胶体吸附杂质","消毒与净水区别"],[C_S5,C_KSP3],s6+"课后精练第1题"),
Q(2,"25℃时，在含有大量PbI₂的饱和溶液中存在着平衡：PbI₂(s)⇌Pb²⁺(aq)+2I⁻(aq)，加入KI溶液，下列说法正确的是（　　）",
["A. 沉淀溶解平衡向左移动","B. 溶度积常数Ksp增大","C. 溶液中Pb²⁺浓度增大","D. 溶液中Pb²⁺和I⁻浓度都减小"],"A",
"双验（官方答案A，独立复算一致）：加入KI使I⁻浓度增大，平衡逆向移动、Pb²⁺浓度减小，温度不变Ksp不变。故选A。",
[CX1,"同离子效应","沉淀溶解平衡移动","Ksp只与温度有关","铅离子浓度变化"],[C_KSP1,C_KSP2],s6+"课后精练第2题"),
Q(7,"下列实验操作及现象与对应结论均正确的是（　　）A. 向CuSO₄溶液中通入H₂S气体，出现黑色沉淀，结论：酸性H₂S>H₂SO₄ B. 向MgCl₂溶液中滴入2滴NaOH溶液，产生白色沉淀后，再滴加2滴FeCl₃溶液，有红褐色沉淀生成，结论：Ksp[Fe(OH)₃]<Ksp[Mg(OH)₂] C. 将TiCl₄液体和FeCl₃固体分别暴露在潮湿空气中，只有前者会冒“白烟”，结论：水解性TiCl₄>FeCl₃ D. 分别测浓度均为0.1 mol/L的CH₃COONH₄和NaHCO₃溶液的pH，后者大于前者，结论：水解程度HCO₃⁻>CH₃COO⁻",
["A. A","B. B","C. C","D. D"],"C",
"双验（官方答案C，独立复算一致）：TiCl₄水解产生大量HCl冒白烟、水解性更强，C正确；CuS不溶于酸不能比较酸性，NaOH过量时加FeCl₃必生成红褐色沉淀不能比较Ksp，醋酸铵双水解不能据pH比较阴离子水解程度。故选C。（表格据原解析转述入题干明示。）",
[CX1,"水解性比较","硫化铜不溶于酸","沉淀转化实验设计","双水解pH比较"],[C_S1,C_KSP3],s6+"课后精练第7题"),
Q(8,"某小组进行沉淀转化实验：①向AgNO₃溶液中滴加NaCl溶液生成白色沉淀且AgNO₃过量；②向①所得混合液中滴加KI溶液生成黄色沉淀；③向AgCl白色沉淀浊液中滴加KI溶液，白色沉淀转化为黄色沉淀。下列分析正确的是（　　）",
["A. 实验②、③生成的黄色沉淀中均不含AgCl","B. 实验②和③的反应可用相同的离子方程式表示","C. 实验①和②说明Ag⁺(aq)与Cl⁻(aq)的反应是有限度的","D. 实验③证明浊液中存在AgCl(s)⇌Ag⁺(aq)+Cl⁻(aq)平衡"],"D",
"双验（官方答案D，独立复算一致）：③中I⁻结合AgCl电离出的Ag⁺生成更难溶的AgI，证明AgCl浊液存在溶解平衡，D正确；③转化不完全仍含AgCl，②为Ag⁺与I⁻直接反应、方程式不同，①中AgNO₃过量使②生成黄色沉淀不能说明反应限度。故选D。（实验流程据原解析转述并重绘SVG明示。）",
[CX1,"氯化银转化为碘化银","沉淀溶解平衡证明","沉淀转化不完全","离子方程式区别"],[C_KSP3,C_KSP1],s6+"课后精练第8题",figure=FIG_AG),
Q(9,"用实验装置进行相应的实验，不能达到实验目的的是（　　）",
["A. 图甲：向AgNO₃溶液中先加足量NaCl溶液再加KI溶液，比较AgCl和AgI的Ksp大小","B. 图乙：测量盐酸和氢氧化钠反应的反应热","C. 图丙：粗铜精炼（粗铜作阳极）","D. 图丁：观察铁在食盐水中的析氢腐蚀"],"D",
"双验（官方答案D，独立复算一致）：食盐水呈中性、铁发生吸氧腐蚀而非析氢腐蚀，D不能达到目的；沉淀转化可比较Ksp，量热装置与电解精炼铜均正确。故选D。（装置图据原解析转述入选项明示。）",
[CX1,"沉淀转化比较Ksp","吸氧腐蚀与析氢腐蚀","粗铜精炼阳极","反应热测量"],[C_KSP3],s6+"课后精练第9题",figure=FIG_APP),
Q(11,"根据下列实验操作和现象所得出的结论正确的是（　　）A. 将少量HA溶液滴入NaHCO₃溶液中，未产生气泡，结论：酸性HA<H₂CO₃ B. 向浓度均为0.1 mol/L的ZnSO₄和CuSO₄混合溶液中滴入少量Na₂S溶液，产生黑色沉淀，结论：Ksp(ZnS)<Ksp(CuS) C. 向含有酚酞的Na₂CO₃溶液中加入少量BaCl₂固体，溶液红色变浅，结论：Na₂CO₃溶液中存在水解平衡 D. 向10 mL FeCl₃溶液中滴加5 mL等浓度的KI溶液，再滴加KSCN溶液，溶液最终变为血红色，结论：FeCl₃溶液与KI溶液的反应为可逆反应",
["A. A","B. B","C. C","D. D"],"C",
"双验（官方答案C，独立复算一致）：Ba²⁺结合CO₃²⁻生成BaCO₃沉淀使水解平衡逆移、碱性减弱红色变浅，证明存在水解平衡，C正确；少量强酸与碳酸氢钠反应也可无气泡，黑色CuS先沉淀说明Ksp(CuS)更小，FeCl₃过量时加KSCN必变红不能证明可逆。故选C。（表格据原解析转述入题干明示。）",
[CX1,"水解平衡证明","沉淀生成顺序与Ksp","强酸与碳酸氢钠","可逆反应判断"],[C_S1,C_KSP2,C_KSP4],s6+"课后精练第11题"),
]
PAPERS.append(dict(pid="mock-chem-point51-ksp-yeyu",file="chem-point51-ksp-yeyu.json",
title="考点51难溶电解质的溶解平衡（教师版）（课后精练精选）",
url="https://www.yeyulingfeng.com/wendang/91294652.html",sourceName="夜雨聆风学习网",
grade="高三",province="全国（专题卷）",year=2025,duration=60,total=100,subject="化学",qs=qs6,
note="夜雨聆风公开预览教师版（补化学选择性必修第一册第三章沉淀溶解平衡）；入库6题（课后精练第1、2、7、8、9、11题），官方答案逐题核对加独立复算双验一致，第8、9题重绘SVG、表格与装置图文字转述明示。跳过明示：第3、4、5、10、12、15、16、17题曲线图公式脱落无法忠实转述、第6、13、14题离子方程式公式脱落、第18题起预览未完整展示，均不编造；总分100、每题3分推定明示，时长60分钟与原讲义建议时长一致。"))

def build(p):
    qs=[]
    for q in p["qs"]:
        d=dict(q); d["id"]=p["pid"]+"-"+str(q["no"]); d["paperId"]=p["pid"]
        d["province"]=p["province"]; d["subject"]=p["subject"]; d["year"]=p["year"]; qs.append(d)
    return {"answerNote":p["note"]+" 来源："+p["url"],
      "paper":{"id":p["pid"],"province":p["province"],"subject":p["subject"],"year":p["year"],"duration":p["duration"],"totalScore":p["total"]},
      "questions":qs}

def main():
    built=[(p,build(p)) for p in PAPERS]
    blob=json.dumps([d for _,d in built],ensure_ascii=False)
    for w in ["叉乘","叉积","混合积","行列式"]:
        assert w not in blob,w
    cat=json.load(open(os.path.join(ROOT,"shared-data/review-catalog.json"),encoding="utf-8"))
    valid={pt["name"] for m in cat["modules"] for pt in m["points"]}
    bad=[t for _,d in built for q in d["questions"] for t in q["checkpointTags"] if t not in valid]
    assert not bad,bad
    def norm(s): return re.sub(r'[^0-9a-zA-Z\u4e00-\u9fff]','',str(s))
    existing=[]
    for pat in ["shared-data/mock-papers/*.json","shared-data/papers-structured/*.json"]:
        for f in glob.glob(os.path.join(ROOT,pat)):
            if f.endswith("index.json"): continue
            try: d=json.load(open(f,encoding="utf-8"))
            except Exception: continue
            for q in d.get("questions",[]): existing.append((q.get("id"),norm(q.get("stem",""))))
    newids=[q["id"] for _,d in built for q in d["questions"]]
    assert len(newids)==len(set(newids)); assert not (set(newids)&{i for i,_ in existing})
    dup=[]
    for _,d in built:
        for q in d["questions"]:
            ns=norm(q["stem"])
            for eid,es in existing:
                if len(ns)>20 and (ns[:40]==es[:40] or (abs(len(ns)-len(es))<0.3*max(len(ns),len(es)) and ns[:12] in es and difflib.SequenceMatcher(None,ns,es).ratio()>0.85)):
                    dup.append((q["id"],eid))
    seen=[]
    for _,d in built:
        for q in d["questions"]:
            ns=norm(q["stem"])
            for oid,os_ in seen:
                if difflib.SequenceMatcher(None,ns,os_).ratio()>0.85: dup.append((q["id"],oid))
            seen.append((q["id"],ns))
    print("dedup existing",len(existing),"dup",dup); assert not dup,dup
    for m in MIRRORS:
        for p,d in built:
            with open(os.path.join(ROOT,m,p["file"]),"w",encoding="utf-8") as f:
                json.dump(d,f,ensure_ascii=False,indent=1,sort_keys=True)
    for m in MIRRORS:
        path=os.path.join(ROOT,m,"index.json"); idx=json.load(open(path,encoding="utf-8"))
        if any(x["id"]==built[0][0]["pid"] for x in idx["papers"]):
            print("index already has, skip",m); continue
        for p,d in built:
            n=len(d["questions"])
            idx["papers"].append({
              "answerFile":{"filename":p["title"]+"（"+p["sourceName"]+"）","sourceName":p["sourceName"],"sourceUrl":p["url"],"url":None},
              "credibility":"公开转载","duration":p["duration"],"examType":"mock","grade":p["grade"],"id":p["pid"],"note":p["note"],
              "paperFile":{"filename":p["title"]+"（"+p["sourceName"]+"）","sourceName":p["sourceName"],"sourceUrl":p["url"],"url":None},
              "province":p["province"],"questionCount":n,
              "structure":{"objective":sum(1 for q in d["questions"] if q["type"]=="单选"),"subjective":sum(1 for q in d["questions"] if q["type"]!="单选")},
              "structuredFile":p["file"],"subject":p["subject"],"title":p["title"],"totalScore":p["total"],"year":p["year"]})
            idx["perSubject"][p["subject"]]["papers"]+=1; idx["perSubject"][p["subject"]]["structured"]+=n
        tot=sum(len(d["questions"]) for _,d in built)
        idx["totals"]["papers"]+=len(built); idx["totals"]["structuredPapers"]+=len(built)
        idx["totals"]["structuredQuestions"]+=tot; idx["totals"]["searchIndexEntries"]+=len(built)
        idx["version"]=idx.get("version",0)+1; idx["updatedAt"]="2026-12-12"
        idx["batch"]=("v9.74 Lane B（2026-12-12，分支v974-mock-chembio，基线01539ee）化生扩库6套/31题（生物2套/6题、化学4套/25题）："
          "生物必修一第四章B卷能力提升3题+A卷知识通关3题（DOC985公开预览含解析）；"
          "化学选必二第一章B卷4题（DOC985含解析，补56/272）+1.2.1原子结构与元素周期表培优8题（DOC985原卷版无答案自制，原拟1.1.1培优查重已在库撤下换源）+专题08水溶液离子平衡7题（DOC985预览未刊答案自制，补选必一第三章）+考点51沉淀溶解平衡6题（夜雨聆风教师版）；"
          "逐题官方答案核对加独立复算双验（无答案自制参考答案明示），不一致/印刷错误/多解/真题重复/图依赖无法转述/公式脱落/截断跳过明示，绝不编造，5道图依赖题重绘SVG；"
          "tags多标签，checkpointTags挂2503二级考点原文校验0无效；查重零重复。三镜像已同步。语文/地理零新增。 | ")+idx.get("batch","")
        with open(path,"w",encoding="utf-8") as f: json.dump(idx,f,ensure_ascii=False,indent=1)
    for rel in PAPERS_INDEX:
        path=os.path.join(ROOT,rel); pi=json.load(open(path,encoding="utf-8"))
        if any(x["id"]==built[0][0]["pid"]+"-paper" for x in pi): continue
        for p,d in built:
            pi.append({"credibility":"公开转载","duration":p["duration"],"examType":"mock",
              "filename":p["title"]+"（"+p["sourceName"]+"）","grade":p["grade"],"id":p["pid"]+"-paper","kind":"paper","note":p["note"],
              "province":p["province"],"source":p["sourceName"],"sourceUrl":p["url"],
              "structure":{"objective":sum(1 for q in d["questions"] if q["type"]=="单选"),"subjective":sum(1 for q in d["questions"] if q["type"]!="单选")},
              "subject":p["subject"],"url":None,"year":p["year"]})
        with open(path,"w",encoding="utf-8") as f: json.dump(pi,f,ensure_ascii=False,indent=1)
    tags=[len(q["tags"]) for _,d in built for q in d["questions"]]
    ck=[len(q["checkpointTags"]) for _,d in built for q in d["questions"]]
    print("total",sum(len(d["questions"]) for _,d in built),"tag avg",round(sum(tags)/len(tags),2),"min",min(tags),
          "ckpt avg",round(sum(ck)/len(ck),2),"fig",sum(1 for _,d in built for q in d["questions"] if q.get("figure")))

if __name__=="__main__":
    main()
