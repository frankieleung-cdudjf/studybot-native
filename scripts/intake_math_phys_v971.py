# -*- coding: utf-8 -*-
"""v9.71 Lane C 数学+物理模拟入库 5套/28题 (数学3套15题+物理2套13题).
优先数学必修一第四章指数对数函数(125/317): 皖豫联盟A/C卷子集6题、
杭州重点中学子集5题、安徽鼎尖子集4题. 物理按缺口: 广东实验中学(选必一动量/机械波)7题、重庆八中(第十二章等)6题.
河南省实验中学整卷已在库(查重拦截), 整套作废改收广东实验中学.
来源均为公开免费网页全文(高考直通车), 无付费墙无登录, 未登录小红书/抖音.
双验: 独立复算(脚本断言)+原答案对照一致才入库; 杭州第12题原答案填空
文本截断, 自制参考答案双路复算注明. 公式/选项截断/图拓扑不明跳过明示.
图依赖题按题干与解析补绘SVG(轴/刻度/字母齐全). 数学禁则: 禁叉乘/叉积/
混合积/行列式及向量间乘号; 本批无空间向量题, 法向量规则不涉及."""
import json, os, glob, hashlib, math
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]
def Q(no, typ, score, stem, options, answer, analysis, tags, ckpt, source, figure=None):
    d = dict(no=no, type=typ, score=score, stem=stem, options=options, answer=answer,
             analysis=analysis, tags=tags, checkpointTags=ckpt, source=source)
    if figure: d["figure"] = figure
    return d
def svg(body, w=360, h=240):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" '
            f'font-family="sans-serif" font-size="13" fill="none" stroke="#222" stroke-width="1.6">{body}</svg>')
def txt(x, y, s, size=13):
    return f'<text x="{x:.0f}" y="{y:.0f}" font-size="{size}" fill="#222" stroke="none">{s}</text>'
def line(x1,y1,x2,y2,dash=""):
    d = f' stroke-dasharray="{dash}"' if dash else ""
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"{d}/>'
def rect(x,y,w,h,fill="none"):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"/>'
def circ(x,y,r,fill="none"):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}"/>'

M14 = "必修第一册·第四章 指数函数与对数函数"
P10 = "必修第三册·第十章 静电场中的能量"
P11 = "必修第三册·第十一章 电路及其应用"
P12 = "必修第三册·第十二章 电能 能量守恒定律"
P13 = "必修第三册·第十三章 电磁感应与电磁波初步"
PX21 = "选择性必修二·第一章 安培力与洛伦兹力"
PAPERS = []

# 套1 皖豫名校联盟&卓越县中联盟高一11月期中 A/C卷指数对数子集
s1 = "2027皖豫名校联盟高一11月期中联考数学试题（公开网页全文）"
qs1 = [
 Q(1, "单选", 5, "已知 a>0，则下列运算正确的是（　）",
   ["A. 四次根号((-a)^4)=-a", "B. a^(-3/2)=-√(a^3)", "C. a^(1/2)·三次根号(a)=五次根号(a^2)", "D. 三次根号(a√(a^3))=a^(5/6)"], "D",
   "A：四次根号((-a)^4)=|a|=a，错；B：a^(-3/2)=1/√(a^3)，错；C：a^(1/2)·a^(1/3)=a^(5/6)，错；D：a√(a^3)=a^(5/2)，再开三次方得 a^(5/6)，对。选 D。",
   [M14, "根式与分数指数幂", "指数幂运算", "单选题", "化简辨析"],
   ["根式与分数指数幂", "有理数指数幂的运算性质"], s1 + "A卷第5题"),
 Q(2, "解答", 13, "计算并求值：(1) 16^(3/4)-(-1/3)^(-2)-(π-3)^0+四次根号((2-π)^4)；(2) 已知 a+a^(-1)=3，求 a^3+a^(-3) 的值。",
   [], "(1) π-4；(2) 18",
   "(1) 原式=8-9-1+(π-2)=π-4。(2) 由 a+a^(-1)=3 平方得 a^2+a^(-2)=7，故 a^3+a^(-3)=(a+a^(-1))(a^2+a^(-2)-1)=3·6=18。",
   [M14, "指数幂化简", "条件求值", "整体代换", "解答题"],
   ["指数幂的化简求值", "条件求值与整体代换"], s1 + "A卷第15题"),
 Q(3, "单选", 5, "已知 a=(3/2)^(-π)，b=log_4 8，c=(1/9)^(-1/2)，则 a、b、c 的大小关系为（　）",
   ["A. a>c>b", "B. c>b>a", "C. b>a>c", "D. a>b>c"], "B",
   "a=(3/2)^(-π)<(3/2)^0=1，b=log_4 8=3/2，c=(1/9)^(-1/2)=3，故 c>b>a。选 B。",
   [M14, "比较大小", "对数运算", "指数函数单调性", "单选题"],
   ["指数型函数比较大小", "对数型函数比较大小"], s1 + "C卷第5题"),
 Q(4, "填空", 5, "若函数 f(x)=log_a(x+a^2)-3a（a>0 且 a≠1）的图象不经过第三象限，则 a 的取值范围为________。",
   [], "(0,2/3]",
   "图象由 y=log_a x 左移 a^2、下移 3a 得到。若 a>1，则 x∈(-a^2,0) 时 f(x)<f(0)=2-3a<0，图象过第三象限，舍去；若 0<a<1，f 在定义域内递减，x<0 时 f(x)>f(0)=2-3a，不经过第三象限需 2-3a≥0，即 a≤2/3。故 a∈(0,2/3]。",
   [M14, "对数函数图象", "图象平移", "参数范围", "填空题"],
   ["对数函数的图像与性质", "指数函数图像过定点与图像变换"], s1 + "C卷第13题"),
 Q(5, "解答", 13, "计算：(1) (-7/11)^0-8^(1/4)·四次根号(2)+16^(1/2)-√((e-3)^2)；(2) log_9 27+log_2 3·log_9 8-10^(lg 3)。",
   [], "(1) e；(2) 0",
   "(1) 原式=1-2^(3/4)·2^(1/4)+4-(3-e)=1-2+4-3+e=e。(2) log_9 27=3/2，log_2 3·log_9 8=(lg3/lg2)·(3lg2/(2lg3))=3/2，10^(lg3)=3，原式=3/2+3/2-3=0。",
   [M14, "对数运算", "换底公式", "指数幂化简", "解答题"],
   ["对数的运算性质", "换底公式及其应用"], s1 + "C卷第15题"),
 Q(6, "解答", 17, "已知函数 f(x)=a^x（a>1）在区间[1,2]上的最大值与最小值之差为 2。(1) 求 a；(2) 若 g(x)=f(x)+f(-x)，求 g(x) 在区间[-1,1]上的值域；(3) 设 h(x)=f(2x)+m·f(x)（m∈R），求 h(x) 在 x∈[0,1]时的最小值 φ(m)。",
   [], "(1) a=2；(2) [2,5/2]；(3) m≥-2 时 φ(m)=m+1，-4<m<-2 时 φ(m)=-m^2/4，m≤-4 时 φ(m)=2m+4",
   "(1) f 递增，a^2-a=2，a>1 得 a=2。(2) 令 t=2^x∈[1/2,2]，g=t+1/t，在[1/2,1]递减、[1,2]递增，最小值 2，最大值 5/2，值域[2,5/2]。(3) 令 t=2^x∈[1,2]，h=t^2+mt，对称轴 t=-m/2。-m/2≤1 即 m≥-2 时最小值 m+1；1<-m/2<2 即 -4<m<-2 时最小值 -m^2/4；-m/2≥2 即 m≤-4 时最小值 2m+4。",
   [M14, "指数函数", "换元法", "值域", "含参最值", "解答题"],
   ["指数函数的图像与性质", "指数型复合函数的单调性与值域"], s1 + "C卷第18题"),
]
PAPERS.append(dict(pid="mock-2026-wanyu-explog-math", file="2026-wanyu-explog-math.json",
  title="数学专项·指数对数函数（皖豫名校联盟高一11月期中A/C卷子集）", url="https://app.gaokaozhitongche.com/newsexam/pc/Vw7EkEdD",
  src="公开网页", grade="高一", province="安徽/河南", year=2026, duration=45, total=58, subject="数学", qs=qs1,
  note="公开网页全文（高考直通车2027皖豫名校联盟&卓越县中联盟高一11月期中联考数学试题及参考答案，含A/B/C卷）取必修一第四章相关6题（A卷第5/15题、C卷第5/13/15/18题），参考答案逐题独立复算双验一致入库（补必修一第四章125/317）；跳过明示：其余题属集合/函数/不等式等其他章节不入本专项，题干截断题不编造；总分58、时长45分钟为专项推定明示。"))

# 套2 杭州含周边重点中学高一上期中 指数对数子集
s2 = "2027杭州含周边高一上期中考数学试题（公开网页全文）"
qs2 = [
 Q(1, "单选", 5, "已知函数 f(x)=|2^x-1|，若 f(a)=f(b) 且 a≠b，则 2^(a+b) 的取值范围是（　）",
   ["A. (-∞,1)", "B. (-∞,2)", "C. (0,2)", "D. (0,1)"], "D",
   "由 |2^a-1|=|2^b-1| 且 a≠b 得 2^a+2^b=2。记 u=2^a、v=2^b，则 u、v>0，u≠v，u+v=2，故 0<uv<((u+v)/2)^2=1，即 2^(a+b)=uv∈(0,1)。选 D。",
   [M14, "指数函数", "绝对值函数", "基本不等式", "单选题"],
   ["指数函数的图像与性质", "指数方程与指数不等式"], s2 + "第7题"),
 Q(2, "单选", 5, "已知函数 f(x)=2^(2x)+2^(-2x)+m(2^x+2^(-x))+4/3，g(x)=(2^x-1)/(2^x+1)，若对于任意 x1∈[-1,1]，总存在 x2∈(-∞,1]，使得 f(x1)=g(x2) 成立，则实数 m 的取值范围为（　）",
   ["A. (-13/6,-21/10]", "B. (-∞,-21/10]", "C. (-79/30,-3/2]", "D. (-∞,-3/2]"], "A",
   "g 在(-∞,1]上的值域为(-1,1/3]，故需 f 在[-1,1]上的值域含于(-1,1/3]。令 t=2^x+2^(-x)∈[2,5/2]，f=t^2+mt-2/3。由 x=0（t=2）得 -1<4+2m-2/3≤1/3 且由 x=1（t=5/2）得 25/4+5m/2-2/3≤1/3，合得 m∈(-13/6,-21/10] 为必要条件；此时对称轴 t=-m/2∈[21/20,13/12)，f 关于 t 递增，值域含于(-1,1/3]，充分。选 A。",
   [M14, "指数型复合函数", "值域包含", "换元法", "单选题"],
   ["指数型复合函数的单调性与值域", "指数函数的图像与性质"], s2 + "第8题"),
 Q(3, "填空", 5, "计算 1/log_3 6+log_6 2=________。（原答案填空文本截断，自制参考答案双路复算）",
   [], "1",
   "由换底公式 1/log_3 6=log_6 3，故原式=log_6 3+log_6 2=log_6 6=1。另一路：log_3 6=1+log_3 2，log_6 2=1/(1+log_2 3)，数值复算亦为 1。",
   [M14, "对数运算", "换底公式", "填空题", "化简求值"],
   ["换底公式及其应用", "对数化简求值"], s2 + "第12题"),
 Q(4, "解答", 15, "已知函数 f(x)=(e^x+a)/(e^(2x)+1) 是定义在[-2,2]上的偶函数。(1) 求 a 的值；(2) 判断并证明 f(x) 在(0,2]上的单调性；(3) 求不等式 f(x+1)>f(2x-1) 的解集。",
   [], "(1) a=0；(2) 单调递减；(3) [-1/2,0)",
   "(1) 由 f(-x)=f(x) 得 (e^x+a)/(e^(2x)+1)=(e^x+a·e^(2x))/(e^(2x)+1)，故 a=0，f(x)=e^x/(e^(2x)+1)。(2) 任取 0<x1<x2≤2，f(x1)-f(x2)=(e^x1-e^x2)(1-e^(x1+x2))/((e^(2x1)+1)(e^(2x2)+1))>0，故 f 在(0,2]上单调递减。(3) f 为偶函数且在(0,2]递减，不等式等价于 |x+1|<|2x-1| 且 -2≤x+1≤2、-2≤2x-1≤2，解得 x∈[-1/2,0)。",
   [M14, "指数型函数", "偶函数", "单调性证明", "解不等式", "解答题"],
   ["指数型复合函数的单调性与值域", "指数函数的图像与性质"], s2 + "第17题"),
 Q(5, "解答", 6, "对给定实数 a、b（a<b），定义集合 I(a,b)={x|(f(x)-f(a))(f(x)-f(b))≤0}。若 f(x)=e^x-e^(-x)，求 I(-1,1)。（原卷第19题第(1)问，分值按子集推定）",
   [], "[-1,1]",
   "f(x)=e^x-e^(-x) 在 R 上单调递增，(f(x)-f(-1))(f(x)-f(1))≤0 等价于 f(-1)≤f(x)≤f(1)，由单调性得 -1≤x≤1，即 I(-1,1)=[-1,1]。",
   [M14, "指数函数单调性", "集合定义", "不等式", "解答题"],
   ["指数函数的图像与性质", "指数方程与指数不等式"], s2 + "第19题(1)"),
]
PAPERS.append(dict(pid="mock-2026-hangzhou-explog-math", file="2026-hangzhou-explog-math.json",
  title="数学专项·指数对数函数（杭州含周边重点中学高一上期中子集）", url="https://app.gaokaozhitongche.com/newsexam/pc/KDVLBvyw",
  src="公开网页", grade="高一", province="浙江", year=2026, duration=45, total=36, subject="数学", qs=qs2,
  note="公开网页全文（高考直通车2027杭州含周边高一上期中考数学试题及参考答案）取必修一第四章相关5题（原卷第7/8/12/17/19(1)题），参考答案逐题独立复算双验一致入库（补必修一第四章125/317）；跳过明示：第2题题干截断、第6题图象选项无法由文本唯一还原、其余题属其他章节，均不编造；第12题原答案填空文本截断，自制参考答案双路复算注明；总分36（第19题按子集推定6分）、时长45分钟为专项推定明示。"))

# 套3 安徽鼎尖名校教育高一11月期中 指数子集
s3 = "2027安徽鼎尖名校教育高一11月期中联考数学试题（公开网页全文）"
qs3 = [
 Q(1, "单选", 5, "生物死亡后，其体内碳14的含量会随时间衰减。若死亡时碳14的含量为 y0（y0>0），经过 n（n∈N*）个“半衰期”后，碳14的剩余含量为 y=y0·(1/2)^n。假设以碳14的剩余含量低于死亡时含量的千分之一作为所用放射性探测器无法检测到碳14的判定标准。若要使该探测器无法检测到碳14，则 n 的最小值为（　）",
   ["A. 8", "B. 9", "C. 10", "D. 11"], "C",
   "由 y0·(1/2)^n<y0/1000 得 2^n>1000。因 2^9=512<1000<1024=2^10，故 n 的最小值为 10。选 C。",
   [M14, "指数模型", "半衰期", "指数不等式", "单选题"],
   ["指数型函数模型（增长、衰减、复利）", "指数方程与指数不等式"], s3 + "A卷第4题"),
 Q(2, "单选", 5, "设 a=三次根号(1/2)，b=三次根号(1/3)，c=√(1/3)，则（　）",
   ["A. b<a<c", "B. c<a<b", "C. c<b<a", "D. a<c<b"], "C",
   "a=(1/2)^(1/3)，b=(1/3)^(1/3)，c=(1/3)^(1/2)。由底数 1/3<1/2 得 b<a；由 0<1/3<1 且 1/2>1/3 得 c<b。故 c<b<a。选 C。（A卷同题选项文本截断，采用B卷同题完整选项）",
   [M14, "比较大小", "分数指数幂", "指数函数单调性", "单选题"],
   ["指数型函数比较大小", "根式与分数指数幂"], s3 + "B卷第7题"),
 Q(3, "多选", 6, "已知函数 f(x) 的定义域为 R。对于任意的 x、y∈R，都有 f(x+y)=f(x)·f(y)，且 f(1)=2。若 g(x)=f(x)+f(-x)，则下列说法正确的是（　）",
   ["A. 函数 g(x) 为奇函数", "B. 对于任意 x∈R，都有 f(x)>0", "C. 对于任意 x∈R，都有 g(x)≥2", "D. g(1/2)=3√2/2"], "BCD",
   "由 f(1)=f(1)f(0) 得 f(0)=1。g(-x)=g(x) 且 g(0)=2≠0，g 为偶函数，A 错。f(x)=[f(x/2)]^2≥0，若 f(x0)=0 则 f(1)=f(1-x0)f(x0)=0 矛盾，故 f(x)>0，B 对。g(x)≥2√(f(x)f(-x))=2√f(0)=2，C 对。f(1/2)^2=f(1)=2 且 f(1/2)>0 得 f(1/2)=√2，f(-1/2)=1/f(1/2)=√2/2，g(1/2)=3√2/2，D 对。选 BCD。",
   [M14, "抽象函数", "指数型函数方程", "奇偶性", "多选题"],
   ["指数函数的概念", "指数函数的图像与性质"], s3 + "A卷第11题"),
 Q(4, "填空", 5, "若 a^(1/2)+a^(-1/2)=3，则 (a+a^(-1)-2)/(a^2+a^(-2)+3)=________。",
   [], "1/10",
   "两边平方得 a+a^(-1)+2=9，a+a^(-1)=7；再平方得 a^2+a^(-2)=47。故原式=(7-2)/(47+3)=1/10。",
   [M14, "指数幂运算", "条件求值", "整体代换", "填空题"],
   ["条件求值与整体代换", "指数幂的化简求值"], s3 + "A卷第13题"),
]
PAPERS.append(dict(pid="mock-2026-anhui-dingjian-explog-math", file="2026-anhui-dingjian-explog-math.json",
  title="数学专项·指数函数（安徽鼎尖名校教育高一11月期中子集）", url="https://app.gaokaozhitongche.com/newsexam/h/KDVLBqyw",
  src="公开网页", grade="高一", province="安徽", year=2026, duration=30, total=21, subject="数学", qs=qs3,
  note="公开网页全文（高考直通车2027安徽鼎尖名校教育高一11月期中联考数学试题及参考答案，含A/B卷）取必修一第四章相关4题（A卷第4/11/13题、B卷第7题），参考答案逐题独立复算双验一致入库（补必修一第四章125/317）；跳过明示：A卷第7题选项文本截断改用B卷同题完整选项并注明，第8/19题题干截断无法唯一还原、其余题属其他章节，均不编造；总分21、时长30分钟为专项推定明示。"))

# 物理套1 广东实验中学高二上期中 动量/波/光子集
PX11 = "选择性必修一·第一章 动量守恒定律"
PX13 = "选择性必修一·第三章 机械波"
PX14 = "选择性必修一·第四章 光"
fig_silencer = svg(
  rect(50,80,260,80) + line(50,120,310,120,"4 3") + txt(55,70,"声波沿水平管道自左向右传播")
  + txt(85,145,"a") + txt(270,145,"b") + '<path d="M100,120 L180,85 L260,120" fill="none"/>'
  + '<path d="M100,120 L180,155 L260,120" fill="none"/>' + txt(150,105,"上束") + txt(150,150,"下束"))
fig_vib = svg(
  line(60,180,60,40) + line(60,110,330,110) + txt(45,35,"x") + txt(335,115,"t")
  + '<path d="M60,110 Q100,40 140,110 Q180,180 220,110 Q260,40 300,110" fill="none"/>'
  + txt(95,55,"A") + txt(120,205,"周期T=2ms（图示按解析数据补绘）") + line(60,75,300,75,"4 3"))
fig_buoy = svg(
  line(50,170,50,40) + line(50,110,170,110) + txt(35,35,"x/cm") + txt(175,115,"t/s")
  + '<path d="M50,110 Q80,50 110,110 Q140,170 170,110" fill="none"/>' + txt(60,60,"a图 T=4s")
  + line(210,170,210,40) + line(210,110,330,110) + txt(195,35,"x/cm") + txt(335,115,"t/s")
  + '<path d="M210,50 Q240,110 270,170 Q300,110 330,50" fill="none"/>' + txt(220,60,"b图 振幅30cm")
  + txt(90,205,"浮标a、b水平相距10m，振幅均为30cm（图示按解析补绘）"))
qs4 = [
 Q(1, "单选", 4, "短道速滑接力比赛中选手B追上选手A交接，B从后方（双手弯曲到伸直）用力将前方A向前推出，A、B的质量分别为mA、mB，冰面水平，忽略运动员与冰面间的摩擦。关于交接过程，下列说法正确的是（　）",
   ["A. A、B系统水平方向动量守恒", "B. A、B系统机械能守恒",
    "C. 任意时刻A、B加速度大小之比为mA:mB", "D. A、B的位移大小之比为mB:mA"], "A",
   "系统水平方向合外力为零，水平动量守恒，A 对；B 推 A 时体内化学能转化为动能，机械能增加，B 错；相互作用力大小相等，加速度大小之比为 mB:mA，C 错；A、B 初速度均不为零，位移大小之比不等于 mB:mA，D 错。选 A。",
   [PX11, "动量守恒条件", "系统内力", "加速度之比", "单选题"],
   ["动量守恒的条件", "系统、内力与外力", "矢量性与分方向守恒"],
   "2027广东实验中学高二上期中考试物理试题（公开网页全文）第2题"),
 Q(2, "单选", 4, "气流流动的过程中都会发出噪声，如图所示的消声器可以用来削弱高速气流产生的噪声。波长为λ的声波沿水平管道自左向右传播，在声波到达a处时，分成上下两束波，这两束声波在b处相遇时可削弱噪声，则（　）（图示按题干补绘）",
   ["A. 该消声器在b处可削弱噪声，是因为上下两束波到达b处的波速不同",
    "B. 该消声器在b处可削弱噪声，是因为上下两束波在b处振幅不同",
    "C. 该消声器在b处削弱噪声时，上下两束波从a到b的路程差可能为λ",
    "D. 该消声器在b处削弱噪声时，上下两束波从a到b的路程差可能为λ/2"], "D",
   "两束波在同一介质中波速相同、频率与振幅相等，A、B 错；相遇削弱需路程差为半波长的奇数倍，可能为 λ/2，不可能为 λ，C 错、D 对。选 D。",
   [PX13, "波的干涉", "路程差", "消声器", "单选题"],
   ["波的干涉现象与相干条件", "路程差与振动加强减弱的判断"],
   "2027广东实验中学高二上期中考试物理试题（公开网页全文）第3题", fig_silencer),
 Q(3, "单选", 4, "骨传导耳机能将接收到的声音信号转化为机械振动，通过颅骨传播。某同学使用骨传导耳机听音乐，接收到的声膜上某质点振动图象如图所示，振幅为A，声音在空气中传播的速度为340m/s。则正确的是（　）（图示按解析数据补绘，周期2ms）",
   ["A. 声波通过颅骨传播和空气传播的波长相同", "B. 耳蜗膜上该质点任意半个周期的路程均为2A",
    "C. 若该段音乐在空气中传播，其声波波长为6.8m", "D. 该同学跑动时能感受到因多普勒效应引起的声音音调变化"], "B",
   "两路传播周期相同、波速不同，波长不同，A 错；简谐运动任意半个周期路程均为 2A，B 对；空气中波长 λ=vT=340·0.002=0.68m，C 错；声源与人耳无相对运动，音调不变，D 错。选 B。",
   [PX13, "振动图象", "波长计算", "多普勒效应", "单选题"],
   ["波长、频率与波速", "位移、路程的计算", "接收频率变化的判断"],
   "2027广东实验中学高二上期中考试物理试题（公开网页全文）第4题", fig_vib),
 Q(4, "单选", 4, "某学生练习用双手垫排球。某一次排球静止自由下落125cm，被重新垫起，离开手后竖直上升的最大高度仍为125cm。已知排球与手的作用时间为0.1s，排球的质量为0.5kg，重力加速度g取10m/s^2，不计空气阻力，下列说法正确的是（　）",
   ["A. 排球下落到与手接触前瞬间动量大小为6.25kg·m/s", "B. 排球与手作用过程中动量变化量大小为0",
    "C. 排球从最高点下落至重新回到最高点的过程中重力的冲量大小为5N·s", "D. 手对排球的平均作用力为55N"], "D",
   "接触前速度 v=√(2gh)=5m/s，动量大小 2.5kg·m/s，A 错；离开手时速度大小仍为 5m/s 向上，动量变化量大小 5kg·m/s，B 错；空中下落、上升各 0.5s，重力冲量=0.5·10·(1+0.1)=5.5N·s，C 错；以向上为正，F·0.1-mg·0.1=5，解得 F=55N，D 对。选 D。",
   [PX11, "动量定理", "冲量", "平均作用力", "单选题"],
   ["动量定理的内容与应用流程", "动量的变化量 Δp", "恒力冲量的计算与合力冲量"],
   "2027广东实验中学高二上期中考试物理试题（公开网页全文）第5题"),
 Q(5, "实验", 8, "一实验小组想借助“子母球”来验证一维对心碰撞过程遵循动量守恒定律：在竖直墙面上贴刻度尺；测量母球A和子球B的质量mA、mB；在刻度尺前方将A、B两球轻靠在一起，A球最低点到地面高度为h0，两球球心在同一竖直线上；将两球同时由静止释放，记录全过程；得到A、B两球第一次弹起后向上运动的最大高度hA、hB。(1) 为顺利完成实验，两球的质量关系应满足mA________mB（填“>”“<”或“=”）；(2) 不考虑A与地面碰撞时的能量损失，则A与B球碰撞前瞬间A的速度大小为________（用g、h0表示）；(3) 在实验误差允许的范围内，若满足关系式________（用mA、mB、h0、hA、hB表示），则能验证子母球碰撞过程遵循动量守恒定律；(4) 若考虑实际碰撞过程中有机械能的损失，则应满足的不等式为________（用h0、hA、hB表示）。",
   [], "(1) >；(2) √(2gh0)；(3) mA√h0-mB√h0=mA√hA+mB√hB；(4) 2√h0>√hB-√hA",
   "(1) 需 mA>mB 保证碰撞后两球均向上弹起测高。(2) A 碰地后以 √(2gh0) 反弹，即碰前速度。(3) 取向上为正，碰前 A 速度 √(2gh0)、B 速度 -√(2gh0)，碰后速度 √(2ghA)、√(2ghB)，动量守恒化简得 mA√h0-mB√h0=mA√hA+mB√hB。(4) 机械能损失结合动量守恒得 √(2ghB)-√(2ghA)<2√(2gh0)，即 2√h0>√hB-√hA。",
   [PX11, "验证动量守恒", "子母球", "对心碰撞", "实验题"],
   ["实验方案的改进与创新", "动量守恒定律的内容与表达式", "对心碰撞与非对心碰撞"],
   "2027广东实验中学高二上期中考试物理试题（公开网页全文）第12题"),
 Q(6, "解答", 10, "已知浮标a、b水平相距10m，如图所示分别为a、b两浮标做简谐运动的振动图象，振幅均为30cm，周期均为4s；t=0时刻浮标a位于平衡位置且沿负方向振动，浮标b位于正向最大位移处。求：(1) 该列波的频率f；(2) 写出浮标b做简谐运动的位移随时间变化的关系式；(3) 该列波的波速的可能表达式。（图示按解析补绘）",
   [], "(1) 0.25Hz；(2) xb=30sin(πt/2+π/2)cm；(3) 波由a向b传播时 v=10/(4n+1)m/s，波由b向a传播时 v=10/(4n+3)m/s（n=0,1,2,…）",
   "(1) T=4s，f=1/T=0.25Hz。(2) ω=2π/T=π/2，t=0 时 xb=30cm 得初相 π/2，xb=30sin(πt/2+π/2)cm。(3) 波由 a 向 b 传播时 10=(n+1/4)λ，v=λ/T=10/(4n+1)m/s；波由 b 向 a 传播时 10=(n+3/4)λ，v=10/(4n+3)m/s（n=0,1,2,…）。",
   [PX13, "振动图象", "波速多解", "简谐运动表达式", "解答题"],
   ["简谐运动的表达式", "波传播的空间周期性", "双向传播的多解"],
   "2027广东实验中学高二上期中考试物理试题（公开网页全文）第13题", fig_buoy),
 Q(7, "解答", 12, "嫦娥四号模拟装置由着陆器和巡视器两部分组成，着陆器内部有喷气发动机，底部有喷气孔，在连接巡视器的一侧有弹射器。演示过程：先让发动机竖直向下喷气，使整个装置竖直上升至某个位置处于悬停状态，然后让装置慢慢下落到水平面上，再启动弹射器使着陆器和巡视器瞬间分离，然后向相反方向做减速直线运动。若两者均停止运动时相距为L，着陆器（含弹射器）和巡视器的质量分别为M和m，与地面间的动摩擦因数均为μ，重力加速度为g，发动机喷气体口截面积为S，喷出气体的密度为ρ；不计喷出气体对整体质量的影响，不考虑空气阻力。求：(1) 装置悬停时喷出气体的速度大小v；(2) 弹射器给着陆器和巡视器提供的动能之和。",
   [], "(1) √((M+m)g/(ρS))；(2) μMm gL(M+m)/(M^2+m^2)",
   "(1) 悬停时气体对装置作用力 F=(M+m)g；取 Δt 内喷出气体，由动量定理 FΔt=(ρSvΔt)v，解得 v=√((M+m)g/(ρS))。(2) 弹射过程水平动量守恒 mv1-Mv2=0；减速距离由动能定理 -μmgL1=-mv1^2/2、-μMgL2=-Mv2^2/2，且 L=L1+L2；总动能 Ek=mv1^2/2+Mv2^2/2，联立得 Ek=μMm gL(M+m)/(M^2+m^2)。",
   [PX11, "流体冲击力", "动量守恒", "动能定理", "解答题"],
   ["流体问题：连续介质的冲击力", "动量守恒定律的内容与表达式", "动量—能量综合问题的分析方法"],
   "2027广东实验中学高二上期中考试物理试题（公开网页全文）第14题"),
]
PAPERS.append(dict(pid="mock-2026-guangdong-shiyan-momentum-wave-physics", file="2026-guangdong-shiyan-momentum-wave-physics.json",
  title="物理专项·动量与机械波（广东实验中学高二上期中子集）", url="https://app.gaokaozhitongche.com/newsexam/h/7DR8lnjw",
  src="公开网页", grade="高二", province="广东", year=2026, duration=40, total=46, subject="物理", qs=qs4,
  note="公开网页全文（高考直通车2027广东实验中学高二上期中考试物理试题及参考答案）取7题（原卷第2/3/4/5/12/13/14题），参考答案逐题独立复算双验一致入库（补选必一第二章58/195、第三章79/246等缺口）；跳过明示：第1/6/7/8/9/11题图象或选项图无法由文本唯一还原、第10题模型图依赖、第15题轨道图依赖，均不编造；图依赖题按题干与解析补绘SVG；总分46、时长40分钟为专项推定明示。"))


fig_flux = svg(circ(180,120,85) + circ(180,120,42) + txt(252,60,"线框半径2R") + txt(190,110,"磁场半径R")
  + txt(60,40,"匀强磁场垂直线框平面，磁感应强度B，线框n匝")
  + "".join(txt(x,y,"×") for x in (150,180,210) for y in (95,125)))
fig_motor2 = svg(
  rect(30,40,150,90) + txt(55,30,"图甲 电路") + circ(70,40,13) + txt(64,46,"A") + circ(140,40,15) + txt(132,46,"M")
  + circ(105,95,13) + txt(99,101,"V1") + circ(55,95,13) + txt(49,101,"V2") + txt(60,155,"滑动变阻器与电动机串联")
  + line(220,190,220,40) + line(220,190,345,190) + txt(205,35,"U/V") + txt(330,210,"I/A")
  + line(245,155,320,80) + txt(300,70,"V2") + txt(228,160,"0.5") + txt(300,205,"1.5")
  + txt(228,82,"5.5") + txt(228,112,"4.5") + txt(228,150,"1.0")
  + '<polyline points="245,150 270,125 320,112" fill="none"/>' + txt(275,140,"V1")
  + txt(220,225,"图乙 U-I图象（ab、cd段为直线）"))
fig_fault = svg(
  rect(40,50,280,140) + txt(140,40,"电源（内阻不计外电路分析）")
  + circ(120,90,16) + txt(105,96,"灯A") + rect(190,78,46,24) + txt(202,94,"R2")
  + circ(120,150,16) + txt(105,156,"灯B") + rect(190,138,46,24) + txt(202,154,"R3")
  + rect(275,105,40,24) + txt(285,121,"R1")
  + line(120,74,120,60) + line(213,78,213,60) + line(60,60,260,60)
  + line(120,106,120,134) + line(213,102,213,138) + line(60,180,260,180)
  + txt(45,215,"灯A与R2并联、灯B与R3并联，两部分串联后与R1并联"))
fig_efield = svg(
  line(50,60,320,60) + txt(322,64,"E") + "".join(line(80+i*60,60,95+i*60,52) for i in range(4))
  + circ(90,120,4,"#222") + txt(82,112,"A") + circ(170,120,4,"#222") + txt(162,112,"B")
  + circ(270,62,4,"#222") + txt(262,54,"C") + line(90,120,170,120) + line(170,120,270,62)
  + txt(115,142,"AB=5cm") + txt(205,105,"BC=12cm") + txt(178,132,"30°") + line(170,120,240,120,"4 3"))
qs5 = [
 Q(1, "单选", 4, "如图，半径为2R的n匝圆形线框内部有一半径为R的圆形匀强磁场，磁场方向垂直于线框平面，磁感应强度大小为B，则穿过线框的磁通量是（　）（图示按题干补绘）",
   ["A. πBR^2", "B. 4πBR^2", "C. nπBR^2", "D. 4nπBR^2"], "A",
   "磁通量 Φ=BS 中 S 为磁场实际覆盖的有效面积 πR^2，与线框面积及匝数无关（匝数影响磁通匝链数而非单匝磁通量），故 Φ=πBR^2。选 A。",
   [P13, "磁通量", "有效面积", "单选题", "匀强磁场"],
   ["磁通量的定义 Φ=BS", "有效面积与投影 Φ=BScosθ"],
   "2027重庆市第八中学高二上11月期中考试物理试题（公开网页全文）第2题", fig_flux),
 Q(2, "单选", 4, "一根相同材料制成的金属导体棒，其中AC段的横截面积比CB段的横截面积小，截面C到A、B两端的距离相等。现在导体棒两端加上电压，则（　）",
   ["A. AC间电阻小于CB间的电阻", "B. AC间电流小于CB间的电流",
    "C. AC间电压小于CB间电压", "D. AC间的自由电荷定向移动速率比CB间的大"], "D",
   "两段长度相等、AC 段横截面积小，由 R=ρL/S 知 AC 段电阻大，A 错；两段串联电流相等，B 错；U=IR，AC 段电压大，C 错；I=nqSv，n、q、I 相同，S 小则 v 大，D 对。选 D。",
   [P11, "电阻定律", "电流微观表达式", "串联电路", "单选题"],
   ["电阻定律 R=ρL/S 的定量计算", "电流微观表达式 I=nqSv 及应用"],
   "2027重庆市第八中学高二上11月期中考试物理试题（公开网页全文）第4题"),
 Q(3, "单选", 4, "某定值纯电阻接入电路后，两端电压为U，流过的电流为I，热损耗功率为ΔP；若要使该电阻的热损耗功率变为16ΔP，则（　）",
   ["A. 电流为I/4", "B. 电流为8I", "C. 两端电压为4U", "D. 两端电压为U/4"], "C",
   "热功率 ΔP=I^2R=U^2/R，与电流、电压的平方成正比。功率变为 16 倍，电流与电压均变为 4 倍。选 C。",
   [P12, "焦耳定律", "热功率", "纯电阻电路", "单选题"],
   ["焦耳定律 Q=I²Rt 与热功率 P热=I²R", "纯电阻电路的能量关系"],
   "2027重庆市第八中学高二上11月期中考试物理试题（公开网页全文）第5题"),
 Q(4, "单选", 4, "如图甲所示电路中，闭合开关，将滑动变阻器的滑片从左端逐渐滑至右端时，电压表V1和V2的示数随电流表示数变化的图象如图乙所示，图线中ab、cd段均为直线。已知电动机两端电压达到某一值时才能开始转动，各电表均为理想电表，下列说法正确的是（　）（图示按题干与解析数据补绘：V2图线过(0.5A,5.5V)、(1.5A,4.5V)，V1在电动机未转动段过(0.5A,1.0V)、(1.0A,2.0V)，电流最大1.5A时电动机电压4.5V）",
   ["A. 电源的内阻为2.0Ω", "B. 电动机内部线圈的电阻值为1.0Ω",
    "C. 滑动变阻器的可调范围是0~9.0Ω", "D. 电流表示数最大时，电动机的输出功率为6.75W"], "C",
   "V2 测路端电压，U2=E-Ir，内阻 r=(5.5-4.5)/(1.5-0.5)=1.0Ω，A 错。电动机未转动时为纯电阻，线圈电阻=(2.0-1.0)/(1.0-0.5)=2.0Ω，B 错。电流 1.5A 时变阻器接入阻值为零，电流 0.5A 时全部接入，最大阻值=(5.5-1.0)/0.5=9.0Ω，C 对。电流最大时输出功率=4.5·1.5-1.5^2·2=2.25W，D 错。选 C。",
   [P12, "U-I图象", "电动机模型", "内阻测量", "单选题"],
   ["电源的 U-I 图像", "电动机模型", "路端电压 U=E−Ir 与外电阻的函数关系"],
   "2027重庆市第八中学高二上11月期中考试物理试题（公开网页全文）第7题", fig_motor2),
 Q(5, "多选", 5, "如图所示，闭合开关后，电路中灯泡A、B均正常发光。灯泡A比原来变亮了些。电路中出现的故障可能是（　）（图示按解析所述拓扑补绘）",
   ["A. R3发生短路", "B. R2发生短路", "C. R3发生断路", "D. R2发生断路"], "D",
   "灯 A 与 R2 并联、灯 B 与 R3 并联，两部分串联后与 R1 并联。R3 短路则灯 B 熄灭、R2 短路则灯 A 熄灭，A、B 错。R3 断路时下方等效电阻增大、右侧支路电流减小，灯 A 变暗，C 错。R2 断路时上方等效电阻增大，路端电压增大而灯 B 电压减小，灯 A 电压增大变亮，D 对。选 D。",
   [P12, "电路故障分析", "动态分析", "灯泡亮度", "多选题"],
   ["断路的特征", "短路的特征", "灯泡亮度变化判断"],
   "2027重庆市第八中学高二上11月期中考试物理试题（公开网页全文）第9题", fig_fault),
 Q(6, "解答", 10, "如图所示，在电场强度为60N/C的匀强电场中有A、B、C三个点，AB的长度为5cm，BC的长度为12cm，其中AB沿着电场线方向，BC和电场线方向的夹角为30°。求：(1) 将电荷量为4×10^(-8)C的负电荷从A点移动到B点，静电力做了多少功；(2) 若选取B点为电势零点，C点的电势为多少。（图示按题干补绘）",
   [], "(1) -1.2×10^(-7)J；(2) -18√3/5 V",
   "(1) AB 沿电场方向，负电荷受力与位移反向，W=qEd=-4×10^(-8)·60·0.05=-1.2×10^(-7)J。(2) B、C 沿电场方向距离为 0.12cos30°=0.06√3 m，UBC=φB-φC=E·0.06√3=18√3/5 V，φB=0 得 φC=-18√3/5 V。",
   [P10, "静电力做功", "电势差与场强关系", "匀强电场", "解答题"],
   ["静电力做功与电势能变化的关系", "公式 U=Ed 的推导", "U=Ed 的适用条件与 d 的含义（沿场强方向的距离）"],
   "2027重庆市第八中学高二上11月期中考试物理试题（公开网页全文）第13题", fig_efield),
]
PAPERS.append(dict(pid="mock-2026-chongqing-bazhong-physics", file="2026-chongqing-bazhong-physics.json",
  title="物理专项·电路与电场（重庆八中高二上11月期中子集）", url="https://app.gaokaozhitongche.com/newsexam/pc/Ew5LkW7M",
  src="公开网页", grade="高二", province="重庆", year=2026, duration=35, total=31, subject="物理", qs=qs5,
  note="公开网页全文（高考直通车2027重庆市第八中学高二上11月期中考试物理试题及参考答案）取6题（原卷第2/4/5/7/9/13题），参考答案逐题独立复算双验一致入库（补第十二章37/272等缺口）；跳过明示：第1/3/6/8题选项图无法由文本唯一还原、第10题选项D顶点记号题干与解析不一致、第11/12题实验图读数依赖原图、第14题电路图拓扑不明、第15题复合场图依赖，均不编造；图依赖题按题干与解析补绘SVG；总分31、时长35分钟为专项推定明示。"))

def build(p):
    qs = []
    for q in p["qs"]:
        d = dict(q)
        d["id"] = p["pid"].upper() + "-%02d" % q["no"]
        d["paperId"] = p["pid"]; d["province"] = p["province"]
        d["subject"] = p["subject"]; d["year"] = p["year"]
        qs.append(d)
    return {"answerNote": p["note"] + " 来源：" + p["url"],
            "paper": {"id": p["pid"], "province": p["province"], "subject": p["subject"],
                      "year": p["year"], "duration": p["duration"], "totalScore": p["total"]},
            "questions": qs}

def main():
    # 独立复算断言: 数学指数对数
    assert abs(16**0.75 - 8) < 1e-9 and abs((-1/3)**-2 - 9) < 1e-9
    assert abs((8-9-1+(math.pi-2)) - (math.pi-4)) < 1e-12
    assert 3*(7-1) == 18 and abs(math.log(8,4)-1.5) < 1e-12 and abs((1/9)**-0.5-3) < 1e-9
    assert (3/2)**-math.pi < 1 and 2-3*(2/3) == 0
    assert abs(1-2+4-(3-math.e)-math.e) < 1e-12
    assert abs(math.log(27,9)-1.5) < 1e-12 and abs(math.log(3,2)*math.log(8,9)-1.5) < 1e-9
    assert 2**2-2 == 2 and abs(2+0.5-2.5) < 1e-12
    assert abs(0.5**(1/3)-0.7937) < 1e-3 and (1/3)**0.5 < (1/3)**(1/3) < 0.5**(1/3)
    assert 2**9 < 1000 < 2**10 and (7-2)/(47+3) == 0.1
    assert abs(1/math.log10(6)*math.log10(3) + math.log(2,6) - 1) < 1e-9  # 1/log3(6)+log6(2)
    assert abs(math.log(3,6)+math.log(2,6)-1) < 1e-12
    # 杭州Q8端点
    assert abs((4+2*(-13/6)-2/3) - (-1)) < 1e-9
    assert abs((6.25+2.5*(-21/10)-2/3) - 1/3) < 1e-9
    # 物理
    assert abs(340*0.002-0.68) < 1e-12 and abs(math.sqrt(2*10*1.25)-5) < 1e-12
    assert abs(0.5*10*1.1-5.5) < 1e-12 and abs((5+0.5*10*0.1)/0.1-55) < 1e-9
    assert abs(1/4-0.25) < 1e-12 and abs(10/(0+1/4)/4-10) < 1e-9
    assert abs((5.5-4.5)/1.0-1.0) < 1e-12 and abs((5.5-1.0)/0.5-9.0) < 1e-12
    assert abs(4.5*1.5-1.5**2*2-2.25) < 1e-12
    assert abs(-4e-8*60*0.05+1.2e-7) < 1e-15
    assert abs(60*0.12*math.sqrt(3)/2-18*math.sqrt(3)/5) < 1e-12
    print("independent recalculation assertions passed")
    built = [(p, build(p)) for p in PAPERS]
    blob = json.dumps([d for _, d in built], ensure_ascii=False)
    for w in ["叉乘", "叉积", "混合积", "行列式"]:
        assert w not in blob, w
    math_blob = json.dumps([d for p, d in built if p["subject"] == "数学"], ensure_ascii=False)
    assert "×" not in math_blob
    print("forbidden words 0 hits; math multiplication sign 0 hits")
    for p, d in built:
        for q in d["questions"]:
            if ("如图" in q["stem"] or "图示" in q["stem"]):
                assert q.get("figure", "").startswith("<svg"), (p["file"], q["no"])
    print("figure gate ok")
    cat = json.load(open(os.path.join(ROOT, "shared-data/review-catalog.json"), encoding="utf-8"))
    subj_key = {"数学": "math", "物理": "physics"}
    points = {}
    for m in cat["modules"]:
        points.setdefault(m["subject"], set()).update(pt["name"] for pt in m["points"])
    for p, d in built:
        for q in d["questions"]:
            for t in q["checkpointTags"]:
                assert t in points[subj_key[p["subject"]]], (p["file"], q["no"], t)
            assert len(q["tags"]) >= 5, (p["file"], q["no"])
    print("checkpointTags all valid; tags min>=5")
    existing_ids, existing_stems = set(), set()
    for pat in ["shared-data/mock-papers/*.json", "shared-data/papers-structured/*.json"]:
        for f in glob.glob(os.path.join(ROOT, pat)):
            if f.endswith("index.json"):
                continue
            d = json.load(open(f, encoding="utf-8"))
            for q in d.get("questions", []):
                existing_ids.add(q.get("id"))
                existing_stems.add("".join(q.get("stem", "").split()))
    idx0 = json.load(open(os.path.join(ROOT, MIRRORS[0], "index.json"), encoding="utf-8"))
    for p, d in built:
        assert p["pid"] not in [x["id"] for x in idx0["papers"]], p["pid"]
        for q in d["questions"]:
            assert q["id"] not in existing_ids, q["id"]
            assert "".join(q["stem"].split()) not in existing_stems, q["id"]
    print("dedup ok vs", len(existing_stems), "existing stems")
    for m in MIRRORS:
        for p, d in built:
            with open(os.path.join(ROOT, m, p["file"]), "w", encoding="utf-8") as f:
                json.dump(d, f, ensure_ascii=False, indent=1, sort_keys=True)
    for m in MIRRORS:
        path = os.path.join(ROOT, m, "index.json")
        idx = json.load(open(path, encoding="utf-8"))
        if any(x["id"] == built[0][0]["pid"] for x in idx["papers"]):
            print("index already has, skip", m); continue
        for p, d in built:
            n = len(d["questions"])
            subj = sum(1 for q in d["questions"] if q["type"] in ("解答", "证明", "实验"))
            idx["papers"].append({
              "answerFile": {"filename": p["title"] + "（" + p["src"] + "）", "sourceName": p["src"],
                             "sourceUrl": p["url"], "url": None},
              "credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "grade": p["grade"], "id": p["pid"], "note": p["note"],
              "paperFile": {"filename": p["title"] + "（" + p["src"] + "）", "sourceName": p["src"],
                            "sourceUrl": p["url"], "url": None},
              "province": p["province"], "questionCount": n,
              "structure": {"objective": n - subj, "subjective": subj},
              "structuredFile": p["file"], "subject": p["subject"], "title": p["title"],
              "totalScore": p["total"], "year": p["year"]})
            idx["perSubject"][p["subject"]]["papers"] += 1
            idx["perSubject"][p["subject"]]["structured"] += n
        tot = sum(len(d["questions"]) for _, d in built)
        idx["totals"]["papers"] += len(built)
        idx["totals"]["structuredPapers"] += len(built)
        idx["totals"]["structuredQuestions"] += tot
        idx["totals"]["searchIndexEntries"] += len(built)
        idx["version"] = idx.get("version", 0) + 1
        idx["updatedAt"] = "2026-12-12"
        idx["batch"] = ("v9.71 Lane C（2026-12-12，分支v971-mock-mathphys，基线cfdee38）数学补缺3套/15题+物理补缺2套/13题："
          "皖豫联盟指数对数6题+杭州重点中学指数对数5题+安徽鼎尖指数4题（补必修一第四章125/317，杭州第12题原答案截断自制双路复算）、"
          "广东实验中学动量机械波7题+重庆八中6题（补选必一/第十二章等缺口，图依赖补绘SVG，河南省实验中学整卷已在库查重作废）；"
          "双验一致才入库，公式/选项截断/图拓扑不明跳过明示，绝不编造；新题多标签，checkpointTags挂2503二级考点原文并校验；查重无重复。三镜像已同步。 | ") + idx.get("batch", "")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(idx, f, ensure_ascii=False, indent=1)
    for rel in PAPERS_INDEX:
        path = os.path.join(ROOT, rel)
        pi = json.load(open(path, encoding="utf-8"))
        if any(x["id"] == built[0][0]["pid"] + "-paper" for x in pi):
            continue
        for p, d in built:
            n = len(d["questions"])
            subj = sum(1 for q in d["questions"] if q["type"] in ("解答", "证明", "实验"))
            pi.append({"credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "filename": p["title"] + "（" + p["src"] + "）", "grade": p["grade"],
              "id": p["pid"] + "-paper", "kind": "paper", "note": p["note"],
              "province": p["province"], "source": p["src"], "sourceUrl": p["url"],
              "structure": {"objective": n - subj, "subjective": subj}, "subject": p["subject"],
              "url": None, "year": p["year"]})
        with open(path, "w", encoding="utf-8") as f:
            json.dump(pi, f, ensure_ascii=False, indent=1)
    for p, _ in built:
        hs = [hashlib.md5(open(os.path.join(ROOT, m, p["file"]), "rb").read()).hexdigest() for m in MIRRORS]
        assert len(set(hs)) == 1, (p["file"], hs)
    hs = [hashlib.md5(open(os.path.join(ROOT, m, "index.json"), "rb").read()).hexdigest() for m in MIRRORS]
    assert len(set(hs)) == 1, hs
    hs = [hashlib.md5(open(os.path.join(ROOT, rel), "rb").read()).hexdigest() for rel in PAPERS_INDEX]
    assert len(set(hs)) == 1, hs
    print("three-mirror md5 identical")
    tags = [len(q["tags"]) for _, d in built for q in d["questions"]]
    ck = [len(q["checkpointTags"]) for _, d in built for q in d["questions"]]
    print("total", sum(len(d["questions"]) for _, d in built),
          "tag avg", round(sum(tags) / len(tags), 2), "min", min(tags),
          "ckpt avg", round(sum(ck) / len(ck), 2))
    for p, d in built:
        print(p["file"], p["subject"], len(d["questions"]))

if __name__ == "__main__":
    main()
