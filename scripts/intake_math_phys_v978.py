# -*- coding: utf-8 -*-
"""v9.78 Lane C 数学+物理模拟入库 6套, 基线237d90c(v9.77,596套/9301题).
优先: 数学选必三第三章成对数据(70/211最缺)2套、必修二第四章统计
(59/169)2套; 物理第十二章闭合电路(56/272)、选必二第一章安培力
(38/182)各1套. 来源只许公开免费网页全文/公开预览, 不付费不绕登录,
未登录小红书/抖音. 双验: 逐题独立复算与原答案对照一致才入库;
公式/选项截断、图数据不明、题干误印者跳过明示, 绝不编造.
数学禁词与乘号0命中. 图依赖题带重绘SVG. 三镜像同步.
不合main不发包, 不动18道三电荷与v8.3."""
import json, os, glob, hashlib, re, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]

def svg(body, vb="0 0 360 220"):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" font-family="sans-serif" '
            'font-size="14" fill="none" stroke="#222" stroke-width="1.6">%s</svg>' % (vb, body))
FIG_SCATTER = svg('<path d="M55 185 H325 M55 185 V30"/><path d="M70 168 L310 48" stroke="#c0392b" stroke-dasharray="6 4"/>'
  '<g fill="#2471a3" stroke="none"><circle cx="95" cy="158" r="5"/><circle cx="145" cy="142" r="5"/>'
  '<circle cx="195" cy="126" r="5"/><circle cx="245" cy="94" r="5"/><circle cx="295" cy="46" r="5"/></g>'
  '<g fill="#222" stroke="none"><text x="318" y="205">x</text><text x="38" y="34">y</text>'
  '<text x="88" y="205">1</text><text x="188" y="205">3</text><text x="288" y="205">5</text>'
  '<text x="105" y="212">广告费x与销售额增加量y散点</text></g>')
FIG_HIST = svg('<path d="M50 180 H335 M50 180 V25"/>'
  '<g fill="#aed6f1"><rect x="65" y="155" width="48" height="25"/><rect x="113" y="105" width="48" height="75"/>'
  '<rect x="161" y="30" width="48" height="150" fill="#5dade2"/><rect x="209" y="68" width="48" height="112"/>'
  '<rect x="257" y="130" width="48" height="50"/></g>'
  '<g fill="#222" stroke="none" font-size="12"><text x="62" y="198">50</text><text x="110" y="198">60</text>'
  '<text x="158" y="198">70</text><text x="206" y="198">80</text><text x="254" y="198">90</text><text x="298" y="198">100</text>'
  '<text x="70" y="214">成绩频率分布直方图(组距10,面积依次0.05/0.15/0.40/0.30/0.10)</text></g>')
FIG_UI = svg('<path d="M60 185 H330 M60 185 V25"/><path d="M60 45 L285 185" stroke="#c0392b" stroke-width="2.2"/>'
  '<path d="M60 185 L210 45" stroke="#2471a3" stroke-width="2.2"/><circle cx="150" cy="101" r="5" fill="#222"/>'
  '<g fill="#222" stroke="none"><text x="30" y="50">6V</text><text x="270" y="205">3A</text>'
  '<text x="158" y="98">交点(1A,4V)</text><text x="235" y="120">a电源</text><text x="205" y="40">b电阻</text>'
  '<text x="315" y="205">I</text><text x="42" y="30">U</text></g>')
FIG_PAR = svg('<rect x="70" y="45" width="230" height="130"/><path d="M70 110 H300" stroke="#2471a3"/>'
  '<g fill="#fff"><rect x="150" y="32" width="60" height="26"/><rect x="150" y="97" width="60" height="26"/>'
  '<rect x="150" y="162" width="60" height="26"/></g>'
  '<g fill="#222" stroke="none"><text x="160" y="50">R1=3Ω</text><text x="160" y="115">R2=6Ω</text>'
  '<text x="145" y="180">E=6V r=1Ω</text><text x="95" y="212">R1、R2并联接电源</text></g>')
FIG_BOX = svg('<rect x="70" y="55" width="230" height="115"/><g fill="#fff"><rect x="145" y="42" width="70" height="26"/>'
  '<rect x="145" y="157" width="70" height="26"/></g>'
  '<g fill="#222" stroke="none"><text x="152" y="60">电阻箱R</text><text x="152" y="175">电源E,r</text>'
  '<text x="78" y="48">S</text><text x="300" y="120">A</text><text x="105" y="205">电阻箱、电流表、开关与电源串联</text></g>')
FIG_PMAX = svg('<rect x="70" y="55" width="230" height="115"/><g fill="#fff"><rect x="140" y="42" width="80" height="26"/>'
  '<rect x="140" y="157" width="80" height="26"/></g>'
  '<g fill="#222" stroke="none"><text x="148" y="60">R可调</text><text x="140" y="175">E=6V r=2Ω</text>'
  '<text x="115" y="205">电源只接滑动变阻器R(最大10Ω)</text></g>')
FIG_ANGLE = svg('<path d="M45 150 H315 M292 140 l24 10 l-24 10" stroke="#2471a3"/>'
  '<path d="M80 185 L275 72 M252 76 l25 -6 l-8 24" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="300" y="140">B</text><text x="278" y="62">I</text>'
  '<text x="150" y="160">30°</text><text x="90" y="212">导线与磁场成30°,均在纸面内</text></g>')
FIG_SEMI = svg('<path d="M80 150 A100 100 0 0 1 280 150"/><path d="M80 150 H280" stroke-dasharray="6 4"/>'
  '<g fill="#2471a3" stroke="none" font-size="16"><text x="120" y="90">×</text><text x="180" y="70">×</text><text x="235" y="90">×</text></g>'
  '<path d="M180 150 V95 M168 110 l12 -16 l12 16" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="68" y="172">a</text><text x="284" y="172">b</text><text x="188" y="100">F</text>'
  '<text x="85" y="205">半圆ab半径0.1m,B向里,I由a到b</text></g>')
FIG_INCL = svg('<path d="M55 185 H320 L320 55 Z"/><circle cx="205" cy="118" r="16" fill="#fff"/>'
  '<path d="M205 118 V55 M193 72 l12 -18 l12 18" stroke="#2471a3"/>'
  '<path d="M205 118 H275 M255 106 l22 12 l-22 12" stroke="#c0392b"/>'
  '<path d="M205 134 V185 M193 168 l12 18 l12 -18" stroke="#555"/>'
  '<g fill="#222" stroke="none"><text x="212" y="60">B竖直向上</text><text x="252" y="100">F安</text>'
  '<text x="212" y="175">mg</text><text x="196" y="124">×</text><text x="80" y="210">37°光滑斜面截面,电流向里</text></g>')
FIG_MINB = svg('<path d="M55 185 H320 L320 75 Z"/><circle cx="205" cy="130" r="16" fill="#fff"/>'
  '<path d="M185 118 L130 82 M142 78 l-14 2 l6 13" stroke="#2471a3"/>'
  '<path d="M192 142 L118 168" stroke="#c0392b"/>'
  '<g fill="#222" stroke="none"><text x="105" y="72">B垂直斜面</text><text x="95" y="190">F安沿斜面向上</text>'
  '<text x="196" y="136">×</text><text x="235" y="210">30°光滑斜面,电流向里</text></g>')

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

SM = "多练网公开全文《第38章·成对数据的统计分析》https://www.iduolian.com/hs-math/45-paired-data/"
SY = "夜雨聆风学习网公开预览《专题10.1统计(解析版)》https://www.yeyulingfeng.com/wendang/91620360.html"
TM3 = ["选择性必修第三册·第三章 成对数据的统计分析", "成对数据"]
CKR = ["样本相关系数", "相关系数的意义与相关性强弱判断"]
CKREG = ["一元线性回归模型与经验回归方程", "最小二乘法与回归系数的求法", "利用回归方程进行预测"]

# ---- 数学1 相关性与回归 (选必三第三章, 最缺) ----
paper("2026-paired-correlation-regression-math.json", "数学专项·成对数据相关性与线性回归（选必三第三章）", "高二",
 "https://www.iduolian.com/hs-math/45-paired-data/", "公开网页", "全国", 2026, 60, 51, "数学",
 "公开免费源专项(补选必三第三章70/211,全科最缺):公开全文例题共6题,逐题独立复算与原答案一致入库,图依赖题重绘SVG;"
 "散点图类型例题因原图四幅拓扑仅文字说明跳过明示。总分51、时长60分钟为专项推定明示。来源:" + SM,
 [Q(1,"解答",10,"如图,某商店5个月的广告费x(万元)与销售额增加量y(万元)数据为:x依次取1、2、3、4、5,y依次取2、3、4、6、10。求样本相关系数r,并判断线性相关的强弱。",
   [],"r=0.95,正相关且线性相关很强",
   "x的平均数为3,y的平均数为5。离差乘积之和为6+2+0+1+10=19,x离差平方和为10,y离差平方和为40,故r=19/√(10·40)=19/20=0.95,接近1,正相关且线性相关很强。与原答案一致。",
   TM3+["相关系数计算","正相关","解答题","考点匹配"],CKR+["成对数据与散点图"],SM+" 38.2例2",FIG_SCATTER),
  Q(2,"多选",6,"(多选)沿用上题数据,其样本相关系数r=0.95。下列说法正确的是（　）",
   ["A. 把广告费单位由万元改成元,r不变","B. 令y'=-2y+3,则x与y'的样本相关系数为-0.95",
    "C. 增加一个样本点(3,5)后,r变大","D. 另一组数据相关系数为-0.97,它的线性相关比本组弱"],"AB",
   "换单位是正数倍线性变换,r不变,A正确;y作负系数线性变换,r变号而绝对值不变,B正确;(3,5)为样本中心,加入后各和式不变,r不变,C错误;比较强弱看绝对值,0.97>0.95,D错误。选AB,与原答案一致。",
   TM3+["相关系数性质","线性变换","多选题","考点匹配"],CKR,SM+" 38.2例3"),
  Q(3,"解答",10,"某市2021年到2025年新能源汽车充电桩数量y(千个)依次为3、4、6、7、10,年份代码x依次取1、2、3、4、5。已知各x与y乘积之和为107,各x平方之和为55。求y关于x的经验回归方程,并预测2026年的充电桩数量。",
   [],"y的估计值=1.7x+0.9;2026年预计约11.1千个",
   "x平均数为3,y平均数为6。回归系数估计值=(107-5·3·6)/(55-5·9)=17/10=1.7,截距估计值=6-1.7·3=0.9,方程为y的估计值=1.7x+0.9。2026年x=6,估计值=11.1,即预计约11.1千个。与原答案一致。",
   TM3+["经验回归方程","预测","解答题","考点匹配"],CKREG,SM+" 38.3例1"),
  Q(4,"填空",5,"某种商品价格指数x依次为1、3、4、5、7,销量指数y依次为4、6、m、10、16,其中m被污损。已知y关于x的经验回归方程为y的估计值=2x+1,则m=________。",
   [],"9",
   "x平均数为4,经验回归直线过样本中心,故y平均数=2·4+1=9。于是4+6+m+10+16=45,m=9。与原答案一致。",
   TM3+["样本中心","回归直线","填空题","考点匹配"],CKREG,SM+" 38.3例2"),
  Q(5,"解答",10,"对数据x:1、2、3、4、5,y:2、3、4、6、10建立线性回归模型①。(1)求模型①的经验回归方程与各点残差;(2)求模型①的决定系数R²;(3)另一模型②的残差平方和约为0.87,哪个模型拟合效果更好?",
   [],"(1)y的估计值=1.9x-0.7,残差依次0.8、-0.1、-1.0、-0.9、1.2;(2)R²=0.9025;(3)模型②更好",
   "由离差和19与10得斜率估计值1.9,截距估计值=5-1.9·3=-0.7。预测值依次1.2、3.1、5.0、6.9、8.8,残差为观测值减预测值,依次0.8、-0.1、-1.0、-0.9、1.2。残差平方和3.9,y离差平方和40,R²=1-3.9/40=0.9025。模型②的R²约为1-0.87/40=0.978,更大,拟合更好。与原答案一致。",
   TM3+["残差","决定系数","模型比较","解答题"],CKREG+["残差与决定系数 R²"],SM+" 38.3例3"),
  Q(6,"解答",10,"某种细菌培养x小时后的数量y(百个):x依次1、2、3、4、5,y依次2.5、5.0、8.2、11.0、20.1。用y=c·e的dx次方拟合,令z=ln y,z依次约为0.9、1.6、2.1、2.4、3.0,已算得x与z离差乘积之和为5.0。求y关于x的经验回归方程,并预测x=6时的数量(e的3.5次方约为33.1)。",
   [],"y的估计值=e的(0.5x+0.5)次方;x=6时预计约33.1百个,即约3310个",
   "取对数得z=dx+ln c。x平均数3,z平均数2.0,x离差平方和10,故d估计值=5.0/10=0.5,ln c估计值=2.0-0.5·3=0.5,z的估计值=0.5x+0.5。换回得y的估计值=e的(0.5x+0.5)次方。x=6时为e的3.5次方,约33.1百个。与原答案一致。",
   TM3+["非线性回归","换元","指数模型","解答题"],CKREG+["非线性回归的转化处理初步"],SM+" 38.3例4")],
 "mock-2026-paired-correlation-regression-math")

CKI = ["分类变量与列联表", "独立性检验的基本思想", "χ² 的计算与临界值比较", "独立性检验的规范答题流程"]
# ---- 数学2 列联表与独立性检验 ----
paper("2026-contingency-independence-math.json", "数学专项·列联表与独立性检验（选必三第三章）", "高二",
 "https://www.iduolian.com/hs-math/45-paired-data/", "公开网页", "全国", 2026, 60, 56, "数学",
 "公开免费源专项(补选必三第三章70/211):公开全文例题与自测共6题,逐题独立复算与原答案一致入库;"
 "临界值在题干中给出,结论口径按规范书写。总分56、时长60分钟为专项推定明示。来源:" + SM,
 [Q(1,"解答",6,"某校随机调查200名学生:每天使用电子产品超过2小时的100人中近视60人、不近视40人;不超过2小时的100人中近视35人、不近视65人。比较两组近视比例,直观判断近视与使用时长是否有关。",
   [],"超过2小时组近视比例60%,不超过组35%,直观上有关",
   "超过2小时的学生近视比例为60/100=60%,不超过2小时的为35/100=35%,比例差明显,直观上近视与使用时长有关,使用时间长者近视比例更高。与原答案一致。",
   TM3+["列联表","比例比较","直观判断","解答题"],CKI,SM+" 38.4例1"),
  Q(2,"解答",10,"根据上题数据,依据小概率值α=0.001的独立性检验,分析近视与每天使用电子产品是否超过2小时有没有关联。(临界值x0.001=10.828)",
   [],"χ²约为12.531>10.828,认为有关联,犯错误概率不大于0.001",
   "零假设:近视与使用时长相互独立。列联表四格依次60、40、35、65,n=200,ad-bc=2500,χ²=200·2500²/(100·100·95·105)约为12.531>10.828。推断零假设不成立,即认为两者有关联,此推断犯错误的概率不大于0.001。与原答案一致。",
   TM3+["独立性检验","临界值","解答题","考点匹配"],CKI,SM+" 38.4例2"),
  Q(3,"解答",10,"某社区随机调查100名居民,其中50人参加一年健身打卡活动,这50人中有30人体检指标改善;未参加的50人中有20人改善。分别依据α=0.05和α=0.01的独立性检验,判断改善与是否参加活动有无关联。(临界值x0.05=3.841,x0.01=6.635)",
   [],"χ²=4;α=0.05时认为有关联,α=0.01时没有充分证据认为有关联",
   "列联表四格依次30、20、20、30,n=100,χ²=100·(900-400)²/(50·50·50·50)=4。α=0.05时4>3.841,推断零假设不成立,认为有关联,犯错误概率不大于0.05;α=0.01时4<6.635,没有充分证据推断零假设不成立,可以认为两者独立。与原答案一致。",
   TM3+["独立性检验","小概率值","解答题","考点匹配"],CKI,SM+" 38.4例3"),
  Q(4,"解答",10,"把上题调查规模缩小一半,列联表四格分别为15、10、10、15,比例与上题完全相同。依据α=0.05的独立性检验,结论还一样吗?(临界值x0.05=3.841)",
   [],"χ²=2<3.841,没有充分证据认为有关联,结论与上题不同",
   "n=50,χ²=50·(225-100)²/(25·25·25·25)=2<3.841,没有充分证据推断零假设不成立,可以认为两者独立。四格同乘二分之一时χ²也乘二分之一,样本量减小使证据不足,结论不同。与原答案一致。",
   TM3+["样本量影响","独立性检验","解答题","考点匹配"],CKI,SM+" 38.4例4"),
  Q(5,"解答",10,"二乘二列联表中a=40、b=10、c=30、d=20。求χ²(保留三位小数),并依据α=0.05的独立性检验判断能否认为两个变量有关联。(临界值x0.05=3.841)",
   [],"χ²约为4.762>3.841,能认为有关联,犯错误概率不大于0.05",
   "n=100,ad-bc=800-300=500,χ²=100·500²/(50·50·70·30)约为4.762>3.841,推断零假设不成立,能认为两个变量有关联,犯错误的概率不大于0.05。与原答案一致。",
   TM3+["卡方计算","独立性检验","解答题","考点匹配"],CKI,SM+" 38.6自测5"),
  Q(6,"解答",10,"某列联表四格为60、40、40、60。求χ²,并依据α=0.005的独立性检验判断能否认为两个变量有关联。(临界值x0.005=7.879)",
   [],"χ²=8>7.879,能认为有关联,犯错误概率不大于0.005",
   "n=200,ad-bc=3600-1600=2000,χ²=200·2000²/(100·100·100·100)=8>7.879,推断零假设不成立,能认为两个变量有关联,犯错误的概率不大于0.005。与原答案一致。",
   TM3+["卡方计算","样本量","独立性检验","解答题"],CKI,SM+" 38.6自测6")],
 "mock-2026-contingency-independence-math")

TM4 = ["必修第二册·第四章 统计", "统计"]
CKS = ["分层随机抽样", "分层抽样的样本量分配与总体估计", "抽样方法的选择与辨析"]
# ---- 数学3 随机抽样与数字特征 (必修二第四章) ----
paper("2026-sampling-statistics-math.json", "数学专项·随机抽样与样本数字特征（必修二第四章）", "高一",
 "https://www.yeyulingfeng.com/wendang/91620360.html", "公开网页", "全国", 2026, 40, 29, "数学",
 "公开免费源专项(补必修二第四章59/169):公开预览前10页例题/练习共5题,逐题独立复算与原答案一致入库;"
 "跳过明示:随机数表题起始位置未刊、条形图题图数据未刊、练习4题干年级误印、直方图题小矩形高度未刊,均不编造。总分29、时长40分钟为专项推定明示。来源:" + SY,
 [Q(1,"多选",6,"(多选)某学校高三年级学生有500人,其中男生320人、女生180人。现采用分层抽样的方法抽取样本观测身高(单位:cm),计算得男生样本均值为174、方差为16,女生样本均值为164、方差为30。下列说法正确的是（　）",
   ["A. 如果抽取25人作为样本,则样本中男生有16人","B. 该校全体高三学生的身高均值为171",
    "C. 抽取的样本的方差为44.08","D. 如果男、女样本量都是25,则总样本均值和方差可作为总体均值和方差的估计值"],"AC",
   "抽样比25/500,男生抽320·25/500=16人,A正确。总体均值估计为(320·174+180·164)/500=170.4,B错误。合并方差=[320·(16+3.6²)+180·(30+6.4²)]/500=44.08,C正确。男女生各25人未按比例分层,代表性差,D错误。选AC,与原答案一致。",
   TM4+["分层抽样","合并均值方差","多选题","考点匹配"],CKS+["两组数据数字特征的比较"],SY+" 题型一例1"),
  Q(2,"单选",5,"某工厂生产甲、乙、丙三种不同型号的产品,产量分别为80件、60件、60件。为检验产品质量,现按分层抽样的方法从以上所有产品中抽取50件进行检验,则应从丙型号产品中抽取（　）",
   ["A. 10件","B. 15件","C. 20件","D. 30件"],"B",
   "抽样比为50/(80+60+60)=1/4,丙型号抽取60·1/4=15件。选B,与原答案一致。",
   TM4+["分层抽样","抽样比","单选题","考点匹配"],CKS,SY+" 题型一第2题"),
  Q(3,"多选",6,"(多选)下列情况不适合抽样调查的有（　）",
   ["A. 调查一个县各村的粮食播种面积","B. 了解一批炮弹的杀伤直径",
    "C. 了解高三(1)班40名学生在校一周内的消费","D. 调查一批鱼苗的生长情况"],"AC",
   "A、C范围明确且可逐一调查,宜全面调查,不适合抽样调查;B具有破坏性、D总体数量大,宜抽样调查。选AC,与原答案一致。",
   TM4+["抽样调查","全面调查","多选题","考点匹配"],["获取数据的基本途径","抽样方法的选择与辨析"],SY+" 题型一练习1"),
  Q(4,"多选",6,"(多选)在分层随机抽样中,每个个体等可能地被抽取,下列说法错误的是（　）",
   ["A. 每层的个体数必须一样多","B. 每层抽取的个体数相等",
    "C. 每层抽取的个体数可以不一样多,但须按各层个体数占总体容量的比例分配",
    "D. 只要抽取的样本量一定,每层抽取的个体数没有限制"],"ABD",
   "按比例分层时各层容量与抽取数均可不同,但抽取数须与层容量成比例,故A、B、D错误,C正确。本题选错误说法,选ABD,与原答案一致。",
   TM4+["分层抽样","等可能","多选题","考点匹配"],CKS,SY+" 题型一练习2"),
  Q(5,"多选",6,"(多选)某产品售后服务中心选取20个工作日,记录每个工作日接到客户服务电话的数量(单位:次):63、38、25、42、56、48、53、39、28、47、45、52、59、48、41、62、48、50、52、27。则这组数据的（　）",
   ["A. 众数是48","B. 中位数是48","C. 极差是37","D. 5%分位数是25"],"AB",
   "48出现3次最多,众数48,A正确。排序后第10、11位均为48,中位数48,B正确。极差63-25=38,C错误。20·5%=1为整数,5%分位数取第1、2位平均数26,D错误。选AB,与原答案一致。",
   TM4+["众数中位数","极差","百分位数","多选题"],["百分位数的概念与求法","众数、中位数、平均数","极差、方差与标准差"],SY+" 题型四练习16")],
 "mock-2026-sampling-statistics-math")

CKV = ["极差、方差与标准差", "两组数据数字特征的比较", "用样本估计总体的数字特征综合题"]
CKPCT = ["百分位数的概念与求法", "用样本的百分位数估计总体"]
# ---- 数学4 方差与百分位数 ----
paper("2026-variance-percentile-math.json", "数学专项·方差与百分位数（必修二第四章）", "高一",
 "https://www.yeyulingfeng.com/wendang/91620360.html", "公开网页", "全国", 2026, 40, 35, "数学",
 "公开免费源专项(补必修二第四章59/169):公开预览例题/练习与公开讲义直方图例题共6题,逐题独立复算与原答案一致入库,图依赖题重绘SVG;"
 "跳过明示:公式变量截断题、原答案未刊题、直方图高度未刊题,均不编造。总分35、时长40分钟为专项推定明示。来源:" + SY,
 [Q(1,"单选",5,"在高三某次模拟考试中,甲班40人数学平均分70、方差5,乙班60人平均分80、方差8。则两个班所有学生数学成绩的方差为（　）",
   ["A. 6.5","B. 13","C. 30.8","D. 31.8"],"C",
   "总平均分为(40·70+60·80)/100=76。合并方差=[40·(5+6²)+60·(8+4²)]/100=(1640+1440)/100=30.8。选C,与原答案一致。",
   TM4+["合并方差","平均数","单选题","考点匹配"],CKV,SY+" 题型五例10"),
  Q(2,"填空",5,"已知一组数据1、2、a、4、5的平均数为3,则这组数据的方差为________。",
   [],"2",
   "由平均数得(1+2+a+4+5)/5=3,a=3。方差=[(1-3)²+(2-3)²+0+(4-3)²+(5-3)²]/5=10/5=2。与原答案一致。",
   TM4+["平均数","方差计算","填空题","考点匹配"],CKV,SY+" 题型五练习23"),
  Q(3,"单选",5,"有一组样本数据:56、62、63、63、65、66、68、69、71、74、76、76、77、78、79、79、82、85、87、88、95、98,则其25%分位数与75%分位数的和为（　）",
   ["A. 144","B. 145","C. 148","D. 153"],"C",
   "共22个数据。22·25%=5.5,25%分位数为第6个数据66;22·75%=16.5,75%分位数为第17个数据82。两者和为148。选C,与原答案一致。",
   TM4+["百分位数","四分位数","单选题","考点匹配"],CKPCT,SY+" 题型七例13"),
  Q(4,"单选",5,"足球世界杯连续八届进球总数依次为141、171、161、147、145、171、169、172,则进球总数的第一四分位数是（　）",
   ["A. 145","B. 146","C. 147","D. 166"],"B",
   "排序得141、145、147、161、169、171、171、172。8·25%=2为整数,第一四分位数取第2、3个数据平均数(145+147)/2=146。选B,与原答案一致。",
   TM4+["第一四分位数","百分位数","单选题","考点匹配"],CKPCT,SY+" 题型七练习33"),
  Q(5,"填空",5,"在某次数学测验中,5位学生成绩分别为70、85、t、82、75,平均成绩为81,则他们成绩的75%分位数为________。",
   [],"85",
   "由平均数得t=81·5-70-85-82-75=93。排序70、75、82、85、93,5·75%=3.75,75%分位数为第4个数据85。与原答案一致。",
   TM4+["平均数","百分位数","填空题","考点匹配"],CKPCT+["众数、中位数、平均数"],SY+" 题型七练习35"),
  Q(6,"解答",10,"如图,某校100名学生一次数学测试成绩频率分布直方图按组距10分组,各组中点横坐标依次为55、65、75、85、95,对应小矩形面积依次为0.05、0.15、0.40、0.30、0.10。求这100名学生成绩的平均数、众数、中位数。",
   [],"平均数77.5分,众数75分,中位数77.5分",
   "平均数=55·0.05+65·0.15+75·0.40+85·0.30+95·0.10=77.5。面积最大组为70至80,众数取组中点75。前两组面积和0.20,中位数在70至80组内,还需面积0.30,对应长度0.30/0.40·10=7.5,中位数为77.5。与原答案一致。",
   TM4+["频率分布直方图","平均数众数中位数","解答题","考点匹配"],
   ["频率分布表与频率分布直方图","频率分布直方图的读图与计算（众数、中位数、平均数估计）","众数、中位数、平均数"],
   "教师备课助手公开讲义《概率与统计》http://hzj-lesson.github.io/lessons/1189.html 重点一例题",FIG_HIST)],
 "mock-2026-variance-percentile-math")

SP = "多练网公开全文《第18章·闭合电路欧姆定律》https://www.iduolian.com/hs-physics/21-closed-circuits/"
TP = ["必修第三册·第十二章 电能 能量守恒定律", "闭合电路欧姆定律"]
CKE = ["电动势的物理意义与定义式 E=W非/q", "电动势与电压的区别"]
CKC = ["闭合电路欧姆定律 I=E/(R+r) 及能量守恒推导", "路端电压 U=E−Ir 与外电阻的函数关系"]
# ---- 物理1 闭合电路 (第十二章) ----
paper("2026-closed-circuit-physics.json", "物理专项·闭合电路欧姆定律与电源功率（第十二章）", "高二",
 "https://www.iduolian.com/hs-physics/21-closed-circuits/", "公开网页", "全国", 2026, 60, 55, "物理",
 "公开免费源专项(补第十二章56/272):公开全文例题共6题,逐题独立复算与原答案一致入库,图依赖题重绘SVG;"
 "DOC985预览题因公式与图数据截断跳过明示。总分55、时长60分钟为专项推定明示。来源:" + SP,
 [Q(1,"单选",5,"关于电源电动势的物理意义与它和两极电压的区别,下列说法正确的是（　）",
   ["A. 电源的电动势就是接在电源两极间的电压表的示数",
    "B. 电动势越大的电源,非静电力把1C正电荷从负极移到正极做的功越多",
    "C. 外电路的电阻越大,电源的电动势越大",
    "D. 电动势和电压的单位都是伏特,所以它们是同一个物理量"],"B",
   "由E=W非/q,q=1C时非静电力做功数值等于E,B正确。接通电路时电压表测路端电压,小于E,A错误;电动势由电源本身决定,C错误;两者做功来源与能量转化方向不同,D错误。选B,与原答案一致。",
   TP+["电动势","概念辨析","单选题","考点匹配"],CKE,SP+" 18.2例1"),
  Q(2,"解答",10,"某手机电池标有3.7V、4000mA·h。(1)这块电池充满后储存多少电能?(2)手机待机平均电流为20mA,充满一次能待机多长时间?",
   [],"(1)约5.3×10⁴J;(2)200h",
   "(1)电荷量q=4000×10⁻³A×3600s=1.44×10⁴C,储存电能W=Eq=3.7×1.44×10⁴J,约5.3×10⁴J。(2)t=q/I=4000mA·h/20mA=200h。与原答案一致。",
   TP+["电池容量","电能","解答题","考点匹配"],CKE+["电源总功率 P总=EI"],SP+" 18.2例2"),
  Q(3,"解答",10,"如图,电源电动势E=6V、内阻r=1Ω,R1=3Ω与R2=6Ω并联。求干路电流、路端电压和通过R1、R2的电流。",
   [],"干路电流2A,路端电压4V,通过R1电流约1.33A、R2约0.67A",
   "外电阻R=3×6/(3+6)Ω=2Ω,干路电流I=E/(R+r)=6/3A=2A,路端电压U=E-Ir=4V。支路电流I1=U/R1=4/3A约1.33A,I2=U/R2=2/3A约0.67A,两者和为2A。与原答案一致。",
   TP+["并联电路","路端电压","解答题","考点匹配"],CKC,SP+" 18.3例1",FIG_PAR),
  Q(4,"解答",10,"如图,电流表为理想电表。闭合开关S,电阻箱阻值调为4Ω时电流表示数1.0A;调为9Ω时示数0.50A。求电源的电动势和内阻。",
   [],"电动势5V,内阻1Ω",
   "两状态分别列E=1.0×(4+r),E=0.50×(9+r)。联立得4+r=4.5+0.5r,解得r=1Ω,E=5V。与原答案一致。",
   TP+["安阻法","电动势内阻","解答题","考点匹配"],CKC+["安阻法"],SP+" 18.3例2",FIG_BOX),
  Q(5,"解答",10,"如图,直线a是某电源的U-I图线,直线b是某定值电阻的U-I图线。求电源电动势、内阻和电阻阻值;把该电阻接在该电源两端,电路电流和路端电压各是多少?",
   [],"电动势6V,内阻2Ω,电阻4Ω;电流1A,路端电压4V",
   "图线a纵截距6V为电动势,横截距3A为短路电流,内阻r=6/3Ω=2Ω。图线b斜率即电阻R=6/1.5Ω=4Ω。两线交点为1A、4V,即工作电流1A、路端电压4V;公式I=6/(4+2)A=1A核对一致。与原答案一致。",
   TP+["U-I图像","工作点","解答题","考点匹配"],CKC+["电源的 U-I 图像","电源与定值电阻两图线交点的含义"],SP+" 18.3例3",FIG_UI),
  Q(6,"解答",10,"如图,电源电动势E=6V、内阻r=2Ω,滑动变阻器R最大阻值10Ω。(1)R调到多大时电源输出功率最大?最大值和此时效率各是多少?(2)R=8Ω时输出功率和效率各是多少?R还可以取什么值使输出功率与此相同?",
   [],"(1)R=2Ω时最大4.5W,效率50%;(2)2.88W,效率80%,另一阻值0.5Ω",
   "(1)纯电阻外电路R=r=2Ω时输出功率最大,Pmax=E²/(4r)=36/8W=4.5W,效率R/(R+r)=50%。(2)R=8Ω时I=0.6A,P出=I²R=2.88W,效率8/10=80%。同一输出功率两电阻满足乘积等于r²,另一阻值=4/8Ω=0.5Ω。与原答案一致。",
   TP+["最大输出功率","电源效率","解答题","考点匹配"],
   ["输出功率 P出=UI 随外电阻 R 的变化规律与图像","最大输出功率条件 R=r、Pmax=E²/(4r)","电源效率 η=P出/P总=R/(R+r) 及其随 R 的变化"],
   SP+" 18.5例1",FIG_PMAX)],
 "mock-2026-closed-circuit-physics")

SA = "多练网公开全文《第25章·磁场与安培力》https://www.iduolian.com/hs-physics/30-magnetic-field/"
TA = ["选择性必修第二册·第一章 安培力与洛伦兹力", "安培力"]
CKA = ["安培力的大小", "安培力的方向——左手定则", "安培力与电流方向、磁场方向的空间关系"]
# ---- 物理2 安培力 (选必二第一章) ----
paper("2026-ampere-force-physics.json", "物理专项·安培力的大小方向与平衡（选必二第一章）", "高二",
 "https://www.iduolian.com/hs-physics/30-magnetic-field/", "公开网页", "全国", 2026, 60, 55, "物理",
 "公开免费源专项(补选必二第一章38/182):公开全文例题共6题,逐题独立复算与原答案一致入库,图依赖题重绘SVG;"
 "真题汇编题因与存量真题可能重复跳过明示。总分55、时长60分钟为专项推定明示。来源:" + SA,
 [Q(1,"解答",10,"如图,在B=0.4T的匀强磁场中,一根长0.5m的直导线与磁场方向成30°角,导线和磁场都在纸面内,电流为2A且沿导线斜向右上,磁场水平向右。求导线所受安培力的大小和方向。",
   [],"0.2N,方向垂直纸面向里",
   "F=BILsin30°=0.4×2×0.5×0.5N=0.2N。安培力垂直于B与I所在平面,由左手定则方向垂直纸面向里。与原答案一致。",
   TA+["安培力公式","左手定则","解答题","考点匹配"],CKA,SA+" 25.5例1",FIG_ANGLE),
  Q(2,"解答",10,"判断下列三种情况中导线所受安培力的方向:(1)磁场垂直纸面向外,水平导线中电流向左;(2)磁场在纸面内竖直向上,水平导线中电流向右;(3)磁场水平向右,导线中电流也水平向右。",
   [],"(1)竖直向上;(2)垂直纸面向外;(3)不受力",
   "由左手定则:(1)磁感线向外穿入掌心、四指向左,拇指向上;(2)磁感线向上穿入掌心、四指向右,拇指向外;(3)电流与磁场平行,F=BILsin0°=0。与原答案一致。",
   TA+["方向判断","左手定则","解答题","考点匹配"],CKA,SA+" 25.5例2"),
  Q(3,"解答",10,"如图,一根导线弯成半径R=0.1m的半圆ab,放在B=0.5T、垂直纸面向里的匀强磁场中,半圆所在平面与磁场垂直,电流I=2A由a流向b。求半圆导线所受安培力的大小和方向。",
   [],"0.2N,方向垂直于ab向上",
   "弯曲导线有效长度为首尾连线直径ab,长0.2m,F=BI·2R=0.5×2×0.2N=0.2N。由左手定则,方向垂直于ab向上。与原答案一致。",
   TA+["有效长度","半圆导线","解答题","考点匹配"],CKA,SA+" 25.5例3",FIG_SEMI),
  Q(4,"单选",5,"关于磁电式电流表辐向磁场中线圈的受力与指针偏转,下列说法正确的是（　）",
   ["A. 线圈所在处的磁场是匀强磁场","B. 线圈转动时,两边所受安培力的大小随转角变化",
    "C. 线圈转过的角度与通过的电流成正比,所以表盘刻度均匀","D. 线圈中电流方向改变时,指针偏转方向不变"],"C",
   "铁芯与磁极间为辐向磁场,不是匀强磁场,A错误;线圈两边始终与磁场垂直,安培力大小不变,B错误;力矩与电流成正比、游丝阻力矩与转角成正比,转角与电流成正比,刻度均匀,C正确;电流反向安培力反向,D错误。选C,与原答案一致。",
   TA+["磁电式电流表","辐向磁场","单选题","考点匹配"],CKA+["磁电式电流表的工作原理"],SA+" 25.5例4"),
  Q(5,"解答",10,"如图,两根光滑平行金属导轨与水平面成37°角,间距L=0.5m,处在竖直向上的匀强磁场中,B=0.5T。质量m=0.2kg的导体棒垂直导轨放置,通电后恰好静止。求导体棒中电流的大小和方向。(g取10m/s²,sin37°=0.6,cos37°=0.8;图中为沿导体棒方向看的截面)",
   [],"电流6A,方向垂直纸面向里(按截面图视角)",
   "磁场竖直,安培力水平。平衡时安培力与重力、支持力构成三角形,F安=mgtan37°=2×0.75N=1.5N,I=F安/(BL)=1.5/(0.5×0.5)A=6A。安培力须水平指向斜面,由左手定则电流垂直纸面向里。与原答案一致。",
   TA+["导体棒平衡","倾斜导轨","解答题","考点匹配"],CKA+["安培力作用下导体的平衡问题"],SA+" 25.6例1",FIG_INCL),
  Q(6,"解答",10,"如图,光滑斜面倾角30°,质量m=0.1kg、长L=0.5m的导体棒水平放在斜面上,通以I=2A电流(截面图中垂直纸面向里)。要使导体棒静止,所加匀强磁场的磁感应强度最小是多少?方向如何?(g取10m/s²)",
   [],"最小0.5T,方向垂直斜面向上",
   "沿斜面方向列平衡,安培力沿斜面向上时最小,F安min=mgsin30°=0.5N,Bmin=F安min/(IL)=0.5/(2×0.5)T=0.5T。此时由左手定则,磁场方向垂直斜面向上。与原答案一致。",
   TA+["最小磁感应强度","平衡极值","解答题","考点匹配"],CKA+["安培力作用下导体的平衡问题"],SA+" 25.6例3",FIG_MINB)],
 "mock-2026-ampere-force-physics")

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
        idx["batch"] = ("v9.78 Lane C（2026-12-12，分支v978-mock-mathphys，基线237d90c）数学补缺4套/23题+物理补缺2套/12题："
          "成对数据相关性与线性回归6题、列联表与独立性检验6题（均选必三第三章70/211最缺）、"
          "随机抽样与样本数字特征5题、方差与百分位数6题（均必修二第四章59/169）、"
          "闭合电路欧姆定律与电源功率6题（第十二章56/272）、安培力的大小方向与平衡6题（选必二第一章38/182）；"
          "双验不一致/公式选项缺失跳过明示，绝不编造；"
          "checkpointTags逐个核2503二级考点原文，数学禁词0，figure gate通过。三镜像已同步。 | ") + idx.get("batch", "")
        idx["gaps"] = ["v9.78 Lane C数理：数学选必三第三章成对数据+12（相关回归6+独立性检验6）、必修二第四章统计+11（抽样5+方差百分位6）；"
          "物理第十二章闭合电路+6、选必二第一章安培力+6；跳过明示："
          "散点图四幅拓扑仅文字说明、随机数表起始位置未刊、条形图/直方图数据未刊、题干年级误印、公式变量截断、原答案未刊、真题汇编可能重复，均不编造。"] + idx.get("gaps", [])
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
