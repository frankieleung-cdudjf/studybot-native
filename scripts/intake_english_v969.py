#!/usr/bin/env python3
"""StudyBot v9.69 Lane A 英语扩库。基线 origin/main=db6fe43。
优先最缺子类：影评1/观后感1/投诉信2/日记2/通知3/海报3/启事4/报告3（存量标签计数）。
新收6套公开免费来源共44题：
1 夜雨聆风2025应用文快速突破投诉信答案版公开预览前3页5题（题干据答案版导语与
范文要点复原明示；预览后3页未展示不入）。
2 《天下无贼》影评+海报2题：中讯网影评范文按同页教师点评7处更正入库，巴斯克维尔
猎犬范文多处拼写错误跳过明示；海报为求学网应用文训练题。
3 第一范文网动词及动词短语练习26题：第7题原解析答案字母自相矛盾（标A述D）跳过，
28-30题解析截断未展示跳过明示；空缺下划线脱落按选项位置恢复____明示。
4 日记3题：菁优长城日记+红星农场郊游日记（思维导图数据转录入题干，非图依赖）+
21世纪教育网高中第一天日记；叔叔农场日记范文与题干矛盾（父母/同学）跳过明示。
5 求学网应用文训练通知2+寻物启事1（公开搜索页全文转录）。
6 浙江高三同步概要写作5题（福建题库公开页无参考答案，自制参考概要注明；
原文个别残句更正明示，其余10题未收）。
双验：逐题独立作答/要点复核与原答案对照一致才入；概要为自制答案逐段要点复核。
图依赖：本批无图依赖入库存（思维导图数据已转录为表）。听力无。
tags多标签，checkpointTags空，查重零重复。三镜像+mock index+papers-index同步。
用法: python3 scripts/intake_english_v969.py
"""
import json, os, collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source):
    return dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,
                analysis=analysis,tags=tags,source=source)
W=["应用文写作","书面表达","应用文"]
# ---- 1 投诉信5 ----
PAPERS.append(dict(
file="2025-writing-complaint5-english.json",pid="mock-2025-writing-complaint5-english",
province="全国（写作专项）",year=2025,grade="高三",duration=100,totalScore=75,
title="2025年高考备考英语应用文写作快速突破·投诉信5题（夜雨聆风公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91389189.html",
note="夜雨聆风公开预览（答案版共6页，公开展示前3页）入库投诉信5题补最缺子类：网购书籍破损缺页+图书馆书籍损坏+网店发错书+运动鞋错码迟到+电子词典笔缺陷；题干据答案版导语与范文要点复原明示，范文逐题独立要点复核一致；预览后3页未展示不入。每题15分、满分75分、时长100分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"假定你是李华，你在某网店购买了几本书，收到后发现部分书籍破损、缺页，无法使用，且价格比实体书店还贵。请给网店负责人写一封投诉信，内容包括：1. 说明问题；2. 提出诉求（退款与差价调整）；3. 希望加强质量管控。注意：词数80左右；可适当增加细节，以使行文连贯。",
[],
"Dear Sir or Madam,\nI am writing to express my dissatisfaction with the recent purchase of books from your website.\nUpon receipt, I discovered several books with torn pages and missing sections, rendering them unusable. Furthermore, some of the books were priced higher than in physical bookstores. I request a refund for the damaged books and a price adjustment for the overpriced items. Additionally, please ensure that quality control measures are implemented to prevent such issues in future shipments.\nThank you for your attention to this matter.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：破损缺页无法使用/价格高于实体店/退款+差价调整/加强质控四要点全覆盖；含现在分词作状语rendering。",
W+["投诉信","网购投诉","书籍破损","退款诉求","质量管控","现在分词作状语"],
"2025应用文快速突破投诉信第1题（夜雨聆风公开预览）"),
Q(2,"写作·应用文",15,
"假定你是李华，你校图书馆二楼的部分书籍损坏严重，影响阅读。请给图书管理员Mr. Wang写一封投诉信，内容包括：1. 描述书籍损坏情况；2. 提出建议（修复或更换、教育学生爱护书籍）。注意：词数80左右；可适当增加细节，以使行文连贯。",
[],
"Dear Mr. Wang,\nI'm a student from Senior 3 in our school and I'm quite concerned about the condition of some books in our school library, so I'm writing to you to see if some changes could be made.\nWhen I was going through books on the second floor in the library last week, I found some of them were terribly damaged, which had prevented my further reading. Therefore, I'm wondering whether you could repair or substitute the broken books and also educate the students to take good care of the books when borrowing them.\nI hope you wouldn't feel offended and sorry for any trouble this letter might cause and that the problem could be solved in time.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：二楼书籍严重损坏影响阅读/修复或更换+教育学生爱护书籍/致歉盼解决三要点全覆盖；含非限制性定语从句与whether宾语从句。",
W+["投诉信","图书馆","书籍损坏","建议信","爱护书籍","定语从句"],
"2025应用文快速突破投诉信第2题（夜雨聆风公开预览）"),
Q(3,"写作·应用文",15,
"假定你是李华，前不久你在某国外图书网店购买了几本英文小说，收到后发现其中一本发错了：你订购的是The Chocolate War，收到的却是Little Women。请给该网店写一封邮件，内容包括：1. 说明发错书的情况；2. 要求换书并由网店承担退货运费。注意：词数80左右；可适当增加细节，以使行文连贯。",
[],
"Dear Sir or Madam,\nI hope this email finds you well. I am writing to address an issue with a recent order I placed on your online bookstore. I received the package today, and while most of the books are correct and in good condition, there seems to be a mistake with one of the items. The book I received, titled Little Women, is not the one I intended to purchase, The Chocolate War.\nI value your service and products, and also understand that errors can occur sometimes. To resolve the issue, I respectfully request a replacement for the wrong book and propose that the return shipping costs for it be covered by your bookstore.\nYour timely reply is greatly appreciated.\nSincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：订The Chocolate War误发Little Women/要求换书/网店承担退货运费三要点全覆盖；含while让步状语从句与propose that虚拟语气。",
W+["投诉信","电子邮件","网购投诉","发错商品","换货诉求","虚拟语气"],
"2025应用文快速突破投诉信第3题（夜雨聆风公开预览）"),
Q(4,"写作·应用文",15,
"假定你是李华，你在某英文购物网站订购了一双黑色9码运动鞋，收到的却是白色8.5码，且本应4月10日送达的鞋子迟至4月20日才到。请给该网站写一封投诉信，内容包括：1. 说明写信目的；2. 陈述投诉事由；3. 提出诉求并询问退货邮费。注意：词数80左右；可适当增加细节，以使行文连贯。",
[],
"Dear Sir,\nI'm writing to complain about a pair of sneakers recently purchased from your website. What I ordered was a pair of black size 9 shoes, but beyond expectations, I received a pair of white size 8.5 shoes instead. Worse still, it really annoyed me that the shoes which should have arrived on April 10 didn't reach me until April 20. For the above reasons, I demand either a new pair of black size 9 shoes be sent to me immediately or I should be given a full refund. By the way, if I send back the wrong shoes, will your company pay for the postage?\nI would appreciate it if you are kind enough to solve the problem as soon as possible.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：黑9码误发白8.5码/4月10日迟至20日/换货或全额退款+询问邮费四要点全覆盖；含What主语从句与should have done。",
W+["投诉信","网购投诉","运动鞋","错码迟到","退款诉求","名词性从句"],
"2025应用文快速突破投诉信第4题（夜雨聆风公开预览）"),
Q(5,"写作·应用文",15,
"假定你是李华，你上周网购的电子词典笔（electronic dictionary pen）存在问题：电池续航短、屏幕字迹不清，且联系客服未得到满意答复。请给客户服务中心写一封电子邮件进行投诉，内容包括：1. 说明问题；2. 提出诉求（退款或换新）。注意：词数80左右；可适当增加细节，以使行文连贯。",
[],
"Dear Sir/Madam,\nI am Li Hua, a devoted customer of your online store. I am writing to complain about the defective electronic dictionary pen I purchased from your store last week.\nAfter one week of its purchase, I find it doesn't work as expected. The battery doesn't last long after being recharged, perhaps merely half a day. Worse than that, the words on the screen are not distinct enough, which I think is damaging to my eyesight. The last straw is that when I contacted the online store yesterday, I didn't get a satisfactory answer.\nI would appreciate it if you could either refund my purchase or replace it with a new one. Otherwise, I will take legal action. Look forward to your attention and early reply.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：电池仅续航半天/屏幕不清伤眼/客服答复不满意/退款或换新四要点全覆盖；含非限制性定语从句。",
W+["投诉信","电子邮件","网购投诉","电子词典笔","产品缺陷","退款诉求"],
"2025应用文快速突破投诉信第5题（夜雨聆风公开预览）"),
]))
# ---- 2 影评+海报2 ----
PAPERS.append(dict(
file="2026-writing-film-poster-english.json",pid="mock-2026-writing-film-poster-english",
province="全国（写作专项）",year=2026,grade="高三",duration=40,totalScore=30,
title="影评+海报写作2题：《天下无贼》电影评论+电影海报（公开页）",
sourceName="中讯网/求学网",url="https://mip.teelcn.com/GuanHouGanDaQuan/10429.html",
note="公开页入库2题补影评/海报最缺子类：《天下无贼》影评（中讯网学生习作按同页教师点评7处更正：补冠词a/删职位前a/saving改savings/high改highly/decide改decides/leading改led/shocking改shocked，明示；同页《巴斯克维尔猎犬》范文多处拼写错误跳过）+《天下无贼》电影海报（求学网应用文训练https://yingyu.7139.com/4837/14/27394.html，范文含票价6美元）。范文逐题独立要点复核一致。每题15分、满分30分、时长40分钟为专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·应用文",15,
"请用英语写一篇电影评论，介绍中国电影《天下无贼》（A World Without Thieves）。内容包括：1. 导演与主要演员；2. 故事情节简介；3. 你的评价与推荐。注意：介绍情节时常用一般现在时；词数120左右。",
[],
"A World Without Thieves is a Chinese action & drama film, which is directed by Feng Xiaogang, director of a number of excellent films in China. It has an all-star cast, including Andy Lau, Rene Liu and Ge You.\nThe story is set mainly on a train. Sha Gen (played by Wang Baoqiang), a lovely village boy working as construction worker, is returning home to get married. He carries his five years of savings worth ￥60,000 with him. Thus, he has attracted the attention of Wang Bo (played by Andy Lau) and Wang Li (played by Rene Liu), a pair of lovers who are also highly skilled thieves. Wang Bo wants to steal the ￥60,000 but Wang Li, moved by Sha Gen's innocence, decides to protect the boy. They begin a fight with a small gang of thieves led by Hu Li, also known as Uncle Li (played by Ge You).\nThe film is moving and entertaining. Ge You's humorous lines will make you laugh. It is a masterpiece. It shows the theme of human goodness and also uncovers humorously the problem of common thievery on public transport in Mainland China. Go and see A World Without Thieves. It will make your heart shocked.",
"参考范文核对+独立要点复核一致：导演冯小刚与刘德华/刘若英/葛优/火车上傻根6万元引发贼与护钱之争/感人有趣、主题人性本善并推荐观看三要点全覆盖；按教师点评更正7处明示。",
W+["影评","观后感","电影评论","情节介绍","人物评价","主题分析","推荐观看","定语从句"],
"影评：《天下无贼》电影评论（中讯网公开页，教师点评更正）"),
Q(2,"写作·应用文",15,
"请以学生会的名义为中国电影《天下无贼》写一份英文海报，内容如下：1. 导演：冯小刚；2. 明星：刘德华、刘若英、葛优、李冰冰；3. 地点：学校电影院；4. 时间：2005年11月20日（星期天）下午6:30；5. 组织者：学生会；6. 海报发出时间：2005年11月14日。",
[],
"POSTER\nA WORLD WITHOUT THIEVES\nChinese film\nDirector: Feng Xiaogang\nStars: Liu Dehua, Liu Ruoying, Ge You, Li Bingbing\nTime: Sunday, at 6:30 p.m. November 20th\nPlace: at the school cinema\nTicket Price: $6\nthe Students' Union\nNovember 14th 2005",
"参考范文核对+独立要点复核一致：片名/导演/四位明星/时间地点/组织者与发出日期全覆盖；范文另含票价6美元保留明示。",
W+["海报","电影海报","活动海报","学生会","时间地点","启事"],
"海报：《天下无贼》电影海报（求学网公开页）"),
]))
# ---- 3 动词短语26 ----
VP=[
("The news was a terrible blow to her, but she will _____ the shock soon.",["A. get out","B. get through","C. get off","D. get over"],"D","get over意为克服、从……中恢复，其余三项无此义。",["动词短语","get over","词义辨析"]),
("The sound of the music ____ louder and louder as the band marched nearer to me.",["A. grew","B. felt","C. appeared","D. remained"],"A","grow表示渐进变化，与as引导的时间状语从句呼应。",["动词辨析","系动词","grow用法"]),
("Off the east, the sky looked pale enough to ____ the storm would be passing quickly.",["A. suggest","B. report","C. prove","D. explain"],"A","suggest此处意为暗示、表明。",["动词辨析","suggest用法","词义辨析"]),
("—Have you finished your homework yet?\n—Not yet, I ___ to do it just a few minutes ago.",["A. get down","B. set out","C. set about","D. set up"],"B","set out to do着手做；get down须接to doing，set about接doing。",["动词短语","set out","非谓语搭配"]),
("The thing that _____ is not whether you fail or not, but whether you try or not.",["A. matters","B. cares","C. considers","D. minds"],"A","matter意为重要、要紧。",["动词辨析","matter用法","主语从句"]),
("—So how is your new roommate?\n—She really _____. She's always making loud noises at midnight and when I remind her, she always makes rude remarks.",["A. turns me off","B. turns me down","C. turns me out","D. turns me over"],"A","turn sb off使某人厌烦；turn down拒绝，turn out赶走。",["动词短语","turn off","词义辨析"]),
("Don't mention that at the beginning of the story, or it may ____ the shocking ending.",["A. give away","B. give out","C. give up","D. give off"],"A","give away泄露（秘密、结局）。",["动词短语","give away","词义辨析"]),
("The old houses are being pulled down to ____ a new office block.",["A. supply with","B. make use of","C. make room for","D. take the place of"],"C","make room for为……腾出空间。",["动词短语","make room for","目的状语"]),
("It is fashionable to drive a car, but to drive a car is not nearly as difficult as it is imagined on condition that you ________ the specialized rules.",["A. give up","B. stick to","C. insist on","D. connect to"],"B","stick to遵守（规则）；on condition that引导条件状语从句。",["动词短语","stick to","条件状语从句"]),
("Will you ____ my composition to find out whether I've made any spelling mistakes?",["A. look through","B. look on","C. look up","D. look out of"],"A","look through浏览、检查（作文）。",["动词短语","look through","词义辨析"]),
("As is known to us all, failure usually ____ laziness while diligence can ______ success.",["A. results from, lie in","B. results in, result from","C. leads to, lie in","D. results from, result in"],"D","result from源于（接原因），result in导致（接结果）。",["动词短语","result from","result in","因果关系"]),
("He has been fired and will have to ____ over charge of his office tomorrow.",["A. take","B. hand","C. get","D. go"],"B","hand over移交（管理权）。",["动词短语","hand over","词义辨析"]),
("His aunt's letters ____ him of those beautiful days when they used to live together in his hometown.",["A. call up","B. call for","C. call on","D. call at"],"A","call up使想起、唤起回忆。",["动词短语","call up","词义辨析"]),
("—Did you reach the top of the mountain?\n—Yes. Even I myself didn't believe I could ____ it.",["A. work","B. climb","C. get","D. make"],"D","make it成功、做到，指成功登顶。",["动词短语","make it","词义辨析"]),
("In Britain today women ____ 44% of the workforce, and nearly half the mothers with children are in paid work.",["A. build up","B. make up","C. take up","D. send up"],"B","make up占、构成（比例）。",["动词短语","make up","百分比表达"]),
("We trust you; only you can ____ him to give up smoking.",["A. suggest","B. attract","C. advise","D. persuade"],"D","persuade sb to do说服某人做；suggest不接不定式宾补。",["动词辨析","persuade用法","不定式宾补"]),
("—Have a good rest; you need to ____ your energy for the football match this afternoon.\n—Thanks a lot.",["A. leave","B. save","C. hold","D. get"],"B","save one's energy保存体力。",["动词辨析","save用法","词义辨析"]),
("In that country, guests usually feel that they are not highly ________ if the invitation to a dinner party is given only three or four days before the party date.",["A. regarded","B. thought","C. admired","D. concerned"],"A","be highly regarded受重视；thought须加of。",["动词辨析","regard用法","被动语态"]),
("Difficulties and hardships have ________ the best character of the young geologist.",["A. brought in","B. brought up","C. brought out","D. brought about"],"C","bring out使显现、激发出（品质）。",["动词短语","bring out","词义辨析"]),
("Our daughter doesn't know what to ____ at the university; she can't make up her mind about her future.",["A. take in","B. take up","C. take over","D. take on"],"B","take up从事、攻读（专业）。",["动词短语","take up","词义辨析"]),
("Ling Feng won the first prize in the national English competition and I'm glad that her efforts at last ________.",["A. worked out","B. got back","C. paid off","D. turned out"],"C","pay off努力得到回报。",["动词短语","pay off","词义辨析"]),
("The Browns sent lots of invitations for their party. But because of the improper time, few people _____ it.",["A. attended","B. accepted","C. received","D. enjoyed"],"A","attend出席（聚会），it指代party。",["动词辨析","attend用法","词义辨析"]),
("I think John will ____ a good monitor, so I'd like to vote for him.",["A. turn","B. change","C. elect","D. make"],"D","make a good monitor成为好班长；turn须加into。",["动词辨析","make用法","词义辨析"]),
("The girl _____ to be a good dancer if she is well trained in an art school.",["A. expects","B. allows","C. wishes","D. promises"],"D","promise to be有望成为、很有可能。",["动词辨析","promise用法","条件状语从句"]),
("—What do you think of Andrew?\n—There are some things that are not easy to ____, and his coldness is one.",["A. put aside","B. put up with","C. think of","D. get along with"],"B","put up with忍受、容忍。",["动词短语","put up with","定语从句"]),
("—Does he know how to work out the problem?\n—Yes, he has ____ a good idea to solve it.",["A. caught up with","B. kept up with","C. come up with","D. put up with"],"C","come up with想出（办法）。",["动词短语","come up with","词义辨析"]),
]
ORIG_NO=[1,2,3,4,5,6,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27]
PAPERS.append(dict(
file="2026-vocab-verbphrase-english.json",pid="mock-2026-vocab-verbphrase-english",
province="全国（词汇专项）",year=2026,grade="高三",duration=30,totalScore=52,
title="高中英语动词及动词短语练习26题（第一范文网公开页）",
sourceName="第一范文网",url="https://www.diyifanwen.net/c994jb2k5ft423gj8gje700kc52051d00kcm_1.html",
note="第一范文网公开页（含答案解析）入库26题补词汇与语法专项（动词/动词短语辨析）；原第7题解析答案字母自相矛盾（标A述D）跳过，28-30题解析截断未展示跳过明示；空缺下划线脱落已按选项位置恢复____，第15题选项顺序已规范明示。每题2分、满分52分、时长30分钟为专项推定明示，年份为入库年份推定。逐题独立作答与原答案对照一致。",
qs=[Q(i,"单项选择",2,s,o,a,"原解析核对+独立作答一致："+why,
["单项选择","词汇与语法","单句语境","动词辨析"]+extra,
f"高中英语动词及动词短语练习原第{ORIG_NO[i-1]}题（第一范文网公开页）")
for i,(s,o,a,why,extra) in enumerate(VP,1)]))
# ---- 4 日记3 ----
PAPERS.append(dict(
file="2026-writing-diary3-english.json",pid="mock-2026-writing-diary3-english",
province="全国（写作专项）",year=2026,grade="高一",duration=60,totalScore=45,
title="日记写作3题：长城游览+红星农场郊游+高中第一天（公开页）",
sourceName="菁优网/21世纪教育网",url="https://www.jyeoo.com/shiti/d210425d-1504-1505-9557-0d2c25a4eb42",
note="公开页入库3题补日记最缺子类：长城游览日记（菁优，范文make更正为made、补句号明示）+红星农场郊游日记（菁优https://www.jyeoo.com/shiti/5f268107-9815-1509-a5a4-4b25fbfff32b，思维导图数据转录入题干非图依赖，范文go更正为went、although...but更正明示）+高中第一天日记（21世纪教育网https://zy.21cnjy.com/13694719，范文1更正为I明示）；叔叔农场日记范文与题干矛盾跳过明示。范文逐题独立要点复核一致。每题15分、满分45分、时长60分钟为专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·应用文",15,
"假定你是李华，上周日你和班里同学游览参观了长城。请你用英语写一篇日记，内容要点包括：1. 游览心情；2. 具体见闻；3. 事后感受。注意：1. 词数100左右；2. 可以适当增加细节，以使行文连贯。\nMy weekend",
[],
"My weekend\nLast Sunday, I went to visit the Great Wall with my classmates. It was a sunny day, which brought us good moods. Beyond our imagination, there were plenty of visitors from home and abroad. No wonder that it is famous worldwide. Climbing up the Great Wall and seeing how splendid the scenery is, we couldn't help taking photos around. What made us excited then was completing the Hero Slope. Standing on the slope, I felt myself to be a real man then.\nThat day I walked for a long time. Tired as I was, I was feeling happy. I was rewarded and taught a lot. If there were another opportunity one day, how I wish I could visit the great man-made wonder a second time.",
"参考范文核对+独立要点复核一致：晴天好心情/中外游客众多、登好汉坡拍照/虽累但收获大盼再访三要点全覆盖；含Tired as I was让步倒装与虚拟语气。",
W+["日记","游记","长城","活动记叙","感受抒发","让步倒装","虚拟语气"],
"日记：长城游览日记（菁优网公开页）"),
Q(2,"写作·应用文",15,
"假如你是李华，于6月20日星期六参加了你班组织的郊游活动。请根据以下思维导图的提示（数据转录）写一篇英文日记，记录当天的经历和感受。\n时间：8:30 am出发，4:30 pm返回；地点：Hongxing Farm（红星农场）；活动：摘西瓜、种蔬菜、野餐等；感受：累但快乐。\n注意：1. 参考提示，可适当发挥；2. 不允许出现真实的姓名和校名；3. 词数100左右，开头已给出，不计入总词数。\nSaturday June 20th Sunny\nOur class went on a school trip today.",
[],
"Saturday June 20th Sunny\nOur class went on a school trip today. We set out at half past eight in the morning for Red Star Farm, which is not too far from our school. On arriving at the farm, we were attracted by the beautiful scenery there. The clear blue sky, colorful farms and clear streams make up a delightful picture. There are all kinds of vegetables and fruits on the farm, watermelon, apple, cabbage, eggplant and so on. We did many meaningful activities. We not only picked many big and sweet watermelons, but also helped the farm workers grow vegetables. Then, we tasted the fruits that we had picked. Finally, we had a picnic with the picked fruit. We went back to school at 4:30 in the afternoon.\nThis activity is very meaningful. We not only experienced the hard work of agricultural work, but also tasted the sweet fruits of labor. Although tired, we were very happy.",
"参考范文核对+独立要点复核一致：8:30出发红星农场/摘西瓜种菜野餐/16:30返回/累并快乐四要点全覆盖；思维导图数据已转录入题干。",
W+["日记","郊游","农场活动","活动记叙","劳动体验","感受抒发","not only...but also"],
"日记：红星农场郊游日记（菁优网公开页）"),
Q(3,"写作·应用文",15,
"假设你叫张扬，是新华中学的高一学生。经过了一个漫长的暑假，今天是你高中生活的第一天，你无比激动。请用日记的形式记叙所发生的事以及自己的所思所想。注意：词数为80个左右。",
[],
"Wednesday 1 September, 2020 Sunny\nThis is my first day at senior high school. Thinking of the new environment, I felt a bit excited.\nI was enjoying the new campus when someone talked to me. Turning around in panic, I saw it was my former classmate in primary school, Li Zheng. I was surprised and pleased to know he would be my classmate again. We stepped into our classroom laughing and talking, and then recognized many new classmates and our new teachers, which is my greatest gain.\nAll in all, I will make the most of the three years in high school.",
"参考范文核对+独立要点复核一致：新环境激动/偶遇小学同学李政/认识新同学新老师为最大收获/决心珍惜三年四要点全覆盖；含现在分词作状语与非限制性定语从句。",
W+["日记","高中第一天","新校园","活动记叙","感受抒发","现在分词作状语","定语从句"],
"日记：高中生活第一天（21世纪教育网公开页）"),
]))
# ---- 5 通知+启事3 ----
PAPERS.append(dict(
file="2026-writing-notice-lost-english.json",pid="mock-2026-writing-notice-lost-english",
province="全国（写作专项）",year=2026,grade="高一",duration=60,totalScore=45,
title="通知+寻物启事写作3题：参观科学博物馆+植树活动+寻字典（求学网公开页）",
sourceName="求学网",url="https://yingyu.7139.com/4837/14/27394.html",
note="求学网应用文训练公开页入库3题补通知/启事最缺子类：参观科学博物馆口头通知（范文when you更正为when we明示）+植树活动书面通知+寻物启事（牛津字典）；同页失物招领题无范文未收明示。范文逐题独立要点复核一致。每题15分、满分45分、时长60分钟为专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·应用文",15,
"明天（星期五）全班同学将去参观科学博物馆（the Science Museum），由你（班长）通知全体同学。（通知的开头和结尾已给出）内容如下：1. 早上8点钟在校门口集合，步行前往；2. 下星期一交一份有关参观的报告；3. 参观时要认真听，仔细看并记下有趣的东西；4. 不可在博物馆内大声喧哗及拍照；5. 带笔和笔记本。要求：①不要逐句翻译；②字数60～80。\nFellow students,... Thank you.",
[],
"Fellow students,\nWe are going to visit the Science Museum tomorrow. We will meet at the school gate at eight in the morning and we will go there on foot. Take your pens and notebooks with you. We should listen and watch carefully and write down something interesting when we visit the museum. Please don't make any noise in the museum and don't take any pictures. You will have to hand in a report about the visit next Monday.\nThank you.",
"参考范文核对+独立要点复核一致：8点校门口集合步行/带笔和笔记本/认真听看记录/禁喧哗拍照/下周一交报告五要点全覆盖。",
W+["通知","口头通知","参观活动","科学博物馆","活动安排","注意事项"],
"通知：参观科学博物馆（求学网公开页）"),
Q(2,"写作·应用文",15,
"请你以校长室的名义拟写一个书面通知，告诉同学们明天去参加植树活动。提示：明天是植树节，天气暖和。你们不上课，去公园植树。早晨八点在学校门口集合，骑自行车去。中午在那里吃饭，请带好水和食物。（词数：50-70 words）",
[],
"NOTICE\nTomorrow is Tree Planting Day. It is warm. You will have no classes. We shall plant trees in the park. We will meet at the school gate at 8:00 in the morning and go there by bike. We will have lunch there. Please bring some water and food with you. Don't be late.\nHeadmaster Office\nMar. 11, 2004",
"参考范文核对+独立要点复核一致：植树节停课公园植树/8点校门口集合骑车/自带水和食物午餐/落款日期四要点全覆盖，书面通知格式完整。",
W+["通知","书面通知","植树活动","活动安排","落款日期","注意事项"],
"通知：植树活动书面通知（求学网公开页）"),
Q(3,"写作·应用文",15,
"假设你叫高迪，是高一（2）班的学生。你在10月16日晚上把一本《牛津高级英汉双解字典》丢在阅览室里，请用英语写一则寻物启事，贴在餐厅前的留言板上，请捡到者交给你或你班班长。启事时间：10月17日。",
[],
"Lost\nOctober 17th\nOn the evening of October 16th, I left my Oxford Advanced Learner's English-Chinese Dictionary in the reading-room. It is new. Will the finder please send it to me in Class Two, Senior Grade One or to our monitor? Thank you very much.\nGao Di",
"参考范文核对+独立要点复核一致：10月16日晚阅览室遗失新字典/请拾者交本人或班长/标题日期落款齐全三要点全覆盖。",
W+["启事","寻物启事","失物招领","字典遗失","留言板","标题落款"],
"启事：寻牛津字典（求学网公开页）"),
]))
# ---- 6 概要写作5（自制参考答案） ----
SUM_HEAD="概要写作。阅读下面短文，根据其内容写一篇60词左右的内容概要。\n"
PAPERS.append(dict(
file="2026-summary-zhejiang-english.json",pid="mock-2026-summary-zhejiang-english",
province="浙江省",year=2026,grade="高三",duration=100,totalScore=125,
title="浙江高三同步概要写作5题：书籍/网购/咖啡/大学/批评（公开页，自制参考概要）",
sourceName="福建题库网",url="https://tiku.fjjxhl.com/paper/10738fe7-b302-4a4c-8b26-ea391e767aa7.shtml",
note="福建题库公开页（浙江高三下同步概要写作共15题）入库5题补概要写作：书籍companionship+圣诞网购+全日照咖啡+大学价值+接受批评；原页无参考答案，参考概要为自制并注明，逐段要点复核；网购篇残句70% of Internet users who are...已更正为完整句明示，其余10题未收。每题25分、满分125分、时长100分钟为专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·概要写作",25,SUM_HEAD+
"A man may usually be known by the books he reads as well as by the company he keeps; for there is a companionship of books as well as of men; and one should always live in the best company, whether it be of books or of men.\nA good book may be among the best of friends. It is the same today that it always was, and it will never change. It is the most patient and cheerful of companions. It does not turn its back upon us in times of adversity or distress. It always receives us with the same kindness; amusing and instructing us in youth, and comforting and consoling us in age.\nMen often discover their affinity (关系) to each other by the mutual love they have for a book just as two persons sometimes discover a friend by the admiration which both entertain for a third. There is an old proverb, \"Love me, love my dog.\" But there is more wisdom in this: \"Love me, love my book.\" The book is a truer and higher bond of union. Men can think, feel, and sympathize with each other through their favorite author. They live in him together, and he in them.\nBooks possess an essence of immortality. They are by far the most lasting products of human effort. Temples and statues decay, but books survive. Time is of no account with great thoughts which are as fresh today as when they first passed through their authors' minds, ages ago. What was then said and thought still speaks to us as vividly as ever from the printed page. The only effect of time has been to sift out (筛选) the bad products; for nothing in literature can long survive but what is really good.\nThe great and good do not die, even in this world. Embalmed in books, their spirits walk abroad. The book is a living voice. It is an intellect to which one still listens.",
[],
"People are known by the books they read, so they should keep the best company of books. A good book is a faithful, unchanging friend that instructs the young and comforts the old. Shared love of a book also bonds people together. Above all, books are immortal: great thoughts survive time and continue to speak to later generations.",
"自制参考概要+逐段要点复核：以书识人/好书如挚友伴一生/共同爱书结纽带/书籍不朽思想长存四要点全覆盖，约62词。",
["概要写作","书面表达","写作","书籍阅读","主旨概括","段落大意","同义转述","议论文"],
"浙江高三同步概要写作第1题书籍（福建题库公开页，自制参考概要）"),
Q(2,"写作·概要写作",25,SUM_HEAD+
"With only two weeks to go before Christmas, buying presents is a high priority for a lot of people. However, this year not so many people are leaving their homes to go shopping. These days lots of people can do their shopping in the comfort of their own home with the help of the Internet.\nOnline shopping is becoming more and more popular for a number of reasons: prices are often lower online; you don't have to queue up in busy shops and you can buy almost any product imaginable with just a few clicks of your mouse.\nBoth male and female are buying into the trend, but women are expected to do more shopping on the Internet than men. It seems women are now more attracted to the convenience of online shopping than they used to be. Average spending online this Christmas by women will rise to £240 (3,360 yuan) compared to the slightly lower average of £233 (3,262 yuan) for men.\nIn the past a lot of people were reluctant to shop online. Many were worried about the security of entering their card details on the Internet and the reliability of the Internet but as shopping online has become more widespread, these worries have begun to disappear. 45% of Internet users still do have security worries but it hasn't slowed down the ever-increasing numbers of online shoppers.\nOne victim of the online shopping boom is the UK high street. The average spending per person on the high street is only £197. 70% of Internet users are now buying their Christmas gifts online. Christmas trading can represent up to 60% of the business for some stores. Many companies are concerned that not enough shoppers are coming through their doors in the run-up to Christmas. As a result there are lots of special offers in the shops. Most shops traditionally have sales after Christmas but this year the bargains have come early in an attempt to attract consumers to spend.",
[],
"Online Christmas shopping is booming because it is cheaper, queue-free and convenient, with women expected to spend slightly more than men. Although security worries remain, they no longer stop shoppers. The boom hurts high-street stores, which now offer early bargains to attract customers back.",
"自制参考概要+逐段要点复核：网购便宜免排队便利/女性消费略高/安全担忧未阻增长/实体店受冲击提前打折四要点全覆盖，约52词；原文残句已更正明示。",
["概要写作","书面表达","写作","网络购物","主旨概括","数据描述","同义转述","说明文"],
"浙江高三同步概要写作第2题网购（福建题库公开页，自制参考概要）"),
Q(3,"写作·概要写作",25,SUM_HEAD+
"The production of coffee beans is a huge, profitable business, but, unfortunately, full-sun production is taking over the industry and bringing about a lot of damage. The change in how coffee is grown from shade-grown production to full-sun production endangers the very existence of certain animals and birds, and even disturbs the world's ecological balance.\nOn a local level, the damage of the forest required by full-sun fields affects the area's birds and animals. The shade of the forest trees provides a home for birds and other species that depend on the trees' flowers and fruits. Full-sun coffee growers destroy this forest home. As a result, many species are quickly dying out.\nOn a more global level, the destruction of the rainforest for full-sun coffee fields also threatens human life. Medical research often makes use of the forests' plant and animal life, and the destruction of such species could prevent researchers from finding cures for certain diseases. In addition, new coffee-growing techniques are poisoning the water locally, and eventually the world's groundwater.\nBoth locally and globally, the continued spread of full-sun coffee plantations could mean the destruction of the rainforest ecology. The loss of shade trees is already causing a slight change in the world's climate, and studies show that loss of oxygen-giving trees also leads to air pollution and global warming. Moreover, the new growing techniques are contributing to acidic (酸性的) soil conditions.\nIt is obvious that the way much coffee is grown affects many aspects of life, from the local environment to the global ecology. But consumers do have a choice. They can purchase shade-grown coffee whenever possible, although at a higher cost. The future health of the planet and mankind is surely worth more than an inexpensive cup of coffee.",
[],
"Full-sun coffee production is destroying rainforests, threatening wildlife locally and, globally, medical research, water supplies, climate and soil. To protect the planet's ecology and human health, consumers should choose shade-grown coffee despite its higher price.",
"自制参考概要+逐段要点复核：全日照毁林危及物种/全球威胁医药水源气候土壤/消费者选遮阴咖啡四要点全覆盖，约44词。",
["概要写作","书面表达","写作","环境保护","咖啡种植","主旨概括","因果关系","议论文"],
"浙江高三同步概要写作第5题咖啡（福建题库公开页，自制参考概要）"),
Q(4,"写作·概要写作",25,SUM_HEAD+
"College pays off financially. A wide range of statistics shows the economic advantage of a four-year college education. Over a lifetime, students who graduate from college can expect to make about 60% more than those who do not, well over a million dollars more than they would otherwise. But what about the benefits of college that are more difficult to measure? They are equally significant and add up to a lot of value over the course of a lifetime:\nCollege takes students to places they've never been to before. College is a passport to different places, different times, and different ways of thinking—from learning new languages to considering the development of human history to diving deep into the building blocks of matter. It gives students a chance to understand themselves differently, seeing how their lives are both like and unlike those who populated other eras (时代) and other lands.\nCollege introduces students to people they've never met before. One of the most important ways in which students learn, at colleges and universities everywhere, is by interacting with people who are different from themselves both inside and outside the classroom. Students learn more at a place full of engaging people with a wide range of viewpoints.\nIn these ways and in so many others, college helps students see themselves differently, giving them the room and the license to imagine new possibilities. Yes, it opens opportunities reflected in earning and employment statistics. But, perhaps even more valuable, it opens minds and worlds in ways that are beyond measurement. The value of higher education is symbolized by people who dream bigger and achieve more, who create their own futures and shape their own futures.",
[],
"College brings clear financial returns, but its less measurable benefits matter equally. It exposes students to new places, times and ways of thinking, and to diverse people and viewpoints. Ultimately, higher education opens minds and helps students imagine and create their own futures.",
"自制参考概要+逐段要点复核：经济回报显著/接触新世界新思维/结识多元人群/开阔心智创造未来四要点全覆盖，约52词。",
["概要写作","书面表达","写作","大学教育","主旨概括","段落大意","同义转述","议论文"],
"浙江高三同步概要写作第9题大学（福建题库公开页，自制参考概要）"),
Q(5,"写作·概要写作",25,SUM_HEAD+
"Criticism can be difficult to accept, and we are often quick to respond in negative ways. The first mistake we can make is to become angry. We should always control our tempers when we are criticized. And we should avoid being defensive and arguing over our weaknesses. Besides we should avoid going on the attack. Many people turn the criticism back toward the one doing the criticizing, and this can create a personal battle.\nIt is also a mistake to accept criticism in silence or by pouting. No one enjoys being around us when we respond in that immature way. Instead, we should meet criticism with openness and maturity, with reasonableness rather than with negative emotions.\nOur response isn't determined by who speaks or whether the criticism is valid. Many unhappy results come to us when we don't know how to deal with criticism. We suffer loss and we lose valuable opportunities. Those who can't accept criticism miss out on love, because unconditional love must speak the truth. Defensive people isolate themselves and miss out on the wonderful love they need. We must also learn how to offer criticism with a gentle spirit. Being abusive can damage other people, particularly young people. Giving and receiving criticism lovingly makes a big difference in life.\nWhen someone offers a critical word, we should listen attentively and carefully, looking that person in the eye. We should keep silent while the critic is speaking. We should keep an open and teachable spirit rather than being defensive or going on the attack. Then, after the critic has spoken, we should always thank him for his words and promise to consider them. The criticism, of course, may not be valid. But if we feel that it was, then we should ask for forgiveness, and we may even thank them for the opportunity to improve our life.",
[],
"Criticism should be met with openness and maturity, not anger, defensiveness, counterattack or sulky silence. Poor responses cause loss and isolation, so we should also criticize gently. Listen attentively, thank the critic, consider the words, and seek forgiveness if they are valid.",
"自制参考概要+逐段要点复核：忌愤怒防御反击与沉默生闷气/以开放成熟应对/温和批评/倾听致谢反思求谅四要点全覆盖，约50词。",
["概要写作","书面表达","写作","接受批评","主旨概括","段落大意","同义转述","议论文"],
"浙江高三同步概要写作第12题批评（福建题库公开页，自制参考概要）"),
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
        idx['batch']=("v9.69 Lane A（2026-12-12，分支v969-mock-eng，基线origin/main=db6fe43）英语扩库新增6套/44题："
          "投诉信5（题干据导语复原）+《天下无贼》影评海报2（教师点评更正）+动词短语辨析26"
          "（原7题解析矛盾、28-30截断跳过）+日记3+通知启事3+浙江概要写作5（自制参考概要注明）；"
          "思维导图数据转录入题干非图依赖，双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.69 Lane A英语：投诉信+5（2→7）、影评/观后感+1（1→2）、海报+1（3→4）、动词短语辨析+26、日记+3（2→5）、通知+2（3→5）、启事+1（4→5）、概要写作+5（18→23）；跳过明示：猎犬影评拼写错误、动词短语原7题解析矛盾与28-30截断、叔叔农场日记范文矛盾、失物招领无范文、概要其余10题未收。")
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
