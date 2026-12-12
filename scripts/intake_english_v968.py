#!/usr/bin/env python3
"""StudyBot v9.68 Lane A 英语扩库。基线 origin/main=6f8bf29。
优先最缺子类：影评1/调查报告2/读后感1/便条3/日记2/通知3/海报2/概要18（存量标签计数）。
新收6套公开免费来源：
1 江西2017三轮书面表达35（求学网7139）3题：旅游调查报告（原图数据据范文转录为表入题干，
非图依赖）+《蛙》读后感交流致歉信+节约型社会投稿。
2 江西2017三轮状语从句（求学网7139）25题：原页空缺下划线脱落已按选项位置恢复____明示。
3 广东天河2016特殊句式（查字典）15题：强调/倒装/省略/虚拟倒装；中间真题典例13题
为高考原题示例，跳过防与真题库重复明示。
4 菁优网书评/读后感2题：《雾都孤儿》读书交流+《狼来了》寓言读后感。
5 夜雨聆风2026二模读后续写汇编公开预览Passage1-3（芜湖/合肥/济南二模）3题；
预览后140页未展示不入明示。
6 调查报告+便条2题：星火英语学生兴趣调查（饼图数据据范文转录为表）+英语作文大全
Lynne提醒便条。
双验：逐题独立作答/要点复核与原答案对照一致才入；范文小瑕疵（pie chat/in they eyes等）
更正明示。图依赖题：本批无图依赖入库存（图表数据已转录为表）；影评新源质量差
（范文多语法错误/无题干）本轮未收明示。听力无。tags多标签，checkpointTags空。
三镜像+mock index+papers-index同步。用法: python3 scripts/intake_english_v968.py
"""
import json, os, collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source):
    return dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,
                analysis=analysis,tags=tags,source=source)
W=["应用文写作","书面表达","应用文"]
# ---- 1 江西书面表达35 ----
PAPERS.append(dict(
file="2017-jiangxi-writing35-english.json",pid="mock-2017-jiangxi-writing35-english",
province="江西省",year=2017,grade="高三",duration=60,totalScore=45,
title="2017届江西高三英语三轮专项冲刺专题检测卷35·书面表达3题",
sourceName="求学网",url="https://yingyu.7139.com/4841/11/62862.html",
note="求学网公开全文（含参考范文）入库3题补最缺子类调查报告/读后感：旅游问卷调查报告（原题图表未刊，图表数据据参考范文逐项转录为数据表写入题干，非图依赖、无需图示资产，明示）+《蛙》读后感交流致歉信+节约型社会投稿；范文逐题独立要点复核一致。每题15分、满分45分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"近来某网站对人们外出旅游的频率和目的进行了一次问卷调查，结果如下表（原题图表数据转录）。请根据图表提供的信息用英语写一篇短文，介绍此次调查结果，并谈谈你自己外出旅游的目的。词数不少于100个。文章的开头已经给出，不计入总词数。\n经常旅游 33%；偶尔旅游 近半数；很少旅游 21%。\n欣赏自然风光 48%；了解文化习俗 四分之一以上；参观名胜古迹 20%；购物 少部分人。\nRecently an online survey on traveling has been conducted. In the survey, people are asked about how often and why they travel, and the results are as follows.",
[],
"Recently an online survey on traveling has been conducted. In the survey, people are asked about how often and why they travel, and the results are as follows.\nChart 1 shows that 33% of the people often go traveling, the reason for which lies in the fact that they have enough time and money. Nearly half of the people do it now and then, while those who seldom go out to travel account for 21%.\nAs is shown in Chart 2, people travel for different reasons. The largest percentage of people, about 48%, put enjoying beautiful natural scenery in the first place for their travel. Over a quarter of them enjoy learning about culture and customs and 20% prefer to visit places of interest. Also there are a small number of people who travel mainly for shopping.\nAs for me, traveling is not only a good way to relax and enjoy myself but also a chance to broaden my horizons.",
"参考范文核对+独立要点复核一致：频率三档（33%/近半/21%）与目的四项（48%/四分之一以上/20%/少部分购物）全覆盖，末段个人目的（放松+开阔眼界）齐全；图表数据已转录入题干。",
W+["调查报告","问卷调查","图表作文","数据描述","旅游","百分比表达","个人观点","报告"],
"2017届江西高三三轮书面表达35第1题（求学网公开页）"),
Q(2,"写作·应用文",15,
"假设你是李华，你们学校的外教Mr. Hans组织英语小组同学周六下午去他公寓交流阅读莫言小说《蛙》Frog的读后感，你因故无法参加。请按下列要求用英语给他写一封不少于100个词的信件。内容应包括：\n1. 表示歉意；\n2. 解释缺席原因；\n3. 询问借阅讨论摘要的事宜。\nDear Mr. Hans,\n...\nBest wishes!\nYours,\nLi Hua",
[],
"Dear Mr. Hans,\nI really regret to say that I cannot attend the lecture to share thoughts about Frog by Mo Yan in your apartment this Saturday afternoon and I am writing this letter to express my deep regret.\nThe reason for my absence is that I have to meet an English teacher from Australia at the airport this Saturday afternoon. The plane is due to arrive then and it is impossible to re-arrange my time. It is really a pity that I will miss such a valuable opportunity to share my thoughts about Frog.\nI wonder if you could send me a summary of the discussion next Monday, for I believe it will be very interesting. I promise to return it quickly.\nI'm sorry for my absence and hope you can accept my apologies.\nBest wishes!\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：致歉/缺席原因（周六下午机场接澳大利亚英语教师）/借阅讨论摘要三要点全覆盖；范文lecture与题干交流活动略有出入按范文保留明示。",
W+["道歉信","致歉信","读后感","书评","读书交流","缺席说明","请求帮助","莫言《蛙》"],
"2017届江西高三三轮书面表达35第2题（求学网公开页）"),
Q(3,"写作·应用文",15,
"近日，多家饭店启动“光盘行动，从我做起”活动，鼓励顾客“减少舌尖上的浪费”。同时，餐后晒空盘在网络上也悄然流行，不少人以身为“光盘族”骄傲。作为一名中学生，请你以“How to Build an Economized Society”为题向报社投稿，号召大家在日常生活中勤俭节约，共同建设“节约型社会”。要点包括：\n1. 不浪费粮食；\n2. 日常生活中的节水、节电等；\n3. 发出呼吁和号召。\n注意：1. 词数不少于100个，短文标题、开头已为你写好，不计入总词数；2. 内容可适当发挥，注意行文连贯。\n参考词汇：光盘行动“clear your plate” campaign\nHow to Build an Economized Society\nOur government is aiming to build an “economized society”.",
[],
"How to Build an Economized Society\nOur government is aiming to build an “economized society”. I think it is every citizen's duty to work hard to achieve this goal.\nFirstly, we know that many restaurants have joined the “clear your plate” campaign against wasting food. We students should do the same in our daily life especially when having dinner with our friends and relatives. It is a virtue for us to do so. Secondly, make sure that the lights and all the other electric facilities are turned off when we finish our work and leave the room. Also it is important to form the habit of turning off the tap after it is used.\nIn a word, if we pay much attention to our everyday behavior and take action to reduce waste, we can make contributions to an economized society. Let's work together from now on!",
"参考范文核对+独立要点复核一致：不浪费粮食（光盘行动）/节水节电/发出呼吁三要点全覆盖。",
W+["投稿","倡议书","节约型社会","光盘行动","环境保护","勤俭节约","呼吁号召","新闻报道"],
"2017届江西高三三轮书面表达35第3题（求学网公开页）"),
]))
# ---- 2 江西状语从句25 ----
ADV=[
("(2017·贵州模拟) Tom, clean up the broken glass ____ someone walks on it.",["A. since","B. when","C. before","D. as"],"C","before意为以防、免得，引导时间状语从句。",["时间状语从句","before用法","祈使句"]),
("____ you told me in secret, I had heard nothing about it.",["A. While","B. Until","C. After","D. Since"],"B","until相当于before，表示直到……为止（句首省略Not）。",["时间状语从句","until用法"]),
("(2017·包头模拟) Hardly ____ our walk when it began to rain.",["A. we began","B. we had begun","C. had we begun","D. has we begun"],"C","hardly...when一……就……，主句过去完成时，hardly句首部分倒装。",["时间状语从句","hardly...when","倒装句","倒装","过去完成时"]),
("He was about to tell me the secret ____ someone patted him on the shoulder.",["A. as","B. until","C. while","D. when"],"D","be about to do...when...正要做……这时……固定句型。",["时间状语从句","be about to...when","固定句型"]),
("—Have you known each other for long?\n—Not very long, ____ we started to work in the company.",["A. after","B. before","C. when","D. since"],"D","现在完成时语境用since表示从……起到现在。",["时间状语从句","since用法","现在完成时"]),
("Jordan kept his illness from his opponents before the final game ____ they might know about it.",["A. now that","B. on condition that","C. for fear that","D. in order that"],"C","for fear that担心、唯恐，引导目的状语从句。",["目的状语从句","for fear that"]),
("(2017·西安模拟) —Don't look down upon Bob. He has his own advantages.\n—Oh, yes. ____ others are weak, he is strong.",["A. If","B. Where","C. When","D. Though"],"B","where引导地点状语从句，在别人弱的地方他强。",["地点状语从句","where引导"]),
("Take this box and put it ____ you can find enough space.",["A. whatever space","B. there where","C. wherever","D. where in which"],"C","wherever引导地点状语从句，无论哪里。",["地点状语从句","wherever引导"]),
("(2017·包头模拟) Although he was in poor health, Robert succeeded ____ other more famous engineers failed.",["A. which","B. that","C. what","D. where"],"D","where引导地点状语从句，表示succeeded发生的地点。",["地点状语从句","where引导","让步状语从句"]),
("____ he is not perfect in many aspects, I do actually quite like the man.",["A. As","B. If","C. While","D. Unless"],"C","while意为尽管、虽然，引导让步状语从句。",["让步状语从句","while用法"]),
("(2017·亳州模拟) ____ difficult and challenging the task may be, we must finish it on time, because there is a possibility ____ we'll be fired if we can't fulfill the task on time.",["A. Whatever; that","B. However; that","C. Whatever; which","D. However; as"],"B","however引导让步状语从句However+形容词+正常语序；that引导同位语从句说明possibility内容。",["让步状语从句","however引导","名词性从句","同位语从句"]),
("____ Mo Yan won the Nobel Prize in Literature, he still lives a simple and quiet life.",["A. Even if","B. As long as","C. On condition that","D. As if"],"A","even if即使，引导让步状语从句（原页年份标注有误已删去明示）。",["让步状语从句","even if"]),
("(2017·兰州模拟) —Do you still live in the countryside?\n—Yes. I don't want to leave the house, ____ it is very shabby.",["A. though","B. because","C. once","D. as"],"A","前后转折用though；as须倒装结构故排除。",["让步状语从句","though用法","倒装辨析"]),
("Paying to see that movie seems foolish ____ you can see it on television for free.",["A. before","B. though","C. when","D. once"],"C","when此处意为既然，引导让步状语从句。",["让步状语从句","when用法"]),
("(2017·南平模拟) ____ e-commerce worries some merchants, it contributes to the development of delivery industries.",["A. When","B. Unless","C. While","D. Until"],"C","while意为尽管，引导让步状语从句，一般放句首。",["让步状语从句","while用法","电子商务"]),
("He is welcome to come along, ____ he behaves himself.",["A. provided that","B. so far as","C. even if","D. in case"],"A","provided that相当于if，引导条件状语从句。",["条件状语从句","provided that"]),
("Steps must be taken ____ this kind of disaster will never happen again.",["A. because","B. even if","C. so that","D. as"],"C","so that引导目的状语从句。",["目的状语从句","so that"]),
("You had better book rooms at the hotel in advance ____ you should find no room on your arrival.",["A. so that","B. even if","C. in case","D. now that"],"C","in case以防、免得，引导目的状语从句。",["目的状语从句","in case"]),
("____ I have got a car, I don't get as much exercise as I used to.",["A. So long as","B. Even if","C. Now that","D. In case"],"C","now that既然、由于，符合逻辑关系。",["原因状语从句","now that"]),
("(2017·宁波模拟) All the novels in the list, ____ otherwise stated, are all available in this library.",["A. as","B. if","C. although","D. unless"],"D","unless除非，引导条件状语从句（省略结构）。",["条件状语从句","unless用法","省略句"]),
("(2017·榆林模拟) Don't serve water at meals ____ someone asks for it.",["A. if","B. while","C. unless","D. since"],"C","unless除非，相当于if...not。",["条件状语从句","unless用法"]),
("She was about to dish up ____ some guests came.",["A. while","B. when","C. as","D. until"],"B","was about to do sth. when...正要……这时……。",["时间状语从句","be about to...when","固定句型"]),
("(2017·西安模拟) We'll have a picnic in the park this Sunday ____ it rains or it's very cold.",["A. since","B. if","C. unless","D. until"],"C","unless除非下雨或很冷才不去。",["条件状语从句","unless用法"]),
("A book, ____ it arrives before you at the right moment, in the proper season, will change the course of all that follows.",["A. although","B. if","C. because","D. until"],"B","if引导条件状语从句。",["条件状语从句","if引导","阅读"]),
("(2017·西安模拟) As a result of the fog haze weather, nowadays many people are longing to live ____ the air is fresher.",["A. that","B. when","C. where","D. in which"],"C","where引导地点状语从句，在空气更新鲜的地方。",["地点状语从句","where引导","环境保护"]),
]
PAPERS.append(dict(
file="2017-jiangxi-adverbial-english.json",pid="mock-2017-jiangxi-adverbial-english",
province="江西省",year=2017,grade="高三",duration=30,totalScore=50,
title="2017届江西高三英语三轮专项冲刺专题检测卷11·句法第3讲状语从句25题",
sourceName="求学网",url="https://yingyu.7139.com/4841/10/62708.html",
note="求学网公开全文（含答案解析）入库25题补状语从句专项（时间/地点/让步/条件/目的/原因，含倒装与同位语从句联合1题）；原页空缺下划线脱落已按选项位置恢复____明示，第12题原页诺贝尔奖年份标注有误已删年份明示；变式训练3题未入。每题2分、满分50分、时长30分钟为专项推定明示。逐题独立作答与原答案对照一致。",
qs=[Q(i,"单项选择",2,s,o,a,"原答案核对+独立作答一致："+why,
["单项选择","词汇与语法","状语从句","连接词选择","单句语境"]+extra,
f"2017届江西高三三轮状语从句第{i}题（求学网公开页）")
for i,(s,o,a,why,extra) in enumerate(ADV,1)]))
# ---- 3 特殊句式15 ----
SPE=[
("____ she was standing and waiting for a bus that she caught sight of the former President Clinton.",["A. It was while","B. As soon as","C. While","D. During the time when"],"A","强调句型It was+被强调时间状语从句+that...，去掉It was...that句子成立。",["强调句","强调句型","时间状语从句"]),
("—You should have thanked the hostess before leaving.\n—I meant ____. But I couldn't find her when I was leaving.",["A. to do","B. to","C. doing","D. doing so"],"B","mean to表示本打算要做，省略不定式内容只保留to。",["省略句","不定式省略","mean to"]),
("____ can you expect to get a pay rise.",["A. With hard work","B. Although work hard","C. Only with hard work","D. Now that he works hard"],"C","only修饰状语置于句首，主句部分倒装can you expect。",["倒装句","倒装","only倒装","部分倒装"]),
("____ it with me and I'll see what I can do.",["A. When left","B. Leaving","C. If you leave","D. Leave"],"D","祈使句+and+陈述句，前半句用动词原形Leave。",["祈使句","祈使句加and","特殊句式"]),
("He is a man of few words, and seldom speaks until ____ to.",["A. spoken","B. speaking","C. to speak","D. spoke"],"A","状语从句省略主语与be动词，he与speak被动关系用过去分词spoken。",["省略句","状语从句省略","过去分词"]),
("____ she is not so healthy ____ she used to be?",["A. Why is it that; what","B. Why it is that; as","C. Why is it that; as","D. Why it is that; who"],"C","强调句特殊疑问式Why is it that...?；healthy as she used to be用as。",["强调句","强调句型","特殊疑问句","比较结构"]),
("____, Franks never seems able to do the work satisfactorily.",["A. As hard he tries","B. Try hard as he might","C. As hard as he tries","D. Try as hard as he might"],"B","as引导让步状语从句倒装：动词+副词+as+主语+助动词。",["倒装句","倒装","as让步倒装","让步状语从句"]),
("Wasn't it until Michael ran into me ____ he recognized I was once his partner?",["A. then","B. when","C. which","D. that"],"D","not...until强调句一般疑问式Wasn't it until...that...?。",["强调句","强调句型","not until强调","一般疑问句"]),
("Little ____ about her own safety, though she was in great danger herself.",["A. did Rose care","B. Rose did care","C. Rose does care","D. does Rose care"],"A","否定词little句首部分倒装，结合过去语境did Rose care。",["倒装句","倒装","否定词倒装","部分倒装"]),
("I've tried very hard to improve my English, but by no means ____ with my progress.",["A. the teacher is not satisfied","B. is the teacher not satisfied","C. the teacher is satisfied","D. is the teacher satisfied"],"D","否定短语by no means句首部分倒装，且本身含否定不再加not。",["倒装句","倒装","by no means","部分倒装"]),
("—____ you got the news that the rocket was sent up successfully?\n—From the radio.",["A. How was it that","B. How it was that","C. What was it that","D. What it was that"],"A","强调句特殊疑问式How was it that...?，答语From the radio表方式。",["强调句","强调句型","特殊疑问句"]),
("—What's all that noise?\n—Just in front of the bus ____ an injured man, all covered with blood.",["A. where lies","B. lies","C. does lie","D. lying is"],"B","地点介词短语句首、主语为名词，完全倒装lies an injured man。",["倒装句","倒装","完全倒装","地点状语"]),
("For a moment nothing happened, and then ____ all shouting together.",["A. voices had come","B. came voices","C. voices would come","D. did voices come"],"B","then句首谓语come、主语名词，完全倒装came voices。",["倒装句","倒装","完全倒装","then倒装"]),
("____ it rain tomorrow, we would have to cancel the football match.",["A. Were","B. Would","C. Will","D. Should"],"D","将来虚拟If it should rain省略if，should提前倒装，兼虚拟语气。",["倒装句","倒装","虚拟语气","省略if倒装","条件状语从句"]),
("When people cut down big trees, new trees should be planted. ____ they will have no trees to cut down in the future.",["A. If not","B. If so","C. If no so","D. If don't"],"A","if not如果不、不然，省略句。",["省略句","if not","条件状语从句","环境保护"]),
]
PAPERS.append(dict(
file="2016-tianhe-special-english.json",pid="mock-2016-tianhe-special-english",
province="广东省广州市天河区",year=2016,grade="高三",duration=30,totalScore=30,
title="2016届广东天河区重点高中高考英语专题训练·特殊句式15题",
sourceName="查字典英语网",url="https://yy.chazidian.com/mip/show-233413/",
note="查字典公开全文（含解析）入库15题补强调句/倒装/省略/虚拟倒装（前置练习6题+新题预测9题）；中间真题典例13题为高考原题示例，跳过防与真题库重复明示。每题2分、满分30分、时长30分钟为专项推定明示。逐题独立作答与原解析答案对照一致。",
qs=[Q(i,"单项选择",2,s,o,a,"原解析核对+独立作答一致："+why,
["单项选择","词汇与语法","特殊句式","单句语境"]+extra,
f"2016届广东天河区特殊句式专题第{i}题（查字典公开页）")
for i,(s,o,a,why,extra) in enumerate(SPE,1)]))
# ---- 4 菁优书评读后感2 ----
PAPERS.append(dict(
file="2026-writing-book-review2-english.json",pid="mock-2026-writing-book-review2-english",
province="全国（写作专项）",year=2026,grade="高三",duration=40,totalScore=30,
title="书评/读后感写作2题：《雾都孤儿》读书交流+《狼来了》寓言读后感（菁优网公开页）",
sourceName="菁优网",url="https://www.jyeoo.com/shiti/110f0cd5-a115-4215-5385-7f3c67069925",
note="菁优网公开页（题干+参考答案完整）入库2题补书评/读后感最缺子类：《雾都孤儿》读书交流（范文中作品情况/故事梗概/读后感标注已保留）+《狼来了》寓言读后感（第二题来源https://www.jyeoo.com/shiti/c107edb3-c15d-4115-b75c-e52550b3f83d/）；范文逐题独立要点复核一致。每题15分、满分30分、时长40分钟为写作专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·应用文",15,
"假设你是李华，你们班下周一英语课要进行读书交流活动，要求每个同学介绍一篇自己最喜欢的外国文学作品。请你根据以下要点准备一篇短文，参加下周的交流活动。内容主要包括：\n1. 介绍作品的基本情况；\n2. 介绍作品的故事梗概；\n3. 谈谈你的读后感。\n注意：1. 词数120左右；2. 开头和结尾已给出，但不计入总词数。\nHello, everyone, I am very happy to share my favourite novel with you. ... Thank you!",
[],
"Hello, everyone, I am very happy to share my favourite novel with you.\nOliver Twist by Charles Dickens is a moving account of life for poor children in 19th century London. Oliver's mother dies while giving birth to him and he ends up in a workhouse. Oliver runs away to London where he is tricked into joining a gang of child thieves run by a man called Fagin. Oliver is eventually rescued by Mr Brownlow with whom he lives happily, while Fagin is arrested and put to death.\nDickens lived in great poverty when he was a boy and this might explain why the descriptions in Oliver Twist are so powerful. The characters are very well described and the story is extremely interesting. Oliver Twist is really one of Dickens's finest novels.\nThank you!",
"参考范文核对+独立要点复核一致：作品基本情况（狄更斯《雾都孤儿》）/故事梗概（济贫院—伦敦贼窝—获救）/读后感（描写有力、人物鲜明）三要点全覆盖。",
W+["书评","读后感","读书交流","外国文学","小说介绍","故事梗概","人物评价","演讲稿"],
"书评/读后感：《雾都孤儿》读书交流（菁优网公开页）"),
Q(2,"写作·应用文",15,
"假设你是李华，学校英文网站开设了“Your words”专栏，收集学生对寓言故事的读后感。以下是你小时候熟知的一则寓言故事，请根据故事内容写一篇英文读后感进行投稿。要点如下：\n（1）该故事的寓意；\n（2）怎样做一个诚信的学生（举例说明）；\n（3）你的看法（诚信的重要性）。\n注意：（1）词数100左右；（2）可适当增加细节以使行文连贯；（3）开头已为你写好。\nAlmost all of us heard the story “Here Comes the Wolf” when we were little kids. ...",
[],
"Almost all of us heard the story “Here Comes the Wolf” when we were little kids. What we can learn from the story is that we must be honest and telling a lie is terrible. As students, honesty is especially important. By giving honest answers to questions in the exam, not only can we learn about our own strengths and weaknesses in our study, but we can help our teachers evaluate our study as well. Therefore, we can make great progress in our study. Besides, we should finish our homework independently and return books when it is due. If we promise to do something, we should keep our word and try our best to do it well. As far as I'm concerned, honesty is a good virtue. People who are honest can always gain others' respect. A liar is always looked down upon and once you lie, people will never believe you even if you speak the truth. Only in an honest way are we able to make more friends and gain their cooperation to achieve our goals.",
"参考范文核对+独立要点复核一致：寓意（诚实、说谎可怕）/诚信学生举例（考试诚实、独立作业、按时还书、守诺）/诚信重要性三要点全覆盖；范文含not only倒装与Only倒装。",
W+["读后感","书评","寓言故事","诚信","投稿","观点论述","倒装句","道德品质"],
"书评/读后感：《狼来了》寓言读后感投稿（菁优网公开页）"),
]))
# ---- 5 读后续写3 ----
CONT_HEAD="阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\n"
PAPERS.append(dict(
file="2026-continuation-ermo-english.json",pid="mock-2026-continuation-ermo-english",
province="全国（写作专项）",year=2026,grade="高三",duration=90,totalScore=75,
title="2026年高考英语二模读后续写3题：芜湖奶奶竹编/合肥Ricky求学/济南爷爷象棋（夜雨聆风公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91430398.html",
note="夜雨聆风公开预览（专题08读后续写汇编共150页，公开展示前10页）入库Passage1-3共3题补读后续写：2026安徽芜湖二模（奶奶竹编）+安徽合肥二模（Ricky求学）+山东济南二模（爷爷象棋）；预览后140页未展示不入明示。范文逐题独立情节复核与段首句衔接一致。每题25分、满分75分、时长90分钟为专项推定明示。",
qs=[
Q(1,"写作·读后续写",25,CONT_HEAD+
"(2026·高三·安徽芜湖市·二模)\nIn summer, I stayed with Grandma in the village while my parents worked abroad. My friends back in the city hung out at malls and cinemas, but here the most exciting event was the weekly vegetable vendor's arrival. I often used my phone to look through my friends' city life posts, waiting for the day I would go back.\nGranny was a woman of few words. She spoke a thick dialect I could barely understand, so our exchanges were limited to short commands: “Eat.” “Sleep.” “Come inside.” I thought we had little in common, with no shared jokes or dreams, just a quiet bond between us.\nOne afternoon, after homework, I wandered into the backyard and found her sitting quietly under the old tree. She sat on a weathered stool, with a pile of smooth green bamboo strips beside her. Her rough, calloused hands moved nonstop — weaving, bending, locking. Curiosity made me crouch to watch, wondering how she turned the strips into beautiful works.\nWithout looking up, she gently pressed a fresh, soft bamboo strip into my palm. “Turn,” she said, her voice rough but steady. I tried my best to copy her movements, but the bamboo strip snapped in two at once. I took a deep breath and tried again, but it snapped once more. Frustration boiled over, and I threw the broken pieces to the ground angrily. “It's impossible! I'm no good at this!” I shouted, my face turning red with anger and embarrassment.\nI turned to storm away, but her hand shot out quickly and caught my wrist — firm, yet surprisingly gentle, as if she was afraid of hurting me. She shook her head slightly, showing no anger or disappointment, and slowly picked up a new bamboo strip. With a calm and patient look, she placed it in my hand again, nodding gently to signal me to try once more.\n注意：1. 续写词数应为150个左右；2. 请按如下格式作答。\nI hesitated, staring at the bamboo in my palm, unsure if I could avoid another failure.\n...\nThat quiet summer afternoon turned out to be a lesson I would never forget.\n...",
[],
"I hesitated, staring at the bamboo in my palm, unsure if I could avoid another failure. Seeing my hesitation, Grandma sat closer and demonstrated slowly step by step. Her rough fingers guided mine gently, teaching me how to bend the strip softly instead of forcing it. I calmed down and followed her moves carefully. Bit by bit, I grew less clumsy and finally wove a small simple bamboo basket. A faint warm smile spread across Grandma's face, which made my heart filled with pride and joy.\nThat quiet summer afternoon turned out to be a lesson I would never forget. I realized Grandma's silent patience held deep love for me. Before, I felt bored and lonely in the village, longing for city life. But weaving bamboo brought us close and let me understand her quiet kindness. From then on, I often stayed with her to learn weaving. I cherished the peaceful time with Grandma and treasured the simple warm bond between us deeply.",
"参考范文核对+独立情节复核一致：第一段奶奶手把手教、编成小竹篮；第二段读懂沉默的爱、珍惜相伴，与两段首句衔接自然。",
["读后续写","书面表达","写作","亲情","祖孙情","乡村生活","竹编","情感描写","成长感悟","记叙文"],
"2026安徽芜湖二模读后续写（夜雨聆风公开预览）"),
Q(2,"写作·读后续写",25,CONT_HEAD+
"(2026·高三·安徽合肥市·二模)\nRicky had finished school in his small hometown. Although his father hoped he would go on to study for a Master's degree, Ricky was determined to learn computer skills. At school, he had once watched a computer demonstration and was deeply impressed. From then on, he made up his mind to leave the town and go to the city.\nLife in the city was far from easy. Ricky's troubles began with finding a place to live. He looked at several rooms, but either the rent was too high or the place was too far from his training institute. At last, an elderly couple agreed to take him in. The room was small and poorly ventilated, but Ricky felt thankful because they also provided him with meals.\nRicky attended classes regularly, yet he found it hard to follow the instructor. He sat at the back of the classroom, kept his eyes on his notebook, and wrote down whatever he could understand. As soon as class was over, he would leave quietly without speaking to anyone. Later, he would borrow the books recommended by the instructor from the library and spend the evening trying to understand them. While his classmates relaxed and enjoyed themselves after class, Ricky stayed by himself. Though he longed to join them, he lacked the courage. As the days went by, he began to doubt his decision. More than once, he wished he had listened to his father and chosen further study instead.\nOne day, his father came to see him and found him looking miserable. Ricky could no longer hold back his feelings. He told his father that he wanted to give up and return home. After listening patiently, his father suggested that he talk to the instructor about his difficulties and try reading books written by local authors or in a language he could understand more easily.\n注意：1. 续写词数应为150左右；2. 请按如下格式作答。\nRicky decided to follow his father's advice.\n...\nWith growing confidence, Ricky started to challenge himself in new ways.\n...",
[],
"Ricky decided to follow his father's advice. The next day, he gathered his courage and went to talk to his instructor after class. He honestly shared his difficulties in keeping up with the lessons and his fear of falling behind. The instructor was very patient and gave him clear learning plans and useful learning materials. Following the suggestion, Ricky also borrowed some easier books related to computer skills. He kept studying every day and gradually found the knowledge easier to understand. Little by little, he no longer felt helpless or lonely.\nWith growing confidence, Ricky started to challenge himself in new ways. He began to sit closer in class and actively asked questions. He even tried to communicate with his classmates and formed small groups to discuss difficult points together. His hard work finally paid off. Soon, his grades improved greatly. He realized that choosing computer skills was not a mistake. With strong determination, he kept moving forward bravely, firmly believing a bright future was waiting for him.",
"参考范文核对+独立情节复核一致：第一段请教老师、换简易资料、跟上进度；第二段主动交流提问、成绩进步、坚定初心，与段首句衔接自然。",
["读后续写","书面表达","写作","求学挑战","父子情","坚持不懈","计算机技能","情感描写","成长感悟","记叙文"],
"2026安徽合肥二模读后续写（夜雨聆风公开预览）"),
Q(3,"写作·读后续写",25,CONT_HEAD+
"(2026·高三·山东济南市·二模)\nWhen Mum told me to stay with Grandpa for a couple of hours, I was extremely unwilling deep down. “He doesn't like me,” I said. “Oh, of course he likes you. He's just sad since Grandma passed away,” Mum replied. We drove straight to Grandpa's in an uncomfortable silence.\nAfter dropping me off at Grandpa's apartment, Mum headed to her appointment, promising to come to pick me up soon. Spotting me, Grandpa motioned for me to sit. We glanced up at each other now and then but didn't say anything. “Want to watch television?” he asked. I nodded. But nothing was on. Two minutes later, he turned the TV off. We sat there, Grandpa patting his legs restlessly, and me trying to find a comfortable position on his old, soft couch.\nSuddenly, I felt something hard on the floor beneath the couch. I reached down and pulled it out. It was a wooden box with fancy designs carved into the sides. “Chess?” I said, surprised. “Yeah, I used to play. Do you play?” Grandpa asked. “Never,” I answered. Grandpa fell quiet for a moment, staring at the window and still tapping his legs. Then he suggested that since we had time, he could teach me how to play. I agreed casually.\nGrandpa opened the box, a smell of wood polish rising from inside. He taught me about all the pieces and showed me how they moved: the king could move one square in any direction, and the game was won by trapping him; pawns (兵) moved straight forward; knights (马) moved in an L-shape and could leap over other pieces... I was amazed at how patient he was.\nWe practiced a bunch of times. He just corrected me and had me try again. Finally, when he was satisfied that I knew what to do with all the pieces, he said we were ready to play for real.\n注意：（1）续写词数应为150个左右；（2）请按如下格式作答。\nOur first game began and I played with full attention.\n...\nWe were really enjoying ourselves when Mum returned.\n...",
[],
"Our first game began and I played with full attention. I carefully moved each piece, recalling Grandpa's instructions, and even tried to trap his king. Grandpa smiled gently, sometimes nodding in approval when I made a good move. When I accidentally moved a pawn wrong, he didn't blame me but pointed it out softly and guided me to correct it. The room was no longer silent — we chatted quietly about the game, and I even heard Grandpa laugh for the first time that afternoon. I forgot my initial unwillingness and got totally absorbed in the chessboard.\nWe were really enjoying ourselves when Mum returned. She stood at the door, smiling in surprise as she saw us leaning over the chessboard, talking and laughing. “I see you two have made friends,” she said. Grandpa looked at me warmly and patted my shoulder: “This kid is a quick learner.” I grinned, feeling a warm connection with him. As we left, I told Grandpa I would come back to play chess with him again. For the first time, I realized that Grandpa wasn't unfriendly — he just needed someone to share his time with, and that someone could be me.",
"参考范文核对+独立情节复核一致：第一段全神贯注对弈、爷爷温和纠错、笑声打破沉默；第二段妈妈返回惊讶、约定再来、读懂爷爷孤单，与段首句衔接自然。",
["读后续写","书面表达","写作","亲情","祖孙情","国际象棋","情感描写","隔阂消除","成长感悟","记叙文"],
"2026山东济南二模读后续写（夜雨聆风公开预览）"),
]))
# ---- 6 调查报告+便条2 ----
PAPERS.append(dict(
file="2026-writing-survey-note-english.json",pid="mock-2026-writing-survey-note-english",
province="全国（写作专项）",year=2026,grade="高三",duration=40,totalScore=30,
title="调查报告+便条写作2题：学生兴趣喜好调查+外教Lynne提醒便条（公开页）",
sourceName="星火英语网/英语作文大全",url="https://www.lxhfw.com/news/202606/8005.html",
note="公开页入库2题补调查报告/便条最缺子类：学生兴趣喜好调查（星火英语，原饼图数据据范文转录为表入题干，非图依赖；范文pie chat误植更正为pie chart、only句首大写更正，明示）+外教Lynne提醒便条（英语作文大全http://www.dioenglish.com/writing/gaozhong/773.html，范文机译中文部分未入）；范文逐题独立要点复核一致。每题15分、满分30分、时长40分钟为写作专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·应用文",15,
"关于学生兴趣爱好的调查结果如下表（原题饼图数据转录）。请你用英语给English Weekly写一篇短文，报道你的调查结果，并对此结果发表你的看法或建议。字数120词左右。首句已给出（不计入词数）。\n【调查结果】喜欢体育 53%；上网 36%；阅读 约8%；演奏乐器 更少（其余）。\nA recent survey shows what the students of our school like to do in their spare time.",
[],
"A recent survey shows what the students of our school like to do in their spare time. From the pie chart, we can see 53% of the students like sports, so doing sports is the most popular activity in our school. The second popular activity for students is surfing the Internet and 36% of the students have interest in it. Only a few students, about 8 percent of them, take reading as a hobby. And even fewer are fond of playing musical instruments.\nIn my point of view, our school should have more sports facilities built to satisfy the need of the students. Guidance should be given to students on surfing the Internet and ways must be found to arouse students' interests in reading and music.",
"参考范文核对+独立要点复核一致：四项数据（53%/36%/8%/乐器更少）全覆盖，看法建议（增体育设施/上网指导/激发阅读音乐兴趣）齐全；pie chat更正为pie chart明示。",
W+["调查报告","问卷调查","图表作文","数据描述","兴趣爱好","百分比表达","看法建议","报告"],
"学生兴趣喜好调查报告（星火英语公开页）"),
Q(2,"写作·应用文",15,
"外籍教师Lynne任教期满准备回国，学校答应派车送她去机场。她在临行前一天写了张便条提醒办公室李老师：\n1. 请检查明天的车是否落实，提醒司机；\n2. 她之所以要确定一下，是因为太早不好叫出租车；\n3. 感谢费心，并感谢一年来的关心；\n4. 在学校一年来，生活愉快、难忘，很可能再来；\n5. 留下一些英语书给贵校图书馆，希望对学生有用。\n字数100—120个词。\nHi, Mr. Li,",
[],
"Hi, Mr. Li,\nCould you please check on the car to take me to the airport? Please remind the car driver of this. I want to be sure of this car, because it will be too early in the morning to call a taxi if the school car doesn't show up. I am sorry to trouble you again.\nHere I thank you again for all that you have done for me during my stay in your school. I really enjoy teaching here, and will never forget the day I spent with my students. Probably I will come back some day. I leave some English books to your library. I hope they will be useful to your students.\nYours,\nLynne",
"参考范文核对+独立要点复核一致：查车提醒司机/太早难叫出租车/致谢/一年愉快难忘可能再来/留书图书馆五要点全覆盖。",
W+["便条","留言条","提醒便条","感谢信","外籍教师","告别","图书馆赠书","请求帮助"],
"外教Lynne提醒便条（英语作文大全公开页）"),
]))
def build(p):
    qs=[]
    for q in p['qs']:
        qs.append({"id":f"{p['pid']}-{q['no']}","no":q['no'],"paperId":p['pid'],
          "province":p['province'],"subject":"英语","year":p['year'],"type":q['type'],
          "score":q['score'],"stem":q['stem'],"options":q['options'],"answer":q['answer'],
          "analysis":q['analysis'],"tags":q['tags'],"source":q['source'],"checkpointTags":[]})
    return {"answerNote":p['note']+" 来源："+p['url'],
            "paper":{"id":p['pid'],"province":p['province'],"subject":"英语","year":p['year'],
                     "duration":p['duration'],"totalScore":p['totalScore']},
            "questions":qs}
def main():
    built=[(p,build(p)) for p in PAPERS]
    for p,d in built:
        for m in MIRRORS:
            with open(os.path.join(ROOT,m,p['file']),'w',encoding='utf-8') as f:
                json.dump(d,f,ensure_ascii=False,indent=1,sort_keys=True)
        print(p['file'],len(d['questions']))
    for m in MIRRORS:
        path=os.path.join(ROOT,m,'index.json'); idx=json.load(open(path,encoding='utf-8'))
        if any(x['id']==built[0][0]['pid'] for x in idx['papers']):
            print('index already has, skip',m); continue
        for p,d in built:
            n=len(d['questions']); obj=sum(1 for q in d['questions'] if q['options'])
            idx['papers'].append({
              "answerFile":{"filename":p['title'],"sourceName":p['sourceName'],"sourceUrl":p['url'],"url":None},
              "credibility":"公开转载","duration":p['duration'],"examType":"mock","grade":p['grade'],"id":p['pid'],
              "note":p['note'],
              "paperFile":{"filename":p['title'],"sourceName":p['sourceName'],"sourceUrl":p['url'],"url":None},
              "province":p['province'],"questionCount":n,
              "structure":{"objective":obj,"subjective":n-obj},
              "structuredFile":p['file'],"subject":"英语","title":p['title'],"totalScore":p['totalScore'],"year":p['year']})
        tot=sum(len(d['questions']) for _,d in built)
        idx['perSubject']['英语']['papers']+=len(built)
        idx['perSubject']['英语']['structured']+=tot
        idx['totals']['papers']+=len(built); idx['totals']['structuredPapers']+=len(built)
        idx['totals']['structuredQuestions']+=tot; idx['totals']['searchIndexEntries']+=len(built)
        idx['version']=idx.get('version',0)+1; idx['updatedAt']="2026-12-12"
        idx['batch']=("v9.68 Lane A（2026-12-12，分支v968-mock-eng，基线origin/main=6f8bf29）英语扩库新增6套/50题："
          "江西书面表达35调查报告/读后感3+江西状语从句25+广东天河特殊句式强调倒装省略15（真题典例13跳过防重复）"
          "+菁优书评读后感2+2026二模读后续写3+调查报告便条2；图表数据转录入题干非图依赖，"
          "影评新源质量差未收明示；双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        with open(path,'w',encoding='utf-8') as f: json.dump(idx,f,ensure_ascii=False,indent=1,sort_keys=True)
    for rel in ["shared-data/papers-index.json","ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]:
        path=os.path.join(ROOT,rel); pi=json.load(open(path,encoding='utf-8'))
        if any(x['id']==built[0][0]['pid']+'-paper' for x in pi): continue
        for p,d in built:
            n=len(d['questions']); obj=sum(1 for q in d['questions'] if q['options'])
            pi.append({"credibility":"公开转载","duration":p['duration'],"examType":"mock",
              "filename":p['title'],"grade":p['grade'],"id":p['pid']+'-paper',"kind":"paper",
              "note":p['note'],"province":p['province'],"source":p['sourceName'],"sourceUrl":p['url'],
              "structure":{"objective":obj,"subjective":n-obj},"subject":"英语","url":None,"year":p['year']})
        with open(path,'w',encoding='utf-8') as f: json.dump(pi,f,ensure_ascii=False,indent=1,sort_keys=True)
    tags=[len(q['tags']) for _,d in built for q in d['questions']]
    print('total',sum(len(d['questions']) for _,d in built),'tag avg',round(sum(tags)/len(tags),2))
    print(collections.Counter(q['type'] for _,d in built for q in d['questions']))
    print(collections.Counter(t for _,d in built for q in d['questions'] for t in q['tags']).most_common(15))
if __name__=='__main__': main()
