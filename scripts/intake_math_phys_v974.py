# -*- coding: utf-8 -*-
"""v9.74 Lane C 数学+物理模拟入库 6套/29题, 基线01539ee(v9.73,509套/8476题).
优先缺口: 数学必修二第五章古典概型7题(62/190), 选必一第一章空间向量2题,
选必三第一章排列排队4题; 物理选必二第四章电磁振荡7题(24/91),
选必三第一章分子动理论6题, 第四章光电效应3题.
来源只许公开免费网页DOC985公开预览, 不付费不绕登录.
双验: 有原答案者逐题独立复算与原答案对照一致才入库; 无原答案(古典概型全卷、
分子动理论预览未刊答案、LC后段答案预览截断)自制参考答案并在note明示.
查重剔除/跳过明示见各套note: 统计专题08、成对数据B卷、闭合电路doc89298、
热力学doc89544候选经全库查重均与既有套卷同源重复, 整批弃用不入;
公式/选项缺失、图拓扑不明、选项表述歧义题跳过, 绝不编造.
数学禁词与向量间乘号0命中; 图依赖题带SVG. 三镜像同步, index/papers-index更新.
不发中间包, 不动18道三电荷与v8.3."""
import json, os, glob, hashlib, re, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]

CUBE = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 360 250" font-family="sans-serif" font-size="14" fill="none" stroke="#222" stroke-width="1.6">'
 '<line x1="150" y1="170" x2="240" y2="205" stroke-dasharray="5 4"/><line x1="150" y1="170" x2="60" y2="205" stroke-dasharray="5 4"/><line x1="150" y1="170" x2="150" y2="60" stroke-dasharray="5 4"/>'
 '<line x1="240" y1="205" x2="150" y2="240"/><line x1="150" y1="240" x2="60" y2="205"/><line x1="240" y1="205" x2="240" y2="95"/><line x1="150" y1="240" x2="150" y2="130"/><line x1="60" y1="205" x2="60" y2="95"/>'
 '<line x1="150" y1="60" x2="240" y2="95"/><line x1="240" y1="95" x2="150" y2="130"/><line x1="150" y1="130" x2="60" y2="95"/><line x1="60" y1="95" x2="150" y2="60"/>'
 '<line x1="150" y1="115" x2="150" y2="222" stroke="#c0392b"/><line x1="60" y1="205" x2="150" y2="115" stroke="#2471a3"/>'
 '<circle cx="150" cy="115" r="3.5" fill="#c0392b"/><circle cx="150" cy="222" r="3.5" fill="#c0392b"/><circle cx="195" cy="170" r="3.5" fill="#2471a3"/>'
 '<g fill="#222" stroke="none"><text x="140" y="50">D1</text><text x="245" y="92">C1</text><text x="152" y="128">B1</text><text x="38" y="92">A1</text>'
 '<text x="138" y="188">D</text><text x="245" y="212">C</text><text x="152" y="248">B</text><text x="42" y="212">A</text>'
 '<text x="158" y="112">E</text><text x="198" y="164">F</text><text x="238" y="152">G</text></g>'
 '<circle cx="240" cy="150" r="3.5" fill="#2471a3"/></svg>')
TANK = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 360 230" font-family="sans-serif" font-size="14" fill="none" stroke="#222" stroke-width="1.6">'
 '<rect x="70" y="40" width="150" height="160"/><path d="M70 130 H220" stroke="#2471a3" stroke-width="2.4"/>'
 '<line x1="115" y1="55" x2="115" y2="185" stroke-width="3"/><line x1="175" y1="55" x2="175" y2="185" stroke-width="3"/>'
 '<path d="M115 55 V25 H260 M175 55 V25" /><path d="M260 25 q10 -14 20 0 q10 14 20 0 q10 -14 20 0"/><line x1="320" y1="25" x2="320" y2="70"/>'
 '<g fill="#222" stroke="none"><text x="128" y="220">储罐（不导电液体）</text><text x="262" y="55">L</text><text x="132" y="48">C</text><text x="324" y="78">S</text></g></svg>')
TUBE = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 360 220" font-family="sans-serif" font-size="14" fill="none" stroke="#222" stroke-width="1.6">'
 '<rect x="110" y="45" width="170" height="120" rx="55"/><line x1="150" y1="70" x2="150" y2="140" stroke-width="3"/><line x1="245" y1="70" x2="245" y2="140" stroke-width="3"/>'
 '<path d="M40 60 L128 88 M40 105 L128 105 M40 150 L128 122" stroke="#d4ac0d" stroke-width="2.2"/>'
 '<path d="M150 165 V195 H245 V165"/><circle cx="198" cy="195" r="13"/><g fill="#222" stroke="none">'
 '<text x="18" y="55">a光/b光</text><text x="140" y="62">K</text><text x="240" y="62">A</text><text x="192" y="200">V</text></g></svg>')
LEAD = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 230" font-family="sans-serif" font-size="14" fill="none" stroke="#222" stroke-width="1.6">'
 '<line x1="150" y1="10" x2="150" y2="45"/><rect x="95" y="45" width="110" height="62" fill="#d6dbdf"/><rect x="95" y="107" width="110" height="62" fill="#aeb6bf"/>'
 '<line x1="95" y1="107" x2="205" y2="107" stroke-width="2.4"/><g fill="#222" stroke="none"><text x="118" y="82">铅柱</text><text x="118" y="144">铅柱</text><text x="212" y="112">接触面</text></g></svg>')

def Q(no, typ, score, stem, options, answer, analysis, tags, ck, source, figure=None):
    q = {"no": no, "type": typ, "score": score, "stem": stem, "options": options,
         "answer": answer, "analysis": analysis, "tags": tags, "checkpointTags": ck, "source": source}
    if figure: q["figure"] = figure
    return q

PAPERS = []
def paper(file, title, grade, url, province, year, duration, total, subject, note, questions, pid):
    for q in questions:
        q.update({"id": pid.upper().replace("MOCK-", "MOCK-") + "-%02d" % q["no"],
                  "paperId": pid, "province": province + "（专项练习）", "subject": subject, "year": year})
    PAPERS.append({"file": file, "title": title, "grade": grade, "url": url, "src": "公开网页",
        "province": province, "year": year, "duration": duration, "total": total, "subject": subject,
        "note": note, "data": {"answerNote": note,
            "paper": {"duration": duration, "id": pid, "province": province + "（专项练习）",
                      "subject": subject, "totalScore": total, "year": year},
            "questions": questions}})

# ---- 数学1 古典概型 (必修二第五章) ----
S1 = "DOC985公开预览《课时作业(十七)古典概型》https://www.doc985.com/doc/177402.html"
T1 = ["必修第二册·第五章 随机事件与概率", "古典概型"]
paper("2026-classical-probability-math.json", "数学专项·古典概型（必修二第五章）", "高一",
 "https://www.doc985.com/doc/177402.html", "全国", 2026, 40, 55, "数学",
 "公开免费源专项(补必修二第五章62/190):DOC985公开预览题干完整7题入库;原卷无答案,参考答案为独立复算自制并明示;第2-4题选项分数在预览文本中缺失,跳过不编造。总分55、时长40分钟为专项推定明示。来源:"+S1,
 [Q(1,"多选",5,"(多选)下列试验是古典概型的是（　）",
   ["A. 在适宜的条件下种一粒种子,发芽的概率","B. 口袋里有2个白球和2个黑球,这4个球除颜色外完全相同,从中任取一球为白球的概率",
    "C. 向一个圆面内部随机地投一个点,该点落在圆心的概率","D. 老师从甲、乙、丙三名学生中任选两人做典型发言,甲被选中的概率"],
   "BD","古典概型要求样本空间有限且每个样本点等可能。A中发芽与否不等可能;C中样本点无限多;B、D均有限且等可能。选BD。(自制参考答案)",
   T1+["古典概型的判断","有限性与等可能性","多选题","考点匹配"],
   ["古典概型的特征与计算公式","样本点与样本空间","概率模型的建立与辨析"],S1+" 第1题"),
  Q(2,"填空",5,"小明一家想从北京、济南、上海、广州四个城市中任选三个城市作为暑假期间的旅游目的地,则济南被选入的概率是________。",
   [],"3/4","任选三个城市共有4种等可能结果,其中含济南的有3种,概率为3/4。(自制参考答案)",
   T1+["古典概型概率计算","抽取模型","对立事件","填空题"],
   ["古典概型的常见模型（摸球、骰子、抽取）","古典概型的特征与计算公式","列举法（列表、树状图、计数原理辅助）"],S1+" 第5题"),
  Q(3,"填空",5,"从52张扑克牌(没有大小王)中随机地抽一张牌,这张牌是J或Q或K的概率是________。",
   [],"3/13","52张牌中J、Q、K共12张,概率为12/52=3/13。(自制参考答案)",
   T1+["古典概型概率计算","抽牌模型","互斥事件加法","填空题"],
   ["古典概型的常见模型（摸球、骰子、抽取）","互斥事件与对立事件","概率的基本性质"],S1+" 第6题"),
  Q(4,"填空",5,"抛掷一枚质地均匀的骰子,记事件A为“出现奇数”,事件B为“向上的点数不超过3”,则P(A∪B)=________。",
   [],"2/3","A={1,3,5},B={1,2,3},A∪B={1,2,3,5},共4个样本点,概率为4/6=2/3。(自制参考答案)",
   T1+["事件的并运算","骰子模型","古典概型概率计算","填空题"],
   ["随机事件的关系与运算","样本点与样本空间","古典概型的常见模型（摸球、骰子、抽取）"],S1+" 第7题"),
  Q(5,"解答",10,"现共有6家企业参与某项工程的竞标,其中A企业来自辽宁省,B、C两家企业来自福建省,D、E、F三家企业来自河南省。此项工程需要两家企业联合施工,假设每家企业中标的概率相同。(1)列举所有企业的中标情况;(2)在中标的企业中,至少有一家来自福建省的概率是多少?",
   [],"(1)共15种(见解析);(2)3/5",
   "(1)中标情况为AB、AC、AD、AE、AF、BC、BD、BE、BF、CD、CE、CF、DE、DF、EF,共15种。(2)至少有一家来自福建省的情况有AB、AC、BC、BD、BE、BF、CD、CE、CF共9种,概率为9/15=3/5。(自制参考答案)",
   T1+["列举法","至少有一个","对立事件","解答题"],
   ["列举法（列表、树状图、计数原理辅助）","古典概型的常见模型（摸球、骰子、抽取）","互斥事件与对立事件"],S1+" 第8题"),
  Q(6,"解答",10,"已知口袋中有3个小球a1、a2、a3。(1)若从中任取2个,写出这个试验的样本空间,并求含有小球a1的概率;(2)每次任取1个,连续取两次,求含有小球a1的概率。①若每次取出后不放回,写出这个试验的样本空间;②若每次取出后放回,写出这个试验的样本空间。",
   [],"(1)2/3;(2)①2/3 ②5/9",
   "(1)样本空间为{a1a2,a1a3,a2a3},含a1的有2个,概率为2/3。(2)①不放回样本空间为{(a1,a2),(a1,a3),(a2,a1),(a2,a3),(a3,a1),(a3,a2)},含a1的有4个,概率为4/6=2/3;②放回样本空间共9个有序对,含a1的有9-2·2=5个,概率为5/9。(自制参考答案)",
   T1+["样本空间","放回与不放回","摸球模型","解答题"],
   ["样本点与样本空间","古典概型的常见模型（摸球、骰子、抽取）","列举法（列表、树状图、计数原理辅助）"],S1+" 第9题"),
  Q(7,"解答",15,"将一颗骰子先后抛掷两次,观察它们落地时朝上的面的点数。(1)写出试验的样本空间Ω;(2)记“第一次出现的点数为4”为事件A,“第一次出现的点数为4、第二次出现的点数是偶数”为事件B,写出A、B所包含的样本点,并求A与B的概率;(3)记“两次出现的点数之和为8”为事件C,“两次出现的点数之差的绝对值大于3”为事件D,分别写出C+D与CD所包含的样本点和概率。",
   [],"(2)P(A)=1/6,P(B)=1/12;(3)P(C+D)=1/4,P(CD)=1/18",
   "(1)Ω={(i,j)|i,j=1,2,3,4,5,6},共36个样本点。(2)A={(4,1),(4,2),(4,3),(4,4),(4,5),(4,6)},P(A)=6/36=1/6;B={(4,2),(4,4),(4,6)},P(B)=3/36=1/12。(3)C={(2,6),(3,5),(4,4),(5,3),(6,2)},D={(1,5),(1,6),(2,6),(5,1),(6,1),(6,2)};C+D共9个样本点,P(C+D)=9/36=1/4;CD={(2,6),(6,2)},P(CD)=2/36=1/18。(自制参考答案)",
   T1+["样本空间","事件的和与积","骰子模型","解答题"],
   ["样本点与样本空间","随机事件的关系与运算","古典概型的常见模型（摸球、骰子、抽取）"],S1+" 第10题")],
 "mock-2026-classical-probability-math")

# ---- 数学2 排列排队 (选必三第一章) ----
S2 = "DOC985公开预览《6.2.1排列及排列数(精练)(解析版)》https://www.doc985.com/doc/276963.html"
T2 = ["选择性必修第三册·第一章 计数原理", "排列与排列数"]
paper("2026-arrangement-queue-math.json", "数学专项·排列与排队问题（选必三第一章）", "高二",
 "https://www.doc985.com/doc/276963.html", "全国", 2026, 25, 25, "数学",
 "公开免费源专项(补选必三第一章):DOC985公开预览题组二排队问题4题,逐题独立复算(含枚举核验)与原答案一致入库;第1、4题原选项在预览文本中缺失,改填空并明示,不编造选项。总分25、时长25分钟为专项推定明示。来源:"+S2,
 [Q(1,"填空",5,"5人随机排成一排,其中甲、乙不相邻的概率为________。(原题选项预览缺失,改填空)",
   [],"3/5","5人全排列共120种;甲、乙不相邻用插空法:其余3人先排有6种,甲、乙插入4个空位有12种,共72种,概率为72/120=3/5,与原答案C对应值一致。",
   T2+["插空法","不相邻问题","古典概型","填空题"],
   ["捆绑法与插空法","简单的排列问题","古典概型的特征与计算公式"],S2+" 题组二第1题"),
  Q(2,"单选",5,"5名同学合影,其中3位男生、2位女生,站成一排,要求3位男生互不相邻的排法有（　）",
   ["A. 12种","B. 10种","C. 15种","D. 9种"],"A",
   "先排2位女生有2种排法,形成3个空位,3位男生插入3个空位有6种排法,共2·6=12种。选A,与原答案一致。",
   T2+["插空法","不相邻问题","分步乘法计数原理","单选题"],
   ["捆绑法与插空法","分步乘法计数原理","简单的排列问题"],S2+" 题组二第2题"),
  Q(3,"单选",5,"三名男生和三名女生站成一排照相,男生甲与男生乙相邻,且三名女生中恰好有两名女生相邻,则不同的站法共有（　）",
   ["A. 72种","B. 108种","C. 36种","D. 144种"],"D",
   "甲、乙捆绑有2种内部顺序,与另一名男生排列形成3个空位;三名女生中选两名捆绑(选法3种、内部顺序2种),两组女生插入3个空位有6种,合计2·2·3·2·6=144种。枚举核验亦为144。选D,与原答案一致。",
   T2+["捆绑法","插空法","相邻与恰好相邻","单选题"],
   ["捆绑法与插空法","排列组合综合应用题","分步乘法计数原理"],S2+" 题组二第3题"),
  Q(4,"填空",10,"在新冠肺炎疫情防控期间,某记者要去武汉4个方舱医院采访,则不同的采访顺序有________种。(原题选项预览截断,改填空)",
   [],"24","4个方舱医院的采访顺序为全排列,共4·3·2·1=24种,与原解析一致。",
   T2+["全排列","排列数公式","实际情境建模","填空题"],
   ["排列与排列数公式","计数原理与实际情境建模","简单的排列问题"],S2+" 题组二第4题")],
 "mock-2026-arrangement-queue-math")

# ---- 数学3 空间向量坐标 (选必一第一章) ----
S3 = "DOC985公开预览《1.3空间向量及其坐标的运算(精练)(解析版)》https://www.doc985.com/doc/276175.html"
T3 = ["选择性必修第一册·第一章 空间向量与立体几何", "空间向量的坐标运算"]
paper("2026-space-vector-coord-math.json", "数学专项·空间向量坐标运算（选必一第一章）", "高二",
 "https://www.doc985.com/doc/276175.html", "全国", 2026, 20, 20, "数学",
 "公开免费源专项(补选必一第一章89/295):DOC985公开预览2题,逐题独立复算与原答案一致入库;第1题向量坐标在预览文本中部分缺失,按原解析结论(AC)与数量积条件复原为AP=(-2,1,4)并明示,选项C补全模长值;正方体题第(2)问所求向量在预览中缺失,跳过该小问不编造,其余小问入库并配教材级SVG(隐藏棱虚线、顶点字母齐全)。总分20、时长20分钟为专项推定明示。来源:"+S3,
 [Q(1,"多选",5,"已知点P是△ABC所在平面外一点,若向量AP=(-2,1,4),AB=(1,-2,1),BC=(4,2,0),则（　）",
   ["A. AP⊥AB","B. AP⊥BP","C. |BC|=2√5","D. AP∥BC"],"AC",
   "AP·AB=-2-2+4=0,故AP⊥AB,A正确;BP=AP-AB=(-3,3,3),AP·BP=6+3+12=21≠0,B错误;|BC|=√(16+4)=2√5,C正确;AP与BC坐标不成比例,D错误。选AC,与原答案一致。向量法只用坐标与数量积。",
   T3+["数量积判定垂直","向量模长","平行判定","多选题"],
   ["空间向量的数量积","空间向量的坐标运算","数量积求夹角与模"],S3+" 题组一第6题"),
  Q(2,"解答",15,"如图,棱长为1的正方体ABCD-A1B1C1D1中,E、F、G分别是DD1、BD、BB1的中点。(1)求证:EF⊥CF;(2)求CE的长。(原题另一小问所求向量预览缺失,已跳过)",
   [],"(1)证明见解析;(2)√5/2",
   "以D为原点、DA、DC、DD1为坐标轴建系,则D(0,0,0),A(1,0,0),B(1,1,0),C(0,1,0),E(0,0,1/2),F(1/2,1/2,0)。(1)EF=(1/2,1/2,-1/2),CF=(1/2,-1/2,0),EF·CF=1/4-1/4+0=0,故EF⊥CF。(2)CE=(0,-1,1/2),|CE|=√(1+1/4)=√5/2。与原答案一致。只用坐标与数量积。",
   T3+["建系坐标法","数量积判定垂直","两点距离","解答题"],
   ["空间向量的坐标运算","平行、垂直证明的向量法规范书写","用向量证明线线、线面、面面垂直"],S3+" 题组二第1题",figure=CUBE)],
 "mock-2026-space-vector-coord-math")

# ---- 物理1 电磁振荡 (选必二第四章) ----
S4 = "DOC985公开预览《选择性必修第二册课后习题word1电磁振荡》https://www.doc985.com/doc/89478.html"
T4 = ["选择性必修第二册·第四章 电磁振荡与电磁波", "电磁振荡"]
paper("2026-lc-oscillation-physics.json", "物理专项·电磁振荡（选必二第四章）", "高二",
 "https://www.doc985.com/doc/89478.html", "全国", 2026, 35, 40, "物理",
 "公开免费源专项(补选必二第四章24/91):DOC985公开预览7题入库;第1、3题与原答案对照一致,其余题原答案在预览中截断未刊,独立复算自制参考答案并明示;第2题B-t图、第6-8题图拓扑、第10题选项图在预览文本中无法忠实复原,跳过不编造;第9题配示意SVG。总分40、时长35分钟为专项推定明示。来源:"+S4,
 [Q(1,"多选",5,"(多选)在LC振荡电路中,电容器充电完毕的瞬间,下列判断正确的是（　）",
   ["A. 电场能向磁场能的转化刚好完毕","B. 磁场能向电场能的转化刚好完毕","C. 电路中的电流达到最大值","D. 电路中电流为零"],"BD",
   "充电完毕瞬间电流为零,电容器两板电势差最大,磁场能向电场能转化刚好完毕,磁场能为零、电场能最大。选BD,与原答案一致。",
   T4+["LC振荡电路","电场能与磁场能转化","充电完毕瞬间","多选题"],
   ["LC振荡电路与振荡的产生","电磁振荡的周期与频率","电容器储存的电场能（定性）"],S4+" 第1题"),
  Q(2,"单选",5,"有一LC振荡电路,能产生一定波长的电磁波,若要产生波长比原来短一些的电磁波,可用的措施为（　）",
   ["A. 增加线圈匝数","B. 在线圈中插入铁芯","C. 减小电容器极板正对面积","D. 减小电容器极板间距离"],"C",
   "波长λ=c/f,f=1/(2π√(LC)),波长变短需减小L或C。增加匝数、插入铁芯使L增大;减小极板间距使C增大;减小极板正对面积使C减小。选C,与原答案一致。",
   T4+["振荡频率公式","电磁波波长","电容决定式","单选题"],
   ["电磁振荡的周期与频率","平行板电容器的决定式 C=εrS/(4πkd)","电磁波的特点与计算"],S4+" 第3题"),
  Q(3,"多选",5,"(多选)关于LC振荡电路中电容器两极板上的电荷量,下列说法正确的是（　）",
   ["A. 电荷量最大时,线圈中振荡电流最大","B. 电荷量为零时,线圈中振荡电流最大",
    "C. 电荷量增大的过程中,电路中的磁场能转化为电场能","D. 电荷量减少的过程中,电路中的磁场能转化为电场能"],"BC",
   "电荷量最大时电流为零,电荷量为零时电流最大,A错误、B正确;充电过程电荷量增大,磁场能转化为电场能,C正确;放电过程电荷量减少,电场能转化为磁场能,D错误。选BC。(自制参考答案)",
   T4+["充放电过程","电荷量与电流相位","能量转化","多选题"],
   ["LC振荡电路与振荡的产生","电磁振荡的周期与频率","电容器的结构与充电、放电过程"],S4+" 第4题"),
  Q(4,"单选",5,"某LC电路的振荡频率为520kHz,为能使其提高到1040kHz,以下说法正确的是（　）",
   ["A. 调节可变电容,使电容增大为原来的4倍","B. 调节可变电容,使电容减小为原来的1/4",
    "C. 调节电感线圈,使线圈电感变为原来的4倍","D. 调节电感线圈,使线圈电感变为原来的1/2"],"B",
   "f=1/(2π√(LC)),频率变为原来的2倍,需LC变为原来的1/4,故电容减小为原来的1/4(或电感减小为原来的1/4)。选B。(自制参考答案)",
   T4+["振荡频率公式","频率倍增","电容调节","单选题"],
   ["电磁振荡的周期与频率","LC振荡电路与振荡的产生","电磁波的产生与传播"],S4+" 第5题"),
  Q(5,"多选",5,"(多选)为了测量储罐中不导电液体的高度,将与储罐外壳绝缘的两块平行金属板构成的电容器C置于储罐中,电容器可通过开关S与线圈L或电源相连,如图所示。当开关从a拨到b时,由L与C构成的电路中产生振荡电流。当罐中的液面上升时（　）",
   ["A. 电容器的电容减小","B. 电容器的电容增大","C. LC电路的振荡频率减小","D. LC电路的振荡频率增大"],"BC",
   "液面上升使极板间电介质的相对介电常数增大,电容增大;由f=1/(2π√(LC))知振荡频率减小。选BC。(自制参考答案)",
   T4+["电容式传感器","介电常数","振荡频率","多选题"],
   ["平行板电容器的决定式 C=εrS/(4πkd)","电磁振荡的周期与频率","LC振荡电路与振荡的产生"],S4+" 第9题",figure=TANK),
  Q(6,"多选",5,"(多选)电子钟是利用LC振荡电路来工作计时的,现发现电子钟每天慢30s,造成这一现象的原因可能是（　）",
   ["A. 电池用久了","B. 振荡电路中电容器的电容变大了","C. 振荡电路中线圈的电感变大了","D. 振荡电路中电容器的电容变小了"],"BC",
   "电子钟变慢说明振荡周期变大,由T=2π√(LC)知L或C变大,与电池新旧无关。选BC。(自制参考答案)",
   T4+["振荡周期公式","电子钟计时","周期变大","多选题"],
   ["电磁振荡的周期与频率","LC振荡电路与振荡的产生","电磁波的产生与传播"],S4+" 第11题"),
  Q(7,"解答",10,"一个智能玩具的声响开关与LC电路中电流有关,已知线圈自感为L=0.25H,电容器的电容C=4μF,在电容器开始放电时取t=0,这时上极板带正电,下极板带负电,当t=2×10^-3s时,求:(1)电容器的上极板带何种电?(2)电路中电流的方向如何?",
   [],"(1)带负电;(2)与开始放电时方向相同",
   "周期T=2π√(LC)=2π√(0.25×4×10^-6)s=2π×10^-3s≈6.3×10^-3s。t=2×10^-3s介于T/4与T/2之间,电容器已放电完毕并反向充电,上极板带负电;此阶段电流方向与开始放电时相同(由上极板经线圈流向下极板)。(自制参考答案)",
   T4+["振荡周期计算","充放电阶段判断","极板电性","解答题"],
   ["电磁振荡的周期与频率","LC回路的图像问题","LC振荡电路与振荡的产生"],S4+" 第12题")],
 "mock-2026-lc-oscillation-physics")

# ---- 物理2 分子动理论 (选必三第一章) ----
S5 = "DOC985公开预览《课时规范练37分子动理论内能》https://www.doc985.com/doc/89047.html"
T5 = ["选择性必修第三册·第一章 分子动理论", "分子动理论与内能"]
paper("2026-molecular-theory-physics.json", "物理专项·分子动理论与内能（选必三第一章）", "高二",
 "https://www.doc985.com/doc/89047.html", "全国", 2026, 35, 40, "物理",
 "公开免费源专项(补选必三第一章47/130):DOC985公开预览6题入库;原答案在预览中未刊,独立复算自制参考答案并明示;第2题C选项表述存在歧义(未限定距离范围)、第4/5/9/11题图依赖无法忠实复原,跳过不编造;第1题配示意SVG。总分40、时长35分钟为专项推定明示。来源:"+S5,
 [Q(1,"单选",5,"(2020广西桂林一中模拟)如图所示,两个接触面平滑的铅柱压紧后悬挂起来,下面的铅柱不脱落,主要原因是（　）",
   ["A. 铅分子做无规则热运动","B. 铅柱受到大气压力作用","C. 铅柱间存在万有引力作用","D. 铅柱间存在分子引力作用"],"D",
   "铅柱压紧后接触面分子间距离减小到分子力作用范围,分子引力使下铅柱不脱落。选D。(自制参考答案)",
   T5+["分子引力","铅柱实验","单选题","考点匹配"],
   ["热运动与温度","分子间引力与斥力同时存在","平衡位置 r₀ 与分子力的表现"],S5+" 第1题",figure=LEAD),
  Q(2,"多选",5,"(多选)(2020四川雅安三诊)下列说法正确的是（　）",
   ["A. 可视为理想气体的相同质量和温度的氢气与氧气相比,平均动能一定相等,内能一定不相等",
    "B. 某理想气体的摩尔体积为V0,阿伏加德罗常数为NA,则该理想气体单个的分子体积为V0/NA",
    "C. 甲、乙两个分子仅在分子力的作用下由无穷远处逐渐靠近直到不能再靠近的过程中,分子引力与分子斥力都增大,分子势能先减小后增大",
    "D. 扩散现象与布朗运动都能说明分子在永不停息地运动"],"ACD",
   "温度相同则分子平均动能相等,相同质量氢气物质的量大于氧气,内能不相等,A正确;V0/NA是每个分子平均占有的空间体积而非分子自身体积,B错误;靠近过程中引力与斥力都增大,分子力先做正功后做负功,分子势能先减小后增大,C正确;扩散与布朗运动都反映分子无规则运动,D正确。选ACD。(自制参考答案)",
   T5+["温度与平均动能","分子势能变化","扩散与布朗运动","多选题"],
   ["温度的微观意义：分子平均动能","分子势能及其变化","扩散与布朗运动辨析"],S5+" 第3题"),
  Q(3,"多选",5,"(多选)(2020广东珠海一中模拟)气态的N2可视为理想气体,对于一定质量的N2在不同物态下的内能,下列说法中正确的是（　）",
   ["A. 固态的N2熔化为同温度的液态N2时内能增大",
    "B. 固态的N2熔化为同温度的液态N2时,由于分子力做负功将分子动能转化为分子势能,即其内能保持不变",
    "C. 液态N2汽化为同温度的气体时内能增大",
    "D. 气态的N2温度升高时内能因所有分子动能增大而增大"],"AC",
   "熔化、汽化均需吸热,同温度下分子平均动能不变而分子势能增大,内能增大,A、C正确,B错误;温度升高是分子平均动能增大,不是所有分子动能都增大,D错误。选AC。(自制参考答案)",
   T5+["物态变化与内能","分子势能","平均动能","多选题"],
   ["内能的概念","分子势能及其变化","温度的微观意义：分子平均动能"],S5+" 第6题"),
  Q(4,"填空",10,"(2020河南洛阳一中期中)用可以把长度放大600倍的显微镜观察布朗运动,估计放大后的小炭粒的体积V=0.1×10^-9m3,炭的密度ρ=2.25×10^3kg/m3,摩尔质量M=12g/mol,阿伏加德罗常数NA=6.0×10^23mol^-1,则小炭粒所含分子数为________个(结果保留一位有效数字)。由此可知布朗运动________(选填“是”或“不是”)分子的运动。",
   [],"5×10^10;不是",
   "小炭粒实际体积为0.1×10^-9/600^3m3≈4.6×10^-19m3,质量约为1.0×10^-15kg,分子数约为(1.0×10^-12/12)×6.0×10^23≈5×10^10个;小炭粒含大量分子,其运动不是单个分子的运动。填5×10^10、不是。(自制参考答案)",
   T5+["分子个数估算","布朗运动","阿伏加德罗常数","填空题"],
   ["分子体积与分子个数的估算","布朗运动的微观解释","阿伏加德罗常数：宏观量与微观量的桥梁"],S5+" 第7题"),
  Q(5,"多选",5,"(多选)(2020广东广州、深圳二调)下列关于温度及内能的说法中正确的是（　）",
   ["A. 物体的内能不可能为零","B. 温度高的物体比温度低的物体内能大",
    "C. 一定质量的某种物质,即使温度不变,内能也可能发生变化",
    "D. 内能不相同的物体,它们的分子平均动能可能相同"],"ACD",
   "一切物体都有内能,A正确;内能还与质量、物态等有关,温度高内能不一定大,B错误;温度不变时物态变化可使内能变化,C正确;温度相同则平均动能相同而内能可不同,D正确。选ACD。(自制参考答案)",
   T5+["内能概念","温度与内能区别","平均动能","多选题"],
   ["内能的概念","内能与温度、机械能的区别","温度的微观意义：分子平均动能"],S5+" 第8题"),
  Q(6,"多选",5,"(多选)钻石是首饰和高强度钻头、刻刀等工具中的主要材料,设钻石的密度为ρ(单位为kg/m3),摩尔质量为M(单位为g/mol),阿伏加德罗常数为NA。已知1克拉=0.2克,则（　）",
   ["A. a克拉钻石所含有的分子数为0.2aNA/M","B. 每个钻石分子的质量为M/NA(单位为g)",
    "C. 每个钻石分子直径的表达式为(6M×10^-3/(NAρπ))^(1/3)(单位为m)",
    "D. 每个钻石分子直径的表达式为(6M/(NAρπ))^(1/2)(单位为m)"],"ABC",
   "a克拉质量为0.2a克,分子数为0.2aNA/M,A正确;单个分子质量为M/NA克,B正确;由球形模型πd^3/6=M×10^-3/(NAρ)得d=(6M×10^-3/(NAρπ))^(1/3),C正确、D错误。选ABC。(自制参考答案)",
   T5+["分子质量估算","球形模型","分子直径","多选题"],
   ["分子质量的估算","分子的球形模型与立方体模型","阿伏加德罗常数：宏观量与微观量的桥梁"],S5+" 第10题")],
 "mock-2026-molecular-theory-physics")

# ---- 物理3 光电效应 (选必三第四章) ----
S6 = "DOC985公开预览《选择题考点专项62光电效应及图像问题(后附解析)》https://www.doc985.com/doc/286185.html"
T6 = ["选择性必修第三册·第四章 波粒二象性", "光电效应"]
paper("2026-photoelectric-physics.json", "物理专项·光电效应（选必三第四章）", "高二",
 "https://www.doc985.com/doc/286185.html", "全国", 2026, 20, 15, "物理",
 "公开免费源专项(补选必三第四章58/169):DOC985公开预览3题,逐题独立复算与原答案一致入库;第4-6题图像在预览文本中无法忠实复原(直线归属/截距/曲线数据不明),跳过不编造;第3题配光电管示意SVG。总分15、时长20分钟为专项推定明示。来源:"+S6,
 [Q(1,"单选",5,"将一块锌板通过金属导线连接在验电器上,并使锌板带负电,验电器指针张开。现用紫外线灯照射锌板,并观察验电器指针的变化。用紫外线灯照射锌板后,验电器指针张开的角度变小,下列关于实验现象的说法正确的是（　）",
   ["A. 紫外线灯给锌板补充正电荷","B. 紫外线带走了锌板和验电器上的负电荷",
    "C. 验电器指针张角变小说明锌板在紫外线灯照射下失去电子",
    "D. 验电器指针张角变小是锌板和验电器构成电容器并向外辐射电磁波造成的"],"C",
   "紫外线照射使锌板发生光电效应失去电子,锌板与验电器上负电荷量减少,指针张角变小。选C,与原答案一致。",
   T6+["光电效应现象","锌板验电器实验","失去电子","单选题"],
   ["光电效应现象与实验规律","光电效应与光子说","光电效应综合计算"],S6+" 第1题"),
  Q(2,"单选",5,"已知能使某金属产生光电效应的极限频率为ν0,则（　）",
   ["A. 当用频率为2ν0的单色光照射该金属时,则逸出功随之增大",
    "B. 当用频率为2ν0的单色光照射该金属时,所产生的光电子的最大初动能为hν0",
    "C. 当照射光的频率ν增大,光电流强度也随之增大",
    "D. 当照射光的频率ν大于ν0时,若ν增大一倍,则光电子的最大初动能也增大一倍"],"B",
   "逸出功W0=hν0由金属决定,A错误;由Ek=hν-W0得频率为2ν0时Ek=hν0,B正确;光电流强度与入射光强度有关,C错误;Ek与ν不成正比,D错误。选B,与原答案一致。",
   T6+["极限频率","逸出功","光电效应方程","单选题"],
   ["极限频率与逸出功","爱因斯坦光电效应方程","光电效应现象与实验规律"],S6+" 第2题"),
  Q(3,"单选",5,"光电传感器是智能技术领域不可或缺的关键器件,而光电管又是光电传感器的重要元件。如图所示,某光电管K极板的逸出功W0=hν,若分别用频率为2ν的a光和频率为5ν的b光照射该光电管,则下列说法正确的是（　）",
   ["A. a光和b光的波长之比为2∶5","B. 用a光和b光分别照射该光电管,逸出光电子的最大初动能之比为2∶5",
    "C. 加反向电压时,对应的遏止电压之比为1∶4","D. 加正向电压时,对应形成的饱和光电流之比为1∶4"],"C",
   "由c=λν得波长之比为5∶2,A错误;最大初动能分别为hν与4hν,之比为1∶4,B错误;遏止电压满足eUc=Ek,之比为1∶4,C正确;饱和光电流取决于入射光强度,D错误。选C,与原答案一致。",
   T6+["光电管","遏止电压","最大初动能之比","单选题"],
   ["光电管与光电流：饱和电流与遏止电压","爱因斯坦光电效应方程","光子的能量与动量"],S6+" 第3题",figure=TUBE)],
 "mock-2026-photoelectric-physics")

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
        idx["batch"] = ("v9.74 Lane C（2026-12-12，分支v974-mock-mathphys，基线01539ee）数学补缺3套/13题+物理补缺3套/16题："
          "古典概型7题（必修二第五章）、排列排队4题（选必三第一章）、空间向量坐标2题（选必一第一章）、"
          "电磁振荡7题（选必二第四章）、分子动理论6题（选必三第一章）、光电效应3题（选必三第四章）；"
          "查重弃用候选4批（统计专题08、成对数据B卷、闭合电路doc89298、热力学doc89544均与既有套卷同源重复），"
          "公式/选项缺失、图拓扑不明、表述歧义题跳过明示，无原答案者自制参考答案明示，绝不编造；"
          "checkpointTags逐个核2503二级考点原文，数学禁词0，figure gate通过。三镜像已同步。 | ") + idx.get("batch", "")
        idx["gaps"] = ["v9.74 Lane C数理：数学必修二第五章古典概型+7、选必三第一章排列+4、选必一第一章空间向量+2；"
          "物理选必二第四章电磁振荡+7、选必三第一章分子动理论+6、选必三第四章光电效应+3；跳过/弃用明示："
          "查重重复候选4批（统计/成对数据/闭合电路/热力学，见batch）、古典概型第2-4题选项缺失、空间向量小问向量缺失、"
          "LC第2/6/7/8/10题图无法复原、分子第2题歧义与第4/5/9/11题图依赖、光电第4-6题图像数据不明，均不编造。"] + idx.get("gaps", [])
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
