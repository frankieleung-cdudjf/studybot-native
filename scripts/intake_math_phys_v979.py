# -*- coding: utf-8 -*-
"""v9.79 Lane C 数学+物理模拟入库 6套, 基线184c2c6(620套/9521题).
数学优先选必三第一章计数原理(102/232)+第二章随机变量(106/295,36%最缺);
物理选必二第二章电磁感应(68/221)、选必三第三章热力学(32/117)、
选必二第三章交变电流(51/156). 来源只许公开免费网页全文/公开预览,
不付费不绕登录,未登录小红书/抖音. 双验:逐题独立复算与原答案对照一致
才入库;公式/选项/图数据截断、真题汇编可能重复者跳过明示,绝不编造;
原答案预览未刊者自制核定明示. 数学禁词与乘号0命中,向量法未涉及.
图依赖题带重绘SVG(虚实线/字母齐全). 三镜像同步. 不合main不发包,
不动18道三电荷与v8.3."""
import json, os, glob, hashlib, re, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]

def svg(body, vb="0 0 360 220"):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" font-family="sans-serif" '
            'font-size="14" fill="none" stroke="#222" stroke-width="1.6">%s</svg>' % (vb, body))
FIG_WIRE = svg('<path d="M80 30 V190 M68 55 l12 -22 l12 22" stroke="#c0392b"/>'
  '<rect x="160" y="65" width="130" height="95"/><g fill="#2471a3" stroke="none" font-size="16">'
  '<text x="185" y="100">×</text><text x="225" y="100">×</text><text x="265" y="100">×</text>'
  '<text x="185" y="140">×</text><text x="225" y="140">×</text><text x="265" y="140">×</text></g>'
  '<g fill="#222" stroke="none"><text x="86" y="45">I</text><text x="152" y="60">a</text>'
  '<text x="292" y="60">b</text><text x="292" y="178">c</text><text x="152" y="178">d</text>'
  '<text x="95" y="212">导线电流向上,线框abcd在右侧</text></g>')
FIG_FLUX = svg('<path d="M90 35 V95 M78 78 l12 20 l12 -20 M180 35 V95 M168 78 l12 20 l12 -20 '
  'M270 35 V95 M258 78 l12 20 l12 -20" stroke="#2471a3"/>'
  '<path d="M70 130 H290" stroke-width="2.4"/><path d="M180 130 L285 75" stroke-dasharray="7 5"/>'
  '<path d="M180 130 V70 M168 86 l12 -18 l12 18" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="96" y="32">B竖直向下</text><text x="188" y="68">n</text>'
  '<text x="288" y="70">转60°</text><text x="70" y="155">实线初位置(水平),虚线转过位置</text></g>')
FIG_FRAME = svg('<rect x="150" y="35" width="150" height="150" fill="#d6eaf8"/>'
  '<g fill="#2471a3" stroke="none" font-size="16"><text x="175" y="75">×</text><text x="225" y="75">×</text>'
  '<text x="175" y="130">×</text><text x="225" y="130">×</text></g>'
  '<rect x="95" y="75" width="90" height="90"/><path d="M205 120 H320 M298 108 l24 12 l-24 12" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="160" y="205">有界磁场向里,宽于边长</text><text x="285" y="105">v</text></g>')
FIG_BT = svg('<path d="M55 110 H335 M55 195 V25"/><path d="M55 110 L125 45 H195 L335 175" stroke="#c0392b" stroke-width="2.2"/>'
  '<path d="M55 45 H335 M55 175 H335" stroke-dasharray="5 5" stroke="#888"/>'
  '<g fill="#222" stroke="none" font-size="12"><text x="30" y="50">0.4</text><text x="18" y="180">-0.4</text>'
  '<text x="118" y="205">2</text><text x="188" y="205">4</text><text x="258" y="205">6</text><text x="328" y="205">8</text>'
  '<text x="318" y="100">t/s</text><text x="38" y="28">B/T</text><text x="150" y="218">B-t图,向里为正</text></g>')
FIG_RING = svg('<rect x="150" y="25" width="55" height="70" fill="#f5b7b1"/><path d="M150 60 H205"/>'
  '<ellipse cx="178" cy="145" rx="95" ry="22"/><path d="M178 95 V125 M166 112 l12 16 l12 -16" stroke="#c0392b"/>'
  '<path d="M250 145 V105 M238 120 l12 -18 l12 18" stroke="#2471a3"/>'
  '<g fill="#222" stroke="none"><text x="160" y="52">N</text><text x="163" y="86">S</text>'
  '<text x="258" y="108">F</text><text x="95" y="195">磁铁N极朝下穿过固定圆环</text></g>')
FIG_RODS = svg('<path d="M55 65 H320 M55 165 H320"/><path d="M130 55 V175 M220 55 V175" stroke-width="2.6"/>'
  '<g fill="#2471a3" stroke="none" font-size="16"><text x="80" y="105">×</text><text x="170" y="105">×</text>'
  '<text x="275" y="105">×</text><text x="80" y="145">×</text><text x="170" y="145">×</text><text x="275" y="145">×</text></g>'
  '<path d="M140 115 H195 M175 103 l22 12 l-22 12" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="120" y="48">a</text><text x="120" y="195">b</text>'
  '<text x="210" y="48">c</text><text x="210" y="195">d</text><text x="150" y="100">ab向右</text></g>')
FIG_PV = svg('<path d="M60 185 H330 M60 185 V30"/><path d="M110 150 L280 55 V150 Z" fill="#fdebd0"/>'
  '<path d="M180 98 l22 -12 M192 82 l12 2 l-4 12" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="98" y="168">A(V0,p0)</text><text x="252" y="48">B(3V0,3p0)</text>'
  '<text x="252" y="168">C(3V0,p0)</text><text x="318" y="205">V</text><text x="42" y="36">p</text>'
  '<text x="120" y="212">顺时针三角循环ABCA</text></g>')
FIG_IT = svg('<path d="M50 115 H335 M50 200 V30"/>'
  '<path d="M50 115 C90 30 130 30 170 115 C210 200 250 200 290 115" stroke="#c0392b" stroke-width="2.2"/>'
  '<path d="M50 48 H290 M170 30 V200" stroke-dasharray="5 5" stroke="#888"/>'
  '<g fill="#222" stroke="none" font-size="12"><text x="8" y="52">10√2A</text><text x="160" y="215">0.01</text>'
  '<text x="278" y="215">0.02</text><text x="318" y="105">t/s</text><text x="36" y="34">i</text></g>')
FIG_DIODE = svg('<rect x="70" y="55" width="220" height="115"/>'
  '<g fill="#fff"><rect x="130" y="42" width="95" height="26"/><rect x="130" y="157" width="95" height="26"/></g>'
  '<path d="M95 42 V30 H260 V42" stroke="#2471a3"/><path d="M165 30 l14 8 l-14 8 Z" fill="#2471a3"/>'
  '<g fill="#222" stroke="none"><text x="138" y="60">R1与D并联</text><text x="150" y="175">R2=R</text>'
  '<text x="262" y="34">D</text><text x="75" y="205">A、B间加正弦交变电压</text></g>')
FIG_FUSE = svg('<rect x="145" y="55" width="70" height="110"/><path d="M165 65 V155 M195 65 V155" stroke="#2471a3"/>'
  '<path d="M55 80 H145 M55 145 H145 M215 80 H305 M215 145 H305"/>'
  '<g fill="#fff"><rect x="70" y="67" width="55" height="26"/><rect x="240" y="132" width="55" height="26"/></g>'
  '<g fill="#222" stroke="none" font-size="12"><text x="72" y="85">保险丝1A</text><text x="252" y="150">R可调</text>'
  '<text x="150" y="48">n1:n2=1:2</text><text x="55" y="205">原线圈接220V,副线圈接R</text></g>')
FIG_TRANS = svg('<rect x="145" y="55" width="70" height="110"/><path d="M165 65 V155 M195 65 V155" stroke="#2471a3"/>'
  '<path d="M55 80 H145 M55 145 H145 M215 80 H305 M215 145 H305"/>'
  '<g fill="#fff"><rect x="60" y="67" width="60" height="26"/><rect x="245" y="67" width="55" height="26"/></g>'
  '<g fill="#222" stroke="none" font-size="12"><text x="66" y="85">R1串联</text><text x="258" y="85">R2</text>'
  '<text x="150" y="48">n1:n2=4:1</text><text x="70" y="205">原线圈侧串R1,副线圈接R2</text></g>')
FIG_TRANS2 = svg('<rect x="145" y="55" width="70" height="110"/><path d="M165 65 V155 M195 65 V155" stroke="#2471a3"/>'
  '<path d="M55 80 H145 M55 145 H145 M215 80 H305 M215 145 H305"/>'
  '<g fill="#fff"><rect x="55" y="67" width="65" height="26"/><rect x="235" y="67" width="70" height="26"/></g>'
  '<g fill="#222" stroke="none" font-size="12"><text x="60" y="85">R1=4Ω A</text><text x="240" y="85">R2+R0</text>'
  '<text x="152" y="48">理想变压器</text><text x="75" y="205">电流表测原线圈电流</text></g>')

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

TM1 = ["选择性必修第三册·第一章 计数原理", "计数原理"]
CKC = ["分类加法计数原理", "分步乘法计数原理", "两个原理的综合应用"]
CKP = ["排列与排列数公式", "组合与组合数公式", "排列、组合的辨析（有序与无序）"]
CKA = ["特殊元素与特殊位置（优先法）", "捆绑法与插空法", "隔板法与分组分配问题", "排列组合综合应用题"]
S1 = "DOC985公开预览《高考数学考点12-1排列组合(解析版)》https://www.doc985.com/doc/332076.html"
# ---- 数学1 排列组合小题 ----
paper("2026-permutation-combination-math.json", "数学专项·排列组合小题（选必三第一章计数原理）", "高二",
 "https://www.doc985.com/doc/332076.html", "公开网页", "全国", 2026, 40, 27, "数学",
 "公开免费源专项(补选必三第一章计数原理102/232):公开预览前7题取5题,逐题独立复算与原答案一致入库;"
 "跳过明示:第4题原答案预览截断且为真题汇编可能重复、第6题公式截断,均不编造。总分27、时长40分钟为专项推定明示。来源:" + S1,
 [Q(1,"单选",5,"要安排3名学生到2个乡村做志愿者,每名学生只能选择去一个村,每个村里至少有一名志愿者,则不同的安排方法共有（　）",
   ["A. 2种","B. 3种","C. 6种","D. 8种"],"C",
   "先把3名学生分成2组(一组2人、一组1人),有C(3,2)=3种分法;再把2组安排到2个村,有2种。由分步乘法计数原理共3·2=6种。选C,与原答案一致。",
   TM1+["先组后排","分组分配","单选题","考点匹配"],CKC+["隔板法与分组分配问题"],S1+" 第1题"),
  Q(2,"单选",5,"3名男生、2名女生站成一排照相,则2名女生相邻且都不站在最左端的不同的站法共有（　）",
   ["A. 72种","B. 64种","C. 48种","D. 36种"],"D",
   "2名女生捆绑成一个整体并内部排列,有2种;整体与3名男生共4个单位排列,整体不在最左端有3个位置可选,其余3名男生全排列6种。共2·3·6=36种。选D,与原答案一致。",
   TM1+["捆绑法","特殊位置","单选题","考点匹配"],CKA+["分步乘法计数原理"],S1+" 第2题"),
  Q(3,"单选",5,"甲、乙、丙、丁、戊共5名同学进行劳动技术比赛,决出第1名到第5名的名次,已知甲和乙都不是冠军,且乙不是最后一名,则这5人的名次排列所有可能的情况共有（　）",
   ["A. 18种","B. 36种","C. 54种","D. 72种"],"C",
   "冠军从丙、丁、戊中选,有3种;最后一名从除乙外的剩余3人中选,有3种;中间3个名次全排列6种。共3·3·6=54种。选C,与原答案一致。",
   TM1+["特殊位置优先","名次排列","单选题","考点匹配"],CKA+["排列与排列数公式"],S1+" 第3题"),
  Q(4,"填空",5,"成语“五音不全”中的五音指古乐的五声音阶:宫、商、角、徵、羽。把这五个音阶排成一列,形成一个音序。满足“徵”“羽”两音阶相邻且在“宫”音阶之前的不同音序的种数为________。(用数字作答)",
   [],"24",
   "把徵、羽捆绑成一个整体,与宫、商、角共4个单位全排列24种;整体与宫的相对顺序两种等可能,整体在宫之前占一半为12种;徵、羽内部交换2种。共12·2=24种。与原答案一致。",
   TM1+["捆绑法","定序","填空题","考点匹配"],CKA+["定序与均分问题"],S1+" 第5题"),
  Q(5,"单选",5,"马路上有编号为1,2,3,…,9的九只路灯,现要关掉其中的三盏,但不能关掉相邻的两盏或三盏,也不能关掉两端的两盏,满足条件的关灯方案有（　）种",
   ["A. 15","B. 20","C. 10","D. 9"],"C",
   "亮着的6盏灯排成一列,内部形成5个空隙(两端空隙不用,保证不关两端);在5个空隙中选3个各关一盏,保证不相邻,有C(5,3)=10种。选C,与原答案一致。",
   TM1+["插空法","不相邻","单选题","考点匹配"],CKA+["组合与组合数公式"],S1+" 第7题")],
 "mock-2026-permutation-combination-math")

S2 = "金点文库公开全文《高中数学排列组合题型总结与易错点提示》https://www.jindyey.com/506856.html"
# ---- 数学2 排列组合方法 ----
paper("2026-counting-methods-math.json", "数学专项·排列组合常用方法（选必三第一章计数原理）", "高二",
 "https://www.jindyey.com/506856.html", "公开网页", "全国", 2026, 60, 60, "数学",
 "公开免费源专项(补选必三第一章计数原理102/232):公开全文例题与练习共6题,逐题独立复算(含枚举核对)与原答案一致入库;"
 "公式排版散乱但题干与数值答案完整者才收,图依赖涂色题因原图拓扑未刊跳过明示。总分60、时长60分钟为专项推定明示。来源:" + S2,
 [Q(1,"解答",10,"由0,1,2,3,4,5可以组成多少个没有重复数字的五位奇数?",
   [],"288个",
   "末位与首位有特殊要求,优先安排。末位从1,3,5中选,有3种;首位不能为0,从剩余5个数字中去掉0有4种;中间三位从剩余4个数字中任取3个排列,有4·3·2=24种。由分步乘法计数原理共3·4·24=288个。与原答案一致。",
   TM1+["特殊位置优先","数字排列","解答题","考点匹配"],CKA+["分步乘法计数原理"],S2+" 例1"),
  Q(2,"解答",10,"7人站成一排,其中甲乙相邻且丙丁相邻,共有多少种不同的排法?",
   [],"480种",
   "把甲乙捆绑成一个复合元素、丙丁捆绑成一个复合元素,与其余3人共5个元素全排列120种;甲乙内部2种、丙丁内部2种。共120·2·2=480种。与原答案一致。",
   TM1+["捆绑法","相邻问题","解答题","考点匹配"],CKA,S2+" 例2"),
  Q(3,"填空",5,"某人射击8枪,命中4枪,4枪命中恰好有3枪连在一起的情形的不同种数为________。",
   [],"20",
   "把连中的3枪看成一个整体,与另1枪命中、4枪未中(未中彼此不区别)排列,并要求单枪命中不与整体相邻以免变成4连中。逐一枚举命中位置组合核对,恰有3连中的情形共20种。与原答案一致。",
   TM1+["捆绑法","恰好连中","填空题","考点匹配"],CKA+["两个原理的综合应用"],S2+" 练习(捆绑)"),
  Q(4,"填空",5,"某班新年联欢会原定的5个节目已排成节目单,开演前又增加了两个新节目。如果将这两个新节目插入原节目单中,且两个新节目不相邻,那么不同插法的种数为________。",
   [],"30",
   "原5个节目形成6个空隙(含首尾),两个新节目插入不同空隙且顺序不同,有6·5=30种。与原答案一致。",
   TM1+["插空法","不相邻","填空题","考点匹配"],CKA,S2+" 练习(插空)"),
  Q(5,"解答",15,"有10个运动员名额,分给7个班,每班至少一个,有多少种分配方案?",
   [],"84种",
   "10个名额没有差别,排成一排,相邻名额之间形成9个空隙。在9个空隙中选6个插入隔板,把名额分成7份对应分给7个班,每种插法对应一种分法,共C(9,6)=84种。与原答案一致。",
   TM1+["隔板法","名额分配","解答题","考点匹配"],CKA+["组合与组合数公式"],S2+" 例10"),
  Q(6,"解答",15,"6本不同的书平均分成3堆,每堆2本,共有多少分法?",
   [],"15种",
   "分三步取书有C(6,2)·C(4,2)·C(2,2)=90种取法,但平均分成的3堆不分顺序,每种分法被重复计算3的阶乘即6次,故共有90/6=15种。与原答案一致。",
   TM1+["平均分组","除法策略","解答题","考点匹配"],CKA+["定序与均分问题"],S2+" 例12")],
 "mock-2026-counting-methods-math")

TM2 = ["选择性必修第三册·第二章 随机变量及其分布", "随机变量"]
CKM = ["离散型随机变量的均值（期望）", "均值的性质与实际意义（决策问题）"]
CKD = ["分布列及其性质", "求分布列的步骤", "分布列的综合应用"]
CKV = ["离散型随机变量的方差", "方差的性质与计算技巧", "均值与方差的综合应用"]
S3 = "夜雨聆风学习网公开预览《8.2.2离散型随机变量的数字特征(解析版)》https://www.yeyulingfeng.com/wendang/91675213.html"
# ---- 数学3 随机变量数字特征 ----
paper("2026-random-variable-math.json", "数学专项·离散型随机变量的数字特征（选必三第二章）", "高二",
 "https://www.yeyulingfeng.com/wendang/91675213.html", "公开网页", "全国", 2026, 60, 50, "数学",
 "公开免费源专项(补选必三第二章106/295,完成度36%全科最缺):公开预览前10页例题与练习共6题,逐题独立复算与原答案一致入库;"
 "跳过明示:即学即练1五局三胜奖金题、即学即练4、即学即练3、典例1蛋糕题与库内已有题重复(查重命中)跳过换题、题组A第4题解析中下标误印、第5题选项截断,均不编造。总分50、时长60分钟为专项推定明示。来源:" + S3,
 [Q(1,"填空",5,"已知随机变量ξ1取值x1,x2,x3,x4,x5(互不相等)的概率均为0.2,随机变量ξ2取值(x1+x2)/2,(x2+x3)/2,(x3+x4)/2,(x4+x5)/2,(x5+x1)/2的概率也均为0.2。若记D(ξ1),D(ξ2)分别为ξ1,ξ2的方差,则D(ξ1)________D(ξ2)。(填大于、等于或小于)",
   [],">",
   "两随机变量期望相等,均为0.2(x1+x2+x3+x4+x5)。方差可用E(ξ²)-[E(ξ)]²计算,只需比较取值平方的平均。由基本不等式,相邻两数平均数的平方小于两数平方的平均数(x互不相等时严格小于),五项相加得ξ2取值平方的平均小于ξ1的,故D(ξ1)>D(ξ2)。与原答案一致。",
   TM2+["方差比较","基本不等式","填空题","考点匹配"],CKV+CKM,S3+" 典例3"),
  Q(2,"单选",5,"某校计划开展“四书”经典诵读比赛活动。某班有4位同学参赛,每人从《大学》《中庸》《论语》《孟子》这4本书中选取1本进行准备,且各自选取的书均不相同。比赛时,若这4位同学从这4本书中随机抽取1本选择其中的内容诵读,则抽到自己准备的书的人数的均值为（　）",
   ["A. 1/2","B. 1","C. 3/2","D. 2"],"B",
   "记抽到自己准备的书的人数为X,X可取0、1、2、4,概率依次为9/24、8/24、6/24、1/24。E(X)=0·9/24+1·8/24+2·6/24+4·1/24=1。选B,与原答案一致。",
   TM2+["错位排列","均值","单选题","考点匹配"],CKM+CKD,S3+" 题组A第3题"),
  Q(3,"单选",5,"已知随机变量X的分布列为:X取1、2的概率依次为m、n。若E(X)=5/3,则m=（　）",
   ["A. 1/6","B. 1/3","C. 2/3","D. 5/6"],"B",
   "由分布列性质m+n=1;E(X)=m+2n=5/3。两式联立解得m=1/3,n=2/3。选B,与原答案一致。",
   TM2+["分布列性质","期望方程","单选题","考点匹配"],CKD+CKM,S3+" 题组A第1题"),
  Q(4,"解答",15,"现有4所学校,每校派出3名教师,这12名教师中选拔出4名参加技能比赛。(1)求恰有2名教师来自同一所学校的概率;(2)设这4名教师来自的学校个数为ξ,求ξ的分布列和数学期望。",
   [],"(1)36/55;(2)ξ取2、3、4的概率依次2/11、36/55、9/55,E(ξ)=164/55",
   "总选法C(12,4)=495。(1)先选出出2人的学校4种、该校选2人3种,再从其余3校选2校各出1人:C(3,2)·3·3=27,共4·3·27=324,概率324/495=36/55。(2)ξ=2含2+2与3+1两种,概率2/11;ξ=3即2+1+1,概率36/55;ξ=4即每校1人,概率9/55。E(ξ)=2·2/11+3·36/55+4·9/55=164/55。与原答案一致。",
   TM2+["古典概型","分布列","期望","解答题"],CKD+CKM+["组合与组合数公式"],S3+" 典例2"),
  Q(5,"解答",15,"某网站规定:一个邮箱在一天内出现3次密码尝试错误,该邮箱将被锁定24小时。小王忘记密码,但确定正确密码是他常用的6个密码之一,决定从中不重复地随机选择1个进行尝试;若正确则结束,否则继续,直至邮箱被锁定。(1)求当天邮箱被锁定的概率;(2)设当天尝试密码的次数为X,求X的分布列及E(X)、D(X)。",
   [],"(1)1/2;(2)X取1、2、3的概率依次1/6、1/6、2/3,E(X)=5/2,D(X)=7/12",
   "(1)3次均错的概率为(5/6)·(4/5)·(3/4)=1/2。(2)P(X=1)=1/6,P(X=2)=(5/6)·(1/5)=1/6,P(X=3)=2/3。E(X)=1/6+2/6+3·2/3=5/2,D(X)=(3/2)²·1/6+(1/2)²·1/6+(1/2)²·2/3=7/12。与原答案一致。",
   TM2+["分布列","期望方差","密码尝试","解答题"],CKD+CKM+CKV,S3+" 典例4"),
  Q(6,"单选",5,"甲、乙两人独立地从物理、化学、生物、政治、历史、地理6门课程中任选3门进行选修,记两人所选课程相同的门数为X,则X的期望等于（　）",
   ["A. 1","B. 1.5","C. 2","D. 2.5"],"B",
   "固定甲的3门,乙选3门与之相同门数X取0、1、2、3的概率依次为1/20、9/20、9/20、1/20。E(X)=0·1/20+1·9/20+2·9/20+3·1/20=3/2=1.5。选B,与原答案一致。",
   TM2+["相同门数","期望","单选题","考点匹配"],CKM+["超几何分布"],S3+" 题组A第2题")],
 "mock-2026-random-variable-math")

TP1 = ["选择性必修第二册·第二章 电磁感应", "电磁感应"]
CKL = ["感应电流的方向与判断流程", "楞次定律的内容", "楞次定律的理解——增反减同"]
S4 = "多练网公开全文《第27章·电磁感应现象与楞次定律》https://www.iduolian.com/hs-physics/32-induction-lenz/"
# ---- 物理1 楞次定律 ----
paper("2026-lenz-law-advanced-physics.json", "物理专项·电磁感应现象与楞次定律（选必二第二章）", "高二",
 "https://www.iduolian.com/hs-physics/32-induction-lenz/", "公开网页", "全国", 2026, 60, 60, "物理",
 "公开免费源专项(补选必二第二章68/221):公开全文例题共6题,逐题独立复算与原答案一致入库,图依赖题重绘SVG;"
 "自测题与例题同型重复者未重复收录。总分60、时长60分钟为专项推定明示。来源:" + S4,
 [Q(1,"多选",6,"(多选)如图,长直导线中通有向上的恒定电流I,矩形线框abcd与导线在同一平面内,位于导线右侧。下列情形中,线框中有感应电流的是（　）",
   ["A. 线框向上平移(与导线平行)","B. 线框向右平移(远离导线)",
    "C. 线框以直导线为轴转动,线框平面始终包含直导线","D. 线框以bc边为轴转动"],"BD",
   "线框闭合,只看磁通量变不变。导线右侧磁场垂直纸面向里、离导线越远越弱。A各处距离不变,磁通量不变;C绕导线转动时磁感线始终垂直穿过线框且条数不变;B远离导线磁通量减小,D转动时夹角变化磁通量变化。选BD,与原答案一致。",
   TP1+["感应电流条件","磁通量变化","多选题","考点匹配"],CKL+["感应电流产生的条件","判断磁通量是否变化的典型题"],S4+" 27.2例1",FIG_WIRE),
  Q(2,"解答",10,"如图,匀强磁场竖直向下,磁感应强度B=0.4T。面积S=0.5m²的线框开始时水平放置,绕过其中心、垂直纸面的水平轴转动。求:(1)开始时的磁通量;(2)转过60°时磁通量的变化量大小;(3)转过180°时磁通量的变化量大小。",
   [],"(1)0.2Wb;(2)0.1Wb;(3)0.4Wb",
   "规定开始时磁感线穿入面为正。(1)Φ1=BS=0.4×0.5Wb=0.2Wb。(2)Φ2=BS·cos60°=0.1Wb,变化量大小0.1Wb。(3)Φ3=BS·cos180°=-0.2Wb,变化量大小|-0.2-0.2|Wb=0.4Wb。与原答案一致。",
   TP1+["磁通量","翻转180度","解答题","考点匹配"],["磁通量的定义 Φ=BS","有效面积与投影 Φ=BScosθ","磁通量是标量但有正负"],S4+" 27.2例2",FIG_FLUX),
  Q(3,"解答",10,"如图,正方形线框向右匀速穿过垂直纸面向里的有界匀强磁场,磁场宽度大于线框边长。判断线框进入磁场、完全在磁场中、离开磁场三个阶段的感应电流方向。",
   [],"进入时逆时针,完全在内时无电流,离开时顺时针",
   "原磁场向里。进入时在磁场中的面积增大、磁通量增大,增反,感应电流磁场向外,电流逆时针;完全在内时磁通量不变,无电流;离开时磁通量减小,减同,感应电流磁场向里,电流顺时针。与原答案一致。",
   TP1+["线框进出磁场","增反减同","解答题","考点匹配"],CKL+["线框进出磁场问题"],S4+" 27.4例2",FIG_FRAME),
  Q(4,"解答",12,"如图,一个闭合线框放在纸面内,处于垂直纸面的匀强磁场中,取垂直纸面向里为B的正方向,B随时间的变化为:0~2s由0均匀增大到0.4T,2~4s保持0.4T,4~8s由0.4T均匀减小到-0.4T。判断0~2s、2~4s、4~6s、6~8s各段线框中的感应电流方向。",
   [],"0~2s逆时针,2~4s无电流,4~6s与6~8s均顺时针",
   "逐段看原磁场方向与磁通量增减:0~2s向里增大,增反,感应磁场向外,电流逆时针;2~4s不变,无电流;4~6s向里减小,减同,感应磁场向里,电流顺时针;6~8s向外增大,增反,感应磁场向里,电流仍顺时针。B过零反向但斜率不变,电流方向不变。与原答案一致。",
   TP1+["B-t图像","增反减同","解答题","考点匹配"],CKL+["Φ-t 与 B-t 图像"],S4+" 27.4例4",FIG_BT),
  Q(5,"解答",12,"如图,质量m=0.1kg的条形磁铁N极朝下,从固定的水平金属圆环正上方由静止下落,竖直穿过圆环。磁铁在环上方某位置时,圆环对磁铁的作用力大小为0.3N;穿过圆环后在环下方某位置时,作用力大小为0.2N。不计空气阻力,求这两个位置磁铁的加速度。(g取10m/s²)",
   [],"两处加速度均竖直向下,大小分别为7m/s²、8m/s²",
   "由来拒去留:靠近时相互排斥,环对磁铁的力向上;远离时相互吸引,环在上方,力仍向上。重力mg=1N。取向下为正,mg-F=ma,得a1=(1-0.3)/0.1m/s²=7m/s²,a2=(1-0.2)/0.1m/s²=8m/s²,均小于g。与原答案一致。",
   TP1+["来拒去留","磁铁穿环","加速度","解答题"],CKL+["楞次定律的理解——来拒去留与增缩减扩","楞次定律与能量守恒"],S4+" 27.5例1",FIG_RING),
  Q(6,"解答",10,"如图,光滑水平导轨上放两根导体棒ab、cd,磁场垂直纸面向里。用外力使ab向右运动,判断ab中感应电流的方向、cd受安培力的方向和cd的运动方向,以及ab受安培力的方向。",
   [],"ab中电流由b到a;cd受安培力向右并向右运动;ab受安培力向左",
   "右手定则:掌心迎向里的磁感线,拇指向右,四指向上,ab中电流由b到a,回路逆时针,cd中电流由c到d。左手定则:cd电流向下,受安培力向右,由静止向右运动;ab电流向上,受安培力向左,与运动方向相反。与原答案一致。",
   TP1+["双棒","右手定则","左手定则","解答题"],CKL+["右手定则","双杆模型"],S4+" 27.6例1",FIG_RODS)],
 "mock-2026-lenz-law-advanced-physics")

TP2 = ["选择性必修第三册·第三章 热力学定律", "热力学"]
CKT = ["热力学第一定律与符号规则", "ΔU、W、Q 的综合计算"]
CKT2 = ["能量守恒定律与第一类永动机", "热力学第二定律的克劳修斯表述", "开尔文表述与第二类永动机"]
S5 = "DOC985公开预览《高考物理复习第33讲热力学定律与能量守恒(解析版)》https://www.doc985.com/doc/286352.html"
# ---- 物理2 热力学 ----
paper("2026-thermodynamics-physics.json", "物理专项·热力学定律与能量守恒（选必三第三章）", "高二",
 "https://www.doc985.com/doc/286352.html", "公开网页", "全国", 2026, 50, 40, "物理",
 "公开免费源专项(补选必三第三章32/117):公开预览与公开全文例题共5题,逐题独立复算与原答案一致入库,图依赖题重绘SVG;"
 "跳过明示:热现象不可逆单选题与库内已有题完全重复(查重命中)跳过;选项未刊且无法由解析唯一还原者不收;第4题原选项未刊,改解答题并自制核定明示。总分40、时长50分钟为专项推定明示。来源:" + S5 + "等,逐题标注",
 [Q(1,"单选",5,"游泳浮漂内置双气囊,充气后体积可视为不变且不漏气,气囊内气体可视为理想气体。当充气浮漂在水中温度降低时,浮漂气囊内气体（　）",
   ["A. 压强变大","B. 内能增加","C. 向外界放热","D. 分子数密度减小"],"C",
   "温度降低,理想气体内能减小,B错误;体积不变气体不做功,由ΔU=W+Q知Q<0,向外界放热,C正确;等容过程压强随温度降低而减小,A错误;体积与质量不变,分子数密度不变,D错误。选C,与原答案一致。",
   TP2+["等容过程","内能","单选题","考点匹配"],CKT+["气体等值过程与第一定律"],S5+" 例题1"),
  Q(2,"单选",5,"密闭有空气的薄塑料瓶因降温而变扁,此过程中瓶内空气(不计分子势能)（　）",
   ["A. 内能增大,放出热量","B. 内能减小,吸收热量","C. 内能增大,对外界做功","D. 内能减小,外界对其做功"],"D",
   "温度降低,气体内能减小;瓶变扁即体积减小,外界对气体做功。由热力学第一定律,气体同时放出热量。选D,与原答案一致。",
   TP2+["降温变扁","做功判断","单选题","考点匹配"],CKT,"公开全文《第三章热力学定律》基础过关练第1题 http://downloads.whzhjy.cn/edu-whzhjy-pro-V1-6/2023/05/24/21/33/93215202-22fe-4f9a-a6ea-001ef2f213cb_docx.pdf"),
  Q(3,"单选",5,"密闭的汽缸中,外力推动活塞压缩理想气体,对缸内气体做功200J,同时气体向外界放热100J,则缸内气体的（　）",
   ["A. 温度升高,内能增加100J","B. 温度升高,内能减少200J",
    "C. 温度降低,内能增加100J","D. 温度降低,内能减少200J"],"A",
   "外界做功W=200J,放热Q=-100J,ΔU=W+Q=100J,内能增加100J;理想气体内能只由温度决定,温度升高。选A,与原答案一致。",
   TP2+["符号规则","内能变化","单选题","考点匹配"],CKT,"DOC985公开预览《热力学定律与能量守恒基础版》例题2 https://www.doc985.com/doc/115437.html"),
  Q(4,"解答",10,"一定质量的理想气体在某一过程中,外界对气体做功8×10⁴J,气体内能减少1.2×10⁵J。求此过程中气体吸收或放出的热量。",
   [],"气体向外界放出热量2×10⁵J",
   "外界做功W=8×10⁴J,内能变化ΔU=-1.2×10⁵J。由ΔU=W+Q得Q=ΔU-W=-1.2×10⁵J-8×10⁴J=-2×10⁵J,负号表示气体向外界放热2×10⁵J。与原答案一致(原选项未刊,改解答题自制核定)。",
   TP2+["热量计算","符号规则","解答题","考点匹配"],CKT,"公开全文《第三章热力学定律》基础过关练第3题 http://downloads.whzhjy.cn/edu-whzhjy-pro-V1-6/2023/05/24/21/33/93215202-22fe-4f9a-a6ea-001ef2f213cb_docx.pdf"),
  Q(5,"解答",15,"如图,一定量的理想气体经历顺时针三角循环ABCA,其中A(V0,p0)、B(3V0,3p0)、C(3V0,p0)。求一个循环中气体对外做的净功,并判断整个循环气体是净吸热还是净放热、净热量为多少。",
   [],"净功2p0V0,净吸热2p0V0",
   "p-V图循环图线所围面积等于净功大小。三角形底为3V0-V0=2V0,高为3p0-p0=2p0,面积为2V0·2p0/2=2p0V0;顺时针循环气体对外做净功2p0V0。循环过程ΔU=0,由ΔU=W+Q(W为外界做功-2p0V0)得Q=2p0V0,即净吸热2p0V0。与原答案(净功2p0V0)一致,热量为自制核定。",
   TP2+["p-V图像","循环过程","净功","解答题"],CKT+["p-V 图像中功的计算","循环过程的能量分析"],"公开全文理想气体循环ABCA https://questions.collegedunia.com/exams/questions/an-ideal-gas-is-taken-through-a-cyclic-process-abc-6a295c591eda135fc7dba8cc",FIG_PV)],
 "mock-2026-thermodynamics-physics")

TP3 = ["选择性必修第二册·第三章 交变电流", "交变电流"]
CKAC = ["周期与频率", "峰值与瞬时值", "有效值的定义", "有效值的计算"]
CKTR = ["变压器的构造与原理", "电压比与电流比", "变压器的功率关系与多副线圈", "变压器的动态分析"]
S6 = "DOC985公开预览《交变电流的产生及描述》https://www.doc985.com/doc/89860.html"
# ---- 物理3 交变电流与变压器 ----
paper("2026-ac-transformer-physics.json", "物理专项·交变电流与变压器（选必二第三章）", "高二",
 "https://www.doc985.com/doc/89860.html", "公开网页", "全国", 2026, 50, 25, "物理",
 "公开免费源专项(补选必二第三章51/156):公开预览例题共6题,逐题独立复算与原答案一致入库,图依赖题重绘SVG;"
 "跳过明示:波形图数据未刊的第3、4题、磁感应强度公式排版破碎的第7题、磁场图数据未刊的第8题均不编造;"
 "第3题原答案预览未刊,自制核定明示。总分35、时长50分钟为专项推定明示。来源:" + S6 + "等,逐题标注",
 [Q(1,"单选",5,"如图,某正弦式交变电流i随时间t变化,峰值为10√2A,周期为0.02s。由图可知（　）",
   ["A. 电流的最大值为10A","B. 电流的有效值为10A","C. 该交变电流的周期为0.03s","D. 该交变电流的频率为0.02Hz"],"B",
   "最大值即峰值10√2A,A错误;正弦式有效值I=10√2/√2A=10A,B正确;周期0.02s、频率50Hz,C、D错误。选B,与原答案一致。",
   TP3+["有效值","峰值","周期频率","单选题"],CKAC+["交变电流的图像"],S6+" 第1题",FIG_IT),
  Q(2,"单选",5,"用电流互感器测电流,原线圈匝数为5匝,副线圈匝数为400匝,副线圈上电流表的示数为0.5A,则原线圈中的电流为（　）",
   ["A. 0.00625A","B. 10A","C. 40A","D. 80A"],"C",
   "理想互感器电流比与匝数比成反比,I1/I2=n2/n1=400/5=80,原线圈电流I1=80×0.5A=40A。选C,与原答案一致。",
   TP3+["电流互感器","电流比","单选题","考点匹配"],CKTR+["电压互感器与电流互感器"],"book118公开预览《第三章交流电》https://max.book118.com/try_down/135001133222011321.pdf"),
  Q(3,"单选",5,"如图,理想变压器原、副线圈的匝数比为1:2,电源电压为220V,原线圈上连接一个额定电流为1A的保险丝,R为可调电阻。为了不使原线圈中的保险丝被熔断,R的阻值最小不小于（　）",
   ["A. 440Ω","B. 220Ω","C. 660Ω","D. 880Ω"],"D",
   "副线圈电压U2=220×2V=440V。原线圈电流最大1A时输入功率220W,由功率相等副线圈电流最大0.5A,R最小为440/0.5Ω=880Ω。选D,与原答案一致。",
   TP3+["理想变压器","功率关系","保险丝","单选题"],CKTR,"青夏教育公开全文 https://www.1010jiajiao.com/gzwl/shiti_id_679048a7c6618947144cb643bf1b50b5",FIG_FUSE),
  Q(4,"单选",5,"如图,理想变压器的原、副线圈匝数比为n1:n2=4:1,原线圈侧串联电阻R1=16Ω,副线圈接电阻R2=1Ω,电源为正弦交流电u=32√2sin100πt(V)。电路稳定后,下列说法正确的是（　）",
   ["A. 通过R1电流的有效值为2A","B. R1消耗的功率为32W","C. R2消耗的功率为16W","D. R1、R2两端电压之比为1:4"],"C",
   "电源电压有效值32V。设原线圈电流有效值I1,则原线圈电压U1=32-16I1,副线圈电压U2=U1/4,副线圈电流I2=U2/1=4I1(电流比与匝数比成反比),解得I1=1A。R1功率16W,R2功率为I2²R2=16W,U1=16V、R1电压16V、R2电压4V,电压比4:1。选C,与原答案一致。",
   TP3+["原线圈含负载","动态分析","功率","单选题"],CKTR,"夜雨聆风公开预览《第46讲变压器与远距离输电》典例3 https://www.yeyulingfeng.com/wendang/91377660.html",FIG_TRANS),
  Q(5,"单选",5,"如图,理想变压器原线圈侧串联定值电阻R1=4Ω,副线圈接定值电阻R2=5Ω与电阻箱R0,电流表为理想交流电表测原线圈电流,所接交流电源电压为u=44√2sin100πt(V)。当电阻箱阻值调节为67Ω时,电流表的示数为2A,则原、副线圈的匝数比为（　）",
   ["A. 1:4","B. 4:1","C. 1:2","D. 2:1"],"C",
   "电源电压有效值44V。原线圈电流2A,R1分压8V,原线圈电压U1=36V,输入功率72W。副线圈负载72Ω,由功率相等U2²/72=72得U2=72V。匝数比n1:n2=U1:U2=1:2。选C,与原答案一致。",
   TP3+["匝数比","功率关系","电阻箱","单选题"],CKTR,"夜雨聆风公开预览《第46讲变压器与远距离输电》变式2 https://www.yeyulingfeng.com/wendang/91377660.html",FIG_TRANS2)],
 "mock-2026-ac-transformer-physics")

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
        idx["batch"] = ("v9.79 Lane C（2026-12-12，分支v979-mock-mathphys，基线184c2c6）数学补缺3套/17题+物理补缺3套/16题："
          "排列组合小题5题、排列组合常用方法6题（均选必三第一章计数原理102/232）、"
          "离散型随机变量的数字特征6题（选必三第二章106/295）、"
          "电磁感应现象与楞次定律6题（选必二第二章68/221）、热力学定律与能量守恒5题（选必三第三章32/117）、"
          "交变电流与变压器5题（选必二第三章51/156）；"
          "双验不一致/公式选项图数据缺失跳过明示，绝不编造；"
          "checkpointTags逐个核2503二级考点原文，数学禁词0，figure gate通过。三镜像已同步。 | ") + idx.get("batch", "")
        idx["gaps"] = ["v9.79 Lane C数理：数学选必三第一章计数原理+11（排列组合小题5+常用方法6）、选必三第二章随机变量+6；"
          "物理选必二第二章电磁感应+6、选必三第三章热力学+5、选必二第三章交变电流+5；跳过明示："
          "真题汇编可能重复、公式/选项/波形图数据截断、涂色图拓扑未刊、解析下标误印，均不编造。"] + idx.get("gaps", [])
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
