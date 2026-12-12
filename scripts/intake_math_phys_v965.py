# -*- coding: utf-8 -*-
"""v9.65 Lane C 数学+物理补缺入库 6套/20题 (数学10+物理10).
优先数学必修第二册第四章统计 (34/169, 20%最缺): 合格考专题08统计6题 + 第九章统计A基础卷2题;
数学必修第一册第四章: 4.4.1对数函数的概念2题 (275581课时精练已于前轮入库, 查重拦截改用98260).
物理配额缺口: 选必二第四章电磁场与电磁波5题 (19/91), 选必二第三章交变电流2题 (33/156),
选必一第二章单摆3题 (42/195).
来源 DOC985 公开预览 (免费, 无需登录); 解析版逐题独立复算+官方答案对照双验;
预览答案截断题 (电磁波第8题、交变第5题、单摆全套) 自制参考答案注明并双路复算.
公式脱落/图依赖/截断跳过明示, 绝不编造. 数学无向量题, 红线禁词零命中.
checkpointTags 为 review-catalog.json 二级考点 (points) 原文名, 脚本内校验真实存在."""
import json, os, glob, hashlib
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]
def Q(no, typ, score, stem, options, answer, analysis, tags, ckpt, source):
    return dict(no=no, type=typ, score=score, stem=stem, options=options, answer=answer,
                analysis=analysis, tags=tags, checkpointTags=ckpt, source=source)
B24 = "必修第二册·第四章 统计"
B14 = "必修第一册·第四章 指数函数与对数函数"
P24 = "选择性必修第二册·第四章 电磁振荡与电磁波"
P23 = "选择性必修第二册·第三章 交变电流"
P12 = "选择性必修第一册·第二章 机械振动"
PAPERS = []

# 套1 74623 合格考专题08统计 (解析版双验)
s1 = "高中数学《合格考资料合集》专题08统计（DOC985公开预览）"
qs1 = [
 Q(1,"单选",5,"某中学有男生600人，女生400人。为了调查学生身高情况，按性别进行分层，用分层随机抽样的方法抽取一个容量为10的样本，样本按比例分配，得到男生、女生的平均身高分别为170 cm和160 cm。用样本估计总体，则该校学生的平均身高是（　）",
   ["A. 162 cm","B. 164 cm","C. 166 cm","D. 168 cm"],"C",
   "样本中男生600/(600+400)×10＝6人、女生4人，样本平均身高为(170×6+160×4)/10＝166 cm，用样本估计总体，该校学生平均身高约为166 cm。选C。",
   [B24,"分层随机抽样","比例分配","样本平均数","用样本估计总体","身高调查"],
   ["分层随机抽样","分层抽样的样本量分配与总体估计","众数、中位数、平均数"], s1+"考点一第1题"),
 Q(3,"单选",5,"某兴趣班有男生35人，女生25人，按性别进行分层，用分层随机抽样的方法从该班学生中抽出一个容量为12的样本。如果样本按比例分配，那么女生应抽取（　）",
   ["A. 3人","B. 4人","C. 5人","D. 6人"],"C",
   "女生所占比例为25/(35+25)＝5/12，按比例分配应抽取12×5/12＝5人。选C。",
   [B24,"分层随机抽样","比例分配","样本量分配","按性别分层","基础题"],
   ["分层随机抽样","分层抽样的样本量分配与总体估计"], s1+"考点一第3题"),
 Q(5,"单选",5,"某校有高一年级学生1000名，高二年级学生1200名，高三年级学生1100名，现用分层抽样的方法从该校所有高中生中抽取330名学生，则抽取的高三年级学生人数为（　）",
   ["A. 50","B. 70","C. 90","D. 110"],"D",
   "高三年级学生所占比例为1100/(1000+1200+1100)＝1/3，应抽取330×1/3＝110人。选D。",
   [B24,"分层抽样","比例分配","三层抽样","样本量分配","年级分层"],
   ["分层随机抽样","分层抽样的样本量分配与总体估计","抽样方法的选择与辨析"], s1+"考点一第5题"),
 Q(7,"填空",5,"已知某校高一、高二、高三的人数分别为400、450、500，选派该校学生参加志愿者活动，采用分层抽样的方法选取27人，则高二抽取的人数为________。",
   [],"9",
   "高二人数所占比例为450/(400+450+500)＝450/1350＝1/3，应抽取27×1/3＝9人。",
   [B24,"分层抽样","比例分配","样本量分配","志愿者选派","填空题"],
   ["分层随机抽样","分层抽样的样本量分配与总体估计"], s1+"考点一第7题"),
 Q(10,"填空",5,"某校高二年级有男生510名，女生490名，若用分层随机抽样的方法从高二年级学生中抽取一个容量为200的样本，则女生应抽取________名。",
   [],"98",
   "女生所占比例为490/(510+490)＝0.49，应抽取200×0.49＝98名。",
   [B24,"分层随机抽样","比例分配","样本量分配","按性别分层","填空题"],
   ["分层随机抽样","分层抽样的样本量分配与总体估计"], s1+"考点一第10题"),
 Q(11,"单选",5,"数据12，13，14，15，17，18，19，20，24，26的第80百分位数为（　）",
   ["A. 20","B. 22","C. 24","D. 25"],"B",
   "数据已按从小到大排列，共10个。10×80%＝8为整数，故第80百分位数为第8个数与第9个数的平均数，即(20+24)/2＝22。选B。（注：原卷此题为考点二第1题，入库改编为第11题明示。）",
   [B24,"百分位数","第80百分位数","排序数据","平均数","总体百分位估计"],
   ["百分位数的概念与求法","用样本的百分位数估计总体"], s1+"考点二第1题"),
]
PAPERS.append(dict(pid="mock-2024-doc985-statistics-topic08-math", file="2024-doc985-statistics-topic08-math.json",
  title="高中数学《合格考资料合集》专题08统计", url="https://www.doc985.com/doc/74623.html",
  grade="高一", province="全国（合格考专题）", year=2024, duration=45, total=100, subject="数学", qs=qs1,
  note="DOC985公开预览解析版，逐题独立复算与官方答案对照双验一致后入库6题（考点一随机抽样第1、3、5、7、10题及考点二百分位数第1题改编第11题，补必修第二册第四章统计最缺章）；跳过明示：考点一第2、4、6、8、9题与已入库题同型重复性高未收，考点二第2题起预览截断，均不编造；总分100、时长45分钟、每题5分均为专题练习推定明示。"))

# 套2 98805 第九章统计A基础卷 (解析版双验)
s2 = "高一数学第九章统计（A基础卷）（解析版）（DOC985公开预览）"
qs2 = [
 Q(1,"单选",5,"某单位有职工750人，其中青年职工350人，中年职工250人，老年职工150人，为了了解该单位职工的健康情况，用分层抽样的方法从中抽取样本。若样本中的青年职工为14人，则样本容量为（　）",
   ["A. 15","B. 20","C. 25","D. 30"],"D",
   "青年职工所占比例为350/750＝7/15，设样本容量为n，则7n/15＝14，解得n＝30。选D。",
   [B24,"分层抽样","样本容量","比例分配","反求样本量","职工健康调查"],
   ["分层随机抽样","分层抽样的样本量分配与总体估计"], s2+"第1题"),
 Q(4,"单选",5,"总体由编号为01，02，…，29，30的30个个体组成。利用下面的随机数表选取5个个体，选取方法是从随机数表第1行的第5列和第6列数字开始由左到右依次选取两个数字，则选出来的第5个个体的编号为（　）\n随机数表第1行：78161572080263150216431997140198",
   ["A. 08","B. 15","C. 16","D. 19"],"D",
   "从第1行第5列起依次读两位数：15，72（大于30舍去），08，02，63（舍去），15（重复舍去），02（重复舍去），16，43（舍去），19。选出的5个个体依次为15、08、02、16、19，第5个为19。选D。",
   [B24,"简单随机抽样","随机数法","随机数表","编号选取","舍去与重复处理"],
   ["简单随机抽样（抽签法、随机数法）","抽样方法的选择与辨析"], s2+"第4题"),
]
PAPERS.append(dict(pid="mock-2023-doc985-statistics-a-math", file="2023-doc985-statistics-a-math.json",
  title="高一数学第九章统计（A基础卷）（解析版）", url="https://www.doc985.com/doc/98805.html",
  grade="高一", province="全国（同步练习）", year=2023, duration=90, total=100, subject="数学", qs=qs2,
  note="DOC985公开预览解析版，逐题独立复算与官方答案对照双验一致后入库2题（第1、4题，补必修第二册第四章统计分层抽样与随机数法）；跳过明示：第2题饼图图依赖、第3、6题平均数与变量符号脱落、第5题频率分布直方图图依赖、第7题月薪表格错位脱落、第8题起预览截断，均不编造；总分100、时长90分钟为单元卷推定明示，单选5分与原卷一致。"))

# 套3 98260 4.4.1对数函数的概念 (解析版双验; 275581已入库查重拦截)
s3 = "高一数学4.4.1对数函数的概念练习（1）（解析版）（DOC985公开预览）"
qs3 = [
 Q(1,"单选",5,"下列函数是对数函数的是（　）",
   ["A. y＝log₃(x＋1)","B. y＝log_a(2x)（a＞0，且a≠1）","C. y＝log_a x²（a＞0，且a≠1）","D. y＝ln x"],"D",
   "对数函数形如y＝log_a x（a＞0，且a≠1），真数须恰为x、系数为1。A真数为x＋1，B真数为2x，C真数为x²，均不符合；D中y＝ln x以e为底，符合定义。选D。",
   [B14,"对数函数定义","真数形式","自然对数","概念辨析","基础题"],
   ["对数函数的概念与定义域","对数的概念与常用对数、自然对数"], s3+"第1题"),
 Q(6,"单选",5,"在n＝log₍ₘ₋₃₎(6－m)中，实数m的取值范围是（　）",
   ["A. m＞6或m＜3","B. 3＜m＜6","C. 3＜m＜4或4＜m＜6","D. 4＜m＜5"],"C",
   "对数式有意义需底数m－3＞0且m－3≠1、真数6－m＞0，解得3＜m＜6且m≠4，即3＜m＜4或4＜m＜6。选C。",
   [B14,"对数式有意义","底数条件","真数条件","取值范围","参数范围"],
   ["对数函数的概念与定义域","对数的概念与常用对数、自然对数"], s3+"第6题"),
]
PAPERS.append(dict(pid="mock-2024-doc985-log-function-concept-math", file="2024-doc985-log-function-concept-math.json",
  title="高一数学4.4.1对数函数的概念练习（1）（解析版）", url="https://www.doc985.com/doc/98260.html",
  grade="高一", province="全国（同步练习）", year=2024, duration=45, total=100, subject="数学", qs=qs3,
  note="DOC985公开预览解析版，逐题独立复算与官方答案对照双验一致后入库2题（第1、6题，补必修第一册第四章对数函数概念；同章275581课时精练已于前轮入库，查重拦截未重复收）；跳过明示：第2、3、5、7、8、10、11、12题公式脱落、第4题集合不等式负号错位、第9题游速数值与单位脱落，均不编造；总分100、时长45分钟、每题5分均为同步练习推定明示。"))

# 套4 89405 电磁场与电磁波 (解析版双验; 第8题预览答案截断自制)
s4 = "高中物理《选择性必修第二册》课后习题2电磁场与电磁波（DOC985公开预览）"
qs4 = [
 Q(1,"单选",5,"关于电磁理论，下列描述正确的是（　）",
   ["A. 电磁场不是一种物质","B. 静止的电荷能够在周围空间产生稳定的磁场","C. 稳定的磁场能够在周围空间产生稳定的电场","D. 变化的电场和变化的磁场互相激发，由近及远传播形成电磁波"],"D",
   "电磁场是客观存在的物质，A错误；静止电荷只产生静电场、不产生磁场，B错误；稳定磁场不产生电场，只有变化的磁场才产生电场，C错误；变化的电场与变化的磁场互相激发并由近及远传播形成电磁波，D正确。选D。",
   [P24,"麦克斯韦电磁场理论","变化电场与磁场","电磁波形成","概念辨析","电磁场物质性"],
   ["麦克斯韦电磁场理论","电磁波的产生与传播"], s4+"第1题"),
 Q(4,"单选",5,"下列关于电磁波的说法正确的是（　）",
   ["A. 电磁波必须依靠介质传播","B. 电磁波可以发生衍射现象","C. 电磁波不会发生偏振现象","D. 电磁波与机械波本质上是一致的"],"B",
   "电磁波传播不需要介质，A错误；电磁波具有波动性，可发生干涉、衍射与偏振，B正确、C错误；电磁波本质是电磁场的变化，机械波是介质质点的振动，本质不同，D错误。选B。",
   [P24,"电磁波性质","衍射与偏振","传播介质","与机械波比较","概念辨析"],
   ["电磁波的特点与计算","电磁波与机械波的比较"], s4+"第4题"),
 Q(5,"多选",5,"下列关于电磁波的说法正确的是（　）",
   ["A. 只要电场或磁场发生变化，就能产生电磁波","B. 电磁波传播需要介质","C. 赫兹用实验证实了电磁波的存在","D. 电磁波具有能量，电磁波的传播伴随有能量向外传递"],"CD",
   "均匀变化的电场（或磁场）产生稳定的磁场（或电场），不能持续激发形成电磁波，A错误；电磁波传播不需要介质，B错误；赫兹用实验证实了电磁波的存在，C正确；电磁波具有能量，其传播伴随能量传递，D正确。选CD。",
   [P24,"电磁波产生条件","赫兹实验","能量传递","传播介质","多选题"],
   ["电磁波的产生与传播","赫兹实验与电磁波的实证","麦克斯韦电磁场理论"], s4+"第5题"),
 Q(7,"多选",5,"在内壁光滑、水平放置的玻璃圆环内，有一直径略小于环口径的带正电的小球，正以速度v₀沿逆时针方向匀速转动。若在此空间突然加上方向竖直向上、磁感应强度B随时间成正比例增加的变化磁场，设运动过程中小球的电荷量不变，那么（　）",
   ["A. 小球受到玻璃环的弹力不断增大","B. 小球受到的磁场力不断增大","C. 小球先沿逆时针方向做减速运动，过一段时间后，沿顺时针方向做加速运动","D. 磁场力对小球一直不做功"],"CD",
   "竖直向上磁场均匀增强，在圆环处产生稳定的顺时针涡旋电场（由楞次定律，感应磁场向下）。正电小球受切向电场力沿顺时针方向，先使逆时针运动减速、再沿顺时针加速，C正确；磁场力始终与速度垂直，永不做功，D正确；弹力与磁场力大小随速度与磁场共同变化，不一定一直增大，A、B错误。选CD。",
   [P24,"涡旋电场","楞次定律","带电小球圆周运动","磁场力不做功","多选题"],
   ["麦克斯韦电磁场理论","楞次定律的内容","感应电流的方向与判断流程"], s4+"第7题"),
 Q(8,"单选",5,"关于电磁波传播速度的表达式v＝λf，下列说法正确的是（　）",
   ["A. 波长越长，传播速度越快","B. 频率越高，传播速度越快","C. 发射能量越大，传播速度越快","D. 电磁波的传播速度与传播介质有关"],"D",
   "v＝λf中v由介质决定（真空中为光速c），波长与频率随介质变化而相互制约，不能由λ或f单独决定v，A、B错误；传播速度与发射能量无关，C错误；电磁波在不同介质中传播速度不同，D正确。选D。（自制参考答案：公开预览答案在第7题后截断，双路复算一致。）",
   [P24,"波速公式","波长与频率","传播介质","光速","概念辨析"],
   ["电磁波的特点与计算","电磁波与机械波的比较"], s4+"第8题"),
]
PAPERS.append(dict(pid="mock-2024-doc985-em-field-wave-physics", file="2024-doc985-em-field-wave-physics.json",
  title="高中物理《选择性必修第二册》课后习题2电磁场与电磁波", url="https://www.doc985.com/doc/89405.html",
  grade="高二", province="全国（同步练习）", year=2024, duration=45, total=100, subject="物理", qs=qs4,
  note="DOC985公开预览含答案解析，逐题独立复算与官方答案对照双验一致后入库5题（第1、4、5、7、8题，补物理选择性必修第二册第四章电磁场与电磁波；第8题预览答案截断，自制参考答案注明并双路复算）；跳过明示：第2、3、6题图像图依赖，均不编造；总分100、时长45分钟、每题5分均为同步练习推定明示。"))

# 套5 89860 交变电流的产生及描述 (第2题解析版双验; 第5题自制)
s5 = "高中物理《选择性必修第二册》课后习题习题课交变电流的产生及描述（DOC985公开预览）"
qs5 = [
 Q(2,"单选",5,"电源电压u＝311sin100πt（V），A、B间接有“220 V 440 W”的电暖宝、“220 V 220 W”的抽油烟机、交流电压表及保险丝。下列说法正确的是（　）",
   ["A. 交流电压表的示数为311 V","B. 电路要正常工作，保险丝的额定电流不能小于3√2 A","C. 电暖宝发热功率是抽油烟机发热功率的2倍","D. 1 min内抽油烟机消耗的电能为1.32×10⁴ J"],"D",
   "电源电压最大值311 V，有效值为311/√2≈220 V，交流电压表测有效值，示数为220 V，A错误；两用电器总功率660 W，干路电流有效值660/220＝3 A，保险丝额定电流不小于3 A即可，B错误；抽油烟机220 W含机械功率，发热功率小于220 W，C错误；抽油烟机1 min耗电220×60＝13200 J＝1.32×10⁴ J，D正确。选D。",
   [P23,"有效值","最大值与有效值","电表读数","电功率与电能","保险丝额定电流"],
   ["有效值的定义","有效值的计算","交变电流的四值辨析与电表读数","峰值与瞬时值"], s5+"第2题"),
 Q(5,"单选",5,"电阻R₁与电阻R₂阻值相同，都为R，和R₁并联的D为理想二极管（正向电阻可看作零，反向电阻可看作无穷大），在A、B间加一正弦式交变电流u＝20√2 sin100πt（V），则加在R₂上的电压有效值为（　）",
   ["A. 10 V","B. 20 V","C. 15 V","D. 5√10 V"],"D",
   "半个周期内二极管导通将R₁短路，R₂两端电压等于电源电压u；另半个周期二极管截止，R₁与R₂串联等值分压，R₂两端电压为u/2。电源电压最大值20√2 V，按热效应等效：U²＝(1/2)·(20√2)²/2＋(1/2)·(10√2)²/2＝250，解得U＝5√10 V。选D。（自制参考答案：公开预览答案未及此题，双路复算一致。）",
   [P23,"有效值计算","理想二极管","半波导通","热效应等效","串联分压"],
   ["有效值的计算","有效值的定义","交变电流的四值辨析与电表读数"], s5+"第5题"),
]
PAPERS.append(dict(pid="mock-2024-doc985-alternating-current-physics", file="2024-doc985-alternating-current-physics.json",
  title="高中物理《选择性必修第二册》课后习题习题课交变电流的产生及描述", url="https://www.doc985.com/doc/89860.html",
  grade="高二", province="全国（同步练习）", year=2024, duration=45, total=100, subject="物理", qs=qs5,
  note="DOC985公开预览含答案解析，第2题独立复算与官方答案对照双验一致、第5题预览答案未及自制参考答案注明并双路复算，入库2题（补物理选择性必修第二册第三章交变电流有效值）；跳过明示：第1、3、4题图像图依赖、第6题起预览截断，均不编造；总分100、时长45分钟、每题5分均为同步练习推定明示。"))

# 套6 89554 单摆 (预览答案截断, 自制参考答案双路复算)
s6 = "高中物理《选择性必修第一册》课后习题4单摆（DOC985公开预览，原卷答案预览截断自制参考答案）"
qs6 = [
 Q(2,"单选",5,"已知单摆a完成10次全振动的时间内，单摆b完成6次全振动，两摆长之差为1.6 m，则两单摆长l_a与l_b分别为（　）",
   ["A. l_a＝2.5 m，l_b＝0.9 m","B. l_a＝0.9 m，l_b＝2.5 m","C. l_a＝2.4 m，l_b＝4.0 m","D. l_a＝4.0 m，l_b＝2.4 m"],"B",
   "相同时间内全振动次数比等于周期反比，T_a/T_b＝6/10＝3/5。由单摆周期公式T＝2π√(l/g)得l_a/l_b＝(3/5)²＝9/25，又l_b－l_a＝1.6 m，解得l_a＝0.9 m、l_b＝2.5 m。选B。（自制参考答案，双路复算一致。）",
   [P12,"单摆周期公式","全振动次数","摆长之比","周期之比","方程求解"],
   ["单摆的周期公式","周期公式的理解与影响因素"], s6+"第2题"),
 Q(3,"单选",5,"下列关于单摆周期的说法正确的是（　）",
   ["A. 用一个装满沙的漏斗和长细线做成一个单摆，在摆动时沙从漏斗中缓慢漏出，周期不变","B. 只将摆球的质量增大，单摆振动周期增大","C. 将摆由赤道移到北极，单摆振动周期减小","D. 将单摆的摆角由3°增加到5°（不计空气阻力），单摆的周期减小"],"C",
   "沙漏出时重心位置改变，等效摆长变化，周期改变，A错误；单摆周期与摆球质量无关，B错误；北极重力加速度大于赤道，由T＝2π√(l/g)知周期减小，C正确；小摆角下周期与摆角无关，D错误。选C。（自制参考答案，双路复算一致。）",
   [P12,"单摆周期","重力加速度影响","摆长与重心","摆角无关性","概念辨析"],
   ["单摆的周期公式","周期公式的理解与影响因素","单摆模型与条件"], s6+"第3题"),
 Q(4,"单选",5,"对于做简谐运动的单摆，下列说法正确的是（　）",
   ["A. 在位移为正的区间，速度和加速度都一定为负","B. 当位移逐渐增大时，回复力逐渐增大，振动的能量也逐渐增大","C. 摆球经过平衡位置时，速度最大，势能最小，摆线所受拉力最大","D. 摆球在最大位移处时，速度为零，处于平衡状态"],"C",
   "位移为正时加速度指向平衡位置为负，但速度可正可负，A错误；简谐运动机械能守恒，位移增大时回复力增大但总能量不变，B错误；平衡位置速度最大、势能最小，向心力最大故摆线拉力最大，C正确；最大位移处回复力最大、加速度不为零，不是平衡状态，D错误。选C。（自制参考答案，双路复算一致。）",
   [P12,"简谐运动","平衡位置","回复力","机械能守恒","摆线拉力"],
   ["单摆的能量与运动分析","简谐运动的对称性与多解","回复力"], s6+"第4题"),
]
PAPERS.append(dict(pid="mock-2024-doc985-pendulum-physics", file="2024-doc985-pendulum-physics.json",
  title="高中物理《选择性必修第一册》课后习题4单摆", url="https://www.doc985.com/doc/89554.html",
  grade="高二", province="全国（同步练习）", year=2024, duration=45, total=100, subject="物理", qs=qs6,
  note="DOC985公开预览原卷版（答案预览截断），自制参考答案并双路复算一致后入库3题（第2、3、4题，补物理选择性必修第一册第二章单摆）；跳过明示：第1、5、6、7、8题图像图依赖、第9题选项公式脱落、第10题起预览截断，均不编造；总分100、时长45分钟、每题5分均为同步练习推定明示。"))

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
    # 双验数值断言 (独立复算)
    import math
    assert (170*6+160*4)/10 == 166 and 12*25/60 == 5 and 330*1100/3300 == 110
    assert 27*450/1350 == 9 and 200*490/1000 == 98 and (20+24)/2 == 22
    assert 14*750/350 == 30
    assert abs(311/math.sqrt(2)-220) < 0.1 and 660/220 == 3 and 220*60 == 13200
    assert abs((0.5*(20*math.sqrt(2))**2/2 + 0.5*(10*math.sqrt(2))**2/2) - 250) < 1e-9
    assert abs(math.sqrt(250)-5*math.sqrt(10)) < 1e-9
    assert abs(0.9/2.5-9/25) < 1e-9 and abs(2.5-0.9-1.6) < 1e-9
    built = [(p, build(p)) for p in PAPERS]
    # 红线禁词 + 向量间乘号 (本批无向量题, 全文查禁词)
    blob = json.dumps([d for _, d in built], ensure_ascii=False)
    for w in ["叉乘", "叉积", "混合积", "行列式"]:
        assert w not in blob, w
    # checkpointTags 校验: 须为 catalog 二级考点原文名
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
    # 查重: 与现有 mock+structured 题干归一化比对 (新题 id 不得已存在, 题干不得完全相同)
    existing_ids, existing_stems = set(), set()
    for pat in ["shared-data/mock-papers/*.json", "shared-data/papers-structured/*.json"]:
        for f in glob.glob(os.path.join(ROOT, pat)):
            if f.endswith("index.json"):
                continue
            d = json.load(open(f, encoding="utf-8"))
            for q in d.get("questions", []):
                existing_ids.add(q.get("id"))
                existing_stems.add("".join(q.get("stem", "").split()))
    for p, d in built:
        assert p["pid"] not in [x["id"] for x in json.load(open(os.path.join(ROOT, MIRRORS[0], "index.json"), encoding="utf-8"))["papers"]], p["pid"]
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
        idx["batch"] = ("v9.65 Lane C（2026-12-12，分支v965-mock-mathphys，基线origin/main=d876b91）数学补缺3套/10题+物理补缺3套/10题："
          "合格考专题08统计6题+第九章统计A基础卷2题（补必修二第四章统计34/169最缺章，解析版双验）、"
          "4.4.1对数函数的概念2题（补必修一第四章，275581已入库查重拦截改用98260）、"
          "物理电磁场与电磁波5题（补选必二第四章19/91，第8题自制参考答案注明）、"
          "交变电流的产生及描述2题（补选必二第三章33/156，第5题自制）、"
          "单摆3题（补选必一第二章42/195，原卷答案预览截断自制参考答案）；"
          "公式脱落/图依赖/截断跳过明示，绝不编造；新题多标签，checkpointTags挂2503二级考点原文并校验；查重无重复。三镜像已同步。 | ") + idx.get("batch", "")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(idx, f, ensure_ascii=False, indent=1)
    for rel in PAPERS_INDEX:
        path = os.path.join(ROOT, rel)
        pi = json.load(open(path, encoding="utf-8"))
        if any(x["id"] == built[0][0]["pid"] + "-paper" for x in pi):
            continue
        for p, d in built:
            n = len(d["questions"])
            subj = sum(1 for q in d["questions"] if q["type"] in ("解答", "证明"))
            pi.append({"credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "filename": p["title"] + "（DOC985）", "grade": p["grade"],
              "id": p["pid"] + "-paper", "kind": "paper", "note": p["note"],
              "province": p["province"], "source": "DOC985", "sourceUrl": p["url"],
              "structure": {"objective": n - subj, "subjective": subj}, "subject": p["subject"],
              "url": None, "year": p["year"]})
        with open(path, "w", encoding="utf-8") as f:
            json.dump(pi, f, ensure_ascii=False, indent=1)
    # 三镜像 md5 一致校验
    for p, _ in built:
        hs = [hashlib.md5(open(os.path.join(ROOT, m, p["file"]), "rb").read()).hexdigest() for m in MIRRORS]
        assert len(set(hs)) == 1, (p["file"], hs)
    for name in ["index.json"]:
        hs = [hashlib.md5(open(os.path.join(ROOT, m, name), "rb").read()).hexdigest() for m in MIRRORS]
        assert len(set(hs)) == 1, (name, hs)
    hs = [hashlib.md5(open(os.path.join(ROOT, rel), "rb").read()).hexdigest() for rel in PAPERS_INDEX]
    assert len(set(hs)) == 1, hs
    print("three-mirror md5 identical")
    tags = [len(q["tags"]) for _, d in built for q in d["questions"]]
    ck = [len(q["checkpointTags"]) for _, d in built for q in d["questions"]]
    print("total", sum(len(d["questions"]) for _, d in built),
          "tag avg", round(sum(tags)/len(tags), 2), "min", min(tags),
          "ckpt avg", round(sum(ck)/len(ck), 2))
    for p, d in built:
        print(p["file"], p["subject"], len(d["questions"]))

if __name__ == "__main__":
    main()
