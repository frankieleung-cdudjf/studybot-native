# -*- coding: utf-8 -*-
"""v9.78 Lane B 化生扩库6套 (基线237d90c, 模拟596套/9301题).
优先缺口: 化学选必二三章(69/272,60/244,70/272)、生物必修一第五章(111/392).
来源公开免费预览(DOC985原卷版/book118试读/通通好课PDF/21世纪教育网),
无需登录付费. 双验: 官方答案+独立复算一致才入; DOC985原卷版未刊答案,
逐题自制复算并交叉核对; 不一致/印刷错误/多解/真题/图依赖无法转述/
公式脱落/截断跳过明示, 绝不编造. 图依赖可忠实重绘者带SVG figure.
生物B1/B2为既有单元卷(26965581)此前跳过的图依赖题救援重绘, 与已入库
10题零重复; B3为同站光合课时练习新源."""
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
CX2A = "选择性必修第二册 · 第一章 原子结构与性质"
CX2B = "选择性必修第二册 · 第二章 分子结构与性质"
CX2C = "选择性必修第二册 · 第三章 晶体结构与性质"
BX1 = "必修第一册 · 第五章 细胞的能量供应和利用"
# 化学选必二考点原文
K_LAYER="能层与能级（s、p、d、f 的轨道数与最多容纳电子数）"
K_ORDER="构造原理与能量顺序（1s2s2p…、能级交错）"
K_CLOUD="电子云的概念与概率密度"
K_ORBIT="原子轨道的形状（s 球形、p 哑铃形）与伸展方向"
K_GROUND="基态与激发态、原子光谱的成因 *"
K_SIGMA="σ 键与 π 键的判断（成键方式、数目）"
K_BOND="键参数（键能、键长、键角）与分子性质"
K_POLAR="共价键的极性（极性键与非极性键）"
K_VSEPR="价层电子对互斥（VSEPR）模型的计算（中心原子价层电子对数）"
K_HYBRID="杂化轨道理论（sp、sp²、sp³ 与等性杂化）"
K_SHAPE="分子空间构型的判断流程（电子对构型→分子构型→键角）"
K_TYPICAL="典型分子构型汇总（CO₂、BF₃、CH₄、NH₃、H₂O、SO₂ 等）"
K_ISOE="等电子原理与等电子体 *"
K_VDW="范德华力及其对熔沸点的影响"
K_HBOND="氢键的形成条件与表示（X—H…Y）"
K_HBEFF="氢键对物质性质的影响（沸点反常、溶解度、密度）"
K_MOLPOLAR="分子的极性判断（键的极性与空间构型的综合）"
K_SOLUB="相似相溶原理与溶解性比较"
K_ACID="无机含氧酸酸性强弱的比较（非羟基氧原子数）*"
K_CRYSTAL="晶体与非晶体的区别（自范性、熔点、各向异性、X 射线衍射）"
K_CELL="晶胞的概念（无隙并置）"
K_COUNT="晶胞中粒子数的计算（均摊法：顶点 1/8、棱 1/4、面 1/2、体内 1）"
K_MOLCRY="分子晶体的结构特点与性质（熔点低、硬度小）"
K_COVCRY="共价晶体的结构与性质（金刚石、二氧化硅的空间网状结构）"
K_DISCERN="分子晶体与共价晶体的辨析"
K_GRAPHITE="石墨的混合型晶体（层状、导电）"
K_TYPICALCRY="典型晶体结构与性质汇总"
K_METAL="金属键与金属晶体的通性（导电、导热、延展性）"
K_IONIC="离子晶体的代表结构（NaCl、CsCl、CaF₂ 的配位数）*"
K_LATTICE="晶格能的概念及其对离子晶体性质的影响"
K_FOUR="四类晶体的组成、作用力与性质比较表"
# 生物必修一第五章考点原文
B_ENZYME_MECH="酶的作用机理"
B_ENZYME_CHAR="酶的特性（高效性、专一性、作用条件温和）"
B_ENZYME_CURVE="温度与 pH 对酶活性的影响（曲线）"
B_ENZYME_EXP="探究影响酶活性的条件（实验设计与变量控制）"
B_ATP_USE="ATP 的利用与放能、吸能反应"
B_ATP_CONV="ATP 与 ADP 的相互转化"
B_ATP_SRC="ATP 的合成来源"
B_AEROBIC="有氧呼吸的过程"
B_ANAEROBIC="无氧呼吸的过程与类型"
B_RESP_CMP="有氧呼吸与无氧呼吸的比较"
B_RESP_EQ="细胞呼吸反应式与能量计算"
B_YEAST="探究酵母菌细胞呼吸的方式（实验装置与检测）"
B_RESP_APP="细胞呼吸原理在生产生活中的应用"
B_O2CO2="O₂ 吸收量与 CO₂ 释放量的定量分析"
B_PIGMENT="叶绿体中的色素与吸收光谱"
B_LIGHT="光反应阶段"
B_DARK="暗反应阶段（卡尔文循环）"
B_LD_LINK="光反应与暗反应的联系"
B_PHOTO_EQ="光合作用的反应式与元素追踪"
B_LIGHT_INT="光照强度对光合速率的影响（补偿点与饱和点）"
B_CO2_TEMP="CO₂ 浓度、温度等其他因素"
B_GROSS_NET="总光合速率与净光合速率"
B_AGRI="光合作用原理在农业生产中的应用"
B_COMBINED="光合作用与细胞呼吸的综合曲线分析"

def svg(body, h=240):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 560 %d" font-family="sans-serif" '
    'font-size="13" fill="none" stroke="#222" stroke-width="1.5">%s</svg>' % (h, body))
FIG_CELL = svg(
'<polygon points="150,60 330,60 400,120 220,120" fill="#eaf2f8"/>'
'<polygon points="150,200 330,200 400,120 220,120" fill="none"/>'
'<path d="M150 60 L150 200 M330 60 L330 200 M400 120 L400 200 M220 120 L220 200 M150 200 L330 200 L400 200" stroke="#222"/>'
'<circle cx="150" cy="60" r="9" fill="#2471a3"/><circle cx="330" cy="60" r="9" fill="#2471a3"/>'
'<circle cx="400" cy="120" r="9" fill="#2471a3"/><circle cx="220" cy="120" r="9" fill="#2471a3"/>'
'<circle cx="150" cy="200" r="9" fill="#2471a3"/><circle cx="330" cy="200" r="9" fill="#2471a3"/>'
'<circle cx="400" cy="200" r="9" fill="#2471a3"/><circle cx="220" cy="200" r="9" fill="#2471a3"/>'
'<circle cx="275" cy="90" r="8" fill="#5dade2"/><circle cx="275" cy="200" r="8" fill="#5dade2"/>'
'<circle cx="365" cy="160" r="8" fill="#5dade2"/><circle cx="185" cy="130" r="8" fill="#5dade2"/>'
'<circle cx="240" cy="115" r="7" fill="#c0392b"/><circle cx="310" cy="115" r="7" fill="#c0392b"/>'
'<circle cx="240" cy="165" r="7" fill="#c0392b"/><circle cx="310" cy="165" r="7" fill="#c0392b"/>'
'<text x="30" y="40" fill="#222" stroke="none">据原解析转述重绘：B为阳离子，在顶点和面心</text>'
'<text x="30" y="65" fill="#2471a3" stroke="none">● B（顶点8个、面心6个）</text>'
'<text x="30" y="90" fill="#c0392b" stroke="none">● A为阴离子，在正方体内共8个（示意画4个）</text>', 230)
FIG_ENZYME_X = svg(
'<path d="M70 200 L70 30 M70 200 L520 200" stroke="#222"/>'
'<path d="M90 195 Q200 60 290 55 Q390 60 500 195" stroke="#2471a3" stroke-width="2.2"/>'
'<path d="M90 198 Q200 120 290 115 Q390 120 500 198" stroke="#c0392b" stroke-width="2.2"/>'
'<path d="M290 55 L290 200" stroke="#888" stroke-dasharray="5 4"/>'
'<text x="20" y="45" fill="#222" stroke="none">淀粉酶活性</text>'
'<text x="430" y="225" fill="#222" stroke="none">温度</text>'
'<text x="330" y="70" fill="#2471a3" stroke="none">加入X前</text>'
'<text x="330" y="130" fill="#c0392b" stroke="none">加入X后</text>'
'<text x="240" y="225" fill="#222" stroke="none">最适温度相同</text>'
'<text x="90" y="25" fill="#222" stroke="none">据原解析转述重绘：加X前后最适温度相同、活性降低</text>')
FIG_ATP = svg(
'<rect x="40" y="80" width="110" height="55" fill="#fdedec"/><text x="55" y="112" fill="#222" stroke="none">有机物</text>'
'<rect x="225" y="80" width="110" height="55" fill="#eaf2f8"/><text x="255" y="112" fill="#222" stroke="none">ATP</text>'
'<rect x="410" y="80" width="110" height="55" fill="#fef9e7"/><text x="425" y="112" fill="#222" stroke="none">生命活动</text>'
'<path d="M150 95 L225 95" stroke="#2471a3" marker-end="url(#a)"/><text x="165" y="85" fill="#222" stroke="none">a 呼吸</text>'
'<path d="M225 125 L150 125" stroke="#888"/><text x="160" y="150" fill="#222" stroke="none">b 合成ATP</text>'
'<path d="M335 107 L410 107" stroke="#c0392b"/><text x="345" y="95" fill="#222" stroke="none">c 水解</text>'
'<text x="40" y="40" fill="#222" stroke="none">据原解析转述重绘：a为细胞呼吸，b为ATP合成，c为ATP水解</text>'
'<text x="40" y="190" fill="#222" stroke="none">吸能反应与c（ATP水解）相联系，放能反应与b相联系</text>', 210)
FIG_PH = svg(
'<path d="M70 200 L70 30 M70 200 L520 200" stroke="#222"/>'
'<path d="M90 60 Q180 55 250 110 Q320 170 400 185 L500 185" stroke="#2471a3" stroke-width="2.2"/>'
'<text x="15" y="45" fill="#222" stroke="none">淀粉剩余量</text>'
'<text x="480" y="225" fill="#222" stroke="none">pH</text>'
'<text x="120" y="225" fill="#222" stroke="none">3</text><text x="285" y="225" fill="#222" stroke="none">7</text>'
'<text x="360" y="225" fill="#222" stroke="none">9</text><text x="470" y="225" fill="#222" stroke="none">13</text>'
'<text x="90" y="25" fill="#222" stroke="none">据原解析转述重绘：pH约7时淀粉剩余量最少，pH13酶已变性失活</text>')
FIG_GAPDH = svg(
'<path d="M70 200 L70 30 M70 200 L520 200" stroke="#222"/>'
'<path d="M90 180 L200 175 Q300 90 500 80" stroke="#2471a3" stroke-width="2.2"/>'
'<path d="M90 180 L500 185" stroke="#c0392b" stroke-width="2.2"/>'
'<text x="15" y="45" fill="#222" stroke="none">GAPDH活性</text>'
'<text x="460" y="225" fill="#222" stroke="none">时间</text>'
'<text x="380" y="70" fill="#2471a3" stroke="none">光照处理</text>'
'<text x="380" y="210" fill="#c0392b" stroke="none">黑暗处理</text>'
'<text x="90" y="25" fill="#222" stroke="none">据原解析转述重绘：暗处24h后光照组GAPDH活性较高</text>')
FIG_ATP_ENZYME = svg(
'<text x="30" y="30" fill="#222" stroke="none">图甲 据原解析转述：①光反应 ②暗反应 ③细胞呼吸 ④ATP水解供能</text>'
'<rect x="40" y="55" width="100" height="45" fill="#fef9e7"/><text x="55" y="82" fill="#222" stroke="none">①光反应</text>'
'<rect x="180" y="55" width="100" height="45" fill="#eaf2f8"/><text x="195" y="82" fill="#222" stroke="none">②暗反应</text>'
'<rect x="320" y="55" width="110" height="45" fill="#fdedec"/><text x="330" y="82" fill="#222" stroke="none">③细胞呼吸</text>'
'<rect x="40" y="130" width="150" height="45" fill="#eaFAf1"/><text x="50" y="157" fill="#222" stroke="none">④ATP水解→骨骼肌收缩</text>'
'<path d="M140 77 L180 77 M280 77 L320 77 M375 100 L160 140" stroke="#2471a3"/>'
'<text x="300" y="140" fill="#222" stroke="none">图乙 生成物量—时间</text>'
'<path d="M300 210 L300 150 M300 210 L520 210" stroke="#222"/>'
'<path d="M310 205 Q380 160 430 158 L515 158" stroke="#c0392b" stroke-width="2.2"/>'
'<text x="420" y="228" fill="#222" stroke="none">d分钟后平台</text>', 240)
FIG_SUGARCANE = svg(
'<rect x="40" y="60" width="140" height="60" fill="#fef9e7"/><text x="55" y="95" fill="#222" stroke="none">①光反应</text>'
'<rect x="230" y="60" width="140" height="60" fill="#eaf2f8"/><text x="245" y="95" fill="#222" stroke="none">②暗反应</text>'
'<rect x="40" y="150" width="180" height="50" fill="#fdedec"/><text x="55" y="180" fill="#222" stroke="none">③细胞呼吸</text>'
'<path d="M180 80 L230 80" stroke="#2471a3"/><text x="175" y="70" fill="#222" stroke="none">NADPH、ATP</text>'
'<text x="390" y="85" fill="#222" stroke="none">有机物</text><path d="M370 90 L390 90" stroke="#2471a3"/>'
'<text x="30" y="35" fill="#222" stroke="none">据原解析转述重绘：甘蔗叶肉细胞①光反应②暗反应③细胞呼吸</text>', 220)
FIG_ROOT = svg(
'<path d="M70 200 L70 30 M70 200 L520 200" stroke="#222"/>'
'<path d="M90 200 L230 200 Q330 120 430 95 L510 90" stroke="#2471a3" stroke-width="2.2"/>'
'<path d="M230 200 L230 60 M430 200 L430 60" stroke="#888" stroke-dasharray="5 4"/>'
'<text x="15" y="45" fill="#222" stroke="none">CO₂释放速率</text>'
'<text x="470" y="225" fill="#222" stroke="none">时间</text>'
'<text x="220" y="225" fill="#222" stroke="none">a</text><text x="420" y="225" fill="#222" stroke="none">b</text>'
'<text x="90" y="25" fill="#222" stroke="none">据原解析转述重绘：a之前无CO₂释放，a~b酒精型无氧呼吸增强</text>')
FIG_YEAST = svg(
'<rect x="60" y="70" width="170" height="90" fill="#fdedec"/><text x="80" y="105" fill="#222" stroke="none">条件X（无氧）</text>'
'<text x="80" y="135" fill="#222" stroke="none">酵母菌+葡萄糖→酒精</text>'
'<rect x="330" y="70" width="170" height="90" fill="#eaf2f8"/><text x="350" y="105" fill="#222" stroke="none">条件Y（有氧）</text>'
'<text x="350" y="135" fill="#222" stroke="none">酵母菌+葡萄糖→CO₂+H₂O</text>'
'<text x="30" y="40" fill="#222" stroke="none">据原解析转述重绘：X产酒精为无氧，Y为有氧；物质a为CO₂</text>'
'<text x="30" y="195" fill="#222" stroke="none">试剂甲检测酒精（酸性重铬酸钾溶液）</text>', 215)
FIG_O2CURVE = svg(
'<path d="M70 200 L70 30 M70 200 L520 200" stroke="#222"/>'
'<path d="M90 80 Q200 130 300 145 L510 145" stroke="#2471a3" stroke-width="2.2"/>'
'<path d="M90 200 Q220 160 300 145 L510 120" stroke="#c0392b" stroke-width="2.2"/>'
'<path d="M190 200 L190 60 M300 200 L300 60" stroke="#888" stroke-dasharray="5 4"/>'
'<text x="15" y="45" fill="#222" stroke="none">相对值</text>'
'<text x="430" y="225" fill="#222" stroke="none">O₂浓度</text>'
'<text x="180" y="225" fill="#222" stroke="none">a</text><text x="290" y="225" fill="#222" stroke="none">b</text>'
'<text x="400" y="135" fill="#2471a3" stroke="none">甲 CO₂释放量</text>'
'<text x="400" y="110" fill="#c0392b" stroke="none">乙 O₂吸收量</text>'
'<text x="90" y="25" fill="#222" stroke="none">据原解析数据转述：a时CO₂释放0.6、O₂吸收0.3，b时二者相等约0.7</text>')
FIG_JASMINE = svg(
'<text x="30" y="30" fill="#222" stroke="none">图甲 据题干转述：广口瓶+茉莉花+NaHCO₃溶液，红色液滴示气体量变化</text>'
'<rect x="70" y="60" width="150" height="110" fill="#eaf2f8"/><text x="95" y="110" fill="#222" stroke="none">茉莉花</text>'
'<text x="85" y="145" fill="#222" stroke="none">NaHCO₃溶液</text>'
'<path d="M220 85 L330 85" stroke="#222"/><circle cx="280" cy="85" r="6" fill="#c0392b"/>'
'<text x="250" y="70" fill="#222" stroke="none">红色液滴</text>'
'<text x="360" y="55" fill="#222" stroke="none">图乙 光合速率—光照强度</text>'
'<path d="M370 190 L370 80 M370 190 L530 190" stroke="#222"/>'
'<path d="M375 175 Q440 110 480 105 L525 105" stroke="#2471a3" stroke-width="2.2"/>'
'<text x="365" y="210" fill="#222" stroke="none">A</text><text x="470" y="210" fill="#222" stroke="none">B</text>', 225)
FIG_PHOTO_PROC = svg(
'<rect x="50" y="70" width="180" height="90" fill="#fef9e7"/><text x="70" y="105" fill="#222" stroke="none">甲 类囊体薄膜</text>'
'<text x="70" y="135" fill="#222" stroke="none">光反应（色素）</text>'
'<rect x="330" y="70" width="180" height="90" fill="#eaf2f8"/><text x="350" y="105" fill="#222" stroke="none">乙 叶绿体基质</text>'
'<text x="350" y="135" fill="#222" stroke="none">暗反应（多种酶）</text>'
'<path d="M230 95 L330 95" stroke="#2471a3"/><text x="235" y="85" fill="#222" stroke="none">a ATP、NADPH</text>'
'<path d="M330 140 L230 140" stroke="#888"/><text x="240" y="160" fill="#222" stroke="none">b ADP、Pi</text>'
'<text x="30" y="40" fill="#222" stroke="none">据原解析转述重绘：c为CO₂，经固定与C₃还原生成(CH₂O)和C₅</text>', 200)

# 套1 化学选必二第一章 能层能级
s1="1.1.1能层与能级基态与激发态原子光谱课后培优分级练人教版2019选择性必修2原卷版（DOC985公开预览）"
qs1=[
Q(9,"下列各电子层中不包含d能级的是（　　）",["A. N电子层","B. M电子层","C. L电子层","D. O电子层"],"C",
"自制复算（原卷版未刊答案，独立复算并交叉核对）：L电子层为第二能层，只有s、p能级，不含d能级；M、N、O电子层均含d能级。故选C。",
[CX2A,"L电子层不含d能级","第二能层sp能级","能层与能级对应"],[K_LAYER],s1+"基础过关练第9题"),
Q(10,"下列说法正确的是（　　）",["A. 第三电子层有s、p共2种轨道","B. 3d轨道最多容纳5个电子","C. 第二电子层最多容纳18个电子","D. 无论是哪一电子层的s轨道，最多容纳的电子数均为2"],"D",
"自制复算（原卷版未刊答案，独立复算并交叉核对）：s轨道只有1个原子轨道，最多容纳2个电子，D正确；第三层有s、p、d三种能级，3d最多容纳10个电子，第二层最多容纳8个电子。故选D。",
[CX2A,"s轨道最多2个电子","第三层三种能级","第二层最多8个电子"],[K_LAYER,K_ORBIT],s1+"基础过关练第10题"),
Q(12,"以下可正确表示一个明确的原子轨道的是（　　）",["A. 2d","B. 3p","C. 2s","D. L层"],"C",
"自制复算（原卷版未刊答案，独立复算并交叉核对）：2s表示一个明确的原子轨道，C正确；2d不存在，3p含3个伸展方向不明确，L层是能层不是轨道。故选C。",
[CX2A,"明确的原子轨道2s","3p三个伸展方向","能层与轨道区分"],[K_ORBIT,K_LAYER],s1+"拓展培优练第12题"),
Q(13,"下列各能级中能量最高的是（　　）",["A. 4f","B. 4p","C. 3d","D. 4s"],"A",
"自制复算（原卷版未刊答案，独立复算并交叉核对）：电子填入顺序为4s、3d、4p、4f，能量依次升高，4f最高。故选A。",
[CX2A,"4f能量最高","4s3d4p4f顺序","能级交错"],[K_ORDER],s1+"拓展培优练第13题"),
Q(15,"下列轨道按能量由高到低排列正确的是（　　）",["A. 3d>3p>3s","B. 2pₓ>2p_y>2p_z","C. 1s>2s>3s","D. 5s>4f>4d"],"A",
"自制复算（原卷版未刊答案，独立复算并交叉核对）：同一能层ns<np<nd，3d>3p>3s，A正确；2p三个轨道能量相同，1s<2s<3s，4f>4d>5s。故选A。",
[CX2A,"同能层轨道能量顺序","3d大于3p大于3s","p轨道能量相同"],[K_ORDER,K_ORBIT],s1+"拓展培优练第15题"),
Q(16,"下列关于一定原子轨道上运动的电子的判断正确的是（　　）",["A. 一个原子轨道上只有一个电子","B. 处在同一原子轨道上的电子运动状态完全相同","C. 处在同一能级中的电子（基态）能量一定相同","D. 处于同一能层上的电子（基态）能量一定不同"],"C",
"自制复算（原卷版未刊答案，独立复算并交叉核对）：基态同一能级电子能量相同，C正确；一个轨道最多容纳2个自旋相反的电子、运动状态不同，同一能层不同能级能量不同但同一能级相同。故选C。",
[CX2A,"同一能级电子能量相同","轨道容纳2个电子","电子运动状态不同"],[K_LAYER,K_ORBIT],s1+"拓展培优练第16题"),
]
PAPERS.append(dict(pid="mock-chem-xuanbi2-ch1-energy-level-doc985",file="chem-xuanbi2-ch1-energy-level-doc985.json",
title="选择性必修2第1章能层与能级培优分级练（精选）",
url="https://www.doc985.com/doc/260585.html",sourceName="DOC985",
grade="高二",province="全国（专题卷）",year=2023,duration=30,total=100,subject="化学",qs=qs1,
note="DOC985公开预览原卷版未刊答案（补化学选择性必修第二册第一章，配额272现有69）；入库6题（基础过关练第9、10题，拓展培优练第12、13、15、16题），逐题自制独立复算并交叉核对。跳过明示：第1至7题已由解析版同源卷入库不重复、第8题氢原子3d与4s能量易混、第11、14、17、18题选项截断或易混，均不编造；总分100、时长30分钟、每题3分均为专题练习推定明示。"))

# 套2 化学选必二第二章 分子结构
s2="高中化学选修二第二章分子结构与性质检测题有答案（book118公开试读）"
qs2=[
Q(1,"下列物质中，所有原子最外层均达到8电子稳定结构的化合物是（　　）",["A. PCl₅","B. CCl₄","C. P₄（正四面体形）","D. NH₃"],"B",
"双验（官方答案B，独立复算一致）：CCl₄中碳与氯最外层均达8电子，B正确；PCl₅中磷最外层10个电子，P₄为单质，NH₃中氢为2电子稳定结构。故选B。",
[CX2B,"8电子稳定结构判断","四氯化碳","PCl5磷10电子"],[K_POLAR,K_SHAPE],s2+"选择题第1题"),
Q(2,"能够用键能解释的是（　　）",["A. 氮气的化学性质比氧气稳定","B. 常温常压下，溴呈液体，碘为固体","C. 稀有气体一般很难发生化学反应","D. 乙醇能够任意比例与水互溶"],"A",
"双验（官方答案A，独立复算一致）：氮氮三键键能大，氮气化学性质稳定，可用键能解释，A正确；溴碘状态与分子间作用力有关，稀有气体与稳定电子层结构有关，乙醇与水互溶与氢键有关。故选A。",
[CX2B,"键能解释氮气稳定","氮氮三键键能大","氢键与互溶区分"],[K_BOND,K_HBEFF,K_VDW],s2+"选择题第2题"),
Q(3,"电子总数或价电子总数相等、原子数也相同的分子或离子的空间构型是相同的，下列各组微粒空间构型不相同的是（　　）",
["A. CO₂和NO₂","B. CO₂和N₂O","C. SO₃和NO₃⁻","D. SO₄²⁻和ClO₄⁻"],"A",
"双验（官方答案A，独立复算一致）：CO₂价电子总数16、NO₂为17，不相等，空间构型分别为直线形与V形，不相同，A符合题意；其余各组价电子总数与原子数均相同，构型相同。故选A。",
[CX2B,"等电子体空间构型","CO2与NO2构型不同","价电子总数计算"],[K_ISOE,K_SHAPE,K_TYPICAL],s2+"选择题第3题"),
Q(4,"下列说法错误的是（　　）",["A. C₃H₈中碳原子都采用sp³杂化","B. O₂、CO₂、N₂都是非极性分子","C. 酸性：H₂CO₃<H₃PO₄<HClO","D. CO的一种等电子体为NO⁺"],"C",
"双验（官方答案C，独立复算一致）：HClO不是氯的最高价含氧酸，酸性弱于H₂CO₃，正确顺序为HClO<H₂CO₃<H₃PO₄，C错误；丙烷碳原子均为sp³杂化，O₂、CO₂、N₂均为非极性分子，NO⁺与CO互为等电子体。故选C。（D项电子式脱落，据原解析转述明示。）",
[CX2B,"含氧酸酸性比较","HClO酸性弱于碳酸","丙烷sp3杂化","CO等电子体NO+"],[K_ACID,K_HYBRID,K_MOLPOLAR,K_ISOE],s2+"选择题第4题"),
Q(5,"下列叙述中正确的是（　　）",
["A. 能电离出H⁺的化合物除水外都是酸，分子中含有几个氢原子它就是几元酸","B. 无机含氧酸分子中含有几个羟基，它就属于几元酸","C. H₃PO₄和H₂CO₃分子中非羟基氧的个数均为1，但它们的酸性不相近，H₃PO₄是中强酸而H₂CO₃是弱酸","D. 同一元素的含氧酸，该元素的化合价越高，其酸性越强，氧化性也越强"],"C",
"双验（官方答案C，独立复算一致）：H₃PO₄与H₂CO₃非羟基氧个数均为1，但碳酸溶液中存在CO₂溶解平衡，酸性不相近，C正确；NaHSO₄能电离H⁺却是盐，H₃BO₃含3个羟基却为一元酸，HClO氧化性最强而酸性最弱。故选C。",
[CX2B,"非羟基氧个数与酸性","磷酸中强酸碳酸弱酸","几元酸判断"],[K_ACID],s2+"选择题第5题"),
Q(6,"下列说法不正确的是（　　）",
["A. 不是所有的共价键（σ键）都具有方向性","B. N≡N的键能比N=N与N—N的键能和大，所以N≡N不易发生加成反应","C. 根据电负性及价层电子对互斥理论可知，OF₂分子的构型与H₂O分子的构型相同","D. 基态Na原子核外电子占有3个能层、4个能级、6个原子轨道，有6种运动状态不同的电子"],"D",
"双验（官方答案D，独立复算一致）：每个电子运动状态都不同，钠原子有11个电子，有11种运动状态不同的电子，D不正确；s轨道球对称形成的σ键无方向性，OF₂与H₂O均为V形。故选D。",
[CX2B,"电子运动状态数目","钠11种运动状态","s轨道无方向性","OF2与水同为V形"],[K_SIGMA,K_BOND,K_SHAPE,K_LAYER],s2+"选择题第6题"),
Q(10,"下列分子中的中心原子杂化轨道的类型相同的是（　　）",
["A. CO₂与SO₂","B. CH₄与NH₃","C. BeCl₂与BF₃","D. C₂H₄与C₂H₂"],"B",
"双验（官方答案B，独立复算一致）：CH₄与NH₃中心原子均为sp³杂化，B正确；CO₂为sp、SO₂为sp²，BeCl₂为sp、BF₃为sp²，乙烯为sp²、乙炔为sp。故选B。",
[CX2B,"中心原子杂化类型相同","甲烷氨sp3","二氧化碳sp二氧化硫sp2"],[K_HYBRID,K_VSEPR,K_TYPICAL],s2+"选择题第10题"),
Q(11,"若不断地升高温度，实现“雪花→水→水蒸气→氧气和氢气”的变化。在变化的各阶段被破坏的粒子间主要的相互作用依次是（　　）",
["A. 氢键；分子间作用力；非极性键","B. 氢键；氢键；极性键","C. 氢键；极性键；分子间作用力","D. 分子间作用力；氢键；非极性键"],"B",
"双验（官方答案B，独立复算一致）：雪花→水、水→水蒸气主要破坏氢键（及分子间作用力），水蒸气→氧气和氢气破坏H—O极性键。故选B。",
[CX2B,"雪花水水蒸气破坏氢键","水分解破坏极性键","氢键与化学键区分"],[K_HBEFF,K_POLAR,K_VDW],s2+"选择题第11题"),
]
PAPERS.append(dict(pid="mock-chem-xuanbi2-ch2-molecular-book118",file="chem-xuanbi2-ch2-molecular-book118.json",
title="选修二第二章分子结构与性质检测题（精选）",
url="https://max.book118.com/try_down/725224102203011333.pdf",sourceName="book118",
grade="高二",province="全国（专题卷）",year=2017,duration=35,total=100,subject="化学",qs=qs2,
note="book118公开试读含参考答案（补化学选择性必修第二册第二章，配额244现有60最缺）；入库8题（选择题第1至6、10、11题），官方答案逐题核对加独立复算双验一致，公式脱落处据原解析转述明示。跳过明示：第7题阿伏伽德罗常数跨章、第8、9题依赖原卷图、第12题选项结构式脱落、填空与解答题本轮不入，均不编造；总分100、时长35分钟、每题3分均为专题练习推定明示。"))

# 套3 化学选必二第三章 晶体
s3="选修三第三章物质的聚集状态与物质性质测试题及答案解析单元过关三（通通好课公开PDF）"
qs3=[
Q(1,"下列关于晶体的说法中正确的是（　　）",
["A. 在晶体中只要有阴离子就一定有阳离子","B. 在晶体中只要有阳离子就一定有阴离子","C. 原子晶体的熔点一定比金属晶体的高","D. 分子晶体的熔点一定比金属晶体的低"],"A",
"双验（官方答案A，独立复算一致）：晶体中只要有阴离子就一定有阳离子，A正确；金属晶体有阳离子无阴离子，钨等金属熔点极高，碘熔点高于汞。故选A。（原卷称原子晶体，即新教材共价晶体，下同。）",
[CX2C,"晶体中阴离子必有阳离子","金属晶体无阴离子","熔点比较反例"],[K_FOUR,K_METAL,K_COVCRY,K_MOLCRY],s3+"选择题第1题"),
Q(2,"下列各组物质各自形成晶体，均属于分子晶体的化合物是（　　）",
["A. NH₃、HD、C₁₀H₈","B. PCl₃、CO₂、H₂SO₄","C. SO₂、SiO₂、P₂O₅","D. CCl₄、Na₂S、H₂O₂"],"B",
"双验（官方答案B，独立复算一致）：PCl₃、CO₂、H₂SO₄均为分子晶体的化合物，B正确；HD为单质，SiO₂为共价晶体，Na₂S为离子晶体。故选B。",
[CX2C,"均属分子晶体的化合物","二氧化硅共价晶体","硫化钠离子晶体"],[K_MOLCRY,K_DISCERN,K_TYPICALCRY],s3+"选择题第2题"),
Q(4,"下列晶体分类中正确的一组是（　　）（离子晶体／原子晶体／分子晶体）",
["A. NaOH／Ar／SO₂","B. H₂SO₄／石墨／S","C. CH₃COONa／水晶／白磷","D. Ba(OH)₂／金刚石／水晶"],"C",
"双验（官方答案C，独立复算一致）：醋酸钠为离子晶体、水晶为共价晶体、白磷为分子晶体，C正确；Ar为分子晶体，H₂SO₄为分子晶体、石墨为混合型晶体，水晶不是分子晶体。故选C。",
[CX2C,"四类晶体分类判断","水晶共价晶体","白磷分子晶体","石墨混合型晶体"],[K_FOUR,K_GRAPHITE,K_TYPICALCRY],s3+"选择题第4题"),
Q(6,"下列各组物质熔化或汽化时所克服的微粒间的作用力属同种类型的是（　　）",
["A. 石英和生石灰的熔化","B. 晶体硅和晶体硫的熔化","C. 钠和铁的熔化","D. 碘和氯化铵的汽化"],"C",
"双验（官方答案C，独立复算一致）：钠和铁都是金属晶体，熔化克服金属键，C正确；石英为共价晶体、生石灰为离子晶体，硅为共价晶体、硫为分子晶体，碘为分子晶体、氯化铵为离子晶体。故选C。",
[CX2C,"熔化克服作用力类型","钠铁金属键","晶体类型与熔化"],[K_METAL,K_FOUR,K_DISCERN],s3+"选择题第6题"),
Q(10,"下面有关晶体的叙述，错误的是（　　）",
["A. 金刚石的空间立体网状结构中，由共价键形成的最小碳环上有6个碳原子","B. 在NaCl晶体中每个Na⁺（或Cl⁻）周围都紧邻6个Cl⁻（或6个Na⁺）","C. 白磷晶体中，微粒之间通过共价键结合，键角为60°","D. 离子晶体在熔化时，离子键被破坏；而分子晶体熔化时，化学键不被破坏"],"C",
"双验（官方答案C，独立复算一致）：白磷晶体微粒（P₄分子）之间通过分子间作用力结合，分子内部磷原子间才是共价键、键角60°，C错误；金刚石最小碳环6个碳，NaCl配位数6。故选C。",
[CX2C,"白磷分子间作用力","金刚石最小碳环","氯化钠配位数6"],[K_MOLCRY,K_COVCRY,K_IONIC],s3+"选择题第10题"),
Q(11,"下列物质的晶体中，不存在分子的是（　　）",["A. 二氧化硅","B. 二氧化硫","C. 二氧化碳","D. 二硫化碳"],"A",
"双验（官方答案A，独立复算一致）：二氧化硅为共价晶体，由硅、氧原子构成，不存在分子，A正确；其余均为分子晶体。故选A。",
[CX2C,"二氧化硅不存在分子","共价晶体构成微粒","分子晶体辨析"],[K_COVCRY,K_DISCERN],s3+"选择题第11题"),
Q(12,"某离子晶体中，晶体结构最小的重复单元如图：A为阴离子，在正方体内，B为阳离子，分别在顶点和面心，则该晶体的化学式为（　　）",
["A. B₂A","B. BA₂","C. B₇A₄","D. B₄A₇"],"B",
"双验（官方答案B，独立复算一致）：最小重复单元中A在体内共8个，B在顶点和面心共8×1/8+6×1/2=4个，化学式为BA₂。故选B。",
[CX2C,"均摊法求化学式","顶点面心计数","晶胞化学式BA2"],[K_COUNT,K_CELL],s3+"选择题第12题",figure=FIG_CELL),
Q(14,"下列有关晶体和非晶体的说法中正确的是（　　）",
["A. 具有规则几何外形的固体均为晶体","B. 晶体具有自范性，非晶体没有自范性","C. 晶体研碎后即变为非晶体","D. 将玻璃加工成规则的固体即变成晶体"],"B",
"双验（官方答案B，独立复算一致）：晶体具有自范性、非晶体没有，B正确；规则外形须自发形成，晶体研碎仍是晶体，玻璃加工成规则固体仍是非晶体。故选B。",
[CX2C,"晶体自范性","晶体与非晶体区别","研碎仍是晶体"],[K_CRYSTAL],s3+"选择题第14题"),
]
PAPERS.append(dict(pid="mock-chem-xuanbi2-ch3-crystal-tthaoke",file="chem-xuanbi2-ch3-crystal-tthaoke.json",
title="第三章晶体结构与性质单元过关（精选）",
url="https://cdn.att.tthaoke.com/testpaper/release/7/713f46f8304afddd10d7bc998e24003d/选修三第三章物质的聚集状态与物质性质测试题及答案解析.pdf",sourceName="通通好课",
grade="高二",province="全国（专题卷）",year=2024,duration=35,total=100,subject="化学",qs=qs3,
note="通通好课公开PDF含解析答案（补化学选择性必修第二册第三章，配额272现有70；原卷为旧选修三口径，原子晶体即新教材共价晶体明示）；入库8题（选择题第1、2、4、6、10、11、12、14题），官方答案逐题核对加独立复算双验一致，1道晶胞图题据原解析重绘SVG。跳过明示：第3题氢键归第二章、第5、7、9、13题本轮不入、第8题结构图无法忠实转述、填空与计算题本轮不入，均不编造；总分100、时长35分钟、每题3分均为专题练习推定明示。"))

# 套4 生物必修一第五章 酶与ATP图题救援
s4="第5章细胞的能量供应和利用单元测试含答案2026-2027学年人教版生物必修1（21世纪教育网公开预览）"
qs4=[
Q(1,"某实验小组研究化合物X对淀粉酶活性的影响，结果如下图所示。下列叙述错误的是（　　）",
["A. 化合物X可能影响淀粉酶的最适温度","B. 化合物X可能破坏了淀粉酶的结构","C. 化合物X可能影响了淀粉酶的最适pH","D. 化合物X可能与底物结构类似"],"A",
"双验（官方答案A，独立复算一致）：图中加入X前和加入X后淀粉酶的最适温度相同，说明化合物X不影响淀粉酶的最适温度，A错误；X可能破坏酶结构、影响最适pH或与底物结构类似竞争结合。故选A。",
[BX1,"化合物X对淀粉酶影响","最适温度不变","酶活性曲线分析"],[B_ENZYME_CURVE,B_ENZYME_CHAR,B_ENZYME_EXP],s4+"选择题第1题",figure=FIG_ENZYME_X),
Q(12,"下图表示人体内进行的能量释放、转移和利用过程，下列有关叙述正确的是（　　）",
["A. 细胞中完成c过程的场所主要是线粒体","B. 细胞中的许多吸能反应与b过程相联系","C. a过程的完成一定伴随H₂O和CO₂的生成","D. 在c过程中，ATP末端的磷酸基团与其他分子结合而使后者发生变化"],"D",
"双验（官方答案D，独立复算一致）：c是ATP水解，ATP末端磷酸基团与其他分子结合使后者发生变化，D正确；许多吸能反应与c相联系，b是ATP合成与放能反应相联系，a可以是无氧呼吸不一定生成水和二氧化碳。故选D。",
[BX1,"ATP水解与吸能反应","能量释放转移利用图","磷酸基团转移"],[B_ATP_USE,B_ATP_CONV,B_ATP_SRC],s4+"选择题第12题",figure=FIG_ATP),
Q(13,"某生物兴趣小组在不同pH条件下测定的某淀粉酶分解作用的实验结果如下图所示，下列有关叙述错误的是（　　）",
["A. 该淀粉酶的最适pH为7左右","B. pH为9时淀粉酶的活性与pH为3时不同","C. 将pH由13调为7，该淀粉酶的活性不会改变","D. 将底物和酶换成过氧化氢和过氧化氢酶，得到的实验结果与上图相同"],"D",
"双验（官方答案D，独立复算一致）：不同酶最适pH不一定相同，且酸性条件不会促进过氧化氢分解，换成过氧化氢酶结果与上图不同，D错误；pH约7时淀粉剩余量最少、最适pH约7，pH13酶已变性失活调回7活性不恢复。故选D。",
[BX1,"淀粉酶最适pH曲线","pH13变性失活","不同酶最适pH不同"],[B_ENZYME_CURVE,B_ENZYME_CHAR,B_ENZYME_EXP],s4+"选择题第13题",figure=FIG_PH),
Q(16,"叶绿体中的甘油醛-3-磷酸脱氢酶（GAPDH）是光合作用暗反应中唯一能利用NADPH还原C₃的酶，因此可用NADPH的氧化速率表示GAPDH的活性。某学习小组为探究光照对叶绿体中GAPDH活性的影响，将正常生长的盆栽花生在暗处放置24 h后，再给予光照和黑暗处理，并定时剪取叶片测定叶绿体中GAPDH的活性，结果如下图所示。下列说法错误的是（　　）",
["A. 从叶肉细胞中分离出叶绿体可采用差速离心法，GAPDH分布在叶绿体的内膜上和基质中","B. 构建体外测定GAPDH活性的反应体系，需要GAPDH、ATP、C₃、NADPH、缓冲物质和适宜的温度等","C. 暗处放置24 h后再给予光照处理，叶绿体中NADPH的生成量会增加","D. 实验说明光照条件下叶绿体中GAPDH的活性较高"],"A",
"双验（官方答案A，独立复算一致）：GAPDH分布在叶绿体基质中，不在内膜上，A错误；体外体系需酶、ATP、C₃、NADPH、缓冲物质与适宜温度，光照后光反应生成NADPH增加，光照下GAPDH活性较高。故选A。",
[BX1,"GAPDH活性与光照","暗反应酶分布基质","NADPH氧化速率测酶活"],[B_DARK,B_LIGHT,B_ENZYME_EXP],s4+"选择题第16题",figure=FIG_GAPDH),
Q(18,"（12分）生物体内的新陈代谢与ATP、酶有密切关系。图甲表示细胞某些代谢过程与ATP的关系；图乙表示酶在化学变化中的作用。请分析并回答下列问题。（1）图甲中，若生物体为蓝细菌，细胞消耗ADP的主要场所是____。而在玉米体内，叶肉细胞通过生理过程①产生ATP的具体部位是____。（2）从太阳光能转变为骨骼肌收缩所需的能量，需要依次经过图甲中____（填序号）过程。（3）图乙中，若表示过氧化氢酶作用于一定量的H₂O₂（温度和pH等条件都保持最适宜）时生成物量与反应时间的关系，在d分钟后曲线变成水平的主要原因是____。若其他条件不变，将该酶的浓度增加一倍，生成物量变化曲线将如何变化？（4）过氧化氢酶之所以能够加快化学反应的速率是因为它能____。Fe³⁺也能催化H₂O₂的分解，但与过氧化氢酶相比，要达到生成物量的最大值，反应时间一般____（填“大于”“小于”或“等于”）d分钟。",
[],"（1）细胞质（基质）；叶绿体的类囊体薄膜。（2）①②③④。（3）底物已被完全消耗尽；酶浓度加倍后曲线上升更快、更早到达同一平台（生成物总量不变）。（4）降低化学反应的活化能；大于。",
"双验（官方答案核对，独立复算一致）：蓝细菌为原核生物，消耗ADP合成ATP在细胞质基质；玉米叶肉细胞①为光反应，产生ATP在类囊体薄膜。太阳光能经光反应、暗反应、细胞呼吸、ATP水解依次转化。d分钟后平台因底物耗尽；酶浓度加倍只加快速率不改变生成物总量。酶降低活化能且效率高于Fe³⁺，故Fe³⁺达到最大值时间大于d分钟。",
[BX1,"ATP与酶综合图题","蓝细菌消耗ADP场所","生成物量时间曲线","酶降低活化能"],[B_ATP_SRC,B_ATP_USE,B_ENZYME_MECH,B_LIGHT],s4+"非选择题第18题",
score=12,qtype="解答",figure=FIG_ATP_ENZYME),
]
PAPERS.append(dict(pid="mock-bio-bixiu1-ch5-enzyme-atp-fig-21cnjy",file="bio-bixiu1-ch5-enzyme-atp-fig-21cnjy.json",
title="必修1第5章酶与ATP图题（单元测试精选）",
url="https://zy.21cnjy.com/26965581",sourceName="21世纪教育网",
grade="高一",province="全国（专题卷）",year=2026,duration=40,total=100,subject="生物",qs=qs4,
note="21世纪教育网公开预览含参考答案（补生物必修第一册第五章，配额392现有111最缺）；本套为既有入库10题之外此前跳过的图依赖题救援，入库5题（选择题第1、12、13、16题，非选择题第18题），官方答案逐题核对加独立复算双验一致，5题均据原解析转述重绘SVG。跳过明示：第11题过程图细节无法忠实转述、第17、19、20题已入库不重复，均不编造；总分100、时长40分钟为专题练习推定明示，选择题每题3分、非选择题12分为原卷标注。"))

# 套5 生物必修一第五章 呼吸与光合图题救援
qs5=[
Q(4,"下图表示甘蔗叶肉细胞内的系列反应过程，下列有关说法正确的是（　　）",
["A. 过程①，叶绿体中的四种色素都主要吸收蓝紫光和红光","B. 过程②只发生在叶绿体基质中，过程③只发生在线粒体内","C. 过程①产生NADPH，过程②消耗NADPH，过程③既产生[H]也消耗[H]","D. 若过程②的速率大于过程③的速率，则甘蔗的干重就会增加"],"C",
"双验（官方答案C，独立复算一致）：①光反应产生NADPH供②暗反应消耗，③细胞呼吸既产生[H]也消耗[H]，C正确；类胡萝卜素主要吸收蓝紫光，③发生在细胞质基质和线粒体，干重由整株光合与呼吸共同决定。故选C。",
[BX1,"甘蔗叶肉细胞系列反应","光反应暗反应呼吸联系","NADPH产生消耗"],[B_LIGHT,B_DARK,B_LD_LINK,B_AEROBIC],s4+"选择题第4题",figure=FIG_SUGARCANE),
Q(5,"植物可通过呼吸代谢途径的改变来适应缺氧环境。在无氧条件下，某种植物幼苗的根细胞经细胞呼吸释放CO₂的速率随时间的变化趋势如下图所示。下列相关叙述错误的是（　　）",
["A. 在时间a之前，植物根细胞无CO₂释放，只进行无氧呼吸产生乳酸","B. a~b，植物根细胞存在经无氧呼吸产生酒精和CO₂的过程","C. 每分子葡萄糖经无氧呼吸产生酒精时生成的ATP比产生乳酸时的多","D. 植物根细胞无氧呼吸产生的酒精跨膜运输的过程不需要消耗ATP"],"C",
"双验（官方答案C，独立复算一致）：两种无氧呼吸都只在第一阶段产生少量ATP、第二阶段无能量释放，生成ATP相同，C错误；a之前无CO₂释放为乳酸型，a~b酒精型增强，酒精自由扩散不耗ATP。故选C。",
[BX1,"根细胞无氧呼吸途径改变","乳酸型酒精型ATP相同","CO2释放速率曲线"],[B_ANAEROBIC,B_RESP_EQ,B_O2CO2],s4+"选择题第5题",figure=FIG_ROOT),
Q(8,"下图是与酵母菌细胞呼吸相关的实验示意图。下列有关叙述正确的是（　　）",
["A. 条件X下，葡萄糖中能量的最终去向有两处，即ATP中的化学能、散失的热能","B. 条件Y下，葡萄糖在线粒体中被分解，并产生CO₂和水","C. 试剂甲为溴麝香草酚蓝溶液","D. 物质a产生的场所为线粒体基质和细胞质基质"],"D",
"双验（官方答案D，独立复算一致）：物质a是CO₂，无氧呼吸产生CO₂在细胞质基质、有氧呼吸在在线粒体基质，D正确；条件X产酒精为无氧，葡萄糖能量还储存在酒精中，葡萄糖不能进入线粒体，检测酒精的试剂甲为酸性重铬酸钾溶液。故选D。",
[BX1,"酵母菌呼吸实验示意图","CO2产生场所","酸性重铬酸钾检测酒精"],[B_YEAST,B_AEROBIC,B_ANAEROBIC],s4+"选择题第8题",figure=FIG_YEAST),
Q(15,"某种植物的非绿色器官在不同O₂浓度下，单位时间内O₂吸收量和CO₂释放量的变化如图所示。若细胞呼吸分解的有机物全部为葡萄糖，下列说法错误的是（　　）",
["A. 甲曲线表示CO₂释放量","B. O₂浓度为b时，该器官不进行无氧呼吸","C. O₂浓度由0到b的过程中，有氧呼吸消耗葡萄糖的速率逐渐增大","D. O₂浓度为a时最适合保存该器官，该浓度下葡萄糖消耗速率最小"],"D",
"双验（官方答案D，独立复算一致）：a时CO₂释放相对值0.6、O₂吸收0.3，葡萄糖消耗速率相对值0.3/6+(0.6-0.3)/2=0.2；b时只进行有氧呼吸，消耗速率约0.7/6≈0.12，小于a时，故a时不是最小，D错误。故选D。",
[BX1,"氧浓度与呼吸曲线定量","保存器官最佳氧浓度","葡萄糖消耗速率计算"],[B_O2CO2,B_RESP_APP,B_RESP_CMP],s4+"选择题第15题",figure=FIG_O2CURVE),
Q(21,"（10分）图甲为某校生物兴趣小组探究光照强度对茉莉花光合作用强度影响的实验装置示意图，图乙为所测得的结果。请据图回答下列问题。（1）请写出控制本实验自变量的一种方法：____。（2）为防止无关变量对实验结果的干扰，本实验还应设置对照实验，请问对照组装置应如何设计？（3）实验测得，当用40 W的灯泡照射时，红色液滴没有发生移动，这是因为此时____，当改用80 W的灯泡照射时，叶绿体中C₅的含量将____。（4）图乙中B点以后，限制茉莉花光合作用速率的主要环境因素有____等。（5）图甲所示装置无法测得A点数据，除非将其中的NaHCO₃溶液换为____溶液，且将装置放在____环境中。在A点，产生ATP的结构有____。（6）茉莉花的生长需要浇水，但浇水过多易发生烂根现象。请说明原因。",
[],"（1）用不同瓦数的灯泡或改变灯与广口瓶之间的距离。（2）将装置中的茉莉花换成死茉莉花，其他设置与装置甲一样。（3）光合作用速率等于呼吸速率；增多。（4）温度、CO₂浓度。（5）NaOH；黑暗（或遮光）；细胞质基质和线粒体。（6）浇水过多，土壤缺氧，植物细胞进行无氧呼吸产生的酒精对植物体有毒害作用。",
"双验（官方答案核对，独立复算一致）：自变量光照强度可用灯泡瓦数或距离控制；对照用死茉莉花排除无关变量。40W液滴不动说明光合速率等于呼吸速率，80W光强增强C₃还原加快、C₅增多。B点后光强不再限制，温度与CO₂浓度为主要限制因素。A点只呼吸需NaOH吸收CO₂并黑暗处理，ATP来自细胞质基质和线粒体。烂根因缺氧无氧呼吸产酒精毒害。",
[BX1,"茉莉花光合强度实验","光照强度自变量控制","B点后限制因素","烂根酒精毒害"],[B_LIGHT_INT,B_CO2_TEMP,B_GROSS_NET,B_RESP_APP],s4+"非选择题第21题",
score=10,qtype="解答",figure=FIG_JASMINE),
]
PAPERS.append(dict(pid="mock-bio-bixiu1-ch5-resp-photo-fig-21cnjy",file="bio-bixiu1-ch5-resp-photo-fig-21cnjy.json",
title="必修1第5章细胞呼吸与光合作用图题（单元测试精选）",
url="https://zy.21cnjy.com/26965581",sourceName="21世纪教育网",
grade="高一",province="全国（专题卷）",year=2026,duration=40,total=100,subject="生物",qs=qs5,
note="21世纪教育网公开预览含参考答案（补生物必修第一册第五章，配额392现有111最缺）；本套为既有入库10题之外此前跳过的图依赖题救援，入库5题（选择题第4、5、8、15题，非选择题第21题），官方答案逐题核对加独立复算双验一致，5题均据原解析转述重绘SVG。跳过明示：第11题过程图细节无法忠实转述、第2、3、6、7、9、10、14、17、19、20题已入库不重复，均不编造；总分100、时长40分钟为专题练习推定明示，选择题每题3分、非选择题10分为原卷标注。"))

# 套6 生物必修一第五章 光合原理应用课时练习
s6="第5章第4节第2课时光合作用的原理和应用课时练习含答案2026-2027学年人教版生物必修1（21世纪教育网公开预览）"
qs6=[
Q(1,"在光照最强的夏季中午，由于气孔关闭，光合作用不但不能继续增强，反而下降，主要原因是（　　）",
["A. 水分解产生的NADPH的数量不足","B. 暗反应过程中C₃的产生量不足","C. 叶绿体利用光能合成的ATP的数量不足","D. 水分含量减少"],"B",
"双验（官方答案B，独立复算一致）：夏季中午气孔关闭，CO₂进入叶片受阻，暗反应C₃产生量下降，光合作用强度下降。故选B。",
[BX1,"夏季中午光合午休","气孔关闭CO2不足","C3产生量下降"],[B_CO2_TEMP,B_DARK,B_AGRI],s6+"合格考基础巩固第1题"),
Q(2,"绿色植物通过光合作用制造的有机物几乎养活了地球上所有的生物。参与光合作用暗反应阶段的物质是（　　）",
["A. H₂O、CO₂、ADP","B. CO₂、NADPH、ATP","C. H₂O、CO₂、ATP","D. NADPH、H₂O、ADP"],"B",
"双验（官方答案B，独立复算一致）：暗反应需要CO₂以及光反应提供的NADPH和ATP。故选B。",
[BX1,"暗反应参与物质","CO2 NADPH ATP","光反应为暗反应供能"],[B_DARK,B_LD_LINK],s6+"合格考基础巩固第2题"),
Q(5,"科学家提取植物细胞中的叶绿体，将叶绿体膜破坏，分离出基质和基粒，用来研究光合作用的过程（表中“+”表示有或添加，“-”表示无或不添加：A基质、光照-、CO₂+、ATP-、NADPH+、C₅+；B基粒、光照+、CO₂+、ATP-、NADPH-、C₅+；C基质和基粒、光照-、CO₂+、ATP-、NADPH-、C₅-；D基质和基粒、光照+、CO₂+、ATP-、NADPH-、C₅+）。下列条件下能产生葡萄糖的是（　　）",
["A. 基质，无光照，有CO₂、NADPH、C₅","B. 基粒，有光照，有CO₂、C₅","C. 基质和基粒，无光照，有CO₂","D. 基质和基粒，有光照，有CO₂、C₅"],"D",
"双验（官方答案D，独立复算一致）：光反应在基粒进行、暗反应在基质进行，需要光照、CO₂与C₅，只有D项符合产生葡萄糖的条件。故选D。（原表文字转述明示。）",
[BX1,"基质基粒分离实验","产生葡萄糖条件","光反应暗反应场所"],[B_LIGHT,B_DARK,B_LD_LINK],s6+"合格考基础巩固第5题"),
Q(8,"将一株正常生长的盆栽植物突然转移到黑暗环境中，其叶肉细胞的叶绿体中（　　）①C₃增多，C₅减少　②NADPH增多，(CH₂O)增多　③ADP增多，ATP减少　④C₃减少，C₅增多",
["A. ①②","B. ②③","C. ①③","D. ②④"],"C",
"双验（官方答案C，独立复算一致）：黑暗中光反应停止，ATP、NADPH减少，ADP增多，C₃还原受阻而C₃增多、C₅减少，①③正确。故选C。",
[BX1,"突然黑暗C3C5变化","光反应停止ATP减少","暗反应物质变化"],[B_DARK,B_LIGHT,B_LD_LINK],s6+"合格考基础巩固第8题"),
Q(103,"下图表示光合作用过程，a、b、c表示物质，甲、乙表示场所。下列有关分析错误的是（　　）",
["A. 物质b可能是ADP和Pi","B. 物质c直接被还原生成(CH₂O)和C₅","C. 甲中色素不溶于水，能溶于有机溶剂","D. 乙中含有多种催化反应的酶"],"B",
"双验（官方答案B，独立复算一致）：甲是类囊体薄膜、乙是叶绿体基质，物质c为CO₂，须经CO₂固定和C₃还原两个过程才能生成(CH₂O)和C₅，不能直接被还原，B错误；b可能是暗反应提供的ADP和Pi。故选B。",
[BX1,"光合作用过程图分析","CO2固定与C3还原","类囊体基质场所"],[B_LIGHT,B_DARK,B_PIGMENT],s6+"等级考拓展提高第3题",figure=FIG_PHOTO_PROC),
Q(104,"将某绿色植物放在特定的实验装置中，研究温度对光合作用与呼吸作用的影响（其他实验条件都是理想的），实验以CO₂的吸收量和释放量为指标，结果如下表（单位：mg·h⁻¹；温度/℃ 5、10、15、20、25、30、35；光照下吸收CO₂的量 1.00、1.75、2.50、3.25、3.75、3.50、3.00；黑暗中释放CO₂的量 0.50、0.75、1.00、1.50、2.25、3.00、3.50）。下列对该表数据的分析错误的是（　　）",
["A. 昼夜不停地光照，在35 ℃时该植物不能生长","B. 昼夜不停地光照，在25 ℃时该植物生长得最快","C. 每天交替进行12 h光照、12 h黑暗，在20 ℃时该植物积累的有机物最多","D. 每天交替进行12 h光照、12 h黑暗，在10 ℃时该植物积累的有机物是30 ℃时的2倍"],"A",
"双验（官方答案A，独立复算一致）：光照下吸收CO₂量代表有机物积累量，35℃时积累量3.00 mg/h为正，植物能生长，A错误；25℃积累量最大生长最快，20℃交替积累3.25×12-1.50×12=21 mg最多，10℃积累12 mg为30℃时6 mg的2倍。故选A。（原表文字转述明示。）",
[BX1,"温度对光合呼吸影响表","有机物积累量计算","净光合与呼吸定量"],[B_CO2_TEMP,B_GROSS_NET,B_COMBINED],s6+"等级考拓展提高第4题"),
]
PAPERS.append(dict(pid="mock-bio-bixiu1-ch5-photosynthesis-21cnjy",file="bio-bixiu1-ch5-photosynthesis-21cnjy.json",
title="必修1第5章第4节光合作用的原理和应用课时练习（精选）",
url="https://zy.21cnjy.com/26965579",sourceName="21世纪教育网",
grade="高一",province="全国（专题卷）",year=2026,duration=35,total=100,subject="生物",qs=qs6,
note="21世纪教育网公开预览含参考答案（补生物必修第一册第五章，配额392现有111最缺）；入库6题（合格考基础巩固第1、2、5、8题，等级考拓展提高第3、4题，题号103、104为避免与合格考重号明示），官方答案逐题核对加独立复算双验一致，1道图题据原解析重绘SVG，表格题文字转述明示。跳过明示：合格考第3、4、6、7、9、10题与等级考第1、2题依赖原卷图无法忠实转述、挑战创新题图甲数据缺失，均不编造；总分100、时长35分钟、每题3分均为专题练习推定明示。"))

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
            for q in d.get("questions",[]): existing.append((q.get("id"),norm(q.get("stem","")+" ".join(q.get("options") or []))))
    newids=[q["id"] for _,d in built for q in d["questions"]]
    assert len(newids)==len(set(newids)); assert not (set(newids)&{i for i,_ in existing})
    dup=[]
    for _,d in built:
        for q in d["questions"]:
            ns=norm(q["stem"]+" ".join(q.get("options") or []))
            for eid,es in existing:
                if len(ns)>20 and (ns[:40]==es[:40] or (abs(len(ns)-len(es))<0.3*max(len(ns),len(es)) and ns[:12] in es and difflib.SequenceMatcher(None,ns,es).ratio()>0.85)):
                    dup.append((q["id"],eid,round(difflib.SequenceMatcher(None,ns,es).ratio(),3)))
    seen=[]
    for _,d in built:
        for q in d["questions"]:
            ns=norm(q["stem"]+" ".join(q.get("options") or []))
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
        idx["batch"]=("v9.78 Lane B（2026-12-12，分支v978-mock-chembio，基线237d90c）化生扩库6套/38题（化学3套/22题、生物3套/16题）："
          "化学选必二第一章能层能级6题+第二章分子结构8题+第三章晶体8题（补69/272、60/244、70/272三章最缺）；"
          "生物必修一第五章酶与ATP图题救援5题+呼吸光合图题救援5题+光合原理应用6题（补111/392最缺）；"
          "逐题官方答案核对加独立复算双验（DOC985原卷版未刊答案逐题自制复算），不一致/印刷错误/多解/真题重复/图依赖无法转述/公式脱落/截断跳过明示，绝不编造，12道图依赖题重绘SVG；"
          "tags多标签，checkpointTags挂2503二级考点原文校验0无效；查重零重复。三镜像已同步。语文/地理零新增。 | ")+idx.get("batch","")
        with open(path,"w",encoding="utf-8") as f: json.dump(idx,f,ensure_ascii=False,indent=2)
    for rel in PAPERS_INDEX:
        path=os.path.join(ROOT,rel); pi=json.load(open(path,encoding="utf-8"))
        if any(x["id"]==built[0][0]["pid"]+"-paper" for x in pi): continue
        for p,d in built:
            pi.append({"credibility":"公开转载","duration":p["duration"],"examType":"mock",
              "filename":p["title"]+"（"+p["sourceName"]+"）","grade":p["grade"],"id":p["pid"]+"-paper","kind":"paper","note":p["note"],
              "province":p["province"],"source":p["sourceName"],"sourceUrl":p["url"],
              "structure":{"objective":sum(1 for q in d["questions"] if q["type"]=="单选"),"subjective":sum(1 for q in d["questions"] if q["type"]!="单选")},
              "subject":p["subject"],"url":None,"year":p["year"]})
        with open(path,"w",encoding="utf-8") as f: json.dump(pi,f,ensure_ascii=False,indent=2)
    tags=[len(q["tags"]) for _,d in built for q in d["questions"]]
    ck=[len(q["checkpointTags"]) for _,d in built for q in d["questions"]]
    print("total",sum(len(d["questions"]) for _,d in built),"tag avg",round(sum(tags)/len(tags),2),"min",min(tags),
          "ckpt avg",round(sum(ck)/len(ck),2),"fig",sum(1 for _,d in built for q in d["questions"] if q.get("figure")))

if __name__=="__main__":
    main()
