# -*- coding: utf-8 -*-
"""v9.63 Lane C 数学扩库: 4套/19题 (选必三第三章成对数据9 + 选必一第一章空间向量6 + 必修一第四章对数4)
来源均为 DOC985 公开预览解析版, 逐题独立复算+官方答案对照双验一致才入库;
公式脱落/图依赖/预览截断跳过明示. 向量法只用坐标运算与数量积, 法向量设 n=(x,y,z)
由 n·a=0, n·b=0 列方程组解出."""
import json, os, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]

def Q(no, typ, score, stem, options, answer, analysis, tags, ckpt, source):
    return dict(no=no, type=typ, score=score, stem=stem, options=options, answer=answer,
                analysis=analysis, tags=tags, checkpointTags=ckpt, source=source)

CH3 = "选择性必修第三册·第三章 成对数据的统计分析"
CH1 = "选择性必修第一册·第一章 空间向量与立体几何"
B14 = "必修第一册·第四章 指数函数与对数函数"

PAPERS = []

# ---------- 套1: 277001 成对数据能力提升B卷 ----------
src1 = "高中数学选修3第八章成对数据的统计分析（能力提升）B卷（解析版）（DOC985公开预览）"
qs1 = [
 Q(1,"单选",5,"两个变量有线性相关关系且残差的平方和等于0，则（　）",
   ["A. 样本点都在回归直线上","B. 样本点都集中在回归直线附近","C. 样本点比较分散","D. 不存在规律"],
   "A","残差是观测值与预测值之差；残差平方和为0意味着每个残差均为0，即每个样本点都落在回归直线上。选A。",
   [CH3,"残差","残差平方和","经验回归方程","概念辨析"],
   ["残差与决定系数 R²","一元线性回归模型与经验回归方程"], src1+"第1题"),
 Q(2,"单选",5,"某4A景区对重新开放后的月份x与该月游客的日平均人数y（单位：千人/天）进行了统计分析，得出下表数据：月份x依次为4、5、7、8，日平均人数y依次为1.9、3.2、t、6.1。若y与x线性相关，且求得其线性回归方程为 ŷ＝x－2，则表中t的值为（　）",
   ["A. 4.7","B. 4.8","C. 5","D. 无法确定"],
   "B","x的平均数为(4+5+7+8)/4＝6，y的平均数为(11.2+t)/4。经验回归直线必过样本中心(6，(11.2+t)/4)，代入 ŷ＝x－2 得(11.2+t)/4＝4，解得t＝4.8。选B。",
   [CH3,"经验回归方程","样本中心","回归直线过样本中心","平均数"],
   ["一元线性回归模型与经验回归方程","最小二乘法与回归系数的求法"], src1+"第2题"),
 Q(3,"单选",5,"已知数组(x₁，y₁)、(x₂，y₂)、…、(x₁₀，y₁₀)满足线性回归方程 ŷ＝b̂x＋â，则“(x₀，y₀)满足线性回归方程 ŷ＝b̂x＋â”是“x₀为x₁，x₂，…，x₁₀的平均数、y₀为y₁，y₂，…，y₁₀的平均数”的（　）",
   ["A. 充分不必要条件","B. 必要不充分条件","C. 充要条件","D. 既不充分也不必要条件"],
   "B","经验回归直线必过样本中心，即平均数点必满足回归方程，故后者能推出前者；但满足回归方程的点有无穷多，未必是样本中心，前者推不出后者。所以前者是后者的必要不充分条件。选B。",
   [CH3,"经验回归方程","样本中心","充分必要条件","逻辑判断"],
   ["一元线性回归模型与经验回归方程","最小二乘法与回归系数的求法"], src1+"第3题"),
 Q(4,"单选",5,"某医疗研究所为了检验某种血清能起到预防感冒的作用，把500名使用血清的人与另外500名未使用血清的人一年中的感冒记录作比较，利用列联表（两行两列）计算得χ²的观测值k≈3.918。附临界值表：P(χ²≥k₀)依次为0.150、0.100、0.050、0.025、0.010、0.005、0.001时，k₀依次为2.072、2.706、3.841、5.024、6.635、7.879、10.828。则作出“这种血清能起到预防感冒的作用”出错的可能性不超过（　）",
   ["A. 2.5%","B. 5%","C. 95%","D. 97.5%"],
   "B","观测值3.918大于临界值3.841而小于5.024，按小概率值α＝0.05的检验规则可推断两分类变量有关联，此推断犯错误的概率不大于0.05，即出错的可能性不超过5%。选B。",
   [CH3,"独立性检验","临界值","小概率值","列联表"],
   ["独立性检验的基本思想","χ² 的计算与临界值比较","独立性检验的规范答题流程"], src1+"第4题"),
 Q(6,"单选",5,"假设有两个分类变量X和Y，它们的可能取值分别为{x₁，x₂}和{y₁，y₂}，其列联表（两行两列）中四格频数依次记为a、b（第一行）与c、d（第二行）。对于以下数据，对同一样本能说明X和Y有关系的可能性最大的一组为（　）",
   ["A. a＝6、b＝7、c＝8、d＝9","B. a＝8、b＝6、c＝9、d＝7","C. a＝9、b＝8、c＝6、d＝8","D. a＝9、b＝8、c＝7、d＝6"],
   "C","同一样本量下|ad－bc|越大，χ²越大，两变量有关系的可能性越大。逐项计算：A为|54－56|＝2，B为|56－54|＝2，C为|72－48|＝24，D为|54－56|＝2，故C最大。选C。（注：原解析C项误算为30，复算应为24，不影响结论。）",
   [CH3,"列联表","独立性检验","ad与bc之差","分类变量"],
   ["分类变量与列联表","χ² 的计算与临界值比较","独立性检验的基本思想"], src1+"第6题"),
]
PAPERS.append(dict(
  pid="mock-2025-doc985-paired-data-ability-math", file="2025-doc985-paired-data-ability-math.json",
  title="高中数学选修3第八章成对数据的统计分析（能力提升）B卷（解析版）",
  url="https://www.doc985.com/doc/277001.html", grade="高二", province="全国（单元卷）",
  year=2025, duration=120, total=150, qs=qs1,
  note="DOC985公开预览解析版，逐题独立复算与官方答案对照双验一致后入库5题（第1、2、3、4、6题，补选择性必修第三册第三章成对数据/回归/独立性检验）；第6题官方解析|ad-bc|误算为30，复算为24，答案C不变已注明；跳过明示：第5题散点图图依赖、第7题起预览截断，均无法完整核实不编造；总分150、时长120分钟为推定明示，单选5分据卷面。"))

# ---------- 套2: 276975 专题8.1 成对数据的统计相关性 ----------
src2 = "高中数学选修3专题8.1成对数据的统计相关性（解析版）（DOC985公开预览）"
qs2 = [
 Q(1,"单选",5,"有五组变量：①汽车的重量和汽车每消耗1升汽油所行驶的平均路程；②平均日学习时间和平均学习成绩；③某人每日吸烟量和身体健康情况；④圆的半径与面积；⑤汽车的重量和每千米耗油量。其中两个变量成正相关的是（　）",
   ["A. ①③","B. ②④","C. ②⑤","D. ④⑤"],
   "C","②学习时间越长成绩一般越高、⑤车越重每千米耗油越多，均为正相关；①③为负相关；④半径与面积是确定的函数关系，不是相关关系。选C。",
   [CH3,"正相关","负相关","函数关系","相关关系辨析"],
   ["相关关系与函数关系的辨析","成对数据与散点图"], src2+"例1-1"),
 Q(3,"单选",5,"两个变量相关性越强，样本相关系数r（　）",
   ["A. 越接近于－1","B. 越接近于0","C. 越接近于1","D. 绝对值越接近1"],
   "D","样本相关系数r满足|r|≤1，|r|越接近1线性相关程度越强，|r|越接近0线性相关程度越弱；正负号只表示正、负相关方向。选D。",
   [CH3,"样本相关系数","相关性强弱","正负相关","概念辨析"],
   ["样本相关系数","相关系数的意义与相关性强弱判断"], src2+"例1-3"),
 Q(5,"单选",5,"对于样本相关系数r，下列说法中正确的是（　）",
   ["A. r越大，线性相关程度越强","B. |r|越小，线性相关程度越强","C. |r|越大，线性相关程度越弱，|r|越小，线性相关程度越强","D. |r|≤1，且|r|越接近1，线性相关程度越强，|r|越接近0，线性相关程度越弱"],
   "D","线性相关强弱由|r|决定：|r|越大越强、越小越弱，r的正负只表示方向，故A、B、C错误，D正确。选D。",
   [CH3,"样本相关系数","绝对值","相关性强弱","易错辨析"],
   ["样本相关系数","相关系数的意义与相关性强弱判断"], src2+"例1-5"),
 Q(7,"单选",5,"在建立两个变量y与x的回归模型中，分别选择了4个不同的模型，它们的相关指数R²如下，其中拟合最好的模型是（　）",
   ["A. 模型1的相关指数R²为0.98","B. 模型2的相关指数R²为0.80","C. 模型3的相关指数R²为0.50","D. 模型4的相关指数R²为0.25"],
   "A","决定系数（相关指数）R²越接近1，模型拟合效果越好；0.98最大，故模型1拟合最好。选A。",
   [CH3,"决定系数","相关指数","模型拟合","回归模型"],
   ["残差与决定系数 R²","一元线性回归模型与经验回归方程"], src2+"例1-7"),
]
PAPERS.append(dict(
  pid="mock-2025-doc985-paired-correlation-math", file="2025-doc985-paired-correlation-math.json",
  title="高中数学选修3专题8.1成对数据的统计相关性（解析版）",
  url="https://www.doc985.com/doc/276975.html", grade="高二", province="全国（专题练习）",
  year=2025, duration=60, total=100, qs=qs2,
  note="DOC985公开预览解析版，逐题独立复算与官方答案对照双验一致后入库4题（例1-1、1-3、1-5、1-7，补选择性必修第三册第三章相关关系与样本相关系数）；跳过明示：例1-2、1-4、1-6、1-8散点图图依赖，例1-9起预览截断，均无法完整核实不编造；总分100、时长60分钟、每题5分均为专题练习推定明示。"))

# ---------- 套3: 276315 1.4.1 空间向量位置关系A基础练 ----------
src3 = "高中数学选修1新教材精创1.4.1用空间向量研究直线、平面的位置关系（2）A基础练（解析版）（DOC985公开预览）"
qs3 = [
 Q(3,"单选",5,"（2020甘肃武威一中高二期末）空间直角坐标系中A(1，2，3)，B(－1，0，5)，C(3，0，4)，D(4，1，3)，则直线AB与CD的位置关系是（　）",
   ["A. 平行","B. 垂直","C. 相交但不垂直","D. 无法确定"],
   "A","AB＝(－2，－2，2)，CD＝(1，1，－1)，有AB＝－2CD，两直线方向向量共线；又C不在直线AB上（若在，则AC与AB共线，而AC＝(2，－2，1)与AB不成比例），故AB与CD平行。选A。",
   [CH1,"方向向量","共线向量","线线平行","坐标运算"],
   ["空间向量的坐标运算","用向量证明线线、线面、面面平行","方向向量与法向量"], src3+"第3题"),
 Q(4,"单选",5,"在正方体ABCD－A₁B₁C₁D₁中，点E、F分别在A₁D、AC上，且A₁E＝(2/3)A₁D，AF＝(1/3)AC，则（　）",
   ["A. EF至多与A₁D、AC之一垂直","B. EF⊥A₁D，EF⊥AC","C. EF与BD₁相交","D. EF与BD₁异面"],
   "B","以D为原点、DA、DC、DD₁所在直线为x、y、z轴建系，设棱长为1，则E(1/3，0，1/3)、F(2/3，1/3，0)，EF＝(1/3，1/3，－1/3)。DA₁＝(1，0，1)，EF·DA₁＝0；AC＝(－1，1，0)，EF·AC＝0，故EF⊥A₁D且EF⊥AC。又BD₁＝(－1，－1，1)＝－3EF，EF与BD₁平行，C、D错误。选B。",
   [CH1,"建系","数量积","线线垂直","正方体"],
   ["空间向量的数量积","数量积的坐标表示与夹角、距离","用向量证明线线、线面、面面垂直"], src3+"第4题"),
 Q(5,"多选",5,"已知v为直线l的方向向量，n₁、n₂分别为平面α、β的法向量（α、β不重合），那么下列说法中正确的有（　）",
   ["A. n₁∥n₂⇔α∥β","B. n₁⊥n₂⇔α⊥β","C. v∥n₁⇔l∥α","D. v⊥n₁⇔l⊥α"],
   "AB","两平面平行（垂直）等价于其法向量平行（垂直），A、B正确；v∥n₁等价于l⊥α，C错误；v⊥n₁等价于l∥α或l在α内，D错误。选AB。",
   [CH1,"法向量","方向向量","面面平行","面面垂直"],
   ["方向向量与法向量","用向量证明线线、线面、面面平行","用向量证明线线、线面、面面垂直"], src3+"第5题"),
 Q(6,"多选",5,"（2020全国高二课时练习）在菱形ABCD中，若PA是平面ABCD的法向量，则以下等式中一定成立的是（　）",
   ["A. PA·AB＝0","B. PC·BD＝0","C. PC·AB＝0","D. PA·CD＝0"],
   "ABD","PA⊥平面ABCD，故PA·AB＝0、PA·CD＝0，A、D成立；菱形对角线AC⊥BD，又BD⊥PA，AC与PA相交，故BD⊥平面PAC，从而PC·BD＝0，B成立；PC·AB＝(PA＋AC)·AB＝AC·AB，一般不为0，C不一定成立。选ABD。",
   [CH1,"法向量","数量积为零","菱形","线面垂直"],
   ["方向向量与法向量","空间向量的数量积","用向量证明线线、线面、面面垂直"], src3+"第6题"),
 Q(8,"填空",5,"已知A(0，1，0)，B(－1，0，－1)，C(2，1，1)，点P(x，0，z)，若PA⊥平面ABC，则点P的坐标为________。",
   [],"(-1,0,2)",
   "AB＝(－1，－1，－1)，AC＝(2，0，1)，PA＝(－x，1，－z)。PA⊥平面ABC等价于PA·AB＝0且PA·AC＝0，即x－1＋z＝0、－2x－z＝0，解得x＝－1、z＝2，故P(－1，0，2)。",
   [CH1,"线面垂直","数量积","坐标运算","方程组"],
   ["空间向量的坐标运算","用向量证明线线、线面、面面垂直","法向量的求法"], src3+"第8题"),
 Q(9,"填空",5,"已知矩形ABCD，AB＝1，BC＝a（a＞0），PA⊥平面ABCD，若在BC上只有一个点Q满足PQ⊥QD，则a的值等于________。",
   [],"2",
   "以A为原点、AB、AD、AP所在直线为x、y、z轴建系，设Q(1，x，0)、P(0，0，z)，则PQ＝(1，x，－z)，QD＝(－1，a－x，0)。PQ⊥QD即PQ·QD＝－1＋x(a－x)＝0，整理得x²－ax＋1＝0。Q只有一个等价于该方程有重根，判别式a²－4＝0，结合a＞0得a＝2。",
   [CH1,"建系","数量积","线线垂直","判别式"],
   ["空间向量的坐标运算","数量积的坐标表示与夹角、距离","用向量证明线线、线面、面面垂直"], src3+"第9题"),
]
PAPERS.append(dict(
  pid="mock-2025-doc985-space-vector-position-math", file="2025-doc985-space-vector-position-math.json",
  title="高中数学选修1新教材精创1.4.1用空间向量研究直线、平面的位置关系（2）A基础练（解析版）",
  url="https://www.doc985.com/doc/276315.html", grade="高二", province="全国（同步练习）",
  year=2025, duration=60, total=100, qs=qs3,
  note="DOC985公开预览解析版，逐题独立复算与官方答案对照双验一致后入库6题（第3、4、5、6、8、9题，补选择性必修第一册第一章空间向量；向量法只用坐标运算与数量积）；跳过明示：第1、2、7、10题向量坐标公式脱落，第11题起预览截断，均无法完整核实不编造；总分100、时长60分钟、每题5分均为同步练习推定明示。"))

# ---------- 套4: 275581 必修1第四章4.4.1对数函数课后精练 ----------
src4 = "高中数学必修1第四章4.4.1课后课时精练（DOC985公开预览）"
qs4 = [
 Q(1,"单选",5,"在对数式log₍ₓ₋₁₎(3－x)中，实数x的取值范围应该是（　）",
   ["A. 1＜x＜3","B. x＞1且x≠2","C. x＞3","D. 1＜x＜3且x≠2"],
   "D","对数式有意义需底数x－1＞0且x－1≠1、真数3－x＞0，解得1＜x＜3且x≠2。选D。",
   [B14,"对数式有意义","底数条件","真数条件","定义域"],
   ["对数的概念与常用对数、自然对数","对数函数的概念与定义域"], src4+"A级第1题"),
 Q(4,"单选",5,"某地为了抑制一种有害昆虫的繁殖，引入了一种以该昆虫为食物的特殊动物，已知该动物的繁殖数量y（只）与引入时间x（年）的关系为y＝a·log₂(x＋1)，若该动物在引入一年后的数量为100只，则第7年它们发展到（　）",
   ["A. 300只","B. 400只","C. 600只","D. 700只"],
   "A","x＝1时100＝a·log₂2＝a，得a＝100；x＝7时y＝100·log₂8＝300。选A。",
   [B14,"对数函数模型","待定系数","对数运算","实际应用"],
   ["对数函数的图像与性质","对数化简求值","对数的运算性质"], src4+"A级第4题"),
 Q(7,"填空",5,"已知函数f(x)＝log₂(x＋1)，若f(α)＝1，则α＝________。",
   [],"1","log₂(α＋1)＝1得α＋1＝2，解得α＝1。",
   [B14,"对数函数","函数值","对数方程","基础题"],
   ["对数函数的概念与定义域","对数方程与对数不等式","对数与指数的互化综合"], src4+"A级第7题"),
 Q(8,"填空",5,"集合A＝{1，log₂x}中的实数x的取值范围为________。",
   [],"(0,2)∪(2,+∞)",
   "log₂x有意义需x＞0；由集合元素互异性需log₂x≠1，即x≠2。故x的取值范围为(0，2)∪(2，＋∞)。",
   [B14,"对数有意义","集合互异性","取值范围","易错点"],
   ["对数的概念与常用对数、自然对数","元素的三性（确定性、互异性、无序性）","对数函数的概念与定义域"], src4+"A级第8题"),
]
PAPERS.append(dict(
  pid="mock-2025-doc985-log-function-math", file="2025-doc985-log-function-math.json",
  title="高中数学必修1第四章4.4.1课后课时精练",
  url="https://www.doc985.com/doc/275581.html", grade="高一", province="全国（同步练习）",
  year=2025, duration=45, total=100, qs=qs4,
  note="DOC985公开预览（含答案解析），逐题独立复算与官方答案对照双验一致后入库4题（A级第1、4、7、8题，补必修第一册第四章对数）；跳过明示：A级第2、3、5、6、9、10题与B级第1、2题公式/分式脱落无法完整核实，B级第3题起预览截断，均不编造；总分100、时长45分钟、每题5分均为课时精练推定明示。"))

def build(p):
    qs = []
    for q in p["qs"]:
        d = dict(q)
        d["id"] = p["pid"].upper() + "-%02d" % q["no"]
        d["paperId"] = p["pid"]; d["province"] = p["province"]
        d["subject"] = "数学"; d["year"] = p["year"]
        qs.append(d)
    return {"answerNote": p["note"] + " 来源：" + p["url"],
            "paper": {"id": p["pid"], "province": p["province"], "subject": "数学",
                      "year": p["year"], "duration": p["duration"], "totalScore": p["total"]},
            "questions": qs}

def main():
    # 双验数值断言
    assert abs((11.2 + 4.8) / 4 - 4) < 1e-9
    assert [abs(a*d-b*c) for a,b,c,d in [(6,7,8,9),(8,6,9,7),(9,8,6,8),(9,8,7,6)]] == [2,2,24,2]
    assert 100 * 3 == 300
    built = [(p, build(p)) for p in PAPERS]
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
            subj = sum(1 for q in d["questions"] if q["type"] in ("解答", "证明"))
            idx["papers"].append({
              "answerFile": {"filename": p["title"] + "（DOC985）", "sourceName": "DOC985",
                             "sourceUrl": p["url"], "url": None},
              "credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "grade": p["grade"], "id": p["pid"], "note": p["note"],
              "paperFile": {"filename": p["title"] + "（DOC985）", "sourceName": "DOC985",
                            "sourceUrl": p["url"], "url": None},
              "province": p["province"], "questionCount": n,
              "structure": {"objective": n - subj, "subjective": subj},
              "structuredFile": p["file"], "subject": "数学", "title": p["title"],
              "totalScore": p["total"], "year": p["year"]})
        tot = sum(len(d["questions"]) for _, d in built)
        idx["perSubject"]["数学"]["papers"] += len(built)
        idx["perSubject"]["数学"]["structured"] += tot
        idx["totals"]["papers"] += len(built)
        idx["totals"]["structuredPapers"] += len(built)
        idx["totals"]["structuredQuestions"] += tot
        idx["totals"]["searchIndexEntries"] += len(built)
        idx["version"] = idx.get("version", 0) + 1
        idx["updatedAt"] = "2026-12-12"
        idx["batch"] = ("v9.63 Lane C（2026-12-12，分支v963-mock-math，基线origin/main=0c4593f）数学专线按QUOTA-5000配额缺口"
          "新增4套/19题：成对数据能力提升B卷5题+专题8.1成对数据统计相关性4题（补选必三第三章回归/相关系数/独立性检验，"
          "第6题官方解析|ad-bc|误算30复算24答案不变注明）、1.4.1空间向量位置关系A基础练6题（补选必一第一章，"
          "向量法只用坐标运算与数量积）、必修一4.4.1对数函数课后精练4题（补必修一第四章对数）；"
          "DOC985公开预览解析版逐题独立复算+官方答案对照双验，公式脱落/图依赖/截断跳过明示，绝不编造；"
          "新题多标签平均>=4/题，checkpointTags挂2503二级考点原文；查重无重复。三镜像已同步。 | ") + idx.get("batch", "")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(idx, f, ensure_ascii=False, indent=2)
    for rel in PAPERS_INDEX:
        path = os.path.join(ROOT, rel)
        pi = json.load(open(path, encoding="utf-8"))
        if any(x["id"] == built[0][0]["pid"] + "-paper" for x in pi):
            continue
        for p, d in built:
            n = len(d["questions"])
            pi.append({"credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "filename": p["title"] + "（DOC985）", "grade": p["grade"],
              "id": p["pid"] + "-paper", "kind": "paper", "note": p["note"],
              "province": p["province"], "source": "DOC985", "sourceUrl": p["url"],
              "structure": {"objective": n, "subjective": 0}, "subject": "数学",
              "url": None, "year": p["year"]})
        with open(path, "w", encoding="utf-8") as f:
            json.dump(pi, f, ensure_ascii=False, indent=2)
    tags = [len(q["tags"]) for _, d in built for q in d["questions"]]
    print("total", sum(len(d["questions"]) for _, d in built),
          "tag avg", round(sum(tags) / len(tags), 2), "min", min(tags))
    for p, d in built:
        print(p["file"], len(d["questions"]))

if __name__ == "__main__":
    main()
