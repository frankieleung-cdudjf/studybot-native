# -*- coding: utf-8 -*-
"""v9.75 Lane C 数学+物理模拟入库 6套, 基线2fddccb(v9.74,527套/8575题).
优先缺口: 数学选必三第三章回归(63/211最缺), 选必一第一章空间向量(91/295),
必修一第五章三角(109/359); 物理第十二章闭合电路(46/272),
选必二第二章楞次定律(55/221), 选必一第三章机械波(81/246).
来源只许公开免费网页公开预览, 不付费不绕登录不登录两平台.
双验: 有原答案者逐题独立复算与原答案对照一致才入库; 无原答案(空间向量原卷版)
自制参考答案并明示. 公式/选项缺失、图拓扑不明题跳过明示, 绝不编造.
数学禁词与向量间乘号0命中; 图依赖题带SVG. 三镜像同步, index/papers-index更新.
不发中间包, 不动18道三电荷与v8.3."""
import json, os, glob, hashlib, re, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]

def svg(body, vb="0 0 360 220"):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" font-family="sans-serif" '
            'font-size="14" fill="none" stroke="#222" stroke-width="1.6">%s</svg>' % (vb, body))
# 闭合电路动态: R1干路, R2与(L串R3)并联, V测R1
CLOSED = svg('<path d="M40 180 H40 40 H120"/><rect x="120" y="28" width="55" height="24"/><path d="M175 40 H300 V90"/>'
 '<rect x="272" y="90" width="55" height="24" transform="rotate(90 300 102)"/><path d="M300 130 V180 H40"/>'
 '<path d="M230 40 V70"/><circle cx="230" cy="88" r="16"/><path d="M230 104 V130"/><rect x="202" y="130" width="55" height="24"/>'
 '<path d="M230 154 V180"/><circle cx="148" cy="95" r="15"/><path d="M120 40 V80 M175 40 V80 M120 80 H133 M163 80 H175"/>'
 '<g fill="#222" stroke="none"><text x="132" y="45">R1</text><text x="310" y="105">R2</text><text x="212" y="92">L</text>'
 '<text x="210" y="146">R3</text><text x="142" y="100">V</text><text x="22" y="190">E,r</text></g>')
# 楞次例1 长直导线+线框下落
LENZ1 = svg('<line x1="30" y1="35" x2="330" y2="35" stroke-width="2.4"/><path d="M300 35 l-14 -6 v12 z" fill="#222"/>'
 '<rect x="130" y="80" width="110" height="80"/><path d="M185 175 v28 M175 192 l10 14 10-14" stroke="#c0392b"/>'
 '<path d="M130 160 h-35 M240 160 h35" stroke-dasharray="5 4"/>'
 '<g fill="#222" stroke="none"><text x="35" y="28">P</text><text x="318" y="28">Q</text><text x="118" y="78">a</text>'
 '<text x="244" y="78">b</text><text x="244" y="168">c</text><text x="118" y="168">d</text><text x="196" y="198">下落</text></g>')
# 楞次例2 螺线管+金属环
LENZ2 = svg('<rect x="40" y="70" width="120" height="70"/><path d="M55 70 v70 M75 70 v70 M95 70 v70 M115 70 v70 M135 70 v70"/>'
 '<ellipse cx="250" cy="105" rx="16" ry="48" stroke-width="2.6"/><line x1="40" y1="105" x2="234" y2="105" stroke-dasharray="5 4"/>'
 '<path d="M70 140 V185 H150 M130 140 V185"/><circle cx="150" cy="185" r="4" fill="#222"/><circle cx="185" cy="185" r="4" fill="#222"/>'
 '<path d="M150 185 L178 168"/><g fill="#222" stroke="none"><text x="60" y="62">线圈</text><text x="242" y="62">金属圆环</text>'
 '<text x="140" y="205">M</text><text x="178" y="205">N</text><text x="112" y="205">S</text></g>')
# 楞次例4 双杆导轨
LENZ4 = svg('<line x1="40" y1="60" x2="330" y2="60" stroke-width="2.2"/><line x1="40" y1="170" x2="330" y2="170" stroke-width="2.2"/>'
 '<line x1="120" y1="45" x2="120" y2="185" stroke-width="3"/><line x1="250" y1="45" x2="250" y2="185" stroke-width="3"/>'
 '<g fill="#2471a3" stroke="none"><circle cx="80" cy="105" r="3"/><circle cx="185" cy="105" r="3"/><circle cx="295" cy="105" r="3"/>'
 '<circle cx="80" cy="140" r="3"/><circle cx="185" cy="140" r="3"/><circle cx="295" cy="140" r="3"/></g>'
 '<g fill="#222" stroke="none"><text x="28" y="55">M</text><text x="332" y="55">N</text><text x="28" y="178">G</text><text x="332" y="178">H</text>'
 '<text x="112" y="40">a</text><text x="112" y="202">b</text><text x="242" y="40">c</text><text x="242" y="202">d</text>'
 '<text x="150" y="95">B垂直纸面向外</text></g>')
# 楞次例5 螺线管在圆环上方
LENZ5 = svg('<rect x="140" y="25" width="80" height="85"/><path d="M140 40 h80 M140 58 h80 M140 76 h80 M140 94 h80"/>'
 '<ellipse cx="180" cy="165" rx="95" ry="26" stroke-width="2.6"/><line x1="180" y1="15" x2="180" y2="180" stroke-dasharray="5 4"/>'
 '<path d="M220 45 H300 V120"/><rect x="288" y="120" width="24" height="55"/><path d="M300 120 l-18 -22"/>'
 '<g fill="#222" stroke="none"><text x="168" y="20">b</text><text x="282" y="162">a</text><text x="262" y="95">P</text></g>')
# 楞次DOC985例1 磁体线圈电流计
LENZ6 = svg('<rect x="150" y="20" width="42" height="95"/><path d="M150 68 h42"/><rect x="125" y="105" width="95" height="55"/>'
 '<path d="M140 105 v55 M160 105 v55 M180 105 v55 M200 105 v55"/><path d="M125 145 H70 V185 M220 145 H275 V185"/>'
 '<circle cx="172" cy="185" r="17"/><path d="M70 185 h85 M190 185 h85"/><path d="M172 185 l10 -11" stroke="#c0392b"/>'
 '<g fill="#222" stroke="none"><text x="162" y="48">N</text><text x="162" y="95">S</text><text x="160" y="190">G</text>'
 '<text x="228" y="138">线圈</text></g>')
# 机械波例1 绳波 P M N Q
WAVE1 = svg('<line x1="25" y1="115" x2="340" y2="115" stroke-dasharray="4 4"/>'
 '<path d="M40 115 Q70 45 100 115 T160 115 T220 115 T280 115 T340 115" stroke="#2471a3" stroke-width="2.2"/>'
 '<g fill="#c0392b" stroke="none"><circle cx="40" cy="115" r="4"/><circle cx="100" cy="115" r="4"/>'
 '<circle cx="160" cy="115" r="4"/><circle cx="280" cy="115" r="4"/></g>'
 '<g fill="#222" stroke="none"><text x="32" y="140">P</text><text x="92" y="140">M</text><text x="152" y="140">N</text>'
 '<text x="272" y="140">Q</text><text x="120" y="195">P、Q平衡位置间距离为L，波向左传播</text></g>')
# 机械波例2 两船水波
WAVE2 = svg('<path d="M20 110 Q55 45 90 110 T160 110 T230 110 T300 110 T370 110" stroke="#2471a3" stroke-width="2.2"/>'
 '<path d="M45 72 h50 l-10 16 h-30 z M265 128 h50 l-10 16 h-30 z" fill="#d6dbdf"/>'
 '<line x1="70" y1="185" x2="290" y2="185"/><path d="M70 178 v14 M290 178 v14"/>'
 '<g fill="#222" stroke="none"><text x="52" y="62">甲(波峰)</text><text x="272" y="122">乙(波谷)</text><text x="150" y="205">60 m</text></g>',
 "0 0 380 220")
# 机械波应用 A-I
WAVE3 = svg('<line x1="20" y1="110" x2="350" y2="110" stroke-dasharray="4 4"/>'
 '<path d="M35 110 Q55 45 75 110 T115 110 T155 110 T195 110 T235 110 T275 110 T315 110" stroke="#2471a3" stroke-width="2.2"/>'
 '<g fill="#222" stroke="none"><text x="28" y="135">A</text><text x="48" y="40">B</text><text x="68" y="135">C</text>'
 '<text x="88" y="175">D</text><text x="108" y="135">E</text><text x="128" y="40">F</text><text x="148" y="135">G</text>'
 '<text x="168" y="175">H</text><text x="188" y="135">I</text><text x="240" y="80">波向右传播</text></g>')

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

# ---- 数学1 一元线性回归 (选必三第三章, 最缺) ----
S1 = "夜雨聆风学习网公开预览《7.1一元线性回归练习》https://www.yeyulingfeng.com/wendang/91618939.html"
T1 = ["选择性必修第三册·第三章 成对数据的统计分析", "一元线性回归模型"]
CK1 = ["一元线性回归模型与经验回归方程", "利用回归方程进行预测", "最小二乘法与回归系数的求法"]
paper("2026-linear-regression-math.json", "数学专项·一元线性回归（选必三第三章）", "高二",
 "https://www.yeyulingfeng.com/wendang/91618939.html", "公开网页", "全国", 2026, 40, 50, "数学",
 "公开免费源专项(补选必三第三章63/211,全科最缺):公开预览A组/B组7题,逐题独立复算与原答案一致入库;"
 "A组第4题仅靠样本中心点排除、区分度低未收,A组第6/9题与B组第1/2/3/5/6/7题未收(同型控制题量),预览外未刊部分不编造。"
 "总分50、时长40分钟为专项推定明示。来源:" + S1,
 [Q(1,"单选",5,"设一个线性回归方程为Y=3+1.2X,则变量X增加一个单位时（　）",
   ["A. Y平均增加1.2个单位","B. Y平均增加3个单位","C. Y平均减少1.2个单位","D. Y平均减少3个单位"],"A",
   "回归系数b的估计值为1.2>0,X每增加一个单位,Y平均增加1.2个单位。选A,与原答案一致。",
   T1+["回归系数解释","斜率意义","单选题","考点匹配"],CK1,S1+" A组第1题"),
  Q(2,"单选",5,"一名小学生的年龄X(岁)与身高Y(cm)数据为:X依次取6、7、8、9,Y依次取118、126、136、144。已知身高Y与年龄X之间的线性回归方程为Y=8.8X+a(其中a为待定系数),预测该学生10岁时的身高为（　）cm",
   ["A. 154","B. 153","C. 152","D. 151"],"B",
   "样本中心点为(7.5,131),代入得131=8.8·7.5+a,a=65,回归方程为Y=8.8X+65;X=10时Y=153。选B,与原答案一致。",
   T1+["样本中心点","回归方程预测","单选题","考点匹配"],CK1,S1+" A组第2题"),
  Q(3,"单选",5,"某产品的广告费用X(单位:万元)与销售额Y(单位:万元)的统计数据为:X依次取4、2、3、5,Y依次取49、26、39、54。已知回归直线方程中斜率的估计值为9.4,据此模型预计广告费用为6万元时的销售额为（　）",
   ["A. 63.6万元","B. 65.5万元","C. 67.7万元","D. 72.0万元"],"B",
   "样本中心点为(3.5,42),由42=a+9.4·3.5得a=9.1,回归方程为Y=9.4X+9.1;X=6时Y=65.5万元。选B,与原答案一致。",
   T1+["样本中心点","广告费用预测","单选题","考点匹配"],CK1,S1+" A组第3题"),
  Q(4,"填空",5,"某单位为了了解用电量Y(单位:kW·h)与气温X(单位:℃)之间的关系,随机统计了某4天的用电量与当天的气温,数据为:X依次取c、13、10、-1,Y依次取24、34、38、d,并求得线性回归方程为Y=-2X+60。但后来不小心丢失了表中数据c、d,那么由现有数据知2c+d=________。",
   [],"100",
   "回归直线过样本中心点:((c+22)/4,(96+d)/4)满足(96+d)/4=-2·(c+22)/4+60,化简得2c+d=100。与原答案一致。",
   T1+["样本中心点","丢失数据反求","填空题","考点匹配"],CK1,S1+" A组第5题"),
  Q(5,"填空",5,"某服装商场为了了解毛衣的月销售量Y(单位:件)与月平均气温X(单位:℃)之间的关系,随机统计了某4个月的月销售量与当月平均气温,数据为:X依次取17、13、8、2,Y依次取24、23、40、55。由表中数据算出线性回归方程中斜率的估计值为-2。气象部门预测下个月的平均气温约为6℃,据此估计,该商场下个月毛衣的销售量为________件。",
   [],"44",
   "样本中心点为(10,35.5),截距估计值a=35.5-(-2)·10=55.5,回归方程为Y=-2X+55.5;X=6时Y=43.5,约为44件。与原答案一致。",
   T1+["样本中心点","销售量预测","取整估计","填空题"],CK1,S1+" A组第7题"),
  Q(6,"解答",15,"已知施肥量X(单位:kg)对水稻产量Y(单位:kg)的影响的试验数据为:X依次取15、20、25、30,Y依次取330、345、365、405。(1)试求出Y关于X的线性回归方程;(2)请估计当施肥量为10kg时水稻的产量。",
   [],"(1)Y=251+4.9X;(2)约300kg",
   "(1)样本均值x平均=22.5,y平均=361.25。由最小二乘法公式,斜率估计值b=(各组x与y乘积之和-4·x平均·y平均)/(各组x平方之和-4·x平均的平方)=612.5/125=4.9,截距估计值a=361.25-4.9·22.5=251,故Y=251+4.9X。(2)X=10时Y=4.9·10+251=300,估计水稻产量为300kg。与原答案一致。",
   T1+["最小二乘法","回归方程求解","产量预测","解答题"],CK1,S1+" A组第8题"),
  Q(7,"单选",10,"已知X与Y之间的几组数据为:X依次取1、2、3、4、5、6,Y依次取0、2、1、3、3、4。假设根据上表数据所得线性回归方程为Y=a+bX(其中a、b为估计值)。若某同学根据上表中的前两组数据(1,0)和(2,2)求得的直线方程为Y=b'X+a',则以下结论正确的是（　）",
   ["A. b>b',a>a'","B. b>b',a<a'","C. b<b',a>a'","D. b<b',a<a'"],"C",
   "由(1,0)、(2,2)得b'=2,a'=-2。由全部数据:各组x与y乘积之和为58,x平均=3.5,y平均=13/6,各组x平方之和为91,故b=(58-6·3.5·13/6)/(91-6·3.5的平方)=5/7,a=13/6-(5/7)·3.5=-1/3。于是b<b',a>a'。选C,与原答案一致。",
   T1+["最小二乘法","两点直线比较","单选题","考点匹配"],CK1,S1+" B组第4题")],
 "mock-2026-linear-regression-math")

# ---- 数学2 空间向量概念 (选必一第一章) ----
S2 = "DOC985公开预览《第53讲空间向量的概念(原卷版)》https://www.doc985.com/doc/222551.html"
T2 = ["选择性必修第一册·第一章 空间向量与立体几何", "空间向量的概念与运算"]
paper("2026-space-vector-concept-math.json", "数学专项·空间向量概念与运算（选必一第一章）", "高二",
 "https://www.doc985.com/doc/222551.html", "公开网页", "全国", 2026, 40, 50, "数学",
 "公开免费源专项(补选必一第一章91/295):DOC985公开预览原卷版6题入库;原卷无答案,参考答案为独立复算自制并明示;"
 "第2题选项分数在预览文本中缺失改填空,第5题选项根式缺失、变式2分数缺失、例2以后预览截断,均跳过不编造。"
 "向量法只用坐标、数量积与线性运算。总分50、时长40分钟为专项推定明示。来源:" + S2,
 [Q(1,"单选",5,"在下列命题中:①若向量a、b共线,则向量a、b所在的直线平行;②若向量a、b所在的直线为异面直线,则向量a、b一定不共面;③若三个向量a、b、c两两共面,则向量a、b、c共面;④已知空间的三个向量a、b、c,则对于空间的任意一个向量p总存在实数x、y、z使得p=xa+yb+zc。其中正确命题的个数是（　）",
   ["A. 0","B. 1","C. 2","D. 3"],"A",
   "①共线向量所在直线平行或重合,错误;②任意两个向量都共面,错误;③如三个坐标轴方向的向量两两共面但三者不共面,错误;④须a、b、c不共面才成立,错误。正确命题个数为0,选A。(自制参考答案)",
   T2+["共线向量","共面向量","空间向量基本定理","单选题"],
   ["空间向量的概念与线性运算","共线向量定理与共面向量定理","空间向量基本定理与基底"],S2+" 第1题"),
  Q(2,"填空",5,"已知向量a=(1,1,0),b=(-1,0,2),且ka+b与2a-b互相垂直,则k的值是________。(原题选项预览缺失,改填空)",
   [],"7/5",
   "ka+b=(k-1,k,2),2a-b=(3,2,-2),由数量积为零得3(k-1)+2k-4=0,解得k=7/5。(自制参考答案)",
   T2+["数量积判定垂直","坐标运算","含参求值","填空题"],
   ["空间向量的数量积","空间向量的坐标运算","数量积的坐标表示与夹角、距离"],S2+" 第2题"),
  Q(3,"单选",5,"空间四点A(2,3,6)、B(4,3,2)、C(0,0,1)、D(2,0,2)的位置关系为（　）",
   ["A. 共线","B. 共面","C. 不共面","D. 无法确定"],"C",
   "AB=(2,0,-4),AC=(-2,-3,-5),AD=(0,-3,-4)。若AD=x·AB+y·AC,由前两个坐标得2x-2y=0、-3y=-3,即x=y=1,但第三个坐标-4-5=-9不等于-4,故AD不能由AB、AC线性表示,四点不共面。选C。(自制参考答案)",
   T2+["四点共面判定","共面向量定理","坐标运算","单选题"],
   ["共线向量定理与共面向量定理","空间向量的坐标运算","空间向量运算的综合"],S2+" 第3题"),
  Q(4,"单选",5,"已知向量m是直线l的方向向量,向量n是平面α的法向量,则“m⊥n”是“l∥α”的（　）",
   ["A. 充分不必要条件","B. 必要不充分条件","C. 充要条件","D. 既不充分又不必要条件"],"B",
   "l∥α时方向向量与法向量垂直;反之m⊥n时l可能平行于α,也可能在α内。故为必要不充分条件,选B。(自制参考答案)",
   T2+["方向向量与法向量","线面平行判定","充分必要条件","单选题"],
   ["方向向量与法向量","用向量证明线线、线面、面面平行","平行、垂直证明的向量法规范书写"],S2+" 第4题"),
  Q(5,"解答",15,"(1)已知向量a=(-2,-3,1),b=(2,0,4),c=(-4,-6,2),则下列结论中正确的是________(填序号):①a∥b,a∥c;②a∥b,a⊥c;③a∥c,a⊥b。(2)已知a=(2,-1,2),b=(-4,2,x),且a∥b,则x=________。(3)在三棱锥O-ABC中,M、N分别是OA、BC的中点,G是△ABC的重心,用向量OA、OB、OC表示MG、OG。",
   [],"(1)③;(2)-4;(3)OG=(OA+OB+OC)/3,MG=-OA/6+OB/3+OC/3",
   "(1)c=2a故a∥c;a·b=-4+0+4=0故a⊥b,选③。(2)b=-2a,故x=-4。(3)重心位置向量OG=(OA+OB+OC)/3;OM=OA/2,故MG=OG-OM=-OA/6+OB/3+OC/3。(自制参考答案)",
   T2+["平行与垂直判定","重心位置向量","线性运算","解答题"],
   ["空间向量的概念与线性运算","空间向量的数量积","空间向量基本定理与基底"],S2+" 例1"),
  Q(6,"解答",15,"(1)在平行六面体ABCD-A1B1C1D1中,M为A1C1与B1D1的交点。若AB=a,AD=b,AA1=c,则向量BM=________(用a、b、c表示)。(2)在四面体O-ABC中,OA=a,OB=b,OC=c,D为BC的中点,E为AD的中点,则OE=________(用a、b、c表示)。",
   [],"(1)BM=-a/2+b/2+c;(2)OE=a/2+b/4+c/4",
   "(1)M为上底面中心,位置向量AM=(a+b)/2+c,故BM=AM-AB=-a/2+b/2+c。(2)OD=(b+c)/2,OE=(OA+OD)/2=a/2+b/4+c/4。(自制参考答案)",
   T2+["基底表示向量","平行六面体","中点向量","解答题"],
   ["空间向量基本定理与基底","空间向量的概念与线性运算","空间向量运算的综合"],S2+" 变式1")],
 "mock-2026-space-vector-concept-math")

# ---- 数学3 同角关系与恒等变换 (必修一第五章) ----
S3 = "夜雨聆风学习网公开预览《专题4.1同角三角函数关系式、诱导公式与三角恒等变换(解析版)》https://www.yeyulingfeng.com/wendang/91446364.html"
T3 = ["必修第一册·第五章 三角函数", "同角三角函数的基本关系"]
paper("2026-trig-same-angle-math.json", "数学专项·同角关系与弦化切（必修一第五章）", "高一",
 "https://www.yeyulingfeng.com/wendang/91446364.html", "公开网页", "全国", 2026, 30, 30, "数学",
 "公开免费源专项(补必修一第五章109/359):公开预览题型1、题型2共6题,逐题独立复算与原答案一致入库;"
 "变式2-1原解析在预览中截断,答案由独立复算核定并明示;预览外题型未收不编造。总分30、时长30分钟为专项推定明示。来源:" + S3,
 [Q(1,"单选",5,"已知(1-2sinαcosα)/(cos²α-sin²α)=1/3,则tanα=（　）",
   ["A. 1/3","B. 1/2","C. 1/3或1","D. 1/2或1"],"B",
   "分子为(cosα-sinα)²,分母为(cosα+sinα)(cosα-sinα),约分并弦化切得(1-tanα)/(1+tanα)=1/3,解得tanα=1/2。选B,与原答案一致。",
   T3+["弦化切","齐次式求值","单选题","考点匹配"],
   ["弦的齐次式求值（弦化切）","同角三角函数的基本关系","三角函数式的化简与证明初步"],S3+" 例1"),
  Q(2,"单选",5,"已知α∈(0,π),且sinα-√3cosα=2,则tanα=（　）",
   ["A. -√3","B. -√3/3","C. √3/3","D. √3"],"B",
   "两边平方并用1=sin²α+cos²α化为齐次式,弦化切得(tan²α-2√3tanα+3)/(tan²α+1)=4,即(√3tanα+1)²=0,故tanα=-√3/3。选B,与原答案一致。",
   T3+["平方化齐次","弦化切","单选题","考点匹配"],
   ["弦的齐次式求值（弦化切）","同角三角函数的基本关系","已知一个三角函数值求其他值"],S3+" 变式1-1"),
  Q(3,"单选",5,"已知tanθ=2,则(cosθ-2sinθ)/(cosθ+sinθ)=（　）",
   ["A. 0","B. -5/3","C. -1","D. 1/3"],"C",
   "分子分母同除以cosθ,得(1-2tanθ)/(1+tanθ)=(1-4)/(1+2)=-1。选C,与原答案一致。",
   T3+["弦切互化","齐次式求值","单选题","考点匹配"],
   ["弦的齐次式求值（弦化切）","同角三角函数的基本关系","三角函数式的化简与证明初步"],S3+" 变式1-2"),
  Q(4,"单选",5,"已知角α的顶点为原点,始边为x轴的非负半轴,若其终边经过点P(-2,√5),则sin2α/(cos²α+1)=（　）",
   ["A. -7√5/2","B. -4√5/13","C. -13√5/4","D. -2√5/7"],"B",
   "tanα=-√5/2。原式用二倍角公式与1=sin²α+cos²α化为2sinαcosα/(2cos²α+sin²α),弦化切得2tanα/(2+tan²α)=(-√5)/(2+5/4)=-4√5/13。选B,与原答案一致。",
   T3+["终边上点求正切","二倍角公式","弦化切","单选题"],
   ["三角函数的定义（单位圆与终边上点）","二倍角公式及其变形","弦的齐次式求值（弦化切）"],S3+" 变式1-3"),
  Q(5,"单选",5,"已知sinα-cosα=1/3,则sinαcosα=（　）",
   ["A. -8/9","B. 2/3","C. 4/9","D. √17/9"],"C",
   "两边平方得1-2sinαcosα=1/9,故sinαcosα=4/9。选C,与原答案一致。",
   T3+["和积转换","平方关系","单选题","考点匹配"],
   ["同角三角函数的基本关系","已知一个三角函数值求其他值","三角函数式的化简与证明初步"],S3+" 例2"),
  Q(6,"单选",5,"已知sinαcosα=-1/6,π/4<α<3π/4,则sinα-cosα的值等于（　）",
   ["A. 2√3/3","B. -2√3/3","C. -√6/3","D. 4/3"],"A",
   "(sinα-cosα)²=1-2sinαcosα=1+1/3=4/3;由π/4<α<3π/4知sinα>cosα,故sinα-cosα=2√3/3。选A(原解析预览截断,独立复算核定)。",
   T3+["和积转换","符号判断","单选题","考点匹配"],
   ["同角三角函数的基本关系","三角函数值的符号规律","已知一个三角函数值求其他值"],S3+" 变式2-1")],
 "mock-2026-trig-same-angle-math")

# ---- 物理1 闭合电路 (第十二章) ----
S4 = "DOC985公开预览《第20讲电路闭合电路欧姆定律(解析版)》https://www.doc985.com/doc/286378.html 与《闭合电路欧姆定律及应用》https://www.doc985.com/doc/226452.html"
T4 = ["第十二章 电路及其应用", "闭合电路欧姆定律"]
paper("2026-closed-circuit-dynamic-physics.json", "物理专项·闭合电路与动态分析（第十二章）", "高二",
 "https://www.doc985.com/doc/286378.html", "公开网页", "全国", 2026, 30, 35, "物理",
 "公开免费源专项(补第十二章46/272):DOC985公开预览4题,逐题独立复算与原答案/原填空对照一致入库,电路图按解析所述拓扑重绘SVG;"
 "高温报警器例题触发器接法在预览文本中无法忠实复原、圆环与含容例题拓扑不明,跳过不编造。总分35、时长30分钟为专项推定明示。来源:" + S4,
 [Q(1,"单选",5,"有一电池,外电路断开时的路端电压为3.0V,外电路接上阻值为8.0Ω的负载电阻后路端电压降为2.4V,则可以确定电池的电动势E和内电阻r为（　）",
   ["A. E=2.4V,r=1.0Ω","B. E=2.4V,r=2.0Ω","C. E=3.0V,r=2.0Ω","D. E=3.0V,r=1.0Ω"],"C",
   "外电路断开时路端电压等于电动势,E=3.0V;接负载时电流I=2.4/8.0=0.30A,由E=U+Ir得r=(3.0-2.4)/0.30=2.0Ω。选C,独立复算核定。",
   T4+["电动势与路端电压","内阻计算","单选题","考点匹配"],
   ["电动势的物理意义与定义式 E=W非/q","路端电压 U=E−Ir 与外电阻的函数关系","闭合电路欧姆定律 I=E/(R+r) 及能量守恒推导"],S4+" 例1"),
  Q(2,"单选",5,"如图所示的电路中,E为电源,其内阻为r,L为小灯泡(其灯丝电阻可视为不变),R1、R2为定值电阻,R3为光敏电阻,其阻值大小随所受照射光强度的增大而减小,V为理想电压表测R1两端电压;R1在干路上,R2与L、R3串联支路并联。若将照射R3的光的强度减弱,则（　）",
   ["A. 电压表的示数变大","B. 小灯泡变暗","C. 通过R2的电流变小","D. 电源内阻消耗的功率变大"],"B",
   "光强减弱使R3增大,外电路总电阻增大,干路电流减小,R1电压减小,电压表示数减小,A错误;路端电压增大,并联部分电压增大,通过R2的电流增大,C错误;干路电流减小而R2电流增大,故L所在支路电流减小,小灯泡变暗,B正确;内阻功率Pr=I²r随干路电流减小而减小,D错误。选B,与原答案一致。",
   T4+["电路动态分析","光敏电阻","串反并同","单选题"],
   ["程序法标准推理链","结论法“串反并同”及其适用条件","灯泡亮度变化判断"],S4+" 例题2",figure=CLOSED),
  Q(3,"填空",10,"闭合电路欧姆定律:闭合电路的电流跟电源的电动势成________,跟内、外电路的电阻之和成________;公式I=________(只适用于纯电阻电路);电势降落表达式E=U外+________;功率表达式EI=UI+________。",
   [],"正比;反比;E/(R+r);Ir;I²r",
   "由能量守恒EI=UI+I²r及U=IR得I=E/(R+r),电流与电动势成正比、与总电阻成反比;E=U外+Ir。与原填空一致。",
   T4+["闭合电路欧姆定律","能量守恒","功率表达式","填空题"],
   ["闭合电路欧姆定律 I=E/(R+r) 及能量守恒推导","电源总功率 P总=EI","内阻消耗功率 Pr=I²r"],S4+" 考点一填空"),
  Q(4,"填空",10,"路端电压与外电阻的关系:当外电阻R增大时,路端电压U________;当外电路断路时,I=0,U=________;当外电路短路时,短路电流I短=________,U=0。",
   [],"增大;E;E/r",
   "U=E-Ir,外电阻增大使电流减小,路端电压增大;断路时U=E;短路时I短=E/r,U=0。与原填空一致。",
   T4+["路端电压","断路与短路","外电阻变化","填空题"],
   ["路端电压 U=E−Ir 与外电阻的函数关系","电源的 U-I 图像","电动势与电压的区别"],S4+" 考点一填空")],
 "mock-2026-closed-circuit-dynamic-physics")

# ---- 物理2 楞次定律 (选必二第二章) ----
S5 = "科数网公开页《楞次定律的总结与例题》https://kb.kmath.cn/kbase/detail.aspx?id=1783 与DOC985公开预览《第23讲电磁感应现象楞次定律(解析版)》https://www.doc985.com/doc/286372.html"
T5 = ["选择性必修第二册·第二章 电磁感应", "楞次定律"]
CK5 = ["楞次定律的内容", "楞次定律的理解——增反减同", "感应电流的方向与判断流程"]
paper("2026-lenz-law-physics.json", "物理专项·楞次定律（选必二第二章）", "高二",
 "https://kb.kmath.cn/kbase/detail.aspx?id=1783", "公开网页", "全国", 2026, 35, 30, "物理",
 "公开免费源专项(补选必二第二章55/221):公开页例题5题,逐题独立复算与原答案一致入库,图按题干拓扑重绘SVG;"
 "双线圈铁芯例题绕向图无法复原跳过;查重剔除重复2题(玻璃棒圆环题与2020全国III卷真题同源、磁体抽出题与2024房山模拟同源),绝不编造。总分30、时长35分钟为专项推定明示。来源:" + S5,
 [Q(1,"多选",6,"(多选)如图所示,水平长直导线PQ固定在离地足够高处,并通有向左的恒定电流,矩形导线框abcd在PQ的下方且与PQ处于同一竖直面内。现将线框abcd从图示实线位置由静止释放,运动过程中cd始终水平。不计空气阻力。在线框从实线位置运动到虚线位置的过程中,下列说法正确的是（　）",
   ["A. 线框做自由落体运动","B. 线框中感应电流的方向为abcda","C. 线框所受安培力的合力方向竖直向下","D. 线框有扩张趋势"],"BD",
   "线框下落时穿过线框的磁通量减小,感应电流的磁场阻碍减小,线框受向上的安培力,不是自由落体,A、C错误;垂直纸面向外的磁通量减小,由楞次定律感应电流方向为abcda,B正确;线框有扩张趋势以阻碍磁通量减小,D正确。选BD,与原答案一致。",
   T5+["来拒去留","增缩减扩","安培力方向","多选题"],
   CK5+["楞次定律的理解——来拒去留与增缩减扩"],S5+" 例1",figure=LENZ1),
  Q(2,"多选",6,"(多选)两圆环A、B置于同一水平面上,其中A为均匀带电绝缘环,B为导体环。当A顺时针绕中心转动的角速度发生变化时,B中产生逆时针方向的感应电流,则（　）",
   ["A. A可能带正电且转速减小","B. A可能带正电且转速增大","C. A可能带负电且转速减小","D. A可能带负电且转速增大"],"BC",
   "A带正电顺时针转动等效顺时针电流,环内磁场垂直纸面向里,转速增大时穿过B的磁通量增加,B中感应电流逆时针,B正确、A错误;A带负电时等效逆时针电流,环内磁场向外,转速减小时磁通量减少,B中感应电流逆时针,C正确、D错误。选BC,与原答案一致(转动与电流方向据原解析明示)。",
   T5+["带电圆环等效电流","增反减同","转速变化","多选题"],
   CK5+["磁通量变化的三种方式"],S5+" 例3"),
  Q(3,"单选",6,"如图所示,MN、GH为光滑的水平平行金属导轨,ab、cd为跨在导轨上的两根金属杆,垂直纸面向外的匀强磁场垂直穿过MN、GH所在的平面,则（　）",
   ["A. 若固定ab,使cd向右滑动,则abdc回路有电流,电流方向为a→b→d→c→a",
    "B. 若ab、cd以相同的速度一起向右滑动,则abdc回路有电流,电流方向为a→c→d→b→a",
    "C. 若ab向左、cd向右滑动,则abdc回路中有逆时针方向的电流",
    "D. 若ab、cd都向右运动,且两杆速度vcd>vab,则abdc回路有电流,电流方向为a→c→d→b→a"],"D",
   "A中回路面积增大、向外磁通量增加,感应电流为顺时针即a→c→d→b→a,A错误;B中面积不变无感应电流,B错误;C中面积增大,感应电流为顺时针,C错误;D中面积增大,感应电流方向为a→c→d→b→a,D正确。选D,与原答案一致(C选项据原解析复原并明示)。",
   T5+["双杆导轨","面积变化","感应电流方向","单选题"],
   CK5+["右手定则"],S5+" 例4",figure=LENZ4),
  Q(4,"单选",6,"如图所示,圆环形导体线圈a平放在水平桌面上,在a的正上方固定一竖直螺线管b,二者轴线重合,螺线管与电源和滑动变阻器连接成如图所示的电路。若将滑动变阻器的滑片P向下滑动使连入电路的电阻减小,下列表述正确的是（　）",
   ["A. 线圈a中将产生俯视顺时针方向的感应电流","B. 穿过线圈a的磁通量减少","C. 线圈a有扩张的趋势","D. 线圈a对水平桌面的压力FN将增大"],"D",
   "滑片P向下滑动使电阻减小,通过b的电流增大,穿过a的向下磁通量增加,B错误;由楞次定律a中感应电流俯视为逆时针,A错误;a有收缩或远离b的趋势,C错误;a受向下的安培力分量,对桌面压力增大,D正确。选D,与原答案一致。",
   T5+["增反减同","收缩趋势","压力变化","单选题"],
   CK5+["楞次定律的理解——来拒去留与增缩减扩"],S5+" 例5",figure=LENZ5),
  Q(5,"多选",6,"(多选)(2024·丰台区二模)探究影响感应电流方向的因素实验中,灵敏电流计和线圈组成闭合回路,通过插入、拔出条形磁铁使线圈中产生感应电流。记录实验过程中的相关信息,分析得出楞次定律。下列说法正确的是（　）",
   ["A. 实验时必须保持磁铁运动的速率不变","B. 该实验需要知道线圈的绕向",
    "C. 该实验需要记录磁铁的运动方向","D. 该实验需要判断电流计指针偏转方向与通入电流方向的关系"],"BCD",
   "实验无需保持磁铁速率不变,A错误;需记录线圈绕向、磁铁运动方向,并确认电流计偏转与电流方向关系,才能得出感应电流磁场与原磁场变化的关系,B、C、D正确。选BCD,与原答案一致。",
   T5+["探究感应电流方向","实验记录","线圈绕向","多选题"],
   CK5+["感应电流产生的条件"],S5+" DOC985例题2")],
 "mock-2026-lenz-law-physics")

# ---- 物理3 机械波 (选必一第三章) ----
S6 = "DOC985公开预览《第28讲机械波(解析版)》https://www.doc985.com/doc/286362.html 与21世纪教育网公开预览《描述机械波的物理量导学案》https://mip.21cnjy.com/P/26985888.html"
T6 = ["选择性必修第一册·第三章 机械波", "波的形成与传播"]
paper("2026-mechanical-wave-physics.json", "物理专项·机械波（选必一第三章）", "高二",
 "https://www.doc985.com/doc/286362.html", "公开网页", "全国", 2026, 35, 30, "物理",
 "公开免费源专项(补选必一第三章81/246):公开预览5题,逐题独立复算与原答案一致入库,波形图按题干与解析数据重绘SVG;"
 "长绳波源例题波形数据在预览文本中无法忠实复原,跳过不编造。总分30、时长35分钟为专项推定明示。来源:" + S6,
 [Q(1,"单选",6,"(2024·丰台区二模)绳上质点P在外力作用下从平衡位置开始沿竖直方向做简谐运动,带动绳上各点依次上下振动。振动传到质点Q时绳子上的波形如图所示。已知波的传播速度为v,P、Q平衡位置间的距离为L,下列说法正确的是（　）",
   ["A. 质点M此时向下振动","B. 质点P的振动周期为3L/(2v)","C. 质点P开始振动的方向是向下的","D. 开始振动后,P、N两质点的振动步调总是一致"],"D",
   "波向左传播,由同侧法质点M此时向上振动,Q开始振动方向向上,故P起振方向也向上,A、C错误;由波形图波长为2L/3,周期T=2L/(3v),B错误;P、N相距一个波长,振动步调总是一致,D正确。选D,与原答案一致。",
   T6+["波形图","起振方向","振动步调","单选题"],
   ["传播方向与振动方向的判断：上下坡法","各质点起振方向的判断","波长、频率与波速"],S6+" 例题1",figure=WAVE1),
  Q(2,"单选",6,"(2024·重庆模拟)在长江某流域载有航标灯相距为60m的甲、乙两船静止在平静的江面上,当一艘大货船驶过时产生一列周期为4s的水波在江面上经过甲传向乙。如图,某时刻甲位于波峰时,乙恰位于波谷,且峰、谷间的高度差为0.5m,则（　）",
   ["A. 该简谐水波的波长为20m","B. 该简谐水波的波速为5m/s","C. 该简谐水波从甲传到乙的时间为12s","D. 8s内甲运动的路程为2m"],"D",
   "由图甲、乙距离为2.5个波长,即2.5λ=60m,λ=24m,波速v=λ/T=6m/s,A、B错误;传播时间t=60/6=10s,C错误;振幅A=0.25m,8s为两个周期,路程为8A=2m,D正确。选D,与原答案一致。",
   T6+["波长计算","波速公式","质点路程","单选题"],
   ["波长、频率与波速","由波形图读取波长、振幅与位移","质点振动的路程与位移计算"],S6+" 例题2",figure=WAVE2),
  Q(3,"填空",6,"波的周期(或频率)即质点的________(或频率);在波动中各个质点的振动周期(或频率)是________的,都等于波源的振动周期(或频率);周期T和频率f互为倒数,即f=________;在一个周期的时间内,振动形式在介质中传播的距离等于一个________;机械波在介质中的传播速度由________决定。",
   [],"振动周期;相同;1/T;波长;介质本身的性质",
   "各质点振动周期都等于波源周期,f=1/T;一个周期内振动形式传播一个波长;波速由介质本身的性质决定。与原填空一致。",
   T6+["周期与频率","波源决定频率","介质决定波速","填空题"],
   ["波长、频率与波速","波速公式的决定关系","波的形成与传播机理"],S6+" 任务2填空"),
  Q(4,"多选",6,"(多选)一列向右传播的机械波的图像如图所示,质点A、C、E、G、I在该时刻的位移都是零,B、F是相邻波峰的两个点,D、H是相邻波谷的两个点,A、I相距两个波长。下列说法正确的是（　）",
   ["A. A、C、E、G、I五点在振动过程中位移总是相同","B. B、F两点在振动过程中位移总相同",
    "C. D、H两点平衡位置之间的距离等于一个波长","D. A、I两点平衡位置之间的距离等于一个波长"],"BC",
   "A、E、I速度向下而C、G速度向上,位移并不总是相同,A错误;B、F为相邻波峰,振动步调相同、位移总相同,B正确;D、H为相邻波谷,间距为一个波长,C正确;A、I间距为两个波长,D错误。选BC,与原答案一致(选项据原解析复原并明示)。",
   T6+["波长定义","振动步调","波形图","多选题"],
   ["由波形图读取波长、振幅与位移","波形图的物理意义","传播方向与振动方向的判断：上下坡法"],S6+" 应用",figure=WAVE3),
  Q(5,"填空",6,"波长的定义:在波的传播方向上,振动相位总是________的两个相邻质点间的距离。在横波中,两个相邻________或两个相邻________之间的距离等于波长;波速与波长、频率的关系为v=________。",
   [],"相同;波峰;波谷;λf",
   "波长是相位总是相同的两个相邻质点间的距离;横波中相邻波峰或相邻波谷间距为波长;v=λf。与原填空一致。",
   T6+["波长定义","波速公式","相位","填空题"],
   ["波长、频率与波速","波的形成与传播机理","横波与纵波"],S6+" 任务1填空")],
 "mock-2026-mechanical-wave-physics")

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
        idx["batch"] = ("v9.75 Lane C（2026-12-12，分支v975-mock-mathphys，基线2fddccb）数学补缺3套/19题+物理补缺3套/14题："
          "一元线性回归7题（选必三第三章）、空间向量概念6题（选必一第一章）、同角关系弦化切6题（必修一第五章）、"
          "闭合电路动态4题（第十二章）、楞次定律5题（选必二第二章）、机械波5题（选必一第三章）；"
          "公式/选项缺失、图拓扑不明题跳过明示，无原答案者自制参考答案明示，绝不编造；"
          "checkpointTags逐个核2503二级考点原文，数学禁词0，figure gate通过。三镜像已同步。 | ") + idx.get("batch", "")
        idx["gaps"] = ["v9.75 Lane C数理：数学选必三第三章回归+7、选必一第一章空间向量+6、必修一第五章三角+6；"
          "物理第十二章闭合电路+4、选必二第二章楞次+5、选必一第三章机械波+5；跳过明示："
          "空间向量第5题选项根式缺失与变式2分数缺失、闭合电路报警器/圆环/含容拓扑不明、"
          "楞次双线圈绕向图无法复原、机械波长绳波源波形数据不明，均不编造。"] + idx.get("gaps", [])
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
