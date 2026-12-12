# -*- coding: utf-8 -*-
"""v9.77 Lane C 数学+物理模拟入库 6套, 基线68b7cb7(v9.76,577套/9114题).
优先缺口: 数学必修二第一章平面向量(109/338最缺)4套; 物理第十章电势差
(120/337)、选必二第二章楞次定律(62/221)各1套.
来源只许公开免费网页公开预览, 不付费不绕登录不登录小红书/抖音.
双验: 逐题独立复算与原答案对照一致才入库; 数量积巩固10原答案A与独立
复算B不一致跳过明示; 公式/选项截断、图拓扑不明、与存量同源题跳过.
数学禁词与向量间乘号0命中; 向量法只用坐标/数量积/投影/基底分解.
图依赖题带SVG(字母齐全). 三镜像同步, index/papers-index更新.
不合main不发包, 不动18道三电荷与v8.3."""
import json, os, glob, hashlib, re, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]

def svg(body, vb="0 0 360 220"):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" font-family="sans-serif" '
            'font-size="15" fill="none" stroke="#222" stroke-width="1.6">%s</svg>' % (vb, body))
def tri(labels, extra=""):
    # A左下 B右下 C上, labels为附加标注文字
    return svg('<path d="M60 180 L300 180 L150 45 Z"/><path d="M60 180 L205 112" stroke-dasharray="5 4"/>'
      '<g fill="#222" stroke="none"><text x="48" y="200">A</text><text x="302" y="200">B</text>'
      '<text x="144" y="38">C</text><text x="150" y="212">%s</text>%s</g>' % (labels, extra))
FIG_BN = tri("N在AC上，P在BN上，AN=AC/3")
FIG_BE = tri("D在AB上，E为AC中点，BE与CD交于F")
FIG_RECT = svg('<rect x="60" y="45" width="240" height="135"/><path d="M60 180 L300 110 M60 180 L210 45" stroke="#2471a3"/>'
  '<g fill="#222" stroke="none"><text x="48" y="200">A</text><text x="304" y="200">B</text><text x="304" y="42">C</text>'
  '<text x="48" y="42">D</text><text x="304" y="115">P</text><text x="205" y="38">Q</text>'
  '<text x="120" y="212">M、N分别为BC、CD中点（长方形）</text></g>')
FIG_G = tri("G为重心，P在AB上，Q在AC上，P-G-Q共线")
FIG_PARA = svg('<path d="M60 180 L260 180 L320 55 L120 55 Z"/><path d="M60 180 L320 55 M260 180 L120 55" stroke-dasharray="5 4"/>'
  '<circle cx="290" cy="118" r="3" fill="#c0392b"/><circle cx="220" cy="55" r="3" fill="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="48" y="200">A</text><text x="262" y="200">B</text><text x="322" y="52">C</text>'
  '<text x="108" y="48">D</text><text x="296" y="122">E</text><text x="214" y="46">F</text>'
  '<text x="95" y="212">平行四边形ABCD，E、F为BC、CD中点</text></g>')
FIG_CD = tri("D在AB上，AD=2DB，P在CD上")
FIG_TRAJ = svg('<circle cx="90" cy="110" r="6" fill="#c0392b"/><path d="M250 35 Q150 55 130 110 Q150 175 260 190" stroke="#2471a3" stroke-width="2.2"/>'
  '<line x1="90" y1="110" x2="250" y2="35" stroke-dasharray="5 4"/><line x1="90" y1="110" x2="185" y2="82" stroke-dasharray="5 4"/>'
  '<line x1="90" y1="110" x2="205" y2="168" stroke-dasharray="5 4"/>'
  '<g fill="#222" stroke="none"><text x="78" y="102">O(+)</text><text x="254" y="32">P</text><text x="188" y="78">M</text>'
  '<text x="208" y="184">N</text><text x="95" y="212">负电小球轨迹，OP&gt;OM，OM=ON</text></g>')
FIG_EQ = svg('<circle cx="110" cy="110" r="7" fill="#c0392b"/><circle cx="250" cy="110" r="7" fill="#c0392b"/>'
  '<path d="M110 110 Q180 30 250 110 M110 110 Q180 190 250 110 M110 110 L40 45 M250 110 L320 45" stroke="#2471a3"/>'
  '<ellipse cx="180" cy="110" rx="105" ry="72" stroke-dasharray="5 4"/><ellipse cx="110" cy="110" rx="42" ry="58" stroke-dasharray="5 4"/>'
  '<circle cx="140" cy="78" r="3" fill="#222"/><circle cx="180" cy="38" r="3" fill="#222"/>'
  '<g fill="#222" stroke="none"><text x="102" y="102">+Q</text><text x="242" y="102">+Q</text><text x="144" y="74">A</text>'
  '<text x="184" y="34">B</text><text x="70" y="212">等量正点电荷电场线(实)与等势线(虚)，A处较密</text></g>')
FIG_CDEF = svg('<rect x="60" y="45" width="240" height="135"/><line x1="190" y1="45" x2="190" y2="180" stroke="#c0392b" stroke-width="2.4"/>'
  '<g fill="#2471a3" stroke="none" font-size="16"><text x="100" y="90">×</text><text x="240" y="90">×</text>'
  '<text x="100" y="150">×</text><text x="240" y="150">×</text></g>'
  '<path d="M205 112 h55 M248 104 l14 8 l-14 8" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="48" y="42">C</text><text x="304" y="42">D</text><text x="304" y="200">E</text>'
  '<text x="48" y="200">F</text><text x="182" y="38">M</text><text x="182" y="202">N</text>'
  '<text x="85" y="212">匀强磁场垂直纸面向里，MN向右移动</text></g>')
FIG_CAR = svg('<rect x="70" y="55" width="220" height="110" stroke-dasharray="6 4"/><rect x="120" y="80" width="120" height="60" stroke="#2471a3" stroke-width="2.2"/>'
  '<path d="M250 110 h60 M298 102 l14 8 l-14 8" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="112" y="74">a</text><text x="242" y="74">b</text><text x="242" y="158">c</text>'
  '<text x="112" y="158">d</text><text x="55" y="200">地下线圈俯视逆时针电流，磁场向上</text>'
  '<text x="95" y="218">汽车线圈abcd俯视顺时针为abcd方向</text></g>')
FIG_LOOP = svg('<rect x="170" y="30" width="130" height="160" fill="#aed6f1" fill-opacity="0.45"/>'
  '<circle cx="150" cy="110" r="48"/><path d="M215 62 l38 -30 M240 28 l14 2 l-4 14" stroke="#c0392b"/>'
  '<g fill="#2471a3" stroke="none"><circle cx="215" cy="70" r="3"/><circle cx="265" cy="70" r="3"/>'
  '<circle cx="215" cy="150" r="3"/><circle cx="265" cy="150" r="3"/></g>'
  '<g fill="#222" stroke="none"><text x="185" y="205">有界磁场向外，宽=线框直径</text>'
  '<text x="95" y="205">圆形线框斜向上匀速通过</text></g>')
FIG_RING = svg('<line x1="180" y1="25" x2="180" y2="70"/><path d="M60 70 H300"/><circle cx="180" cy="70" r="4" fill="#222"/>'
  '<ellipse cx="105" cy="140" rx="42" ry="30"/><ellipse cx="255" cy="140" rx="42" ry="30"/>'
  '<path d="M105 70 V110 M255 70 V110" stroke-dasharray="5 4"/><path d="M213 140 h28" stroke="#fff" stroke-width="5"/>'
  '<g fill="#222" stroke="none"><text x="98" y="192">A(闭合)</text><text x="248" y="192">B(断开)</text>'
  '<text x="150" y="60">横梁可绕支点转动</text></g>')

FIG_WIRE = svg('<line x1="90" y1="25" x2="90" y2="195" stroke-width="3"/><path d="M82 45 l8 -14 l8 14" stroke="#c0392b"/>'
  '<circle cx="230" cy="110" r="48"/><path d="M290 110 h45 M323 102 l14 8 l-14 8" stroke="#c0392b"/>'
  '<g fill="#2471a3" stroke="none" font-size="16"><text x="140" y="80">×</text><text x="140" y="160">×</text></g>'
  '<g fill="#222" stroke="none"><text x="78" y="215">导线a电流I向上</text><text x="218" y="115">b</text>'
  '<text x="170" y="195">圆环b向右远离a，右侧磁场向里</text></g>')
def Q(no, typ, score, stem, options, answer, analysis, tags, ck, source, figure=None):
    q = {"no": no, "type": typ, "score": score, "stem": stem, "options": options,
         "answer": answer, "analysis": analysis, "tags": tags, "checkpointTags": ck, "source": source}
    if figure: q["figure"] = figure
    return q

PAPERS = []
def paper(file, title, grade, url, src, province, year, duration, total, subject, note, questions, pid):
    for q in questions:
        q.update({"id": pid.upper() + "-%02d" % q["no"],
                  "paperId": pid, "province": province + "（专项练习）", "subject": subject, "year": year})
    PAPERS.append({"file": file, "title": title, "grade": grade, "url": url, "src": src,
        "province": province, "year": year, "duration": duration, "total": total, "subject": subject,
        "note": note, "data": {"answerNote": note,
            "paper": {"duration": duration, "id": pid, "province": province + "（专项练习）",
                      "subject": subject, "totalScore": total, "year": year},
            "questions": questions}})

SM = "博客园公开全文讲义《6.3.1 平面向量的基本定理》https://www.cnblogs.com/zhgmaths/p/17370605.html"
SM2 = "博客园公开全文讲义《6.2.4 平面向量的数量积》https://www.cnblogs.com/zhgmaths/p/15969516.html"
TM = ["必修第二册·第一章 平面向量及其应用", "平面向量"]
CKB = ["平面向量基本定理与基底", "向量共线定理"]
CKD = ["向量的数量积的概念与几何意义", "数量积的运算律与夹角、模的计算"]

# ---- 数学1 基本定理与基底 (必修二第一章, 最缺) ----
paper("2026-plane-vector-basis2-math.json", "数学专项·平面向量基本定理与基底（必修二第一章）", "高一",
 "https://www.cnblogs.com/zhgmaths/p/17370605.html", "公开网页", "全国", 2026, 40, 32, "数学",
 "公开免费源专项(补必修二第一章109/338,全科最缺):公开全文典题/巩固/A组/B组共6题,逐题独立复算与原答案一致入库;"
 "网格图题(巩固2)图拓扑无法从文本忠实复原跳过;题型2典题1原页误印故选D,按填空复原并明示。总分32、时长40分钟为专项推定明示。来源:" + SM,
 [Q(1,"单选",5,"如果e1、e2是平面内一组不共线的向量,那么下列四组向量中,不能作为平面内所有向量的一组基底的是（　）",
   ["A. e1与e1+e2","B. e1-2e2与e1+2e2","C. e1+e2与e1-e2","D. e1-2e2与-e1+2e2"],"D",
   "基底两向量须不共线。A、B、C中两向量均不共线;D中-e1+2e2=-(e1-2e2),两向量共线,不能作基底。选D,与原答案一致。",
   TM+["基底判定","共线向量","单选题","考点匹配"],CKB,SM+" 题型1典题1"),
  Q(2,"单选",5,"若e1、e2是平面内的一组基底,则下列四组向量能作为平面向量的基底的是（　）",
   ["A. e1-e2,e2-e1","B. 2e1-e2,e1-(1/2)e2","C. e1+e2,e1-e2","D. 2e2-3e1,6e1-4e2"],"C",
   "A、B、D中两向量均为倍数关系而共线;C中若e1+e2与e1-e2共线则系数须同时满足λ=1与λ=-1,不可能,故不共线,能作基底。选C,与原答案一致。",
   TM+["基底判定","系数唯一性","单选题","考点匹配"],CKB,SM+" 题型1巩固1"),
  Q(3,"单选",5,"若e1、e2是平面α内两个不共线的向量,则下列说法中正确的是（　）",
   ["A. λe1+μe2(λ,μ∈R)不可以表示平面α内的所有向量","B. 对于平面α中的任一向量a,使a=λe1+μe2的实数λ,μ有无数多对",
    "C. 若λ1,μ1,λ2,μ2均为实数,且λ1e1+μ1e2与λ2e1+μ2e2共线,则有且只有一个实数λ,使λ1e1+μ1e2=λ(λ2e1+μ2e2)",
    "D. 若存在实数λ,μ使λe1+μe2=0,则λ=μ=0"],"D",
   "由平面向量基本定理,e1、e2可作基底表示任一向量且表示唯一,A、B错误;C中四系数全为0时λ不唯一,错误;D由唯一性成立。选D,与原答案一致。",
   TM+["基本定理理解","表示唯一性","单选题","考点匹配"],CKB,SM+" 题型1巩固3"),
  Q(4,"单选",5,"设e1、e2是平面内所有向量的一组基底,则下面四组向量中,不能作为基底的是（　）",
   ["A. e1+e2和e1-3e2","B. e1+6e2和e1+e2","C. 3e1-4e2和6e1-8e2","D. e1+2e2和2e1-e2"],"C",
   "6e1-8e2=2(3e1-4e2),C中两向量共线,不能作基底;其余各组均不共线。选C,与原答案一致。",
   TM+["基底判定","共线向量","单选题","考点匹配"],CKB,SM+" A组第1题"),
  Q(5,"填空",5,"在△ABC中,M、N分别是边AB、AC上的点,且向量AM=2MB,向量AN=3NC,BN与CM相交于点P,记a=向量AB,b=向量AC,用a、b表示向量AP的结果是________。",
   [],"AP=(1/3)a+(1/2)b",
   "AM=(2/3)AB,AN=(3/4)AC。设BP=λBN得AP=(1-λ)a+(3λ/4)b;设CP=μCM得AP=(2μ/3)a+(1-μ)b。由基底表示唯一性列方程组1-λ=2μ/3、3λ/4=1-μ,解得λ=2/3、μ=1/2,故AP=(1/3)a+(1/2)b。(原页误印故选D,按填空复原)",
   TM+["基底表示","交点问题","填空题","考点匹配"],CKB+["平面向量综合问题（几何图形中的向量表示与最值）"],SM+" 题型2典题1"),
  Q(6,"多选",7,"(多选)设a是已知的平面向量,向量a、b、c在同一平面内且两两不共线,下列说法正确的是（　）",
   ["A. 给定向量b,总存在向量c,使a=b+c","B. 给定向量b和c,总存在实数λ和μ,使a=λb+μc",
    "C. 给定单位向量b和正数μ,总存在单位向量c和实数λ,使a=λb+μc",
    "D. 若|a|=2,存在单位向量b、c和正实数λ、μ,使a=λb+μc,则λ+μ>2"],"ABD",
   "A取c=a-b即可;B由基本定理,b、c可作基底;C反例a=(4,4),μ=2,b=(1,0),μc的纵坐标至多为2,无法凑出纵坐标4,错误;D由|a|²=λ²+μ²+2λμcos<b,c>=4且b、c不共线得(λ+μ)²>4,即λ+μ>2。选ABD,与原答案一致。",
   TM+["基本定理理解","数量积","多选题","考点匹配"],CKB+CKD,SM+" B组第1题")],
 "mock-2026-plane-vector-basis2-math")

# ---- 数学2 基本定理应用与共线 ----
paper("2026-plane-vector-collinear-math.json", "数学专项·平面向量基本定理应用与共线（必修二第一章）", "高一",
 "https://www.cnblogs.com/zhgmaths/p/17370605.html", "公开网页", "全国", 2026, 40, 30, "数学",
 "公开免费源专项(补必修二第一章109/338):公开全文巩固/A组共6题,逐题独立复算与原答案一致入库,图依赖题按题干拓扑重绘SVG;"
 "巩固2与数量积讲义典题同源已在库跳过。总分30、时长40分钟为专项推定明示。来源:" + SM,
 [Q(1,"单选",5,"在△ABC中,点D满足向量BD=2CD。记向量AB=a,向量AC=b,则向量AD=（　）",
   ["A. -(1/2)a+(3/2)b","B. (1/3)a+(2/3)b","C. -a+2b","D. (1/2)a+(1/2)b"],"C",
   "BD=AD-AB,CD=AD-AC,由BD=2CD得AD-AB=2AD-2AC,解得AD=2AC-AB=2b-a。选C,与原答案一致。",
   TM+["向量线性运算","基底表示","单选题","考点匹配"],CKB+["向量的加法与减法（三角形法则、平行四边形法则）"],SM+" A组第2题"),
  Q(2,"单选",5,"在△ABC中,点D在BC边上,且BD=DC,点E在AC边上,且AE=(4/5)AC,连接DE,若向量DE=m·向量AB+n·向量AC,则m+n=（　）",
   ["A. -1/5","B. 4/5","C. -4/5","D. 1/5"],"A",
   "DE=DA+AE=-(1/2)(AB+AC)+(4/5)AC=-(1/2)AB+(3/10)AC,故m=-1/2,n=3/10,m+n=-1/5。选A,与原答案一致。",
   TM+["中点向量","基底表示","单选题","考点匹配"],CKB+["定比分点与中点坐标 *"],SM+" 题型2巩固1"),
  Q(3,"填空",5,"如图,在△ABC中,向量AN=(1/3)向量AC,P是BN上的一点,若向量AP=m·向量AB+(2/13)向量AC,则实数m的值为________。",
   [],"7/13",
   "AC=3AN,故AP=mAB+(6/13)AN。B、P、N三点共线,设AP=λAN+(1-λ)AB,比较系数得λ=6/13,m=1-λ=7/13。与原答案一致。",
   TM+["三点共线","系数和为1","填空题","考点匹配"],CKB,SM+" 题型2巩固3",FIG_BN),
  Q(4,"单选",5,"如图,在△ABC中,向量AD=(1/4)向量AB,向量AE=(1/2)向量AC,BE和CD相交于点F,则向量AF等于（　）",
   ["A. (1/7)AB+(2/7)AC","B. (1/7)AB+(3/7)AC","C. (1/14)AB+(2/14)AC","D. (1/14)AB+(3/14)AC"],"B",
   "设CF=kCD=k((1/4)AB-AC),则BF=(k/4-1)AB+(1-k)AC;又BE=(1/2)AC-AB。由BF与BE共线列系数方程解得k=4/7,故AF=AC+CF=(1/7)AB+(3/7)AC。选B,与原答案一致。",
   TM+["交点问题","共线定理","单选题","考点匹配"],CKB,SM+" A组第5题",FIG_BE),
  Q(5,"填空",5,"如图,在长方形ABCD中,M、N分别为线段BC、CD的中点,若向量MN=λ·向量AM+μ·向量BN,λ,μ∈R,则λ+μ=________。",
   [],"2/5",
   "以AB、AD为基底:AM=AB+(1/2)AD,BN=-(1/2)AB+AD,MN=-(1/2)AB+(1/2)AD。比较系数得λ-μ/2=-1/2、λ/2+μ=1/2,解得λ=-1/5、μ=3/5,λ+μ=2/5。与原答案一致。",
   TM+["基底表示","方程组","填空题","考点匹配"],CKB,SM+" A组第8题",FIG_RECT),
  Q(6,"填空",5,"如图,过△ABC的重心G的直线分别交边AB、AC于P、Q两点,且向量AB=x·向量AP,向量AC=y·向量AQ,则xy的取值范围是________。",
   [],"[2,9/4]",
   "P、G、Q共线且AG=(1/3)(AB+AC)=(1/3)(xAP+yAQ),由共线系数和为1得x+y=3。又P在边AB上得1≤x≤2,xy=x(3-x)=9/4-(x-3/2)²∈[2,9/4]。与原答案一致。",
   TM+["重心","三点共线","取值范围","填空题"],CKB+["平面向量综合问题（几何图形中的向量表示与最值）"],SM+" A组第9题",FIG_G)],
 "mock-2026-plane-vector-collinear-math")

# ---- 数学3 数量积夹角与最值 ----
paper("2026-plane-vector-dot-extremum-math.json", "数学专项·平面向量数量积夹角与最值（必修二第一章）", "高一",
 "https://www.cnblogs.com/zhgmaths/p/15969516.html", "公开网页", "全国", 2026, 40, 30, "数学",
 "公开免费源专项(补必修二第一章109/338):公开全文典题/巩固共6题,逐题独立复算与原答案一致入库;"
 "巩固10原答案A与独立复算(最小值为|b|sinθ,应选B)不一致跳过明示;已在库同源题不重复收。总分30、时长40分钟为专项推定明示。来源:" + SM2,
 [Q(1,"填空",5,"已知向量a、b满足|a+b|=|b|,且|a|=2,则a·b=________。",
   [],"-2",
   "两边平方:|a+b|²=|b|²,即a²+2a·b+b²=b²,故2a·b=-|a|²=-4,a·b=-2。与原答案一致。",
   TM+["数量积","模的平方","填空题","考点匹配"],CKD,SM2+" 题型一典题1"),
  Q(2,"填空",5,"已知向量a、b满足|a|=1,(a-b)⊥(3a-b),则向量a与b的夹角的最大值为________。",
   [],"30°",
   "由垂直得(a-b)·(3a-b)=3|a|²+|b|²-4a·b=0,故a·b=(|b|²+3)/4。cos<a,b>=(|b|²+3)/(4|b|)≥√3/2(均值不等式),夹角在[0,π]内,故夹角最大为30°。与原答案一致。",
   TM+["夹角最值","垂直条件","填空题","考点匹配"],CKD+["数量积判定垂直与求投影"],SM2+" 题型二典题2"),
  Q(3,"填空",5,"如图,已知矩形ABCD的边长AB=2,AD=1。点P、Q分别在边BC、CD上,且∠PAQ=45°,则向量AP与AQ的数量积的最小值为________。",
   [],"4√2-4",
   "设∠PAB=θ,则∠DAQ=45°-θ,|AP|=2/cosθ,|AQ|=1/cos(45°-θ)。AP·AQ=|AP||AQ|cos45°=2/(cos²θ+cosθsinθ)=2/((√2/2)sin(2θ+45°)+1/2)≥2/(√2/2+1/2)=4√2-4,θ=22.5°时取等且P、Q确在边上。与原答案一致。",
   TM+["数量积最值","三角变换","填空题","考点匹配"],CKD+["平面向量综合问题（几何图形中的向量表示与最值）"],SM2+" 题型三典题2",FIG_RECT),
  Q(4,"填空",5,"已知向量a、b、c满足a+b+c=0,|c|=2√3,c与a-b所成的角为120°,则当t∈R时,|ta+(1-t)b|的最小值是________。",
   [],"3/2",
   "ta+(1-t)b=b+t(a-b),其终点在直线BA上(以O为起点设a、b终点为A、B),最小值即O到直线BA的距离。由a+b=-c及平行四边形构造得该距离为√3·sin60°=3/2。与原答案一致。",
   TM+["模的最值","几何意义","填空题","考点匹配"],CKD+["数量积判定垂直与求投影"],SM2+" 题型三典题3"),
  Q(5,"填空",5,"已知P为△ABC所在平面内的一点,向量BP=2向量PC,|向量AP|=4,若点Q在线段AP上运动,则向量QA与(QB+2QC)的数量积的最小值为________。",
   [],"-12",
   "由BP=2PC得(QP-QB)=2(QC-QP),整理得QB+2QC=3QP。Q在AP上,QA与QP反向,故QA·(QB+2QC)=-3|QA|(4-|QA|)=3(|QA|-2)²-12,|QA|=2时最小值为-12。与原答案一致。",
   TM+["数量积最值","动点问题","填空题","考点匹配"],CKD+["平面向量综合问题（几何图形中的向量表示与最值）"],SM2+" 巩固7"),
  Q(6,"填空",5,"已知非零向量a、b、c满足:(a-2c)·(b-2c)=0,且不等式|a+b|+|a-b|≥λ|c|恒成立,则实数λ的最大值为________。",
   [],"4",
   "由(a-2c)·(b-2c)=0展开整理得|a+b-4c|²=|a-b|²,即|a-b|=|a+b-4c|。于是|a+b|+|a-b|=|a+b|+|a+b-4c|≥|(a+b)-(a+b-4c)|=4|c|,故λ≤4,最大值4。与原答案一致。",
   TM+["恒成立","三角不等式","填空题","考点匹配"],CKD,SM2+" 巩固8")],
 "mock-2026-plane-vector-dot-extremum-math")

# ---- 数学4 平面向量综合 ----
paper("2026-plane-vector-comprehensive-math.json", "数学专项·平面向量综合（必修二第一章）", "高一",
 "https://www.cnblogs.com/zhgmaths/p/15969516.html", "公开网页", "全国", 2026, 40, 26, "数学",
 "公开免费源专项(补必修二第一章109/338):两篇公开全文讲义典题/A组/B组/巩固共5题,逐题独立复算与原答案一致入库,图依赖题重绘SVG;"
 "A组第6题原解析一处漏写平方,独立复算结果一致并在解析中写正。总分26、时长40分钟为专项推定明示。来源:" + SM2 + " 与 " + SM,
 [Q(1,"填空",5,"如图,在平行四边形ABCD中,E、F分别为BC、CD的中点,且向量AF与DE的数量积为4,向量AE与BF的数量积为-1,则向量AC与BD的数量积为________。",
   [],"-5",
   "以AB、AD为基底:AF=AD+(1/2)AB,DE=AB-(1/2)AD,得(3/4)AB·AD+(1/2)|AB|²-(1/2)|AD|²=4;AE=AB+(1/2)AD,BF=AD-(1/2)AB,得(3/4)AB·AD-(1/2)|AB|²+(1/2)|AD|²=-1。两式相减得|AB|²-|AD|²=5,故AC·BD=(AD+AB)·(AD-AB)=|AD|²-|AB|²=-5。与原答案一致。",
   TM+["基底表示","数量积","填空题","考点匹配"],CKD+CKB,SM+" 题型2典题2",FIG_PARA),
  Q(2,"填空",5,"如图,在△ABC中,∠BAC=π/3,向量AD=2向量DB,P为CD上一点,且满足向量AP=m·向量AC+(1/2)向量AB,若AC=3,AB=4,则向量AP与CD的数量积的值为________。",
   [],"13/12",
   "AD=(2/3)AB。由C、P、D共线比较基底AB、AC系数得m=1/4。AP·CD=((1/4)AC+(1/2)AB)·((2/3)AB-AC)=(1/3)|AB|²-(1/4)|AC|²-(1/3)AB·AC=16/3-9/4-(1/3)·4·3·cos(π/3)=13/12。与原答案一致。",
   TM+["共线系数","数量积","填空题","考点匹配"],CKD+CKB,SM+" A组第6题",FIG_CD),
  Q(3,"填空",5,"设H是△ABC的垂心,且3向量HA+4向量HB+5向量HC=0,则cos∠BHC的值为________。",
   [],"-√70/14",
   "垂心性质:HA·HB=HB·HC=HC·HA,设为x。原式分别与HB、HC作数量积得4|HB|²+8x=0、5|HC|²+7x=0,即|HB|=√(-2x),|HC|=√(-7x/5)。cos∠BHC=x/(|HB||HC|)=-√70/14。与原答案一致。",
   TM+["垂心","数量积","填空题","考点匹配"],CKD+["向量在平面几何证明中的应用"],SM2+" 巩固6"),
  Q(4,"填空",5,"已知平面向量a、b、c,对任意实数x,y都有|a-xb|≥|a-b|,|a-yc|≥|a-c|成立。若|a|=2,则b·(c-a)的最大值是________。",
   [],"1/2",
   "取坐标系设a=(2,0),由|a-xb|在x=1取最小得(a-b)·b=0,同理(a-c)·c=0,故b、c终点在以(1,0)为圆心、1为半径的圆上。设b=(1+cosα,sinα),c=(1+cosβ,sinβ),则b·(c-a)=-1-cosα+cosβ+cos(α-β)≤-1-cosα+2|cos(α/2)|=1/2-2(|cos(α/2)|-1/2)²≤1/2,α=120°、β=60°时取等。与原答案一致,坐标法复算。",
   TM+["坐标法","投影","最值","填空题"],CKD+["数量积的坐标表示（模、夹角、垂直）","用坐标法解决平面几何问题"],SM2+" 巩固9"),
  Q(5,"单选",6,"在△ABC内使AP²+BP²+CP²的值最小的点P是△ABC的（　）",
   ["A. 外心","B. 内心","C. 垂心","D. 重心"],"D",
   "设CA=a,CB=b,CP=m,则AP²+BP²+CP²=3|m-(a+b)/3|²+常数,当m=(a+b)/3时最小,此时P在三条中线上,为重心。选D,与原答案一致。",
   TM+["重心","配方","单选题","考点匹配"],CKD+["平面向量综合问题（几何图形中的向量表示与最值）"],SM+" B组第2题")],
 "mock-2026-plane-vector-comprehensive-math")

SP = "DOC985公开预览《第17讲电场能的性质(解析版)》https://www.doc985.com/doc/225889.html"
SP2 = "DOC985公开预览《高中物理必修第三册课后习题2.电势差》https://www.doc985.com/doc/90037.html"
TP = ["必修第三册·第十章 静电场中的能量", "电势差"]
CKP = ["电势差的定义 UAB=φA−φB 及其正负", "电势差与静电力做功 UAB=WAB/q"]

# ---- 物理1 电势能与电势差 (第十章) ----
paper("2026-electric-potential-physics.json", "物理专项·电势能与电势差（第十章）", "高二",
 "https://www.doc985.com/doc/225889.html", "公开网页", "全国", 2026, 40, 31, "物理",
 "公开免费源专项(补第十章120/337):公开预览例题/达标练共6题,逐题独立复算与原答案一致入库,图依赖题按题干拓扑重绘SVG;"
 "跳过明示:轨迹例题与电子束焊接机例题与存量同源查重剔除、金属块多选例题仅一正确项且解析截断、等势面真题与存量真题重复、高压线等势线图拓扑不明。总分31、时长40分钟为专项推定明示。来源:" + SP + " 与 " + SP2,
 [Q(1,"解答",6,"在匀强电场中,将带电荷量q=6×10⁻⁶C的电荷从电场中的A点移到B点,电场力做了2.4×10⁻⁵J的功,再从B点移到C点,电场力做了-1.2×10⁻⁵J的功。(1)求A、B两点间的电势差UAB和B、C两点间的电势差UBC;(2)如果规定B点的电势为零,则A点和C点的电势分别为多少?",
   [],"(1)UAB=4V,UBC=-2V;(2)φA=4V,φC=2V",
   "(1)UAB=WAB/q=2.4×10⁻⁵/(6×10⁻⁶)V=4V,UBC=WBC/q=-1.2×10⁻⁵/(6×10⁻⁶)V=-2V。(2)φB=0,由UAB=φA-φB得φA=4V,由UBC=φB-φC得φC=2V。与原答案一致;原题第(3)问作电场线因坐标单位未刊跳过明示。",
   TP+["电势差计算","零电势点","解答题","考点匹配"],CKP+["电势差的计算综合题"],"夜雨聆风学习网公开预览《10.2电势差教学设计》https://www.yeyulingfeng.com/wendang/91839543.html 练习4"),
  Q(2,"单选",5,"一对等量正点电荷的电场的电场线(实线)和等势线(虚线)如图所示,图中A、B两点电场强度分别是EA、EB,电势分别是φA、φB,负电荷q在A、B处时的电势能分别是EpA、EpB,下列判断正确的是（　）",
   ["A. EA>EB,φA>φB,EpA<EpB","B. EA>EB,φA<φB,EpA<EpB","C. EA<EB,φA>φB,EpA>EpB","D. EA<EB,φA<φB,EpA>EpB"],"A",
   "A处电场线比B处密集,EA>EB;A离正电荷较近,φA>φB;负电荷电势能Ep=qφ,故EpA<EpB。选A,与原答案一致。(图按解析所述疏密关系重绘)",
   TP+["等量电荷","电场线","单选题","考点匹配"],CKP+["等量电荷连线与中垂线上电势的特点","等势面的疏密与场强大小"],SP2+" 达标练1",FIG_EQ),
  Q(3,"单选",5,"一个点电荷,从静电场中的a点移到b点的过程中,静电力做功为零,则（　）",
   ["A. a、b两点的电场强度一定相等","B. 作用于该点电荷的静电力与其移动方向总是垂直的",
    "C. a、b两点的电势差为零","D. 点电荷一定沿直线从a点移到b点"],"C",
   "Wab=qUab=0且q≠0,故Uab=0,C正确;场强、路径与力方向均不能由此推出。选C,与原答案一致。",
   TP+["静电力做功","概念辨析","单选题","考点匹配"],CKP+["静电力做功的特点（与路径无关）"],SP2+" 达标练4"),
  Q(4,"单选",5,"在某电场中,A、B两点间的电势差UAB=60V,B、C两点间的电势差UBC=-50V,则A、B、C三点电势高低关系是（　）",
   ["A. φA>φB>φC","B. φA<φC<φB","C. φA>φC>φB","D. φC>φB>φA"],"C",
   "UAB=φA-φB=60V>0得φA>φB;UBC=φB-φC=-50V<0得φC>φB;UAC=UAB+UBC=10V>0得φA>φC。故φA>φC>φB。选C,与原答案一致。",
   TP+["电势高低","电势差正负","单选题","考点匹配"],CKP,SP2+" 达标练5"),
  Q(5,"单选",5,"正点电荷电场中有A、B两点,将一电荷量q=+3.2×10⁻¹⁹C的检验电荷从电场中的A点移至B点,静电力做功W=+6.4×10⁻²⁰J,则A、B两点间的电势差U等于（　）",
   ["A. 0.5V","B. 0.2V","C. 5V","D. 2V"],"B",
   "U=W/q=6.4×10⁻²⁰/(3.2×10⁻¹⁹)V=0.2V。选B,与原答案一致。",
   TP+["电势差计算","单选题","考点匹配","基础题"],CKP,SP2+" 达标练6"),
  Q(6,"填空",5,"电势反映了静电场各点的能的性质,请写出电势φ的定义式________。类比电势的定义方法,在重力场中建立重力势φG的概念,其定义式为________。(Ep为电势能,Epm为重力势能,m为质量)",
   [],"φ=Ep/q;φG=Epm/m",
   "电势为电势能与电荷量之比,φ=Ep/q;类比得重力势为重力势能与质量之比,φG=Epm/m。与原答案一致。",
   TP+["电势定义","类比","填空题","考点匹配"],CKP+["电势的定义式 φ=Ep/q"],SP2+" 达标练7")],
 "mock-2026-electric-potential-physics")

SL = "夜雨聆风学习网公开预览《第30讲电磁感应现象楞次定律(教师版)》https://www.yeyulingfeng.com/wendang/91376967.html"
TL = ["选择性必修第二册·第二章 电磁感应", "楞次定律"]
CKL = ["楞次定律的内容", "楞次定律的理解——增反减同"]

# ---- 物理2 楞次定律 (选必二第二章) ----
paper("2026-lenz-law2-physics.json", "物理专项·电磁感应现象与楞次定律（选必二第二章）", "高二",
 "https://www.yeyulingfeng.com/wendang/91376967.html", "公开网页", "全国", 2026, 40, 30, "物理",
 "公开免费源专项(补选必二第二章62/221):公开预览前10页例题/变式共6题,逐题独立复算与原答案一致入库,图依赖题按题干拓扑重绘SVG;"
 "跳过明示:汽车测速、弹簧磁铁与AB铝环题查重超阈剔除、罗兰实验图示方向不明、法拉第圆盘公式排版错乱、高铁信号图乙数据未刊、铝圆环能量选项前提不明、LC振荡图未刊、真题溯源与存量真题重复。总分30、时长40分钟为专项推定明示。来源:" + SL,
 [Q(1,"单选",5,"下列有关物理学史表述正确的是（　）",
   ["A. 卡文迪许利用扭秤实验发现了电荷之间的相互作用规律,并测出了静电力常量k的值",
    "B. 丹麦物理学家奥斯特发现了电磁感应现象",
    "C. 通电螺线管的磁场与条形磁铁的磁场相似,安培由此受到启发提出分子电流假说",
    "D. 英国物理学家法拉第最早引入了电场概念,并发现了电流的磁效应"],"C",
   "库仑发现电荷作用规律,A错误;奥斯特发现电流的磁效应,B、D错误;安培提出分子电流假说,C正确。选C,与原答案一致。",
   TL+["物理学史","单选题","考点匹配","基础题"],CKL+["感应电流的方向与判断流程"],SL+" 考向1例1"),
  Q(2,"单选",5,"电磁感应的发现使人们对电与磁内在联系的认识更加深入,宣告了电磁学作为一门统一学科的诞生。关于磁通量和电磁感应现象的描述,下列说法正确的是（　）",
   ["A. 奥斯特首先发现电磁感应现象","B. 磁通量是矢量,正负号表示磁通量的方向",
    "C. 当穿过闭合电路的磁通量发生变化时,闭合电路中就一定有感应电流",
    "D. 只要穿过闭合电路的磁通量足够大,电路中就一定有感应电流"],"C",
   "法拉第发现电磁感应,A错误;磁通量是标量,正负只表示穿入方向,B错误;感应电流条件是闭合回路磁通量变化而非磁通量大小,C正确、D错误。选C,与原答案一致。",
   TL+["磁通量","感应电流条件","单选题","考点匹配"],CKL+["感应电动势与磁通量变化率"],SL+" 考向1变式1"),
  Q(3,"单选",5,"如图,CDEF是金属框,框内存在着垂直纸面向里的匀强磁场。当导体MN向右移动时（　）",
   ["A. CDEF中磁通量不变,无感应电流产生","B. 整个CDEF框中有顺时针方向的感应电流",
    "C. 整个CDEF框中有逆时针方向的感应电流","D. MN右侧回路有顺时针方向的感应电流,MN左侧回路有逆时针方向的感应电流"],"D",
   "MN向右切割磁感线,由右手定则感应电流由N到M;右侧回路面积减小、磁通量减小,感应电流顺时针,左侧回路面积增大、磁通量增大,感应电流逆时针。选D,与原答案一致。(磁场方向据解析电流方向复原明示)",
   TL+["右手定则","切割磁感线","单选题","考点匹配"],CKL+["右手定则"],SL+" 考向1变式2",FIG_CDEF),
  Q(4,"单选",5,"如图,水平桌面上固定一长直导线a,右方有一可以移动的金属圆环b。现给a通入图示方向的恒定电流I,并使圆环b向右逐渐远离导线a,下列说法正确的是（　）",
   ["A. 金属圆环b中的电流沿逆时针方向","B. 金属圆环b中的电流沿顺时针方向",
    "C. 金属圆环b中没有感应电流","D. 金属圆环b有缩小的趋势"],"B",
   "导线a右侧磁场垂直桌面向里且随距离增大而减小,b向右远离时向里磁通量减小,由楞次定律感应磁场向里,感应电流顺时针,B正确、A、C错误;b有扩大趋势阻碍磁通量减小,D错误。选B,与原答案一致。",
   TL+["增缩减扩","长直导线磁场","单选题","考点匹配"],CKL+["楞次定律的理解——来拒去留与增缩减扩"],SL+" 考向4变式2",FIG_WIRE),
  Q(5,"单选",5,"如图,工厂生产金属工件时,光滑水平传送带上的闭合圆形金属线框,以恒定速度v斜向上匀速通过有界匀强磁场区域,磁场方向垂直纸面向外,磁场宽度与线框直径恰好相等。下列说法正确的是（　）",
   ["A. 线框中不产生感应电流","B. 线框中感应电流方向一直沿顺时针方向",
    "C. 线框中感应电流方向一直沿逆时针方向","D. 线框中感应电流方向先沿顺时针后沿逆时针"],"D",
   "进入磁场时向外磁通量增大,感应磁场向里,电流顺时针;离开时向外磁通量减小,感应磁场向外,电流逆时针。选D,与原答案一致。",
   TL+["线框进出磁场","增反减同","单选题","考点匹配"],CKL+["线框进出磁场问题"],SL+" 考向2变式2",FIG_LOOP),
  Q(6,"单选",5,"如图,一条形磁铁N极固定于天花板上,S极距离下方的水平绝缘光滑桌面很近,一水平放置的金属圆环在靠近S极左侧以某一初速度沿桌面向右运动并经过磁铁的正下方(未接触磁铁)。下列说法正确的是（　）",
   ["A. 从上向下看,圆环产生的电流先沿逆时针方向后沿顺时针方向",
    "B. 桌面对圆环的支持力先大于圆环重力后小于圆环重力",
    "C. 圆环始终有收缩趋势","D. 圆环先减速后加速"],"B",
   "穿过圆环的磁通量先向上增大后向上减小,俯视感应电流先顺时针后逆时针,A错误;由来拒去留,靠近时圆环被向下排斥、支持力大于重力,远离时被向上吸引、支持力小于重力,B正确;圆环先收缩后扩张,C错误;感应电流始终阻碍运动,圆环始终减速,D错误。选B,与原答案一致。",
   TL+["来拒去留","增缩减扩","单选题","考点匹配"],CKL+["楞次定律的理解——来拒去留与增缩减扩"],SL+" 考向3变式1",FIG_RING)],
 "mock-2026-lenz-law2-physics")

def norm(s): return re.sub(r'[^0-9a-zA-Z\u4e00-\u9fff]', '', (s or '').lower())
def main():
    built = [(p, p["data"]) for p in PAPERS]
    blob = json.dumps([d for _, d in built], ensure_ascii=False)
    for w in ["叉乘", "叉积", "混合积", "行列式"]:
        assert w not in blob, w
    math_blob = json.dumps([d for p, d in built if p["subject"] == "数学"], ensure_ascii=False)
    assert "×" not in math_blob
    assert "\ufffd" not in blob
    print("forbidden words 0 hits; math multiplication sign 0 hits; replacement char 0")
    pat = re.compile(r'如图|见图|下图|图中|图示|见原卷图|如图所示|图甲|图乙|图丙|图丁|图[1-6①②③④]')
    for p, d in built:
        for q in d["questions"]:
            text = q["stem"] + " " + " ".join(q.get("options") or [])
            if pat.search(text):
                assert q.get("figure", "").startswith("<svg"), (p["file"], q["no"])
    print("figure gate ok (internal)")
    cat = json.load(open(os.path.join(ROOT, "shared-data/review-catalog.json"), encoding="utf-8"))
    assert sum(len(m["points"]) for m in cat["modules"]) == 2503
    subj_key = {"数学": "math", "物理": "physics"}
    points = {}
    for m in cat["modules"]:
        points.setdefault(m["subject"], set()).update(pt["name"] for pt in m["points"])
    for p, d in built:
        for q in d["questions"]:
            for t in q["checkpointTags"]:
                assert t in points[subj_key[p["subject"]]], (p["file"], q["no"], t)
            assert len(q["tags"]) >= 5, (p["file"], q["no"])
            assert len(q["checkpointTags"]) >= 2, (p["file"], q["no"])
    print("checkpointTags all valid vs 2503; tags min>=5")
    existing_ids, existing_stems, existing_sh = set(), set(), []
    for pat2 in ["shared-data/mock-papers/*.json", "shared-data/papers-structured/*.json", "shared-data/questions/*.json"]:
        for f in glob.glob(os.path.join(ROOT, pat2)):
            if f.endswith("index.json") or os.path.basename(f) in [p["file"] for p, _ in built]:
                continue
            d = json.load(open(f, encoding="utf-8"))
            for q in d.get("questions", []) if isinstance(d, dict) else []:
                existing_ids.add(q.get("id")); n = norm(q.get("stem"))
                existing_stems.add(n)
                existing_sh.append({n[i:i+4] for i in range(max(0, len(n)-3))})
    inv = collections.defaultdict(list)
    for i, sh in enumerate(existing_sh):
        for s in sh: inv[s].append(i)
    idx0 = json.load(open(os.path.join(ROOT, MIRRORS[0], "index.json"), encoding="utf-8"))
    already = built[0][1]["paper"]["id"] in [x["id"] for x in idx0["papers"]]
    maxjac = 0.0; worst = None
    for p, d in built:
        for q in d["questions"]:
            n = norm(q["stem"]); sh = {n[i:i+4] for i in range(max(0, len(n)-3))}
            cand = collections.Counter()
            for s in sh:
                for i in inv.get(s, []): cand[i] += 1
            for i, c in cand.items():
                jac = c / len(sh | existing_sh[i]) if sh | existing_sh[i] else 0
                if jac > maxjac: maxjac, worst = jac, q["id"]
                assert jac < 0.40, (q["id"], jac)
            if not already:
                assert q["id"] not in existing_ids, q["id"]
                assert n not in existing_stems, q["id"]
    print("dedup ok vs", len(existing_stems), "existing stems; max shingle jaccard", round(maxjac, 3), worst)
    for m in MIRRORS:
        for p, d in built:
            with open(os.path.join(ROOT, m, p["file"]), "w", encoding="utf-8") as f:
                json.dump(d, f, ensure_ascii=False, indent=1, sort_keys=True)
    for m in MIRRORS:
        path = os.path.join(ROOT, m, "index.json")
        idx = json.load(open(path, encoding="utf-8"))
        if any(x["id"] == built[0][1]["paper"]["id"] for x in idx["papers"]):
            print("index already has, skip", m); continue
        for p, d in built:
            n = len(d["questions"])
            subj = sum(1 for q in d["questions"] if q["type"] in ("解答", "证明", "实验"))
            idx["papers"].append({
              "answerFile": {"filename": p["title"] + "（" + p["src"] + "）", "sourceName": p["src"],
                             "sourceUrl": p["url"], "url": None},
              "credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "grade": p["grade"], "id": d["paper"]["id"], "note": p["note"],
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
        idx["batch"] = ("v9.77 Lane C（2026-12-12，分支v977-mock-mathphys，基线68b7cb7）数学补缺4套/23题+物理补缺2套/12题："
          "平面向量基本定理与基底6题、基本定理应用与共线6题、数量积夹角与最值6题、平面向量综合5题（均必修二第一章109/338最缺）、"
          "电势能与电势差6题（第十章）、电磁感应与楞次定律6题（选必二第二章）；"
          "双验不一致/公式选项缺失跳过明示，无原答案者自制参考答案明示，绝不编造；"
          "checkpointTags逐个核2503二级考点原文，数学禁词0，figure gate通过。三镜像已同步。 | ") + idx.get("batch", "")
        idx["gaps"] = ["v9.77 Lane C数理：数学必修二第一章平面向量+23（基本定理6+共线6+数量积最值6+综合5）；"
          "物理第十章电势差+6、选必二第二章楞次定律+6；跳过明示："
          "数量积巩固10原答案与独立复算不一致、网格图/等势线图拓扑不明、公式选项截断、"
          "与存量同源题（电子束焊接机/输液/三灯/圆盘等），均不编造。"] + idx.get("gaps", [])
        with open(path, "w", encoding="utf-8") as f:
            json.dump(idx, f, ensure_ascii=False, indent=2)
    for rel in PAPERS_INDEX:
        path = os.path.join(ROOT, rel)
        pi = json.load(open(path, encoding="utf-8"))
        if any(x["id"] == built[0][1]["paper"]["id"] + "-paper" for x in pi):
            continue
        for p, d in built:
            n = len(d["questions"])
            subj = sum(1 for q in d["questions"] if q["type"] in ("解答", "证明", "实验"))
            pi.append({"credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "filename": p["title"] + "（" + p["src"] + "）", "grade": p["grade"],
              "id": d["paper"]["id"] + "-paper", "kind": "paper", "note": p["note"],
              "province": p["province"], "source": p["src"], "sourceUrl": p["url"],
              "structure": {"objective": n - subj, "subjective": subj}, "subject": p["subject"],
              "url": None, "year": p["year"]})
        with open(path, "w", encoding="utf-8") as f:
            json.dump(pi, f, ensure_ascii=False, indent=2)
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
